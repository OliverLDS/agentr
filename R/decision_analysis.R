#' Tabulate human decisions for analysis
#'
#' @param traces A list of records from [read_decision_traces()] or a single
#'   record from [create_decision_trace()].
#' @return One row per record in input order. Context and candidate knowledge
#'   references are list columns. Text timestamps are retained as recorded;
#'   native date-times are formatted in UTC. Missing optional text is NA.
#'   A reusable rule candidate is not an approved rule or a training label.
#' @examples
#' trace <- create_decision_trace("one", "editor", "check",
#'   human_decision = "Hold", rationale = "Units missing.")
#' decisions <- as_decision_data_frame(list(trace))
#' table(decisions$workflow_node_id)
#' @export
as_decision_data_frame <- function(traces) {
  if (!is.list(traces) || is.data.frame(traces)) {
    stop("Expected a list of decision traces.", call. = FALSE)
  }
  if ("trace_id" %in% names(traces) && !is.list(traces$trace_id)) {
    traces <- list(traces)
  }
  traces <- unname(traces)
  column <- function(field, required = FALSE) {
    vapply(traces, function(record) {
      if (!is.list(record)) stop("Invalid decision record.", call. = FALSE)
      value <- record[[field]]
      if (is.null(value) && !required) return(NA_character_)
      if (inherits(value, "POSIXt")) {
        value <- format(value, "%Y-%m-%dT%H:%M:%OS6Z", tz = "UTC")
      }
      if (!is.character(value) || length(value) != 1L ||
          (required && (is.na(value) || !nzchar(trimws(value))))) {
        stop("Invalid decision field: ", field, call. = FALSE)
      }
      value
    }, character(1))
  }
  data.frame(
    trace_id = column("trace_id", TRUE),
    timestamp = column("timestamp"),
    agent_id = column("agent_id", TRUE),
    workflow_node_id = column("workflow_node_id", TRUE),
    human_decision = column("human_decision", TRUE),
    rationale = column("rationale", TRUE),
    outcome = column("outcome"),
    reflection = column("reflection"),
    reusable_rule_candidate = vapply(traces, function(record) {
      flag <- record$reusable_rule_candidate
      if (is.null(flag)) return(NA)
      if (!is.logical(flag) || length(flag) != 1L) {
        stop("Invalid reusable_rule_candidate.", call. = FALSE)
      }
      flag
    }, logical(1)),
    context = I(lapply(traces, function(record) record$context)),
    candidate_knowledge_refs = I(lapply(traces, function(record) {
      as.character(unlist(record$candidate_knowledge_refs, use.names = FALSE))
    })),
    stringsAsFactors = FALSE
  )
}
