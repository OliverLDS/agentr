#' Summarize observed execution by workflow version
#'
#' @inheritParams as_execution_data_frame
#' @param level Use whole runs only, or group node records by node ID.
#'   A node denominator includes only runs reporting that node. Node records
#'   never supply missing run totals.
#' @return One row per workflow and version (and node for node level).
#'   Completion uses all reported observations, including failures,
#'   cancellations and incomplete runs. Other rates and means use their
#'   own known values across all statuses; corresponding n columns give
#'   denominators. Retry rate counts observations with at least one retry.
#'   All rates are proportions. No observations at the selected level is
#'   an error. All-missing measurements give NA, not zero.
#' @examples
#' path <- system.file("extdata", "execution", "runs.jsonl", package = "agentr")
#' execution_summary(read_execution_records(path))
#' @export
execution_summary <- function(records, level = c("run", "node")) {
  level <- match.arg(level)
  x <- as_execution_data_frame(records)
  x <- x[is.na(x$node_id) == (level == "run"), , drop = FALSE]
  if (!nrow(x)) stop("No observations at the selected level.", call. = FALSE)
  keys <- c("workflow_id", "workflow_version", if (level == "node") "node_id")
  groups <- unique(x[keys])
  known <- function(v) sum(!is.na(v))
  average <- function(v) if (known(v)) mean(v, na.rm = TRUE) else NA_real_
  metrics <- lapply(seq_len(nrow(groups)), function(i) {
    keep <- rep(TRUE, nrow(x))
    for (key in keys) keep <- keep & x[[key]] == groups[[key]][i]
    rows <- x[keep, , drop = FALSE]
    status <- rows$execution_status
    data.frame(
      observations = nrow(rows),
      completed = sum(status == "completed"),
      failed = sum(status == "failed"),
      cancelled = sum(status == "cancelled"),
      incomplete = sum(status == "incomplete"),
      completion_rate = mean(status == "completed"),
      intervention_n = known(rows$human_intervention),
      interventions = sum(rows$human_intervention %in% TRUE),
      intervention_rate = average(rows$human_intervention),
      human_minutes_n = known(rows$human_minutes),
      mean_human_minutes = average(rows$human_minutes),
      elapsed_minutes_n = known(rows$elapsed_minutes),
      mean_elapsed_minutes = average(rows$elapsed_minutes),
      llm_calls_n = known(rows$llm_calls),
      mean_llm_calls = average(rows$llm_calls),
      retry_n = known(rows$retry_count),
      retry_rate = average(rows$retry_count > 0),
      mean_retries = average(rows$retry_count)
    )
  })
  data.frame(groups, do.call(rbind, metrics), row.names = NULL)
}

#' Compare observed automation measures between workflow versions
#'
#' @inheritParams as_execution_data_frame
#' @param before,after Distinct character version IDs in comparison order.
#' @param workflow_id Workflow identifier. Required if several workflows occur.
#' @return One row per run-level rate or mean from [execution_summary()] with
#'   each version's denominator, estimate and change (after minus before).
#'   Rate changes are differences in proportions, not relative percentages.
#'   These are descriptive comparisons, not causal estimates.
#' @examples
#' path <- system.file("extdata", "execution", "runs.jsonl", package = "agentr")
#' compare_automation(read_execution_records(path), "v1", "v2")
#' @export
compare_automation <- function(records, before, after, workflow_id = NULL) {
  runs <- execution_summary(records)
  if (is.null(workflow_id)) workflow_id <- unique(runs$workflow_id)
  single <- function(x) is.character(x) && length(x) == 1L && !is.na(x)
  if (!single(workflow_id) || !workflow_id %in% runs$workflow_id) {
    stop("Specify one observed workflow_id.", call. = FALSE)
  }
  runs <- runs[runs$workflow_id == workflow_id, , drop = FALSE]
  if (!single(before) || !single(after) || before == after ||
      !all(c(before, after) %in% runs$workflow_version)) {
    stop("Supply two distinct observed versions for the same workflow.", call. = FALSE)
  }
  denominators <- c(completion_rate = "observations", intervention_rate = "intervention_n",
                    mean_human_minutes = "human_minutes_n", mean_elapsed_minutes = "elapsed_minutes_n",
                    mean_llm_calls = "llm_calls_n", retry_rate = "retry_n", mean_retries = "retry_n")
  metric <- names(denominators)
  values <- function(version, fields) {
    unlist(runs[runs$workflow_version == version, fields, drop = FALSE], use.names = FALSE)
  }
  a <- values(before, metric)
  b <- values(after, metric)
  data.frame(workflow_id = workflow_id, before_version = before, after_version = after,
             metric = metric, before_n = values(before, denominators), before = a,
             after_n = values(after, denominators), after = b, change = b - a)
}
