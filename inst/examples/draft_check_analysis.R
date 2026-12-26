# Offline case study, not a general log importer or workflow executor.
draft_check_analysis <- function(out, include_graph = requireNamespace("igraph", quietly = TRUE),
                                 inputs = system.file("extdata", "execution", package = "agentr",
                                                      mustWork = TRUE)) {
  designs <- list(v1 = agentr::load_workflow_spec_yaml(file.path(inputs, "v1.yaml")),
                  v2 = agentr::load_workflow_spec_yaml(file.path(inputs, "v2.yaml")))
  runs <- agentr::read_execution_records(file.path(inputs, "runs.jsonl"))
  traces <- agentr::read_decision_traces(file.path(inputs, "decisions.jsonl"))
  decisions <- agentr::decision_timeline(traces, "month")
  for (key in c("workflow_id", "workflow_version", "run_id")) {
    decisions[[key]] <- vapply(decisions$context, function(x) x[[key]], character(1))
  }

  # Fixture contract: complete run coverage and a trace for every intervention.
  stopifnot(all(is.na(runs$node_id)), !anyNA(runs$human_intervention),
            all(runs$workflow_id == "draft_check"),
            setequal(runs$workflow_version, names(designs)))
  dates <- vapply(designs, function(x) x$metadata$effective_from, character(1))
  versions <- agentr::workflow_evolution(designs, dates)
  stopifnot(identical(versions$version, names(designs)))
  decisions$run_row <- NA_integer_
  for (v in names(designs)) {
    flow <- designs[[v]]
    stopifnot(identical(flow$metadata$workflow_id, "draft_check"),
              identical(flow$metadata$workflow_version, v))
    roles <- agentr::workflow_responsibility(flow)
    gates <- roles$id[roles$human_required %in% TRUE]
    at <- which(runs$workflow_version == v)
    active <- findInterval(runs$started_at[at], versions$timestamp)
    if (!all(active == match(v, names(designs)))) stop("Run outside version window.")
    selected <- which(decisions$workflow_version == v)
    if (!all(decisions$workflow_node_id[selected] %in% gates)) {
      stop("Decision does not reference a human gate in its version.")
    }
    decisions$run_row[selected] <- at[match(decisions$run_id[selected], runs$run_id[at])]
  }
  index <- decisions$run_row
  if (anyNA(index) || !all(decisions$workflow_id == runs$workflow_id[index])) {
    stop("Unmatched decision and run.")
  }
  if (!all(decisions$timestamp >= runs$started_at[index] &
           decisions$timestamp <= runs$finished_at[index])) stop("Decision outside run.")
  runs$decision_count <- tabulate(index, nbins = nrow(runs))
  if (!all((runs$decision_count > 0) == runs$human_intervention)) {
    stop("Trace coverage disagrees with run flags.")
  }

  # Replay a fictional human approval using only evidence available before v2.
  prior <- decisions[decisions$timestamp < versions$timestamp[2], ]
  candidates <- agentr::rule_candidate_summary(prior)
  refs <- designs$v2$nodes$knowledge_refs[[match("check", designs$v2$nodes$id)]]
  stopifnot(identical(candidates$candidate_id, "verify_units"),
            identical(refs, candidates$candidate_id))
  ids <- candidates$source_trace_ids[[1]]
  created <- as.POSIXct("2026-01-05 12:00:00", tz = "UTC")
  stopifnot(all(prior$timestamp < created))
  rule <- agentr::KnowledgeProposal$new(
    item = list(id = "verify_units", type = "rule",
                raw_statement = prior$rationale[match(ids[1], prior$trace_id)],
                normalized_statement = "Verify units against the source before accepting a claim."),
    created_at = created, metadata = list(source_trace_ids = ids))
  rule$discuss("Escalate conflicting evidence to a person.", timestamp = created + 3600)
  rule$transition("approved", note = "Approved for the next draft check.",
                  timestamp = created + 7200)
  stopifnot(rule$approved_at < versions$timestamp[2])

  observed <- agentr::execution_summary(runs)
  observed <- observed[match(versions$version, observed$workflow_version), ]
  overview <- data.frame(
    versions[c("version", "actions", "human_gates")],
    decision_records = vapply(versions$version, function(v) {
      sum(decisions$workflow_version == v)
    }, integer(1)),
    observed[c("observations", "completed", "interventions", "intervention_rate",
               "mean_human_minutes", "mean_elapsed_minutes", "mean_llm_calls", "retry_rate")],
    row.names = NULL)
  tables <- list(
    overview = overview, versions = versions, runs = runs,
    roles = agentr::diff_workflows(designs$v1, designs$v2),
    decisions = decisions[c("trace_id", "workflow_id", "workflow_version", "run_id",
                            "workflow_node_id", "timestamp", "human_decision", "rationale")],
    monthly = agentr::intervention_trend(decisions),
    comparison = agentr::compare_automation(runs, "v1", "v2"))
  if (include_graph) {
    tables$topology <- agentr::compare_workflow_complexity(designs$v1, designs$v2)
    tables$centrality <- do.call(rbind, lapply(names(designs), function(v) {
      data.frame(version = v, agentr::workflow_centrality(designs[[v]]))
    }))
  }
  if (!dir.create(out, showWarnings = FALSE)) stop("Supply a new output directory.")
  for (name in names(tables)) {
    table <- tables[[name]]
    for (key in names(table)) {
      if (inherits(table[[key]], "POSIXt")) {
        table[[key]] <- format(table[[key]], "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
      }
    }
    utils::write.csv(table, file.path(out, paste0(name, ".csv")), row.names = FALSE)
  }
  for (v in names(designs)) {
    agentr::export_design_review_html(designs[[v]], file.path(out, paste0(v, ".html")),
                                      title = paste("Draft check", v), graph_layout = "process")
  }
  agentr::save_knowledge_proposal(rule, file.path(out, "rule.rds"))
  writeLines(c(paste("agentr", utils::packageVersion("agentr")),
               utils::capture.output(utils::sessionInfo())), file.path(out, "session.txt"))
  tables
}
