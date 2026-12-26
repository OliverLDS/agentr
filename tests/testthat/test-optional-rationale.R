test_that("a recovery reply without a reason survives JSONL and time analysis", {
  path <- tempfile(fileext = ".jsonl")
  writeLines(paste0(
    '{"trace_id":"d1","timestamp":"2026-12-26T01:02:03+00:00",',
    '"agent_id":"editor","workflow_node_id":"recovery",',
    '"context":{"workflow_id":"draft","workflow_version":"1-learning","run_id":"r1"},',
    '"human_decision":"declined_completion","rationale":null,',
    '"reusable_rule_candidate":false}'
  ), path)
  traces <- read_decision_traces(path)
  rows <- as_decision_data_frame(traces)
  expect_identical(rows$rationale, NA_character_)
  expect_equal(rows$context[[1]]$run_id, "r1")
  expect_equal(decision_summary(traces)$decisions, 1)
  expect_equal(intervention_trend(traces)$decisions, 1)
  expect_equal(nrow(rule_candidate_summary(traces, 1)), 0)
})

test_that("only the reason is optional, not the decision", {
  x <- create_decision_trace("d", "editor", "review", human_decision = "hold")
  for (reason in list(NULL, NA, NA_character_, "  ")) {
    x$rationale <- reason
    expect_identical(as_decision_data_frame(x)$rationale, NA_character_)
  }
  x$rationale <- 42
  expect_error(as_decision_data_frame(x), "rationale")
  x$rationale <- NULL
  x$human_decision <- ""
  expect_error(as_decision_data_frame(x), "human_decision")
})
