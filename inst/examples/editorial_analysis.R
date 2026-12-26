# Offline example. Supply a new output directory; never overwrite prior evidence.
editorial_analysis <- function(out) {
  case <- system.file("extdata", "editorial-review", package = "agentr",
                      mustWork = TRUE)
  before <- agentr::load_workflow_spec_yaml(file.path(case, "manual.yaml"))
  after <- agentr::load_workflow_spec_yaml(file.path(case, "workflow_spec.yaml"))
  counts <- agentr::compare_workflows(before, after)

  # In these paired designs, shared IDs denote the same responsibilities.
  designs <- agentr::summarize_workflows(list(manual = before, revised = after),
                                         domains = rep("editorial", 2))
  roles <- agentr::diff_workflows(before, after)
  responsibilities <- agentr::workflow_responsibility(after)
  records <- agentr::read_decision_traces(file.path(case, "review_history.jsonl"))
  decisions <- agentr::as_decision_data_frame(records)
  gates <- responsibilities$id[responsibilities$human_required %in% TRUE]
  stopifnot(!anyDuplicated(decisions$trace_id),
            all(decisions$workflow_node_id %in% gates))

  # A reviewer supplied the candidate tags. Frequency does not imply approval.
  history <- agentr::decision_summary(decisions)
  candidates <- agentr::rule_candidate_summary(decisions)
  stopifnot(identical(candidates$candidate_id, "completed_only"))
  evidence <- decisions[decisions$trace_id %in% candidates$source_trace_ids[[1]], ]
  proposal <- agentr::KnowledgeProposal$new(
    item = list(id = "completed_only", type = "rule",
                raw_statement = evidence$rationale[1],
                normalized_statement = "Exclude unfinished articles from public totals."),
    metadata = list(source_trace_ids = evidence$trace_id)
  )

  if (!dir.create(out, showWarnings = FALSE)) {
    stop("Supply a new output directory under an existing parent.")
  }
  utils::write.csv(counts, file.path(out, "counts.csv"), row.names = FALSE)
  utils::write.csv(roles, file.path(out, "roles.csv"), row.names = FALSE)
  utils::write.csv(designs, file.path(out, "designs.csv"), row.names = FALSE)
  utils::write.csv(history, file.path(out, "history.csv"), row.names = FALSE)
  utils::write.csv(responsibilities, file.path(out, "responsibilities.csv"), row.names = FALSE)
  saveRDS(candidates, file.path(out, "candidates.rds"))
  columns <- c("trace_id", "workflow_node_id", "human_decision", "rationale")
  utils::write.csv(decisions[columns], file.path(out, "decisions.csv"), row.names = FALSE)
  agentr::save_knowledge_proposal(proposal, file.path(out, "candidate.rds"))
  agentr::export_design_review_html(before, file.path(out, "manual.html"),
                                    title = "Manual review", graph_layout = "process")
  agentr::export_design_review_html(after, file.path(out, "revised.html"),
                                    title = "Revised review", graph_layout = "process")
  writeLines(c(paste("agentr", utils::packageVersion("agentr")),
               capture.output(utils::sessionInfo())), file.path(out, "session.txt"))
  list(counts = counts, roles = roles, decisions = decisions, proposal = proposal,
       designs = designs, history = history, responsibilities = responsibilities,
       candidates = candidates)
}
