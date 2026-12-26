#' Tabulate human decisions for analysis
#'
#' @param traces A list of records from [read_decision_traces()] or a single
#'   record from [create_decision_trace()].
#' @return One row per record in input order. Context and candidate knowledge
#'   references are list columns. Text timestamps are retained as recorded;
#'   native date-times are formatted in UTC. Missing optional text is NA.
#'   An omitted, null or blank rationale becomes NA without dropping the decision.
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
      if (field == "rationale" && length(value) == 1L &&
          (identical(value, NA) || (is.character(value) && !nzchar(trimws(value))))) {
        return(NA_character_)
      }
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
    rationale = column("rationale"),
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

.decision_rows <- function(traces) {
  rows <- if (is.data.frame(traces)) traces else as_decision_data_frame(traces)
  ids <- c("agent_id", "workflow_node_id", "trace_id")
  if (!all(c(ids, "reusable_rule_candidate", "candidate_knowledge_refs") %in% names(rows)) ||
      !is.logical(rows$reusable_rule_candidate) || !is.list(rows$candidate_knowledge_refs)) {
    stop("Supply decision traces or the output of as_decision_data_frame().", call. = FALSE)
  }
  for (field in ids) {
    value <- rows[[field]]
    if (!is.character(value) || anyNA(value) || any(!nzchar(trimws(value)))) {
      stop("Invalid decision field: ", field, call. = FALSE)
    }
  }
  if (anyDuplicated(rows[c("agent_id", "trace_id")])) {
    stop("Duplicate trace_id within an agent.", call. = FALSE)
  }
  rows
}

#' Count recorded decisions by agent and workflow node
#'
#' @param traces Decision records or the result of [as_decision_data_frame()].
#'   Use one workflow scope per agent, with unique trace IDs within each agent.
#' @return One row per observed agent and node in first appearance order,
#'   with decision count, repeated (at least two records), and counts of
#'   positive and missing rule-candidate flags. Counts do not estimate the
#'   intervention rate without a denominator of workflow runs.
#' @examples
#' review <- create_decision_trace("one", "editor", "release",
#'   human_decision = "Hold", rationale = "Incomplete draft.")
#' decision_summary(review)
#' @export
decision_summary <- function(traces) {
  rows <- .decision_rows(traces)
  keys <- c("agent_id", "workflow_node_id")
  groups <- unique(rows[keys])
  rownames(groups) <- NULL
  counts <- function(i) {
    at <- rows$agent_id == groups$agent_id[i] &
      rows$workflow_node_id == groups$workflow_node_id[i]
    flag <- rows$reusable_rule_candidate[at]
    c(length(flag), sum(flag %in% TRUE), sum(is.na(flag)))
  }
  values <- vapply(seq_len(nrow(groups)), counts, integer(3))
  groups$decisions <- values[1, ]
  groups$repeated <- groups$decisions > 1L
  groups$rule_candidates <- values[2, ]
  groups$flag_unspecified <- values[3, ]
  groups
}

#' Identify recurring candidate rules from explicitly tagged decisions
#'
#' @inheritParams decision_summary
#' @param min_evidence Minimum number of distinct source records per candidate.
#'   Set to one to include single observations.
#' @return One row per agent and candidate ID meeting the threshold, with
#'   evidence_count and list columns for source_trace_ids and workflow_node_ids.
#'   Only records flagged TRUE with candidate knowledge references contribute.
#'   Duplicate tags within one record count once. No text inference, judgment
#'   of agreement or approval is performed.
#' @examples
#' review <- create_decision_trace("one", "editor", "release",
#'   human_decision = "Hold", rationale = "Incomplete draft.",
#'   candidate_knowledge_refs = "completed_only")
#' rule_candidate_summary(review, min_evidence = 1)
#' @export
rule_candidate_summary <- function(traces, min_evidence = 2L) {
  if (!is.numeric(min_evidence) || length(min_evidence) != 1L ||
      !is.finite(min_evidence) || min_evidence < 1 || min_evidence != floor(min_evidence)) {
    stop("min_evidence must be a positive integer.", call. = FALSE)
  }
  rows <- .decision_rows(traces)
  rows <- rows[rows$reusable_rule_candidate %in% TRUE, , drop = FALSE]
  refs <- lapply(rows$candidate_knowledge_refs, function(x) {
    unique(x[!is.na(x) & nzchar(trimws(x))])
  })
  index <- rep(seq_len(nrow(rows)), lengths(refs))
  tags <- data.frame(agent_id = rows$agent_id[index],
                     candidate_id = as.character(unlist(refs, use.names = FALSE)))
  groups <- unique(tags)
  sources <- lapply(seq_len(nrow(groups)), function(i) {
    index[tags$agent_id == groups$agent_id[i] & tags$candidate_id == groups$candidate_id[i]]
  })
  groups$evidence_count <- lengths(sources)
  groups$source_trace_ids <- I(lapply(sources, function(i) rows$trace_id[i]))
  groups$workflow_node_ids <- I(lapply(sources, function(i) unique(rows$workflow_node_id[i])))
  result <- groups[groups$evidence_count >= min_evidence, , drop = FALSE]
  rownames(result) <- NULL
  result
}
