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

.role_nodes <- function(x) {
  nodes <- validate_workflow_spec(x, warn_missing_knowledge = FALSE)$nodes
  nodes$owner[!nzchar(trimws(nodes$owner))] <- NA_character_
  nodes[c("id", "node_kind", "label", "owner", "human_required", "automation_status",
          "human_owned_reason", "target_automation_status", "trace_required", "rule_spec")]
}

#' Inspect who is responsible for workflow actions
#'
#' An owner describes who carries out a step. A human gate is a separate
#' requirement, not proof of ownership. Missing owners remain unknown.
#' This reads declared top-level roles, not observed runtime decisions.
#'
#' @param x A workflow specification.
#' @return One row per action in design order, with ID, label, owner, gate,
#'   automation, rationale, trace requirement and rule.
#' @examples
#' flow <- new_workflow_spec(workflow_node("check", "Check", owner = "script"))
#' workflow_responsibility(flow)
#' @export
workflow_responsibility <- function(x) {
  nodes <- .role_nodes(x)
  result <- nodes[nodes$node_kind %in% "action", names(nodes) != "node_kind", drop = FALSE]
  rownames(result) <- NULL
  result
}

#' Compare workflow nodes by stable ID
#'
#' A renamed ID appears as removal and addition. Compares top-level kind,
#' label, rule and responsibility fields, not edges, schemas or child designs.
#' Inspect [compare_workflows()] for structural counts.
#'
#' @param before,after Workflow specifications with consistent node identifiers.
#' @return One row per ID with change (added, removed, modified, unchanged),
#'   comma-separated changed fields for matched nodes, paired field values,
#'   and owner_transferred. Transfer is NA unless both sides are actions
#'   with known owners. It describes declared roles, not observed execution.
#' @examples
#' old <- new_workflow_spec(workflow_node("check", "Check", owner = "human"))
#' new <- old
#' new$nodes$owner <- "script"
#' diff_workflows(old, new)[c("id", "change", "owner_transferred")]
#' @export
diff_workflows <- function(before, after) {
  a <- .role_nodes(before)
  b <- .role_nodes(after)
  fields <- setdiff(names(a), "id")
  ids <- union(a$id, b$id)
  left <- match(ids, a$id)
  right <- match(ids, b$id)
  old <- a[left, fields, drop = FALSE]
  new <- b[right, fields, drop = FALSE]
  matched <- !is.na(left) & !is.na(right)
  changes <- vapply(seq_along(ids), function(i) {
    if (!matched[i]) return(NA_character_)
    same <- vapply(fields, function(f) identical(old[[f]][i], new[[f]][i]), logical(1))
    paste(fields[!same], collapse = ",")
  }, character(1))
  status <- ifelse(is.na(left), "added", ifelse(is.na(right), "removed",
                   ifelse(nzchar(changes), "modified", "unchanged")))
  transfer <- old$owner != new$owner
  transfer[!(old$node_kind %in% "action" & new$node_kind %in% "action")] <- NA
  names(old) <- paste0(fields, "_before")
  names(new) <- paste0(fields, "_after")
  data.frame(id = ids, change = status, changed_fields = changes,
             owner_transferred = transfer, old, new, row.names = NULL)
}

#' Summarize a collection of workflow designs
#'
#' @param workflows Nonempty list of workflow specifications. Names identify
#'   designs; unnamed lists receive positional identifiers.
#' @param domains Optional character vector of domain labels in input order,
#'   one per design. No domain is inferred from task wording.
#' @return A data frame in input order with workflow_id, task, domain and
#'   the top-level counts from [workflow_summary()]. Node IDs need not match.
#' @examples
#' designs <- list(editorial = new_workflow_spec(), audit = new_workflow_spec())
#' summarize_workflows(designs, c("publishing", "accounting"))
#' @export
summarize_workflows <- function(workflows, domains = NULL) {
  if (!is.list(workflows) || !length(workflows) || inherits(workflows, "agentr_workflow_spec")) {
    stop("Supply a nonempty list of workflow specifications.", call. = FALSE)
  }
  ids <- names(workflows)
  if (is.null(ids)) ids <- paste0("workflow_", seq_along(workflows))
  if (anyNA(ids) || any(!nzchar(trimws(ids))) || anyDuplicated(ids)) {
    stop("Workflow names must be nonempty and unique.", call. = FALSE)
  }
  if (is.null(domains)) domains <- rep(NA_character_, length(ids))
  if (!is.character(domains) || length(domains) != length(ids)) {
    stop("Supply one domain label per workflow.", call. = FALSE)
  }
  counts <- lapply(seq_along(workflows), function(i) {
    tryCatch(workflow_summary(workflows[[i]]), error = function(e) {
      stop("Workflow ", ids[i], ": ", conditionMessage(e), call. = FALSE)
    })
  })
  tasks <- vapply(workflows, function(x) {
    if (is.null(x$task)) NA_character_ else x$task
  }, character(1))
  data.frame(workflow_id = ids, task = tasks, domain = domains,
             do.call(rbind, counts), row.names = NULL)
}
