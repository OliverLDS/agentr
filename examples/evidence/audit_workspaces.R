# Private-source audit. Returns aggregate counts only; never runs a task.
audit_workspaces <- function(roots) {
  stopifnot(length(roots) > 0, !is.null(names(roots)), !anyDuplicated(names(roots)))
  audit <- function(name) {
    files <- Sys.glob(file.path(roots[[name]], "tasks", "*", "docs", "workflow_spec.yaml"))
    if (!length(files)) stop("No workflow YAML files for ", name)
    raw <- lapply(files, yaml::read_yaml, eval.expr = FALSE)
    nodes <- do.call(c, lapply(raw, function(x) x$nodes))
    complete <- vapply(raw, function(x) !is.null(x$edges), logical(1))
    # Reject malformed complete designs rather than silently dropping them.
    flows <- lapply(files[complete], agentr::load_workflow_spec_yaml)
    counts <- data.frame(application = name, files = length(files),
      imported = length(flows), no_edges_field = sum(!complete),
      listed_nodes = length(nodes),
      explicit_gate_flags = sum(vapply(nodes, function(n)
        is.logical(n$human_required) && length(n$human_required) == 1L &&
          !is.na(n$human_required), logical(1))),
      script_owner_labels = sum(vapply(nodes, function(n) identical(n$owner, "script"), logical(1))),
      actions = NA_integer_, gates = NA_integer_, llm_assisted = NA_integer_,
      resources = NA_integer_, partial_actions = 0L)
    if (length(flows)) {
      metrics <- agentr::summarize_workflows(flows)
      roles <- do.call(rbind, lapply(flows, agentr::workflow_responsibility))
      counts$actions <- nrow(roles)
      counts$gates <- sum(roles$human_required %in% TRUE)
      counts$llm_assisted <- sum(metrics$llm_assisted)
      counts$resources <- sum(metrics$resources)
      stopifnot(counts$actions == sum(metrics$actions), counts$gates == sum(metrics$human_gates))
    }
    # Isolated, explicit actions only. Never use this projection for graph counts.
    for (x in raw[!complete]) for (n in x$nodes) {
      if (!identical(n$node_kind, "action")) next
      stopifnot(!is.null(n$id), !is.null(n$label), !is.null(n$human_required))
      row <- agentr::workflow_node(n$id, n$label, owner = n$owner,
                                   human_required = n$human_required)
      action <- agentr::workflow_responsibility(agentr::new_workflow_spec(row))
      counts$partial_actions <- counts$partial_actions + nrow(action)
    }
    counts
  }
  do.call(rbind, lapply(names(roots), audit))
}
