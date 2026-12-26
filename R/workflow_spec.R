#' Create a workflow node record
#'
#' @param id Node identifier.
#' @param label Human-readable node label.
#' @param confidence Provisional confidence score between 0 and 1.
#' @param human_required Whether human confirmation is required.
#' @param rule_spec Optional node-specific rule specification.
#' @param implementation_hint Optional implementation hint.
#' @param complete Whether the node is considered complete.
#' @param review_status Node-level review status.
#' @param review_notes Optional node-level review notes.
#' @param review_confidence Optional confidence attached to the latest review.
#' @param node_kind Optional workflow node kind. Supported values are
#'   `action`, `status`, `knowledge`, `memory`, `file`, `api`, `schema`, and
#'   `data`.
#' @param owner Optional current owner for the node.
#' @param automation_status Optional current automation status for the node.
#' @param human_owned_reason Optional explanation for why the node remains human-owned.
#' @param target_automation_status Optional target automation status for the node.
#' @param trace_required Optional logical flag indicating whether decision traces should be collected.
#' @param knowledge_refs Optional character vector of referenced knowledge-item ids.
#' @param source_path Optional path, URI, or symbolic source for data/resource nodes.
#' @param retrieval_mode Optional retrieval mode for data/resource nodes.
#' @param persistence Optional persistence description for data/resource nodes.
#' @param linked_spec_ids Optional character vector of linked knowledge, memory,
#'   schema, or interface spec ids.
#' @param subworkflow_ref Optional identifier or path for a nested workflow.
#' @param input_schema Optional structured input schema for the node.
#' @param output_schema Optional structured output schema for the node.
#' @param nested_workflow Optional nested workflow spec or list with `nodes` and
#'   `edges`, used by review UIs for drilldown.
#'
#' @return One-row data frame.
#' @examples
#' workflow_node("check", "Check totals", owner = "human")
#' @export
workflow_node <- function(
  id,
  label,
  confidence = NA_real_,
  human_required = TRUE,
  rule_spec = NA_character_,
  implementation_hint = NA_character_,
  complete = FALSE,
  review_status = "pending",
  review_notes = NA_character_,
  review_confidence = NA_real_,
  node_kind = "action",
  owner = NA_character_,
  automation_status = NA_character_,
  human_owned_reason = NA_character_,
  target_automation_status = NA_character_,
  trace_required = NA,
  knowledge_refs = character(),
  source_path = NA_character_,
  retrieval_mode = NA_character_,
  persistence = NA_character_,
  linked_spec_ids = character(),
  subworkflow_ref = NA_character_,
  input_schema = list(),
  output_schema = list(),
  nested_workflow = NULL
) {
  if (missing(human_required) && any(as.character(node_kind) != "action")) {
    human_required <- FALSE
  }
  out <- data.frame(
    id = as.character(id),
    label = as.character(label),
    confidence = as.numeric(confidence),
    human_required = as.logical(human_required),
    rule_spec = as.character(rule_spec),
    implementation_hint = as.character(implementation_hint),
    complete = as.logical(complete),
    review_status = as.character(review_status),
    review_notes = as.character(review_notes),
    review_confidence = as.numeric(review_confidence),
    node_kind = as.character(node_kind),
    owner = as.character(owner),
    automation_status = as.character(automation_status),
    human_owned_reason = as.character(human_owned_reason),
    target_automation_status = as.character(target_automation_status),
    trace_required = as.logical(trace_required),
    source_path = as.character(source_path),
    retrieval_mode = as.character(retrieval_mode),
    persistence = as.character(persistence),
    subworkflow_ref = as.character(subworkflow_ref),
    stringsAsFactors = FALSE
  )
  out$knowledge_refs <- I(replicate(nrow(out), as.character(knowledge_refs), simplify = FALSE))
  out$linked_spec_ids <- I(replicate(nrow(out), as.character(linked_spec_ids), simplify = FALSE))
  out$input_schema <- I(replicate(nrow(out), input_schema, simplify = FALSE))
  out$output_schema <- I(replicate(nrow(out), output_schema, simplify = FALSE))
  out$nested_workflow <- I(replicate(nrow(out), nested_workflow, simplify = FALSE))
  out
}

#' Create a workflow edge record
#'
#' @param from Source node id.
#' @param to Target node id.
#' @param relation Edge relation label. Common relations include
#'   `depends_on`, `branch`, `exclusive_branch`, `reads`, `writes`, `updates`,
#'   `prompts_with`, `validates_against`, and `produces`.
#' @param confidence Optional edge confidence score between 0 and 1.
#' @param notes Optional edge notes.
#' @param condition Optional branch or transition condition.
#' @param branch_group Optional identifier for related branch alternatives.
#' @param mutually_exclusive Whether the edge is mutually exclusive with other
#'   edges in the same branch group.
#'
#' @return One-row data frame.
#' @examples
#' workflow_edge("collect", "check", relation = "depends_on")
#' @export
workflow_edge <- function(
  from,
  to,
  relation = "depends_on",
  confidence = NA_real_,
  notes = NA_character_,
  condition = NA_character_,
  branch_group = NA_character_,
  mutually_exclusive = NA
) {
  if (!length(from) && !length(to)) {
    condition <- character()
    branch_group <- character()
    mutually_exclusive <- logical()
  }
  data.frame(
    from = as.character(from),
    to = as.character(to),
    relation = as.character(relation),
    confidence = as.numeric(confidence),
    notes = as.character(notes),
    condition = as.character(condition),
    branch_group = as.character(branch_group),
    mutually_exclusive = as.logical(mutually_exclusive),
    stringsAsFactors = FALSE
  )
}

#' @keywords internal
.empty_workflow_nodes <- function() {
  out <- data.frame(
    id = character(),
    label = character(),
    confidence = numeric(),
    human_required = logical(),
    rule_spec = character(),
    implementation_hint = character(),
    complete = logical(),
    review_status = character(),
    review_notes = character(),
    review_confidence = numeric(),
    node_kind = character(),
    owner = character(),
    automation_status = character(),
    human_owned_reason = character(),
    target_automation_status = character(),
    trace_required = logical(),
    source_path = character(),
    retrieval_mode = character(),
    persistence = character(),
    subworkflow_ref = character(),
    stringsAsFactors = FALSE
  )
  out$knowledge_refs <- I(list())
  out$linked_spec_ids <- I(list())
  out$input_schema <- I(list())
  out$output_schema <- I(list())
  out$nested_workflow <- I(list())
  out
}

#' @keywords internal
.empty_workflow_edges <- function() {
  workflow_edge(
    from = character(),
    to = character(),
    relation = character(),
    confidence = numeric(),
    notes = character()
  )
}

#' @keywords internal
.workflow_nested_workflow_to_list <- function(x) {
  if (is.null(x) || (is.list(x) && !length(x))) {
    return(NULL)
  }
  if (inherits(x, "agentr_workflow_spec")) {
    return(.workflow_spec_to_list(x))
  }
  if (is.list(x) && all(c("task", "nodes", "edges", "metadata") %in% names(x))) {
    return(x)
  }
  x
}

#' @keywords internal
.workflow_node_to_list <- function(nodes, i) {
  list(
    id = nodes$id[[i]],
    label = nodes$label[[i]],
    confidence = nodes$confidence[[i]],
    human_required = nodes$human_required[[i]],
    rule_spec = nodes$rule_spec[[i]],
    implementation_hint = nodes$implementation_hint[[i]],
    complete = nodes$complete[[i]],
    review_status = nodes$review_status[[i]],
    review_notes = nodes$review_notes[[i]],
    review_confidence = nodes$review_confidence[[i]],
    node_kind = nodes$node_kind[[i]],
    owner = nodes$owner[[i]],
    automation_status = nodes$automation_status[[i]],
    human_owned_reason = nodes$human_owned_reason[[i]],
    target_automation_status = nodes$target_automation_status[[i]],
    trace_required = nodes$trace_required[[i]],
    knowledge_refs = nodes$knowledge_refs[[i]],
    source_path = nodes$source_path[[i]],
    retrieval_mode = nodes$retrieval_mode[[i]],
    persistence = nodes$persistence[[i]],
    linked_spec_ids = nodes$linked_spec_ids[[i]],
    subworkflow_ref = nodes$subworkflow_ref[[i]],
    input_schema = nodes$input_schema[[i]],
    output_schema = nodes$output_schema[[i]],
    nested_workflow = .workflow_nested_workflow_to_list(nodes$nested_workflow[[i]])
  )
}

#' @keywords internal
.workflow_spec_to_list <- function(workflow) {
  validate_workflow_spec(workflow)
  nodes <- lapply(seq_len(nrow(workflow$nodes)), function(i) {
    .workflow_node_to_list(workflow$nodes, i)
  })
  edges <- lapply(seq_len(nrow(workflow$edges)), function(i) {
    list(
      from = workflow$edges$from[[i]],
      to = workflow$edges$to[[i]],
      relation = workflow$edges$relation[[i]],
      confidence = workflow$edges$confidence[[i]],
      notes = workflow$edges$notes[[i]],
      condition = workflow$edges$condition[[i]],
      branch_group = workflow$edges$branch_group[[i]],
      mutually_exclusive = workflow$edges$mutually_exclusive[[i]]
    )
  })
  list(
    task = workflow$task,
    nodes = nodes,
    edges = edges,
    metadata = workflow$metadata
  )
}

#' Create a workflow specification
#'
#' Workflow specifications are outputs of reasoning and scaffolding rather than
#' fixed package logic. The object captures DAG-like workflow structure and the
#' minimal metadata needed for downstream implementation translation.
#'
#' @param nodes Data frame of workflow nodes.
#' @param edges Data frame of workflow edges.
#' @param task Optional source task text.
#' @param metadata Additional metadata list.
#'
#' @return An object of class `agentr_workflow_spec`.
#' @examples
#' flow <- new_workflow_spec(workflow_node("check", "Check totals"), task = "Audit")
#' flow$nodes$label
#' @export
new_workflow_spec <- function(
  nodes = workflow_node("task", "Task"),
  edges = .empty_workflow_edges(),
  task = NULL,
  metadata = list()
) {
  nodes <- .normalize_workflow_nodes_df(nodes)
  edges <- .normalize_workflow_edges_df(edges)
  spec <- list(
    nodes = nodes,
    edges = edges,
    task = task,
    metadata = metadata
  )
  class(spec) <- c("agentr_workflow_spec", class(spec))
  validate_workflow_spec(spec)
}

#' @keywords internal
.workflow_node_required_columns <- function() {
  c(
    "id", "label", "confidence", "human_required",
    "rule_spec", "implementation_hint", "complete",
    "review_status", "review_notes", "review_confidence"
  )
}

#' @keywords internal
.workflow_node_optional_columns <- function() {
  c(
    "owner",
    "automation_status",
    "human_owned_reason",
    "target_automation_status",
    "trace_required",
    "node_kind",
    "knowledge_refs",
    "source_path",
    "retrieval_mode",
    "persistence",
    "linked_spec_ids",
    "subworkflow_ref",
    "input_schema",
    "output_schema",
    "nested_workflow"
  )
}

#' @keywords internal
.workflow_owner_values <- function() {
  c("human", "script", "llm", "agent", "external_system")
}

#' @keywords internal
.workflow_automation_status_values <- function() {
  c(
    "manual",
    "human_in_loop",
    "rule_assisted",
    "llm_assisted",
    "agent_owned",
    "validated_autonomous"
  )
}

#' @keywords internal
.workflow_node_kind_values <- function() {
  c("action", "status", "knowledge", "memory", "file", "api", "schema", "data")
}

#' @keywords internal
.normalize_workflow_nodes_df <- function(nodes) {
  if (!is.data.frame(nodes)) {
    stop("Workflow spec `nodes` must be a data frame.", call. = FALSE)
  }

  if (!"owner" %in% names(nodes)) {
    nodes$owner <- NA_character_
  }
  if (!"automation_status" %in% names(nodes)) {
    nodes$automation_status <- NA_character_
  }
  if (!"human_owned_reason" %in% names(nodes)) {
    nodes$human_owned_reason <- NA_character_
  }
  if (!"target_automation_status" %in% names(nodes)) {
    nodes$target_automation_status <- NA_character_
  }
  if (!"trace_required" %in% names(nodes)) {
    nodes$trace_required <- NA
  }
  if (!"node_kind" %in% names(nodes)) {
    nodes$node_kind <- "action"
  }
  if (!"source_path" %in% names(nodes)) {
    nodes$source_path <- NA_character_
  }
  if (!"retrieval_mode" %in% names(nodes)) {
    nodes$retrieval_mode <- NA_character_
  }
  if (!"persistence" %in% names(nodes)) {
    nodes$persistence <- NA_character_
  }
  if (!"subworkflow_ref" %in% names(nodes)) {
    nodes$subworkflow_ref <- NA_character_
  }
  if (!"knowledge_refs" %in% names(nodes)) {
    nodes$knowledge_refs <- I(replicate(nrow(nodes), character(), simplify = FALSE))
  } else if (!is.list(nodes$knowledge_refs)) {
    nodes$knowledge_refs <- I(lapply(nodes$knowledge_refs, as.character))
  } else {
    nodes$knowledge_refs <- I(lapply(nodes$knowledge_refs, function(x) {
      if (is.null(x)) {
        return(character())
      }
      as.character(unlist(x, use.names = FALSE))
    }))
  }
  if (!"linked_spec_ids" %in% names(nodes)) {
    nodes$linked_spec_ids <- I(replicate(nrow(nodes), character(), simplify = FALSE))
  } else if (!is.list(nodes$linked_spec_ids)) {
    nodes$linked_spec_ids <- I(lapply(nodes$linked_spec_ids, as.character))
  } else {
    nodes$linked_spec_ids <- I(lapply(nodes$linked_spec_ids, function(x) {
      if (is.null(x)) {
        return(character())
      }
      as.character(unlist(x, use.names = FALSE))
    }))
  }
  for (field in c("input_schema", "output_schema", "nested_workflow")) {
    if (!field %in% names(nodes)) {
      nodes[[field]] <- I(replicate(nrow(nodes), list(), simplify = FALSE))
    } else if (!is.list(nodes[[field]])) {
      nodes[[field]] <- I(lapply(nodes[[field]], function(x) {
        if (is.null(x) || (length(x) == 1L && is.na(x))) {
          return(list())
        }
        list(value = x)
      }))
    } else {
      nodes[[field]] <- I(lapply(nodes[[field]], function(x) {
        if (is.null(x)) {
          return(list())
        }
        x
      }))
    }
  }

  nodes
}

#' @keywords internal
.normalize_workflow_edges_df <- function(edges) {
  if (!is.data.frame(edges)) {
    stop("Workflow spec `edges` must be a data frame.", call. = FALSE)
  }
  if (!"condition" %in% names(edges)) {
    edges$condition <- rep(NA_character_, nrow(edges))
  }
  if (!"branch_group" %in% names(edges)) {
    edges$branch_group <- rep(NA_character_, nrow(edges))
  }
  if (!"mutually_exclusive" %in% names(edges)) {
    edges$mutually_exclusive <- rep(NA, nrow(edges))
  }
  edges$condition <- as.character(edges$condition)
  edges$branch_group <- as.character(edges$branch_group)
  edges$mutually_exclusive <- as.logical(edges$mutually_exclusive)
  edges
}

#' Validate a workflow specification
#'
#' @param x Workflow specification.
#' @param knowledge_spec Optional [`KnowledgeSpec`] used to warn about missing,
#'   non-approved, or inactive `knowledge_refs`.
#' @param warn_missing_knowledge Whether to emit warnings about unresolved
#'   knowledge references when `knowledge_spec` is supplied.
#'
#' @return The validated object, invisibly.
#' @examples
#' flow <- new_workflow_spec(workflow_node("check", "Check totals"), task = "Audit")
#' validate_workflow_spec(flow)
#' @export
validate_workflow_spec <- function(x, knowledge_spec = NULL, warn_missing_knowledge = TRUE) {
  required_nodes <- .workflow_node_required_columns()
  required_edges <- c("from", "to", "relation", "confidence", "notes")

  if (!is.list(x) || !all(c("nodes", "edges", "task", "metadata") %in% names(x))) {
    stop("Workflow spec must contain nodes, edges, task, and metadata.", call. = FALSE)
  }
  x$nodes <- .normalize_workflow_nodes_df(x$nodes)
  x$edges <- .normalize_workflow_edges_df(x$edges)
  if (!all(required_nodes %in% names(x$nodes))) {
    stop("Workflow spec nodes are missing required columns.", call. = FALSE)
  }
  if (!all(required_edges %in% names(x$edges))) {
    stop("Workflow spec edges are missing required columns.", call. = FALSE)
  }
  if (anyDuplicated(x$nodes$id)) {
    stop("Workflow node ids must be unique.", call. = FALSE)
  }
  if (!is.null(x$task) && (!is.character(x$task) || length(x$task) != 1L)) {
    stop("Workflow task must be NULL or a single character string.", call. = FALSE)
  }
  if (!is.list(x$metadata)) {
    stop("Workflow metadata must be a list.", call. = FALSE)
  }

  numeric_fields <- c(
    x$nodes$confidence,
    x$nodes$review_confidence,
    x$edges$confidence
  )
  numeric_fields <- numeric_fields[!is.na(numeric_fields)]
  if (length(numeric_fields) && any(numeric_fields < 0 | numeric_fields > 1)) {
    stop("Workflow confidence values must be in [0, 1].", call. = FALSE)
  }

  edge_refs <- unique(c(x$edges$from, x$edges$to))
  edge_refs <- edge_refs[nzchar(edge_refs)]
  if (length(edge_refs) && any(!(edge_refs %in% x$nodes$id))) {
    stop("Workflow edges must reference existing node ids.", call. = FALSE)
  }

  if (any(!is.na(x$nodes$owner) & nzchar(x$nodes$owner))) {
    invalid_owner <- setdiff(unique(x$nodes$owner[!is.na(x$nodes$owner) & nzchar(x$nodes$owner)]), .workflow_owner_values())
    if (length(invalid_owner)) {
      stop("Workflow node `owner` must use supported values.", call. = FALSE)
    }
  }
  if (any(!is.na(x$nodes$node_kind) & nzchar(x$nodes$node_kind))) {
    invalid_kind <- setdiff(
      unique(x$nodes$node_kind[!is.na(x$nodes$node_kind) & nzchar(x$nodes$node_kind)]),
      .workflow_node_kind_values()
    )
    if (length(invalid_kind)) {
      stop("Workflow node `node_kind` must use supported values.", call. = FALSE)
    }
  }
  for (field in c("automation_status", "target_automation_status")) {
    values <- x$nodes[[field]]
    if (any(!is.na(values) & nzchar(values))) {
      invalid <- setdiff(unique(values[!is.na(values) & nzchar(values)]), .workflow_automation_status_values())
      if (length(invalid)) {
        stop("Workflow node `", field, "` must use supported automation-status values.", call. = FALSE)
      }
    }
  }
  if (!is.logical(x$nodes$trace_required)) {
    stop("Workflow node `trace_required` must be logical.", call. = FALSE)
  }
  if (!"subworkflow_ref" %in% names(x$nodes)) {
    stop("Workflow node `subworkflow_ref` must be present after normalization.", call. = FALSE)
  }
  if (!is.list(x$nodes$knowledge_refs)) {
    stop("Workflow node `knowledge_refs` must be a list-column of character vectors.", call. = FALSE)
  }
  if (length(x$nodes$knowledge_refs) != nrow(x$nodes)) {
    stop("Workflow node `knowledge_refs` must align row-wise with workflow nodes.", call. = FALSE)
  }
  if (!is.list(x$nodes$linked_spec_ids)) {
    stop("Workflow node `linked_spec_ids` must be a list-column of character vectors.", call. = FALSE)
  }
  if (length(x$nodes$linked_spec_ids) != nrow(x$nodes)) {
    stop("Workflow node `linked_spec_ids` must align row-wise with workflow nodes.", call. = FALSE)
  }
  for (i in seq_len(nrow(x$nodes))) {
    refs <- x$nodes$knowledge_refs[[i]]
    if (!is.character(refs)) {
      stop("Each workflow node `knowledge_refs` entry must be a character vector.", call. = FALSE)
    }
    linked <- x$nodes$linked_spec_ids[[i]]
    if (!is.character(linked)) {
      stop("Each workflow node `linked_spec_ids` entry must be a character vector.", call. = FALSE)
    }
  }
  for (field in c("input_schema", "output_schema", "nested_workflow")) {
    if (!is.list(x$nodes[[field]])) {
      stop("Workflow node `", field, "` must be a list-column.", call. = FALSE)
    }
    if (length(x$nodes[[field]]) != nrow(x$nodes)) {
      stop("Workflow node `", field, "` must align row-wise with workflow nodes.", call. = FALSE)
    }
  }

  if (!is.null(knowledge_spec) && isTRUE(warn_missing_knowledge)) {
    known_ids <- character()
    approved_ids <- character()
    inactive_ids <- character()
    if (inherits(knowledge_spec, "KnowledgeSpec")) {
      knowledge_spec$validate()
      items <- knowledge_spec$list_items()
      known_ids <- vapply(items, function(item) item$id, character(1))
      approved_ids <- vapply(items, function(item) {
        status <- item$review$status
        if (is.null(status) || is.na(status)) "" else as.character(status)[1]
      }, character(1))
      inactive_ids <- known_ids[approved_ids %in% c("rejected", "superseded")]
      approved_ids <- known_ids[approved_ids == "approved"]
    }
    referenced <- unique(unlist(x$nodes$knowledge_refs, use.names = FALSE))
    referenced <- referenced[nzchar(referenced)]
    missing_refs <- setdiff(referenced, known_ids)
    pending_refs <- setdiff(intersect(referenced, known_ids), approved_ids)
    pending_refs <- setdiff(pending_refs, inactive_ids)
    if (length(missing_refs)) {
      warning(
        "Workflow references missing knowledge items: ",
        paste(missing_refs, collapse = ", "),
        call. = FALSE
      )
    }
    if (length(pending_refs)) {
      warning(
        "Workflow references non-approved knowledge items: ",
        paste(pending_refs, collapse = ", "),
        call. = FALSE
      )
    }
    if (length(inactive_ids) && length(intersect(referenced, inactive_ids))) {
      warning(
        "Workflow references rejected or superseded knowledge items: ",
        paste(intersect(referenced, inactive_ids), collapse = ", "),
        call. = FALSE
      )
    }
  }
  invisible(x)
}

#' Format a workflow specification
#'
#' @param x Workflow specification.
#' @param ... Unused.
#'
#' @export
print.agentr_workflow_spec <- function(x, ...) {
  cat("<agentr_workflow_spec>\n")
  cat("Task:", if (is.null(x$task)) "<unspecified>" else x$task, "\n")
  cat("Nodes:", nrow(x$nodes), "\n")
  cat("Edges:", nrow(x$edges), "\n")
  invisible(x)
}

.parse_workflow_json_input <- function(x, label = "Workflow JSON") {
  if (is.character(x) && length(x) == 1L && nzchar(x)) {
    if (file.exists(x)) {
      if (!grepl("\\.json$", x, ignore.case = TRUE)) {
        stop(label, " files must use a `.json` extension.", call. = FALSE)
      }
      return(load_json_file(x, simplifyVector = FALSE))
    }
    return(tryCatch(
      jsonlite::fromJSON(x, simplifyVector = FALSE),
      error = function(e) {
        stop("Could not parse ", tolower(label), ".", call. = FALSE)
      }
    ))
  }
  x
}

.workflow_spec_from_list <- function(x, metadata = NULL) {
  x <- .normalize_spec_arrays(x)
  if (!is.list(x) || !all(c("task", "nodes", "edges", "metadata") %in% names(x))) {
    stop(
      "Workflow JSON must contain top-level `task`, `nodes`, `edges`, and `metadata` fields.",
      call. = FALSE
    )
  }
  if (!is.list(x$nodes) || !length(x$nodes)) {
    stop("Workflow JSON must contain a non-empty `nodes` list.", call. = FALSE)
  }
  if (!is.list(x$edges)) {
    stop("Workflow JSON `edges` must be a list.", call. = FALSE)
  }

  nodes <- do.call(rbind, lapply(x$nodes, function(item) {
    workflow_node(
      id = item$id,
      label = item$label,
      confidence = item$confidence %||% NA_real_,
      human_required = item$human_required %||% TRUE,
      rule_spec = item$rule_spec %||% NA_character_,
      implementation_hint = item$implementation_hint %||% NA_character_,
      complete = item$complete %||% FALSE,
      review_status = item$review_status %||% "pending",
      review_notes = item$review_notes %||% NA_character_,
      review_confidence = item$review_confidence %||% NA_real_,
      node_kind = item$node_kind %||% "action",
      owner = item$owner %||% NA_character_,
      automation_status = item$automation_status %||% NA_character_,
      human_owned_reason = item$human_owned_reason %||% NA_character_,
      target_automation_status = item$target_automation_status %||% NA_character_,
      trace_required = item$trace_required %||% NA,
      knowledge_refs = item$knowledge_refs %||% character(),
      source_path = item$source_path %||% NA_character_,
      retrieval_mode = item$retrieval_mode %||% NA_character_,
      persistence = item$persistence %||% NA_character_,
      linked_spec_ids = item$linked_spec_ids %||% character(),
      subworkflow_ref = item$subworkflow_ref %||% NA_character_,
      input_schema = item$input_schema %||% list(),
      output_schema = item$output_schema %||% list(),
      nested_workflow = item$nested_workflow %||% NULL
    )
  }))

  edges <- if (length(x$edges)) {
    do.call(rbind, lapply(x$edges, function(item) {
      workflow_edge(
        from = item$from,
        to = item$to,
        relation = item$relation %||% "depends_on",
        confidence = item$confidence %||% NA_real_,
        notes = item$notes %||% NA_character_,
        condition = item$condition %||% NA_character_,
        branch_group = item$branch_group %||% NA_character_,
        mutually_exclusive = item$mutually_exclusive %||% NA
      )
    }))
  } else {
    .empty_workflow_edges()
  }

  new_workflow_spec(
    nodes = nodes,
    edges = edges,
    task = x$task,
    metadata = metadata %||% x$metadata %||% list()
  )
}

#' Build a workflow specification from extracted JSON
#'
#' Converts reasoning-model output produced from
#' [build_workflow_extraction_prompt()] into a validated
#' `agentr_workflow_spec` object.
#'
#' @param x Parsed list, raw JSON string, or path to a `.json` file.
#'
#' @return A validated workflow specification.
#' @examples
#' text <- paste0(
#'   '{"task":"Audit","nodes":[{"id":"check","label":"Check totals"}],',
#'   '"edges":[],"metadata":{}}'
#' )
#' workflow_spec_from_json(text)$nodes$label
#' @export
workflow_spec_from_json <- function(x) {
  .workflow_spec_from_list(.parse_workflow_json_input(x, label = "Workflow JSON"))
}

#' Build a workflow specification from YAML
#'
#' @param file_path Path to a `.yaml` or `.yml` workflow specification file.
#'
#' @return A validated workflow specification.
#' @examples
#' flow <- new_workflow_spec(workflow_node("check", "Check totals"), task = "Audit")
#' path <- tempfile(fileext = ".yaml")
#' save_workflow_spec_yaml(flow, path)
#' workflow_spec_from_yaml(path)$nodes$label
#' @export
workflow_spec_from_yaml <- function(file_path) {
  if (!file.exists(file_path)) {
    stop("File does not exist: ", file_path, call. = FALSE)
  }
  .workflow_spec_from_list(load_yaml_file(file_path))
}

#' Save a workflow specification
#'
#' @param workflow Workflow specification.
#' @param file_path File path where the workflow should be saved.
#' @param format File format, either `rds`, `json`, or `yaml`.
#'
#' @return Invisibly returns `TRUE`.
#' @examples
#' flow <- new_workflow_spec(workflow_node("check", "Check totals"), task = "Audit")
#' path <- tempfile(fileext = ".rds")
#' save_workflow_spec(flow, path)
#' file.exists(path)
#' @export
save_workflow_spec <- function(workflow, file_path, format = c("rds", "json", "yaml")) {
  validate_workflow_spec(workflow)
  format <- .spec_file_format(file_path, format)
  spec <- .workflow_spec_to_list(workflow)
  if (identical(format, "json")) {
    .safe_save_json(.preserve_spec_arrays(spec), file_path)
  } else if (identical(format, "yaml")) {
    .safe_save_yaml(spec, file_path)
  } else {
    .safe_save_rds(workflow, file_path)
  }
  invisible(TRUE)
}

#' Save a workflow specification as JSON
#'
#' @param workflow Workflow specification.
#' @param file_path File path where the JSON should be saved.
#'
#' @return Invisibly returns `TRUE`.
#' @examples
#' flow <- new_workflow_spec(workflow_node("check", "Check totals"), task = "Audit")
#' path <- tempfile(fileext = ".json")
#' save_workflow_spec_json(flow, path)
#' file.exists(path)
#' @export
save_workflow_spec_json <- function(workflow, file_path) {
  save_workflow_spec(workflow, file_path, format = "json")
}

#' Save a workflow specification as YAML
#'
#' @param workflow Workflow specification.
#' @param file_path File path where the YAML should be saved.
#'
#' @return Invisibly returns `TRUE`.
#' @examples
#' flow <- new_workflow_spec(workflow_node("check", "Check totals"), task = "Audit")
#' path <- tempfile(fileext = ".yaml")
#' save_workflow_spec_yaml(flow, path)
#' file.exists(path)
#' @export
save_workflow_spec_yaml <- function(workflow, file_path) {
  save_workflow_spec(workflow, file_path, format = "yaml")
}

#' Load a workflow specification
#'
#' @param file_path File path from which to load the workflow.
#' @param format File format, either `rds`, `json`, or `yaml`.
#'
#' @return Workflow specification.
#' @examples
#' flow <- new_workflow_spec(workflow_node("check", "Check totals"), task = "Audit")
#' path <- tempfile(fileext = ".rds")
#' save_workflow_spec(flow, path)
#' restored <- load_workflow_spec(path)
#' class(restored)
#' @export
load_workflow_spec <- function(file_path, format = c("rds", "json", "yaml")) {
  if (!file.exists(file_path)) {
    stop("File does not exist: ", file_path, call. = FALSE)
  }
  format <- .spec_file_format(file_path, format)
  if (identical(format, "json")) {
    return(load_workflow_spec_json(file_path))
  }
  if (identical(format, "yaml")) {
    return(load_workflow_spec_yaml(file_path))
  }
  workflow <- .safe_read_rds(file_path)
  validate_workflow_spec(workflow)
  workflow
}

#' Load a workflow specification from JSON
#'
#' @param file_path File path from which to load the workflow JSON.
#'
#' @return Workflow specification.
#' @examples
#' flow <- new_workflow_spec(workflow_node("check", "Check totals"), task = "Audit")
#' path <- tempfile(fileext = ".json")
#' save_workflow_spec_json(flow, path)
#' restored <- load_workflow_spec_json(path)
#' class(restored)
#' @export
load_workflow_spec_json <- function(file_path) {
  if (!file.exists(file_path)) {
    stop("File does not exist: ", file_path, call. = FALSE)
  }
  .workflow_spec_from_list(load_json_file(file_path, simplifyVector = FALSE))
}

#' Load a workflow specification from YAML
#'
#' @param file_path File path from which to load the workflow YAML.
#'
#' @return Workflow specification.
#' @examples
#' flow <- new_workflow_spec(workflow_node("check", "Check totals"), task = "Audit")
#' path <- tempfile(fileext = ".yaml")
#' save_workflow_spec_yaml(flow, path)
#' restored <- load_workflow_spec_yaml(path)
#' class(restored)
#' @export
load_workflow_spec_yaml <- function(file_path) {
  if (!file.exists(file_path)) {
    stop("File does not exist: ", file_path, call. = FALSE)
  }
  .workflow_spec_from_list(load_yaml_file(file_path))
}

#' Build workflow specifications from article extraction JSON
#'
#' Converts the article-level JSON object produced from
#' [build_article_workflow_extraction_prompt()] into one validated workflow
#' specification per element of `workflows`.
#'
#' @param x Parsed list, raw JSON string, or path to a `.json` file.
#'
#' @return A named list of validated workflow specifications.
#' @examples
#' text <- paste0(
#'   '{"task":"Audit","nodes":[{"id":"check","label":"Check totals"}],',
#'   '"edges":[],"metadata":{}}'
#' )
#' article <- paste0('{"article_task":"Audit","metadata":{},"workflows":[', text, ']}')
#' article_workflow_specs_from_json(article)[[1]]$task
#' @export
article_workflow_specs_from_json <- function(x) {
  x <- .parse_workflow_json_input(x, label = "Article workflow JSON")

  if (!is.list(x) || !all(c("article_task", "workflows", "metadata") %in% names(x))) {
    stop(
      "Article workflow JSON must contain top-level `article_task`, `workflows`, and `metadata` fields.",
      call. = FALSE
    )
  }
  if (!is.list(x$workflows) || !length(x$workflows)) {
    stop("Article workflow JSON must contain a non-empty `workflows` list.", call. = FALSE)
  }

  workflows <- lapply(seq_along(x$workflows), function(i) {
    workflow <- x$workflows[[i]]
    workflow_metadata <- utils::modifyList(
      workflow$metadata %||% list(),
      list(
        article_task = x$article_task,
        article_metadata = x$metadata %||% list(),
        cross_case_summary = x$cross_case_summary %||% list(),
        workflow_id = workflow$workflow_id %||% paste0("workflow_", i),
        case_id = workflow$case_id %||% NA_character_,
        case_label = workflow$case_label %||% NA_character_,
        workflow_scope = workflow$workflow_scope %||% NA_character_,
        workflow_confidence = workflow$confidence %||% NA_real_,
        evidence = workflow$evidence %||% list()
      )
    )
    .workflow_spec_from_list(workflow, metadata = workflow_metadata)
  })

  names(workflows) <- vapply(seq_along(x$workflows), function(i) {
    workflow <- x$workflows[[i]]
    workflow$workflow_id %||% workflow$case_id %||% paste0("workflow_", i)
  }, character(1))
  workflows
}

#' Import extracted workflow JSON into agentr
#'
#' Imports workflow JSON from a reasoning model into a workflow specification and
#' optionally stores it as a workflow proposal on a [`Scaffolder`].
#'
#' @param x Parsed list, raw JSON string, or path to a `.json` file.
#' @param scaffolder Optional [`Scaffolder`] instance.
#' @param source Proposal source used when storing on a scaffolder.
#' @param notes Optional proposal notes.
#' @param store_proposal Whether to store a workflow proposal when a scaffolder
#'   is supplied.
#' @param approve Whether to approve the stored proposal immediately.
#'
#' @return A workflow specification or a list containing `workflow`,
#'   `proposal_id`, and `proposal`.
#' @examples
#' text <- paste0(
#'   '{"task":"Audit","nodes":[{"id":"check","label":"Check totals"}],',
#'   '"edges":[],"metadata":{}}'
#' )
#' import_extracted_workflow(text)
#' @export
import_extracted_workflow <- function(
  x,
  scaffolder = NULL,
  source = "model",
  notes = NULL,
  store_proposal = !is.null(scaffolder),
  approve = FALSE
) {
  workflow <- workflow_spec_from_json(x)

  if (is.null(scaffolder)) {
    return(workflow)
  }
  if (!inherits(scaffolder, "Scaffolder")) {
    stop("`scaffolder` must be `NULL` or a `Scaffolder`.", call. = FALSE)
  }

  if (!isTRUE(store_proposal)) {
    return(list(
      workflow = workflow,
      proposal_id = NULL,
      proposal = NULL
    ))
  }

  proposal <- scaffolder$propose_workflow(
    workflow = workflow,
    source = source,
    notes = notes
  )
  if (isTRUE(approve)) {
    scaffolder$approve_workflow_proposal(proposal$id)
  }

  list(
    workflow = workflow,
    proposal_id = proposal$id,
    proposal = proposal
  )
}
