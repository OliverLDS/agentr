test_that("summary separates design roles, flags, and marked branches", {
  nodes <- rbind(
    workflow_node("route", "Route", human_required = FALSE, owner = "script"),
    workflow_node("a", "Check", human_required = TRUE, subworkflow_ref = "child"),
    workflow_node("b", "Draft", human_required = FALSE, automation_status = "llm_assisted"),
    workflow_node("data", "Source", node_kind = "knowledge")
  )
  edges <- rbind(workflow_edge("route", "a", condition = "review"),
                 workflow_edge("route", "b", relation = "exclusive_branch"),
                 workflow_edge("data", "b", relation = "reads"))
  design <- new_workflow_spec(nodes, edges)
  counts <- summary(design)
  expect_equal(counts, workflow_summary(design))
  expect_equal(counts$branch_points, 1L)
  expect_equal(counts$actions, 3L)
  expect_equal(counts$resources, 1L)
  expect_equal(counts$subworkflows, 1L)
  expect_equal(counts$human_gates, 1L)
  expect_equal(counts$llm_assisted, 1L)
  expect_equal(counts$owner_unspecified, 2L)
  design$edges$condition <- NA_character_
  expect_equal(summary(design)$branch_points, 0L)
})

test_that("comparison measures signed counts, not wording or identity", {
  old <- new_workflow_spec()
  new <- new_workflow_spec(workflow_node("other", "Different"))
  expect_true(all(compare_workflows(old, new)$change == 0))
  new$nodes$human_required <- FALSE
  delta <- compare_workflows(old, new)
  expect_equal(delta$change[delta$metric == "human_gates"], -1)
  new$nodes$human_required <- NA
  expect_equal(summary(new)$gate_unspecified, 1L)
  expect_equal(summary(new)$human_gates, 0L)
})

test_that("decision rows preserve context and references across storage formats", {
  trace <- create_decision_trace("r1", "editor", "release", list(n = 2),
    "Hold", "Missing units", candidate_knowledge_refs = "units")
  expect_equal(nrow(as_decision_data_frame(list())), 0L)
  expect_equal(nrow(as_decision_data_frame(trace)), 1L)
  expect_error(as_decision_data_frame(list(list())), "trace_id")
  for (ext in c(".jsonl", ".rds")) {
    path <- tempfile(fileext = ext)
    append_decision_trace(trace, path)
    rows <- as_decision_data_frame(read_decision_traces(path))
    expect_equal(rows$context[[1]]$n, 2)
    expect_equal(rows$candidate_knowledge_refs[[1]], "units")
    expect_equal(rows$rationale, "Missing units")
    expect_true(is.na(rows$outcome))
    expect_true(nzchar(rows$timestamp))
  }
})
