# Parse numeric offsets explicitly so calendar boundaries do not depend on the host.
.history_time <- function(x) {
  if (inherits(x, "Date")) x <- as.POSIXct(x, tz = "UTC")
  if (inherits(x, "POSIXt")) {
    result <- as.POSIXct(x, tz = "UTC")
    attr(result, "tzone") <- "UTC"
  } else {
    pattern <- paste0("^[0-9]{4}-[0-9]{2}-[0-9]{2}[T ]([01][0-9]|2[0-3]):",
                      "[0-5][0-9]:[0-5][0-9]([.][0-9]+)?",
                      "(Z|[+-]([01][0-9]|2[0-3]):?[0-5][0-9])?$")
    if (!is.character(x) || anyNA(x) || !all(grepl(pattern, x))) {
      stop("Expected complete timestamps with seconds, or Date/POSIXt values.", call. = FALSE)
    }
    text <- sub("T", " ", x, fixed = TRUE)
    bare <- sub("(Z|[+-][0-9]{2}:?[0-9]{2})$", "", text)
    result <- as.POSIXct(bare, format = "%Y-%m-%d %H:%M:%OS", tz = "UTC")
    offset <- substring(text, nchar(bare) + 1L)
    offset <- sub(":", "", offset, fixed = TRUE)
    offset[offset %in% c("", "Z")] <- "+0000"
    seconds <- as.numeric(substr(offset, 2, 3)) * 3600 + as.numeric(substr(offset, 4, 5)) * 60
    result <- result - ifelse(startsWith(offset, "-"), -seconds, seconds)
  }
  if (any(!is.finite(result))) stop("Missing or invalid timestamp.", call. = FALSE)
  result
}

#' Order human decisions into UTC calendar periods
#'
#' @inheritParams decision_summary
#' @param interval Calendar unit. Weeks start on Monday.
#' @return Decision rows sorted by timestamp, preserving input order for ties.
#'   Timestamp is POSIXct in UTC and period is the starting Date in UTC.
#'   Accepts Date, POSIXt or ISO date-time text with seconds, optional fractions
#'   and optional Z or numeric offset. Zone-free text is UTC. Missing or
#'   malformed timestamps are errors.
#' @examples
#' path <- system.file("extdata", "editorial-review", "review_history.jsonl",
#'                     package = "agentr")
#' decision_timeline(read_decision_traces(path), "day")[c("period", "trace_id")]
#' @export
decision_timeline <- function(traces, interval = c("month", "week", "day", "year")) {
  interval <- match.arg(interval)
  rows <- .decision_rows(traces)
  rows$timestamp <- .history_time(rows[["timestamp"]])
  date <- as.Date(rows$timestamp, tz = "UTC")
  rows$period <- switch(interval,
    day = date,
    week = date - (as.integer(date) + 3L) %% 7L,
    month = as.Date(format(date, "%Y-%m-01")),
    year = as.Date(format(date, "%Y-01-01"))
  )
  rows <- rows[order(rows$timestamp, seq_len(nrow(rows))), , drop = FALSE]
  rownames(rows) <- NULL
  rows
}

#' Compare counts of recorded decisions across calendar periods
#'
#' @inheritParams decision_timeline
#' @return One row per agent, workflow node and observed period. Includes
#'   decisions, rule_candidates, previous_period and change in decisions
#'   from the immediately preceding calendar period. Change is NA at the
#'   first observation and after gaps. Missing periods are not zeros.
#'   These are trace counts, not intervention rates or work durations.
#' @examples
#' path <- system.file("extdata", "editorial-review", "review_history.jsonl",
#'                     package = "agentr")
#' intervention_trend(read_decision_traces(path), "day")
#' @export
intervention_trend <- function(traces, interval = c("month", "week", "day", "year")) {
  interval <- match.arg(interval)
  rows <- decision_timeline(traces, interval)
  keys <- c("agent_id", "workflow_node_id", "period")
  rows <- rows[order(rows$agent_id, rows$workflow_node_id, rows$period), , drop = FALSE]
  first <- !duplicated(rows[keys])
  result <- rows[first, keys, drop = FALSE]
  rownames(result) <- NULL
  group <- cumsum(first)
  result$decisions <- tabulate(group, nrow(result))
  result$rule_candidates <- tabulate(group[rows$reusable_rule_candidate %in% TRUE], nrow(result))
  prior <- seq_len(nrow(result)) - 1L
  prior[!duplicated(result[c("agent_id", "workflow_node_id")])] <- NA_integer_
  result$previous_period <- result$period[prior]
  year <- as.integer(format(result$period, "%Y"))
  index <- switch(interval,
    year = year,
    month = year * 12L + as.integer(format(result$period, "%m")),
    week = as.integer(result$period) %/% 7L,
    day = as.integer(result$period)
  )
  prior[index - index[prior] != 1L] <- NA_integer_
  result$change <- result$decisions - result$decisions[prior]
  result
}
