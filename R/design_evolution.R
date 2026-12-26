#' Trace the review history of proposed rules
#'
#' @param proposals A KnowledgeProposalState, a KnowledgeProposal, or a list
#'   of proposal objects or their to_list() records.
#' @return A chronologically sorted data frame for items of type rule. Each
#'   proposal contributes its creation and recorded history events. Status
#'   is the explicit transition target, not an inferred historical status.
#'   Current status and source_trace_ids reflect the supplied snapshot.
#'   Replaced text and unrecorded events cannot be recovered.
#' @examples
#' p <- KnowledgeProposal$new(list(id = "units", type = "rule",
#'   raw_statement = "Check units."))
#' p$discuss("Specify the expected units.")
#' rule_evolution(p)
#' @export
rule_evolution <- function(proposals) {
  if (inherits(proposals, "KnowledgeProposalState")) proposals <- proposals$list_proposals()
  if (inherits(proposals, "KnowledgeProposal")) proposals <- list(proposals)
  if (!is.list(proposals)) stop("Expected knowledge proposals.", call. = FALSE)
  empty <- data.frame(proposal_id = character(), rule_id = character(),
                      timestamp = as.POSIXct(character(), tz = "UTC"),
                      event = character(), status = character(), note = character(),
                      current_status = character(), source_trace_ids = I(list()))
  events <- lapply(proposals, function(p) {
    if (inherits(p, "KnowledgeProposal")) p <- p$to_list()
    validate_knowledge_proposal(p)
    if (!identical(p$item$type, "rule")) return(NULL)
    history <- c(list(list(event = "created", timestamp = p$created_at)), p$history)
    field <- function(key) {
      vapply(history, function(entry) {
        value <- entry[[key]]
        if (is.null(value)) NA_character_ else as.character(value)
      }, character(1))
    }
    times <- vapply(history, function(entry) as.numeric(.history_time(entry$timestamp)), numeric(1))
    refs <- as.character(unlist(p$metadata$source_trace_ids, use.names = FALSE))
    data.frame(proposal_id = p$id, rule_id = p$item$id,
               timestamp = as.POSIXct(times, origin = "1970-01-01", tz = "UTC"),
               event = field("event"), status = field("status"), note = field("note"),
               current_status = p$status, source_trace_ids = I(rep(list(refs), length(history))))
  })
  result <- do.call(rbind, c(list(empty), unname(events)))
  result <- result[order(result$timestamp, seq_len(nrow(result))), , drop = FALSE]
  rownames(result) <- NULL
  result
}

#' Compare successive workflow versions in time order
#'
#' @param workflows A list of snapshots for one workflow lineage (preferably
#'   named by version), or a WorkflowProposalState. Only approved proposals
#'   with recorded approval times are used from a state. No undated baseline
#'   is invented.
#' @param timestamps One timestamp per snapshot in input order, as accepted
#'   by [decision_timeline()]. Omit for proposal states.
#' @return A data frame with version, UTC timestamp, [workflow_summary()]
#'   metrics and changes in actions and human gates since the preceding
#'   snapshot. The first changes are NA. Ties retain input order. No node
#'   alignment, elapsed-time weighting or execution data is implied.
#' @examples
#' old <- new_workflow_spec()
#' new <- old
#' new$nodes$human_required <- FALSE
#' workflow_evolution(list(v1 = old, v2 = new), as.Date(c("2026-01-01", "2026-02-01")))
#' @export
workflow_evolution <- function(workflows, timestamps = NULL) {
  if (inherits(workflows, "WorkflowProposalState")) {
    if (!is.null(timestamps)) stop("Proposal states supply approval timestamps.", call. = FALSE)
    approved <- Filter(function(p) identical(p$status, "approved"), workflows$proposal_history())
    if (!length(approved)) stop("No approved workflow proposals.", call. = FALSE)
    timestamps <- do.call(c, lapply(approved, function(p) p$approved_at))
    workflows <- lapply(approved, function(p) p$workflow)
    names(workflows) <- vapply(approved, function(p) p$id, character(1))
  }
  if (is.null(timestamps) || length(timestamps) != length(workflows)) {
    stop("Supply one timestamp per workflow snapshot.", call. = FALSE)
  }
  times <- .history_time(timestamps)
  versions <- summarize_workflows(workflows)
  index <- order(times, seq_along(times))
  result <- data.frame(version = versions$workflow_id[index], timestamp = times[index],
                       versions[index, !names(versions) %in% c("workflow_id", "domain")],
                       row.names = NULL)
  result$action_change <- c(NA_integer_, diff(result$actions))
  result$gate_change <- c(NA_integer_, diff(result$human_gates))
  result
}
