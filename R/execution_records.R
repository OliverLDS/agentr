#' Describe an externally observed execution
#'
#' Supply one final record per run. For separate node-level analysis, supply
#' one aggregate per run and node, including all visits and retries. Do not
#' copy a run total into each node. This function never executes a workflow.
#'
#' @param run_id,workflow_id,workflow_version Nonempty character identifiers.
#' @param execution_status One of completed, failed, cancelled or incomplete.
#'   Incomplete means known not to have finished by the observation cutoff.
#' @param node_id Optional node ID. Missing means a whole-run observation.
#' @param started_at,finished_at Optional POSIXt or timestamp text with seconds.
#'   Zone-free text is UTC; include offsets for local clocks.
#' @param human_intervention Logical: did at least one human intervene?
#' @param human_minutes Nonnegative measured person-minutes, not elapsed time.
#' @param llm_calls,retry_count Nonnegative whole counts. Retries exclude the
#'   first attempt. Missing measurements are unknown, not zero.
#' @return A validated named list with UTC POSIXct timestamps.
#' @examples
#' create_execution_record("r1", "audit", "v1", "completed",
#'   human_intervention = TRUE, human_minutes = 4)
#' @export
create_execution_record <- function(run_id, workflow_id, workflow_version,
                                    execution_status, node_id = NA_character_,
                                    started_at = NA, finished_at = NA,
                                    human_intervention = NA, human_minutes = NA_real_,
                                    llm_calls = NA_integer_, retry_count = NA_integer_) {
  record <- list(run_id = run_id, workflow_id = workflow_id,
                 workflow_version = workflow_version, execution_status = execution_status,
                 node_id = node_id, started_at = started_at, finished_at = finished_at,
                 human_intervention = human_intervention, human_minutes = human_minutes,
                 llm_calls = llm_calls, retry_count = retry_count)
  .execution_record(record)
}

.execution_record <- function(x) {
  if (!is.list(x) || is.null(names(x)) || anyDuplicated(names(x))) {
    stop("Expected a named execution record with unique fields.", call. = FALSE)
  }
  field <- function(name, default, valid) {
    value <- x[[name]]
    if (is.null(value) || (is.atomic(value) && length(value) == 1L &&
                            is.na(value) && !is.nan(value))) return(default)
    if (length(value) != 1L || !valid(value)) {
      stop("Invalid execution field: ", name, call. = FALSE)
    }
    unname(value)
  }
  id <- function(value) is.character(value) && nzchar(trimws(value))
  out <- list()
  for (name in c("run_id", "workflow_id", "workflow_version", "execution_status", "node_id")) {
    out[[name]] <- field(name, NA_character_, id)
    if (name != "node_id" && is.na(out[[name]])) stop("Missing ", name, call. = FALSE)
  }
  if (!out$execution_status %in% c("completed", "failed", "cancelled", "incomplete")) {
    stop("Unsupported execution_status.", call. = FALSE)
  }
  for (name in c("started_at", "finished_at")) {
    value <- field(name, NA_character_, function(v) is.character(v) || inherits(v, "POSIXt"))
    out[[name]] <- if (is.na(value)) as.POSIXct(NA, tz = "UTC") else .history_time(value)
  }
  if (!is.na(out$started_at) && !is.na(out$finished_at) && out$finished_at < out$started_at) {
    stop("finished_at precedes started_at.", call. = FALSE)
  }
  out$human_intervention <- field("human_intervention", NA, is.logical)
  nonnegative <- function(v) is.numeric(v) && is.finite(v) && v >= 0
  out$human_minutes <- field("human_minutes", NA_real_, nonnegative)
  if (identical(out$human_intervention, FALSE) && isTRUE(out$human_minutes > 0)) {
    stop("Positive human_minutes contradict human_intervention = FALSE.", call. = FALSE)
  }
  for (name in c("llm_calls", "retry_count")) {
    out[[name]] <- field(name, NA_real_, function(v) nonnegative(v) && v == floor(v))
  }
  out
}

#' Validate and tabulate execution records
#'
#' @param records A [create_execution_record()] list, list of records, or data
#'   frame with the same fields. Extra columns are ignored. A run and node
#'   may each appear once per workflow version and run ID.
#' @return Data frame in input order with UTC POSIXct timestamps and derived
#'   elapsed_minutes (NA unless both endpoints are known).
#' @examples
#' x <- create_execution_record("r1", "audit", "v1", "completed")
#' as_execution_data_frame(x)
#' @export
as_execution_data_frame <- function(records) {
  if (is.data.frame(records)) {
    records <- lapply(seq_len(nrow(records)), function(i) lapply(records, function(v) v[i]))
  } else if (!is.list(records)) {
    stop("Expected execution records.", call. = FALSE)
  } else if ("run_id" %in% names(records) && !is.list(records$run_id)) {
    records <- list(records)
  }
  records <- lapply(unname(records), .execution_record)
  template <- list(run_id = "", workflow_id = "", workflow_version = "",
                   execution_status = "", node_id = "",
                   human_intervention = NA, human_minutes = 0, llm_calls = 0, retry_count = 0)
  columns <- lapply(names(template), function(key) vapply(records, `[[`, template[[key]], key))
  names(columns) <- names(template)
  rows <- as.data.frame(columns, stringsAsFactors = FALSE)
  if (anyDuplicated(rows[c("workflow_id", "workflow_version", "run_id", "node_id")])) {
    stop("Duplicate execution record for workflow, version, run and node.", call. = FALSE)
  }
  for (name in c("started_at", "finished_at")) {
    seconds <- vapply(records, function(x) as.numeric(x[[name]]), numeric(1))
    rows[[name]] <- as.POSIXct(seconds, origin = "1970-01-01", tz = "UTC")
  }
  rows$elapsed_minutes <- as.numeric(difftime(rows$finished_at, rows$started_at, units = "mins"))
  rows
}

#' Read externally generated execution records
#'
#' @param path Existing JSONL or RDS file. Only read trusted RDS files.
#' @return Validated [as_execution_data_frame()] rows.
#' @examples
#' path <- system.file("extdata", "execution", "runs.jsonl", package = "agentr")
#' read_execution_records(path)
#' @export
read_execution_records <- function(path) {
  if (!file.exists(path)) stop("Execution log does not exist.", call. = FALSE)
  if (grepl("[.]jsonl$", path, ignore.case = TRUE)) {
    return(as_execution_data_frame(.jsonl_read(path)))
  }
  if (grepl("[.]rds$", path, ignore.case = TRUE)) {
    return(as_execution_data_frame(.safe_read_rds(path)))
  }
  stop("Expected a .jsonl or .rds execution log.", call. = FALSE)
}

#' Append one execution observation to a local log
#'
#' For small, single-writer logs. Checks existing records for duplicate
#' keys before writing. RDS logs for append must be lists of records.
#' @param record One named record from [create_execution_record()].
#' @param path Explicit JSONL or RDS path.
#' @return Invisibly TRUE.
#' @examples
#' path <- tempfile(fileext = ".rds")
#' append_execution_record(create_execution_record("r1", "audit", "v1", "completed"), path)
#' read_execution_records(path)
#' @export
append_execution_record <- function(record, path) {
  record <- .execution_record(record)
  json <- grepl("[.]jsonl$", path, ignore.case = TRUE)
  if (!json && !grepl("[.]rds$", path, ignore.case = TRUE)) {
    stop("Expected a .jsonl or .rds execution log.", call. = FALSE)
  }
  existing <- list()
  if (file.exists(path)) {
    existing <- if (json) .jsonl_read(path) else .safe_read_rds(path)
    if (!is.list(existing) || is.data.frame(existing) || !all(vapply(existing, is.list, logical(1)))) {
      stop("Append requires a list of records.", call. = FALSE)
    }
  }
  combined <- c(existing, list(record))
  as_execution_data_frame(combined)
  if (!json) return(.safe_save_rds(combined, path))
  # An external writer may have omitted the final newline.
  if (length(existing)) {
    con <- file(path, "rb")
    last <- tryCatch({
      seek(con, -1, origin = "end")
      readBin(con, "raw", 1L)
    }, finally = close(con))
    if (!identical(last, charToRaw("\n"))) cat("\n", file = path, append = TRUE)
  }
  for (key in c("started_at", "finished_at")) {
    # Round rather than truncate fractional seconds at the JSON boundary.
    instant <- record[[key]]
    record[[key]] <- NA_character_
    if (!is.na(instant)) {
      micros <- round(as.numeric(instant) * 1e6)
      whole <- as.POSIXct(micros %/% 1e6, origin = "1970-01-01", tz = "UTC")
      record[[key]] <- paste0(format(whole, "%Y-%m-%dT%H:%M:%S", tz = "UTC"),
                              sprintf(".%06dZ", micros %% 1e6))
    }
  }
  line <- jsonlite::toJSON(record, auto_unbox = TRUE, na = "null", digits = NA)
  cat(line, "\n", file = path, append = TRUE, sep = "")
  invisible(TRUE)
}
