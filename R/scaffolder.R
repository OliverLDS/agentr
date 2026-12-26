# Internal scaffolder helpers support 0.1.9's discussion, review, proposal, and graph
# editing APIs while keeping the exported R6 class concise.

.default_decomposition_candidates <- function() {
  c(
    "Clarify objectives",
    "Identify decision points",
    "Capture human rules",
    "Draft implementation handoff"
  )
}

#' @keywords internal
.normalize_scaffolder_source <- function(source) {
  source <- match.arg(source, choices = c("human", "model", "system"))
  source
}

#' @keywords internal
.normalize_review_status <- function(status) {
  match.arg(status, choices = c("pending", "needs_revision", "approved"))
}

#' @keywords internal
.as_optional_confidence <- function(confidence) {
  if (is.null(confidence) || length(confidence) == 0L || is.na(confidence)) {
    return(NA_real_)
  }

  confidence <- suppressWarnings(as.numeric(confidence))
  if (length(confidence) != 1L || is.na(confidence) || confidence < 0 || confidence > 1) {
    stop("Confidence values must be numeric in [0, 1].", call. = FALSE)
  }
  confidence
}

#' @keywords internal
.new_node_id <- function(existing_ids, index) {
  candidate <- paste0("node_", index)
  while (candidate %in% existing_ids) {
    index <- index + 1L
    candidate <- paste0("node_", index)
  }
  candidate
}

#' @keywords internal
.coerce_workflow_node_item <- function(item, existing_ids, index) {
  if (is.character(item) && length(item) == 1L) {
    item <- list(label = item)
  }
  if (!is.list(item) || !is.character(item$label) || length(item$label) != 1L || !nzchar(item$label)) {
    stop("Workflow node suggestions must include a non-empty `label`.", call. = FALSE)
  }

  id <- if (!is.null(item$id) && nzchar(as.character(item$id))) {
    as.character(item$id)
  } else {
    .new_node_id(existing_ids, index)
  }

  record <- workflow_node(
    id = id,
    label = item$label,
    confidence = item$confidence %||% max(0.3, 0.85 - (index - 1) * 0.1),
    human_required = item$human_required %||% TRUE,
    rule_spec = item$rule_spec %||% NA_character_,
    implementation_hint = item$implementation_hint %||% NA_character_,
    complete = item$complete %||% FALSE,
    review_status = item$review_status %||% "pending",
    review_notes = item$review_notes %||% NA_character_,
    review_confidence = item$review_confidence %||% NA_real_,
    owner = item$owner %||% NA_character_,
    automation_status = item$automation_status %||% NA_character_,
    human_owned_reason = item$human_owned_reason %||% NA_character_,
    target_automation_status = item$target_automation_status %||% NA_character_,
    trace_required = item$trace_required %||% NA,
    knowledge_refs = item$knowledge_refs %||% character()
  )

  list(record = record, raw = item)
}

#' @keywords internal
.coerce_workflow_edge_item <- function(item) {
  if (!is.list(item)) {
    stop("Workflow edge specifications must be lists.", call. = FALSE)
  }
  if (!is.character(item$from) || length(item$from) != 1L || !nzchar(item$from)) {
    stop("Workflow edges require a non-empty `from` id.", call. = FALSE)
  }
  if (!is.character(item$to) || length(item$to) != 1L || !nzchar(item$to)) {
    stop("Workflow edges require a non-empty `to` id.", call. = FALSE)
  }

  workflow_edge(
    from = item$from,
    to = item$to,
    relation = item$relation %||% "depends_on",
    confidence = item$confidence %||% NA_real_,
    notes = item$notes %||% NA_character_
  )
}

#' @keywords internal
.resolve_workflow_node_ref <- function(ref, nodes) {
  ref <- as.character(ref)
  if (ref %in% nodes$id) {
    return(ref)
  }

  label_matches <- nodes$id[nodes$label == ref]
  if (length(label_matches) == 1L) {
    return(label_matches[[1]])
  }
  if (length(label_matches) > 1L) {
    stop("Workflow node reference is ambiguous: ", ref, call. = FALSE)
  }

  ref
}

#' @keywords internal
.deduplicate_edges <- function(edges) {
  if (!nrow(edges)) {
    return(edges)
  }
  edges[!duplicated(edges[, c("from", "to", "relation")]), , drop = FALSE]
}

#' @keywords internal
.coerce_decomposition_plan <- function(candidates = NULL, suggestions = NULL) {
  if (is.null(suggestions)) {
    candidates <- candidates %||% .default_decomposition_candidates()
    suggestions <- as.list(candidates)
  }

  if (is.character(suggestions)) {
    suggestions <- as.list(suggestions)
  }

  if (!is.list(suggestions)) {
    stop("`suggestions` must be NULL, character, or a list.", call. = FALSE)
  }

  node_specs <- suggestions$nodes %||% suggestions
  edge_specs <- suggestions$edges %||% list()
  notes <- suggestions$notes %||% NULL

  if (!length(node_specs)) {
    stop("At least one workflow node suggestion is required.", call. = FALSE)
  }

  existing_ids <- character()
  built_nodes <- vector("list", length(node_specs))
  raw_nodes <- vector("list", length(node_specs))
  for (i in seq_along(node_specs)) {
    built <- .coerce_workflow_node_item(node_specs[[i]], existing_ids = existing_ids, index = i)
    built_nodes[[i]] <- built$record
    raw_nodes[[i]] <- built$raw
    existing_ids <- c(existing_ids, built$record$id[[1]])
  }

  nodes <- do.call(rbind, built_nodes)

  inferred_edges <- list()
  edge_index <- 1L
  for (i in seq_along(raw_nodes)) {
    node_id <- nodes$id[[i]]
    item <- raw_nodes[[i]]

    if (!is.null(item$depends_on)) {
      for (dep in unlist(item$depends_on, use.names = FALSE)) {
        inferred_edges[[edge_index]] <- workflow_edge(
          .resolve_workflow_node_ref(dep, nodes),
          node_id
        )
        edge_index <- edge_index + 1L
      }
    }
    if (!is.null(item$after)) {
      inferred_edges[[edge_index]] <- workflow_edge(
        .resolve_workflow_node_ref(item$after, nodes),
        node_id
      )
      edge_index <- edge_index + 1L
    }
    if (!is.null(item$before)) {
      inferred_edges[[edge_index]] <- workflow_edge(
        node_id,
        .resolve_workflow_node_ref(item$before, nodes)
      )
      edge_index <- edge_index + 1L
    }
  }

  explicit_edges <- if (length(edge_specs)) {
    do.call(rbind, lapply(edge_specs, function(item) {
      item$from <- .resolve_workflow_node_ref(item$from, nodes)
      item$to <- .resolve_workflow_node_ref(item$to, nodes)
      .coerce_workflow_edge_item(item)
    }))
  } else {
    .empty_workflow_edges()
  }
  inferred_edges <- if (length(inferred_edges)) {
    do.call(rbind, inferred_edges)
  } else {
    .empty_workflow_edges()
  }

  edges <- rbind(inferred_edges, explicit_edges)
  if (!nrow(edges) && nrow(nodes) > 1L) {
    edges <- do.call(
      rbind,
      lapply(seq_len(nrow(nodes) - 1L), function(i) {
        workflow_edge(nodes$id[[i]], nodes$id[[i + 1L]])
      })
    )
  }

  list(
    nodes = nodes,
    edges = .deduplicate_edges(edges),
    notes = notes
  )
}

#' @keywords internal
.append_metadata_history <- function(metadata, key, item) {
  history_key <- paste0(key, "_history")
  metadata[[history_key]] <- c(metadata[[history_key]] %||% list(), list(item))
  metadata
}

#' @keywords internal
.append_discussion_round <- function(metadata, round) {
  metadata$discussion_rounds <- c(metadata$discussion_rounds %||% list(), list(round))
  metadata
}

#' @keywords internal
.coerce_node_records <- function(items, nodes) {
  if (is.null(items) || !length(items)) {
    return(.empty_workflow_nodes())
  }

  existing_ids <- nodes$id
  out <- vector("list", length(items))
  for (i in seq_along(items)) {
    built <- .coerce_workflow_node_item(items[[i]], existing_ids = existing_ids, index = nrow(nodes) + i)
    out[[i]] <- built$record
    existing_ids <- c(existing_ids, built$record$id[[1]])
  }
  do.call(rbind, out)
}

#' @keywords internal
.apply_named_node_values <- function(nodes, values, column, coercer = identity) {
  if (is.null(values) || !length(values)) {
    return(nodes)
  }

  for (node_id in names(values)) {
    idx <- which(nodes$id == node_id)
    if (length(idx)) {
      nodes[[column]][idx] <- coercer(values[[node_id]])
    }
  }
  nodes
}

#' @keywords internal
.coerce_edge_specs <- function(items) {
  if (is.null(items) || !length(items)) {
    return(.empty_workflow_edges())
  }
  do.call(rbind, lapply(items, .coerce_workflow_edge_item))
}

#' @keywords internal
.remove_edge_specs <- function(edges, remove_edges) {
  if (is.null(remove_edges) || !length(remove_edges) || !nrow(edges)) {
    return(edges)
  }

  for (spec in remove_edges) {
    from <- as.character(spec$from %||% "")
    to <- as.character(spec$to %||% "")
    relation <- spec$relation %||% NULL
    keep <- !(edges$from == from & edges$to == to)
    if (!is.null(relation)) {
      keep <- !(edges$from == from & edges$to == to & edges$relation == relation)
    }
    edges <- edges[keep, , drop = FALSE]
  }
  edges
}

#' @keywords internal
.insert_workflow_nodes <- function(nodes, edges, insert) {
  if (is.null(insert) || !length(insert)) {
    return(list(nodes = nodes, edges = edges))
  }

  for (i in seq_along(insert)) {
    spec <- insert[[i]]
    node_spec <- spec$node %||% spec
    addition <- .coerce_node_records(list(node_spec), nodes)
    new_id <- addition$id[[1]]
    nodes <- rbind(nodes, addition)

    if (!is.null(spec$between)) {
      between <- unlist(spec$between, use.names = FALSE)
      if (length(between) != 2L) {
        stop("Insert `between` must contain exactly two node ids.", call. = FALSE)
      }
      edges <- edges[!(edges$from == between[[1]] & edges$to == between[[2]]), , drop = FALSE]
      edges <- rbind(
        edges,
        workflow_edge(between[[1]], new_id, relation = spec$relation %||% "depends_on"),
        workflow_edge(new_id, between[[2]], relation = spec$relation %||% "depends_on")
      )
      next
    }

    if (!is.null(spec$after)) {
      edges <- rbind(edges, workflow_edge(spec$after, new_id, relation = spec$relation %||% "depends_on"))
    }
    if (!is.null(spec$before)) {
      edges <- rbind(edges, workflow_edge(new_id, spec$before, relation = spec$relation %||% "depends_on"))
    }
  }

  list(nodes = nodes, edges = .deduplicate_edges(edges))
}

#' @keywords internal
.next_workflow_proposal_id <- function(proposal_log) {
  paste0("proposal_", length(proposal_log) + 1L)
}

#' Scaffolder
#'
#' Human-in-the-loop scaffolding interface for iterative workflow elicitation.
#' A `Scaffolder` keeps a persistent task-evaluation artifact, supports
#' free-form discussion rounds before structured graph edits, separates
#' workflow-level and node-level review, treats node/edge edits as
#' first-class operations, and manages previewable workflow proposals with
#' explicit lifecycle state.
#'
#' @field agent Optional [`AgentCore`] owner.
#' @field task Current task text.
#' @field workflow Current workflow specification.
#' @field workflow_state Public workflow proposal state container.
#' @field agent_state Public agent scaffold state container.
#' @field proposal_log Stored workflow proposals across pending, discussion,
#'   approved, superseded, and rejected lifecycle states.
#' @field interaction_log List of scaffolding interactions.
#' @field completion_threshold Threshold used to flag low-confidence nodes.
#' @param agent Optional [`AgentCore`] used by `$initialize()`.
#' @param completion_threshold Confidence threshold used by `$initialize()`.
#' @param task Task text used by `$evaluate_task()` and `$decompose_task()`.
#' @param summary Optional task summary used by `$evaluate_task()`.
#' @param workflow_complete Optional task-level completeness flag used by
#'   `$evaluate_task()`.
#' @param blockers Optional blocker strings used by `$evaluate_task()`.
#' @param next_focus Optional next-focus note used by `$evaluate_task()`.
#' @param candidates Optional candidate node labels used by `$decompose_task()`.
#' @param suggestions Optional free-form or structured graph suggestions used by
#'   `$decompose_task()`.
#' @param nodes Optional node list accepted directly by `$decompose_task()`.
#' @param edges Optional edge list accepted directly by `$decompose_task()`.
#' @param notes Optional decomposition notes accepted directly by
#'   `$decompose_task()`.
#' @param feedback Free-form discussion feedback used by `$discuss_task()`.
#' @param source Discussion source used by `$discuss_task()`.
#' @param node_id Workflow node identifier used by node-specific methods.
#' @param confidence Confidence value used by review/edit helpers.
#' @param status Review status used by `$review_workflow()` and
#'   `$review_node()`.
#' @param notes Optional review notes.
#' @param complete Optional node completion flag used by `$review_node()`.
#' @param add List of node records to add in `$edit_workflow()`.
#' @param insert List of insertion specs used by `$edit_workflow()`.
#' @param remove Character vector of node ids to remove in `$edit_workflow()`.
#' @param add_edges List of edge records to add in `$edit_workflow()`.
#' @param remove_edges List of edge specs to remove in `$edit_workflow()`.
#' @param rule_specs Named list of rule specs used by `$edit_workflow()`.
#' @param input_schema Structured input schema used by `$set_node_schema()`.
#' @param output_schema Structured output schema used by `$set_node_schema()`.
#' @param subworkflow_ref Nested workflow reference used by
#'   `$set_node_nested_workflow()`.
#' @param nested_workflow Embedded nested workflow used by
#'   `$set_node_nested_workflow()`.
#' @param completeness Named list of completion flags used by
#'   `$apply_human_feedback()`.
#' @param type Interaction type used by `$record_interaction()`.
#' @param payload Interaction payload used by `$record_interaction()`.
#' @param workflow Proposed workflow used by proposal methods.
#' @param proposal_id Workflow proposal identifier.
#' @param subsystems Selected subsystems used by `$select_subsystems()`.
#' @param labels Named node-to-subsystem assignments used by
#'   `$label_workflow_subsystems()`.
#' @param set Named node-to-subsystem assignments used by
#'   `$edit_workflow_subsystems()`.
#' @param clear Character vector of node ids whose ownership labels should be
#'   cleared by `$edit_workflow_subsystems()`.
#' @param agent_name Agent name used by `$approve_agent_spec()`.
#' @param state_requirements State requirements used by `$approve_agent_spec()`.
#' @param interfaces Interfaces used by `$approve_agent_spec()`.
#' @param implementation_targets Implementation targets used by
#'   `$approve_agent_spec()`.
#' @param metadata Agent-spec metadata used by `$approve_agent_spec()`.
#' @param source Proposal source used by proposal methods.
#' @param notes Optional proposal notes.
#' @param workflow_proposal_id Workflow proposal id used to seed an agent-spec
#'   proposal.
#' @param approve_linked_workflow Whether linked workflow proposals should be
#'   approved when approving an agent-spec proposal.
#' @param subsystem Optional subsystem name used by
#'   `$subsystem_recommendation_rationale()`.
#' @section Methods:
#' \describe{
#'   \item{`$initialize(agent = NULL, completion_threshold = 0.75)`}{Create a scaffolder with empty workflow state and review metadata.}
#'   \item{`$evaluate_task(task, summary = NULL, workflow_complete = NA, blockers = NULL, next_focus = NULL)`}{Create or refresh the persistent task-evaluation artifact.}
#'   \item{`$discuss_task(feedback, source = "human", node_id = NULL, confidence = NA_real_)`}{Record a free-form human, model, or system discussion round.}
#'   \item{`$decompose_task(task = self$task, candidates = NULL, suggestions = NULL, nodes = NULL, edges = NULL, notes = NULL)`}{Create or replace the workflow from linear candidates or non-linear graph suggestions.}
#'   \item{`$ask_human_complete(node_id)`}{Create a prompt asking whether a workflow node is complete.}
#'   \item{`$ask_human_changes()`}{Create a prompt asking what workflow or edge changes should happen next.}
#'   \item{`$ask_human_rule(node_id)`}{Create a prompt requesting a node-specific rule.}
#'   \item{`$review_workflow(status = "pending", notes = NULL, confidence = NA_real_)`}{Store workflow-level completeness or revision review state.}
#'   \item{`$review_node(node_id, status = "pending", notes = NULL, confidence = NA_real_, complete = NULL)`}{Store node-level correctness or completion review state.}
#'   \item{`$edit_workflow(add = NULL, insert = NULL, remove = NULL, add_edges = NULL, remove_edges = NULL, rule_specs = list(), confidence = list())`}{Apply first-class node and edge edits to the current workflow.}
#'   \item{`$set_node_schema(node_id, input_schema = NULL, output_schema = NULL)`}{Set input/output schema metadata for one workflow node.}
#'   \item{`$set_node_nested_workflow(node_id, subworkflow_ref = NULL, nested_workflow = NULL)`}{Attach a nested workflow reference or embedded nested workflow to one node.}
#'   \item{`$apply_human_feedback(completeness = NULL, add = NULL, remove = NULL, rule_specs = list(), confidence = list())`}{Compatibility wrapper for structured human workflow edits.}
#'   \item{`$recommend_subsystems(task = self$task)`}{Recommend optional subsystem/capability labels for the current task and workflow.}
#'   \item{`$subsystem_recommendations()`}{Return the current subsystem recommendation records.}
#'   \item{`$subsystem_recommendation_rationale(subsystem = NULL)`}{Return stored recommendation rationale for one subsystem or all subsystems.}
#'   \item{`$select_subsystems(subsystems)`}{Store the selected subsystem configuration.}
#'   \item{`$selected_subsystems()`}{Return the currently selected subsystem names.}
#'   \item{`$label_workflow_subsystems(labels)`}{Assign subsystem owners to workflow nodes.}
#'   \item{`$edit_workflow_subsystems(set = NULL, add = NULL, remove = NULL, clear = NULL)`}{Edit workflow-node subsystem ownership incrementally.}
#'   \item{`$propose_agent_spec(agent_name = "agentr-agent", summary = NULL, subsystems = NULL, workflow = NULL, workflow_proposal_id = NULL, state_requirements = list(), interfaces = list(), implementation_targets = list(), metadata = list(), source = "model", notes = NULL)`}{Store a draft agent-spec proposal.}
#'   \item{`$list_agent_spec_proposals(status = NULL)`}{Return stored agent-spec proposal summaries.}
#'   \item{`$get_agent_spec_proposal(proposal_id)`}{Return a stored agent-spec proposal by id.}
#'   \item{`$discuss_agent_spec_proposal(proposal_id, feedback, source = "human", confidence = NA_real_)`}{Attach discussion feedback to a draft agent-spec proposal.}
#'   \item{`$approve_agent_spec_proposal(proposal_id, approve_linked_workflow = TRUE)`}{Approve a stored agent-spec proposal and optionally approve its linked workflow proposal.}
#'   \item{`$approve_agent_spec(agent_name = "agentr-agent", summary = NULL, state_requirements = list(), interfaces = list(), implementation_targets = list(), metadata = list())`}{Approve an `AgentSpec` built from the current task, workflow, and optional subsystem labels.}
#'   \item{`$agent_spec()`}{Return the approved agent spec or a draft spec built from current state.}
#'   \item{`$propose_workflow(workflow, source = "model", notes = NULL)`}{Store a pending workflow proposal for preview and review.}
#'   \item{`$list_workflow_proposals(status = NULL)`}{Return a summary table of stored workflow proposals.}
#'   \item{`$get_workflow_proposal(proposal_id)`}{Return a stored `WorkflowProposal` object by identifier.}
#'   \item{`$approve_workflow_proposal(proposal_id)`}{Promote a stored workflow proposal to the live workflow and supersede older active proposals when applicable.}
#'   \item{`$discuss_workflow_proposal(proposal_id, feedback, source = "human", confidence = NA_real_)`}{Attach free-form discussion feedback to a non-approved workflow proposal and transition it into discussion state when needed.}
#'   \item{`$workflow_spec()`}{Validate and return the current workflow specification.}
#'   \item{`$implementation_spec()`}{Return an implementation-facing summary of workflow nodes and rules.}
#'   \item{`$low_confidence_nodes()`}{Return workflow nodes below the completion threshold.}
#'   \item{`$get_node(node_id)`}{Return a single workflow node by identifier.}
#'   \item{`$record_interaction(type, payload)`}{Append an interaction event to the scaffolder log.}
#' }
#'
#' @examples
#' sc <- Scaffolder$new()
#' sc$evaluate_task("Check totals")
#' sc$task
#' @export
Scaffolder <- R6::R6Class(
  classname = "Scaffolder",
  public = list(
    agent = NULL,
    task = NULL,
    workflow = NULL,
    workflow_state = NULL,
    agent_state = NULL,
    proposal_log = NULL,
    interaction_log = NULL,
    completion_threshold = NULL,

    #' @description
    #' Create a `Scaffolder` with empty workflow, review, and discussion state.
    initialize = function(
      agent = NULL,
      completion_threshold = 0.75
    ) {
      if (!is.null(agent) && !inherits(agent, "AgentCore") && !inherits(agent, "IntelligentAgent")) {
        stop("`agent` must inherit from `AgentCore` or `IntelligentAgent`.", call. = FALSE)
      }
      self$agent <- agent
      self$completion_threshold <- completion_threshold
      self$workflow <- new_workflow_spec(
        nodes = .empty_workflow_nodes(),
        edges = .empty_workflow_edges(),
        task = NULL,
        metadata = list(
          evaluation = NULL,
          workflow_review = NULL,
          discussion_rounds = list()
        )
      )
      self$workflow_state <- WorkflowProposalState$new(
        approved_workflow = self$workflow
      )
      self$agent_state <- AgentScaffoldState$new(
        workflow_state = self$workflow_state,
        metadata = list(
          draft_subsystems = SubsystemSpec$new(),
          subsystem_recommendations = list(),
          draft_agent_spec = NULL
        )
      )
      self$proposal_log <- list()
      self$interaction_log <- list()
    },

    #' @description
    #' Create or refresh the persistent task-evaluation artifact.
    evaluate_task = function(
      task,
      summary = NULL,
      workflow_complete = NA,
      blockers = NULL,
      next_focus = NULL
    ) {
      if (!is.character(task) || length(task) != 1L || !nzchar(task)) {
        stop("`task` must be a non-empty string.", call. = FALSE)
      }

      self$task <- task
      self$workflow$task <- task

      if (!is.null(self$agent) &&
          !is.null(self$agent$cognition) &&
          is.function(self$agent$cognition$set_context)) {
        self$agent$cognition$set_context(
          active_task = task,
          task_summary = summary %||% task
        )
      }

      assessment <- list(
        task = task,
        summary = summary %||% task,
        workflow_complete = if (isTRUE(workflow_complete)) TRUE else if (identical(workflow_complete, FALSE)) FALSE else NA,
        blockers = as.character(blockers %||% character()),
        next_focus = if (is.null(next_focus)) NA_character_ else as.character(next_focus),
        assessed_at = Sys.time()
      )

      self$workflow$metadata$evaluation <- assessment
      self$workflow$metadata <- .append_metadata_history(self$workflow$metadata, "evaluation", assessment)
      .scaffolder_sync_approved_workflow(self)
      self$record_interaction("evaluate_task", assessment)
      invisible(assessment)
    },

    #' @description
    #' Record a free-form human, model, or system discussion round.
    discuss_task = function(
      feedback,
      source = "human",
      node_id = NULL,
      confidence = NA_real_
    ) {
      if (!is.character(feedback) || length(feedback) != 1L || !nzchar(feedback)) {
        stop("`feedback` must be a non-empty string.", call. = FALSE)
      }
      if (!is.null(node_id)) {
        self$get_node(node_id)
      }

      round <- list(
        source = .normalize_scaffolder_source(source),
        feedback = feedback,
        node_id = node_id %||% NA_character_,
        confidence = .as_optional_confidence(confidence),
        discussed_at = Sys.time()
      )

      self$workflow$metadata <- .append_discussion_round(self$workflow$metadata, round)
      self$record_interaction("discuss_task", round)
      invisible(round)
    },

    #' @description
    #' Replace the workflow with nodes and edges derived from task suggestions.
    decompose_task = function(
      task = self$task,
      candidates = NULL,
      suggestions = NULL,
      nodes = NULL,
      edges = NULL,
      notes = NULL
    ) {
      if (is.null(task)) {
        stop("A task must be evaluated before decomposition.", call. = FALSE)
      }

      if (is.null(suggestions) && (!is.null(nodes) || !is.null(edges))) {
        suggestions <- list(
          nodes = nodes %||% list(),
          edges = edges %||% list(),
          notes = notes
        )
      }

      plan <- .coerce_decomposition_plan(candidates = candidates, suggestions = suggestions)
      metadata <- self$workflow$metadata
      metadata$source <- "scaffolder_decomposition"
      metadata$decomposition <- list(
        notes = plan$notes,
        updated_at = Sys.time()
      )

      self$workflow <- new_workflow_spec(
        nodes = plan$nodes,
        edges = plan$edges,
        task = task,
        metadata = metadata
      )
      .scaffolder_sync_approved_workflow(self)

      self$record_interaction(
        "decompose_task",
        list(
          task = task,
          nodes = plan$nodes$id,
          edges = plan$edges[, c("from", "to", "relation"), drop = FALSE]
        )
      )
      invisible(self$workflow)
    },

    #' @description
    #' Build a prompt asking whether a node is complete.
    ask_human_complete = function(node_id) {
      node <- self$get_node(node_id)
      prompt <- list(
        type = "completeness_check",
        node_id = node_id,
        question = paste0("Is this node complete: ", node$label, "?")
      )
      self$record_interaction("ask_human_complete", prompt)
      prompt
    },

    #' @description
    #' Build a prompt asking what workflow or edge changes should happen next.
    ask_human_changes = function() {
      prompt <- list(
        type = "workflow_change_check",
        question = "What workflow or edge changes should be made next?"
      )
      self$record_interaction("ask_human_changes", prompt)
      prompt
    },

    #' @description
    #' Build a prompt asking for a node-specific rule.
    ask_human_rule = function(node_id) {
      node <- self$get_node(node_id)
      prompt <- list(
        type = "rule_request",
        node_id = node_id,
        question = paste0("What rule should govern node '", node$label, "'?")
      )
      self$record_interaction("ask_human_rule", prompt)
      prompt
    },

    #' @description
    #' Store workflow-level completeness or revision review state.
    review_workflow = function(status = "pending", notes = NULL, confidence = NA_real_) {
      artifact <- list(
        status = .normalize_review_status(status),
        notes = if (is.null(notes)) NA_character_ else as.character(notes),
        confidence = .as_optional_confidence(confidence),
        updated_at = Sys.time()
      )

      self$workflow$metadata$workflow_review <- artifact
      self$workflow$metadata <- .append_metadata_history(self$workflow$metadata, "workflow_review", artifact)
      self$record_interaction("review_workflow", artifact)
      invisible(artifact)
    },

    #' @description
    #' Store node-level review status, notes, confidence, and completion state.
    review_node = function(
      node_id,
      status = "pending",
      notes = NULL,
      confidence = NA_real_,
      complete = NULL
    ) {
      idx <- which(self$workflow$nodes$id == node_id)
      if (!length(idx)) {
        stop("Unknown workflow node: ", node_id, call. = FALSE)
      }

      self$workflow$nodes$review_status[idx] <- .normalize_review_status(status)
      self$workflow$nodes$review_notes[idx] <- if (is.null(notes)) NA_character_ else as.character(notes)
      self$workflow$nodes$review_confidence[idx] <- .as_optional_confidence(confidence)
      if (!is.null(complete)) {
        self$workflow$nodes$complete[idx] <- isTRUE(complete)
      }

      payload <- as.list(self$workflow$nodes[idx[1], , drop = FALSE])
      self$record_interaction("review_node", payload)
      invisible(self$workflow$nodes[idx[1], , drop = FALSE])
    },

    #' @description
    #' Apply first-class node and edge edits to the current workflow.
    edit_workflow = function(
      add = NULL,
      insert = NULL,
      remove = NULL,
      add_edges = NULL,
      remove_edges = NULL,
      rule_specs = list(),
      confidence = list()
    ) {
      self$workflow <- .scaffolder_edit_workflow(
        scaffolder = self,
        add = add,
        insert = insert,
        remove = remove,
        add_edges = add_edges,
        remove_edges = remove_edges,
        rule_specs = rule_specs,
        confidence = confidence
      )

      self$record_interaction(
        "edit_workflow",
        list(
          add = add,
          insert = insert,
          remove = remove,
          add_edges = add_edges,
          remove_edges = remove_edges,
          rule_specs = rule_specs,
          confidence = confidence
        )
      )
      invisible(self$workflow)
    },

    #' @description
    #' Set structured input and output schema metadata for one workflow node.
    set_node_schema = function(node_id, input_schema = NULL, output_schema = NULL) {
      self$workflow <- .scaffolder_set_node_schema(
        scaffolder = self,
        node_id = node_id,
        input_schema = input_schema,
        output_schema = output_schema
      )

      self$record_interaction(
        "set_node_schema",
        list(node_id = node_id, input_schema = input_schema, output_schema = output_schema)
      )
      invisible(self$workflow)
    },

    #' @description
    #' Attach a nested workflow reference or embedded nested workflow to one node.
    set_node_nested_workflow = function(node_id, subworkflow_ref = NULL, nested_workflow = NULL) {
      self$workflow <- .scaffolder_set_node_nested_workflow(
        scaffolder = self,
        node_id = node_id,
        subworkflow_ref = subworkflow_ref,
        nested_workflow = nested_workflow
      )

      self$record_interaction(
        "set_node_nested_workflow",
        list(
          node_id = node_id,
          subworkflow_ref = subworkflow_ref,
          nested_workflow = nested_workflow
        )
      )
      invisible(self$workflow)
    },

    #' @description
    #' Apply legacy structured human feedback to the workflow.
    apply_human_feedback = function(
      completeness = NULL,
      add = NULL,
      remove = NULL,
      rule_specs = list(),
      confidence = list()
    ) {
      self$edit_workflow(
        add = add,
        remove = remove,
        rule_specs = rule_specs,
        confidence = confidence
      )

      if (!is.null(completeness)) {
        for (node_id in names(completeness)) {
          status <- if (isTRUE(completeness[[node_id]])) "approved" else "needs_revision"
          self$review_node(
            node_id = node_id,
            status = status,
            notes = "Legacy completeness feedback applied.",
            complete = isTRUE(completeness[[node_id]])
          )
        }
      }

      self$record_interaction(
        "apply_human_feedback",
        list(
          completeness = completeness,
          add = add,
          remove = remove,
          rule_specs = rule_specs,
          confidence = confidence
        )
      )
      invisible(self$workflow)
    },

    #' @description
    #' Recommend optional subsystem/capability labels for the current task and workflow.
    recommend_subsystems = function(task = self$task) {
      recommendations <- .scaffolder_recommend_subsystems(self, task = task)
      self$record_interaction(
        "recommend_subsystems",
        list(task = task, recommendations = recommendations)
      )
      recommendations
    },

    #' @description
    #' Return the current subsystem recommendation records.
    subsystem_recommendations = function() {
      self$agent_state$metadata$subsystem_recommendations %||% list()
    },

    #' @description
    #' Return stored recommendation rationale.
    subsystem_recommendation_rationale = function(subsystem = NULL) {
      recommendations <- self$subsystem_recommendations()
      if (is.null(subsystem)) {
        return(lapply(recommendations, `[[`, "rationale"))
      }
      subsystem <- match.arg(subsystem, choices = .subsystem_names())
      recommendations[[subsystem]]$rationale %||% NA_character_
    },

    #' @description
    #' Store the selected subsystem configuration.
    select_subsystems = function(subsystems) {
      spec <- .coerce_subsystem_selection(subsystems)
      self$agent_state$metadata$draft_subsystems <- spec
      self$record_interaction(
        "select_subsystems",
        list(selected = spec$selected_subsystems())
      )
      invisible(spec)
    },

    #' @description
    #' Return the currently selected subsystem names.
    selected_subsystems = function() {
      .scaffolder_draft_subsystems(self)$selected_subsystems()
    },

    #' @description
    #' Assign subsystem owners to workflow nodes.
    label_workflow_subsystems = function(labels) {
      self$workflow$metadata$node_subsystems <- .scaffolder_edit_workflow_subsystems(
        scaffolder = self,
        set = labels
      )
      self$record_interaction(
        "label_workflow_subsystems",
        list(node_subsystems = self$workflow$metadata$node_subsystems)
      )
      invisible(self$workflow$metadata$node_subsystems)
    },

    #' @description
    #' Edit workflow-node subsystem ownership incrementally.
    edit_workflow_subsystems = function(set = NULL, add = NULL, remove = NULL, clear = NULL) {
      labels <- .scaffolder_edit_workflow_subsystems(
        scaffolder = self,
        set = set,
        add = add,
        remove = remove,
        clear = clear
      )
      self$record_interaction(
        "edit_workflow_subsystems",
        list(set = set, add = add, remove = remove, clear = clear, node_subsystems = labels)
      )
      invisible(labels)
    },

    #' @description
    #' Store a draft agent-spec proposal.
    propose_agent_spec = function(
      agent_name = "agentr-agent",
      summary = NULL,
      subsystems = NULL,
      workflow = NULL,
      workflow_proposal_id = NULL,
      state_requirements = list(),
      interfaces = list(),
      implementation_targets = list(),
      metadata = list(),
      source = "model",
      notes = NULL
    ) {
      workflow <- workflow %||% self$workflow
      if (!is.null(workflow_proposal_id)) {
        workflow <- self$get_workflow_proposal(workflow_proposal_id)$workflow
      }
      spec <- .scaffolder_build_agent_spec(
        scaffolder = self,
        agent_name = agent_name,
        summary = summary,
        subsystems = subsystems %||% .scaffolder_draft_subsystems(self),
        workflow = workflow,
        state_requirements = state_requirements,
        interfaces = interfaces,
        implementation_targets = implementation_targets,
        metadata = metadata
      )
      proposal <- .new_agent_spec_proposal(
        id = .next_agent_spec_proposal_id(self),
        agent_spec = spec,
        source = source,
        notes = notes,
        workflow_proposal_id = workflow_proposal_id
      )
      .scaffolder_store_agent_spec_proposal(self, proposal)
      self$agent_state$metadata$draft_agent_spec <- spec
      self$record_interaction(
        "propose_agent_spec",
        list(
          proposal_id = proposal$id,
          workflow_proposal_id = workflow_proposal_id,
          selected_subsystems = spec$selected_subsystems()
        )
      )
      invisible(proposal)
    },

    #' @description
    #' Return stored agent-spec proposal summaries.
    list_agent_spec_proposals = function(status = NULL) {
      proposals <- unname(.scaffolder_agent_spec_proposals(self))
      if (!is.null(status)) {
        status <- .normalize_agent_spec_proposal_status(status)
        proposals <- Filter(function(item) identical(item$status, status), proposals)
      }
      if (!length(proposals)) {
        return(data.frame(
          id = character(),
          status = character(),
          source = character(),
          notes = character(),
          agent_name = character(),
          selected_subsystems = character(),
          workflow_nodes = integer(),
          workflow_proposal_id = character(),
          created_at = as.POSIXct(character()),
          updated_at = as.POSIXct(character()),
          approved_at = as.POSIXct(character()),
          superseded_by = character(),
          supersedes = character(),
          stringsAsFactors = FALSE
        ))
      }
      do.call(rbind, lapply(proposals, .agent_spec_proposal_summary))
    },

    #' @description
    #' Return a stored agent-spec proposal by id.
    get_agent_spec_proposal = function(proposal_id) {
      proposal <- .scaffolder_agent_spec_proposals(self)[[proposal_id]]
      if (is.null(proposal)) {
        stop("Unknown agent spec proposal: ", proposal_id, call. = FALSE)
      }
      proposal
    },

    #' @description
    #' Attach discussion feedback to a draft agent-spec proposal.
    discuss_agent_spec_proposal = function(
      proposal_id,
      feedback,
      source = "human",
      confidence = NA_real_
    ) {
      proposal <- self$get_agent_spec_proposal(proposal_id)
      out <- .append_agent_spec_proposal_discussion(
        proposal = proposal,
        feedback = feedback,
        source = source,
        confidence = confidence
      )
      .scaffolder_store_agent_spec_proposal(self, out$proposal)
      self$record_interaction(
        "discuss_agent_spec_proposal",
        list(proposal_id = proposal_id, feedback = feedback, source = out$round$source)
      )
      invisible(out$proposal)
    },

    #' @description
    #' Approve a stored agent-spec proposal and optionally approve its linked
    #' workflow proposal.
    approve_agent_spec_proposal = function(proposal_id, approve_linked_workflow = TRUE) {
      proposal <- self$get_agent_spec_proposal(proposal_id)
      latest <- tail(unname(.scaffolder_agent_spec_proposals(self)), 1L)[[1]]
      timestamp <- Sys.time()

      if (isTRUE(approve_linked_workflow) &&
          !is.na(proposal$workflow_proposal_id) &&
          !identical(proposal$workflow_proposal_id, "")) {
        linked <- self$get_workflow_proposal(proposal$workflow_proposal_id)
        if (!identical(linked$status, "approved")) {
          self$approve_workflow_proposal(proposal$workflow_proposal_id)
        }
      } else if (!is.null(proposal$agent_spec$workflow)) {
        self$workflow <- proposal$agent_spec$workflow
        .scaffolder_sync_approved_workflow(self)
      }

      proposal <- .transition_agent_spec_proposal(
        proposal,
        to_status = "approved",
        timestamp = timestamp,
        supersedes = if (is.null(latest) || identical(latest$id, proposal_id)) NULL else latest$id
      )
      .scaffolder_store_agent_spec_proposal(self, proposal)

      for (other_id in names(.scaffolder_agent_spec_proposals(self))) {
        if (identical(other_id, proposal_id)) {
          next
        }
        other <- self$get_agent_spec_proposal(other_id)
        if (!(other$status %in% c("draft", "under_discussion"))) {
          next
        }
        other <- .transition_agent_spec_proposal(
          other,
          to_status = "superseded",
          timestamp = timestamp,
          superseded_by = proposal_id
        )
        .scaffolder_store_agent_spec_proposal(self, other)
      }

      self$agent_state$set_approved_agent_spec(proposal$agent_spec)
      self$agent_state$metadata$draft_agent_spec <- proposal$agent_spec
      self$record_interaction(
        "approve_agent_spec_proposal",
        list(proposal_id = proposal_id, workflow_proposal_id = proposal$workflow_proposal_id)
      )
      invisible(proposal$agent_spec)
    },

    #' @description
    #' Approve an agent spec built from the current scaffolding state.
    approve_agent_spec = function(
      agent_name = "agentr-agent",
      summary = NULL,
      state_requirements = list(),
      interfaces = list(),
      implementation_targets = list(),
      metadata = list()
    ) {
      spec <- .scaffolder_build_agent_spec(
        scaffolder = self,
        agent_name = agent_name,
        summary = summary,
        subsystems = .scaffolder_draft_subsystems(self),
        workflow = self$workflow,
        state_requirements = state_requirements,
        interfaces = interfaces,
        implementation_targets = implementation_targets,
        metadata = metadata
      )

      self$agent_state$set_approved_agent_spec(spec)
      self$agent_state$metadata$draft_agent_spec <- spec
      self$record_interaction(
        "approve_agent_spec",
        list(
          agent_name = agent_name,
          selected_subsystems = spec$selected_subsystems()
        )
      )
      invisible(spec)
    },

    #' @description
    #' Return the approved agent spec or a draft spec built from current state.
    agent_spec = function() {
      if (!is.null(self$agent_state$approved_agent_spec)) {
        return(self$agent_state$approved_agent_spec)
      }
      if (inherits(self$agent_state$metadata$draft_agent_spec, "AgentSpec")) {
        return(self$agent_state$metadata$draft_agent_spec)
      }
      .scaffolder_build_agent_spec(
        scaffolder = self,
        agent_name = "agentr-agent",
        subsystems = .scaffolder_draft_subsystems(self),
        workflow = self$workflow,
        metadata = list(
          node_subsystems = self$workflow$metadata$node_subsystems %||% list(),
          subsystem_recommendations = self$agent_state$metadata$subsystem_recommendations %||% list()
        )
      )
    },

    #' @description
    #' Store a pending workflow proposal for preview and review.
    propose_workflow = function(workflow, source = "model", notes = NULL) {
      proposal <- new_workflow_proposal(
        id = .scaffolder_next_workflow_proposal_id(self),
        workflow = workflow,
        source = source,
        notes = notes
      )

      proposal <- .scaffolder_store_workflow_proposal(self, proposal)
      self$record_interaction("propose_workflow", list(
        proposal_id = proposal$id,
        source = proposal$source,
        notes = proposal$notes
      ))
      invisible(proposal)
    },

    #' @description
    #' Return a summary table of stored workflow proposals.
    list_workflow_proposals = function(status = NULL) {
      proposals <- proposal_history(self)
      if (!is.null(status)) {
        status <- .normalize_workflow_proposal_status(status)
        proposals <- Filter(function(item) identical(item$status, status), proposals)
      }
      if (!length(proposals)) {
        return(data.frame(
          id = character(),
          status = character(),
          source = character(),
          notes = character(),
          node_count = integer(),
          edge_count = integer(),
          created_at = as.POSIXct(character()),
          updated_at = as.POSIXct(character()),
          approved_at = as.POSIXct(character()),
          superseded_by = character(),
          supersedes = character(),
          stringsAsFactors = FALSE
        ))
      }

      do.call(rbind, lapply(proposals, as_workflow_proposal_summary))
    },

    #' @description
    #' Return a stored `WorkflowProposal` object by identifier.
    get_workflow_proposal = function(proposal_id) {
      self$workflow_state$get_proposal(proposal_id)
    },

    #' @description
    #' Promote a stored workflow proposal to the live workflow and supersede
    #' older active proposals when applicable.
    approve_workflow_proposal = function(proposal_id) {
      proposal <- self$get_workflow_proposal(proposal_id)
      approved_at <- Sys.time()
      proposal <- self$workflow_state$approve_proposal(proposal_id, timestamp = approved_at)
      .scaffolder_sync_legacy_state(self)
      self$task <- self$workflow$task %||% self$task

      self$record_interaction("approve_workflow_proposal", list(
        proposal_id = proposal_id,
        approved_at = proposal$approved_at
      ))
      invisible(self$workflow)
    },

    #' @description
    #' Attach free-form discussion feedback to a non-approved workflow proposal
    #' and transition it into discussion state when needed.
    discuss_workflow_proposal = function(
      proposal_id,
      feedback,
      source = "human",
      confidence = NA_real_
    ) {
      proposal <- self$get_workflow_proposal(proposal_id)
      out <- append_workflow_proposal_discussion(
        proposal = proposal,
        feedback = feedback,
        source = source,
        confidence = confidence
      )
      proposal <- .as_workflow_proposal_object(out$proposal)
      round <- out$round
      .scaffolder_store_workflow_proposal(self, proposal)
      self$record_interaction("discuss_workflow_proposal", list(
        proposal_id = proposal_id,
        feedback = feedback,
        source = round$source
      ))
      invisible(proposal)
    },

    #' @description
    #' Validate and return the current workflow specification.
    workflow_spec = function() {
      validate_workflow_spec(self$workflow)
    },

    #' @description
    #' Return an implementation-facing summary of workflow nodes and rules.
    implementation_spec = function() {
      .scaffolder_implementation_spec(self)
    },

    #' @description
    #' Return workflow nodes whose confidence falls below the completion threshold.
    low_confidence_nodes = function() {
      nodes <- self$workflow$nodes
      nodes[nodes$confidence < self$completion_threshold, , drop = FALSE]
    },

    #' @description
    #' Return a single workflow node by identifier.
    get_node = function(node_id) {
      idx <- which(self$workflow$nodes$id == node_id)
      if (!length(idx)) {
        stop("Unknown workflow node: ", node_id, call. = FALSE)
      }
      self$workflow$nodes[idx[1], , drop = FALSE]
    },

    #' @description
    #' Append an interaction record to the scaffolder log.
    record_interaction = function(type, payload) {
      self$interaction_log[[length(self$interaction_log) + 1]] <- list(
        type = type,
        payload = payload,
        timestamp = Sys.time()
      )
      invisible(self)
    }
  )
)
