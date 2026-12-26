#' Summarize a workflow design
#'
#' Counts top-level nodes and edges, not executions. Human gates count action
#' nodes with human_required set (including defaults); missing ownership does
#' not imply automation. LLM assistance counts explicit llm_assisted status.
#' Branch points have at least two distinct targets on edges marked by a
#' branch relation, condition, group or exclusivity flag. Subworkflows count
#' references or embedded designs once per parent without expanding them.
#'
#' @param x,object A workflow specification.
#' @param ... Unused.
#' @return A one-row data frame of counts, suitable for row binding.
#'   Missing gate flags are reported separately from missing owner labels.
#'   Gate and assistance counts can overlap. Resources include all data
#'   kinds, not action or status nodes.
#' @examples
#' design <- new_workflow_spec(workflow_node("check", "Review output"))
#' summary(design)
#' workflow_summary(design)$human_gates
#' @export
workflow_summary <- function(x) {
  spec <- validate_workflow_spec(x, warn_missing_knowledge = FALSE)
  nodes <- spec$nodes
  edges <- spec$edges
  present <- function(x) !is.na(x) & nzchar(trimws(x))
  actions <- nodes[nodes$node_kind %in% "action", , drop = FALSE]
  branch <- grepl("branch", edges$relation, ignore.case = TRUE) |
    present(edges$condition) | present(edges$branch_group) |
    edges$mutually_exclusive %in% TRUE
  routes <- unique(edges[branch, c("from", "to"), drop = FALSE])
  data.frame(
    nodes = nrow(nodes),
    edges = nrow(edges),
    actions = nrow(actions),
    status_nodes = sum(nodes$node_kind %in% "status"),
    resources = sum(nodes$node_kind %in% c("knowledge", "memory", "file", "api", "schema", "data")),
    human_gates = sum(actions$human_required %in% TRUE),
    gate_unspecified = sum(is.na(actions$human_required)),
    llm_assisted = sum(actions$automation_status %in% "llm_assisted"),
    owner_unspecified = sum(!present(actions$owner)),
    branch_points = sum(table(routes$from) >= 2L),
    subworkflows = sum(present(nodes$subworkflow_ref) | lengths(nodes$nested_workflow) > 0L)
  )
}

#' @rdname workflow_summary
#' @export
summary.agentr_workflow_spec <- function(object, ...) {
  workflow_summary(object)
}

#' Compare counts in two workflow designs
#'
#' Compares [workflow_summary()] metrics without matching node IDs. Equal
#' counts do not imply equivalent labels, rules, routing or decisions.
#'
#' @param before,after Workflow specifications, in comparison order.
#' @return A data frame with metric, before, after and change (after minus before).
#' @examples
#' before <- new_workflow_spec(workflow_node("check", "Review totals"))
#' after <- before
#' after$nodes$human_required <- FALSE
#' subset(compare_workflows(before, after), change != 0)
#' @export
compare_workflows <- function(before, after) {
  old <- unlist(workflow_summary(before), use.names = TRUE)
  new <- unlist(workflow_summary(after), use.names = FALSE)
  data.frame(metric = names(old), before = old, after = new,
             change = new - old, row.names = NULL)
}
