history_fixture <- function() {
  as_decision_data_frame(read_decision_traces(system.file(
    "extdata", "editorial-review", "review_history.jsonl", package = "agentr",
    mustWork = TRUE)))
}

test_that("calendar boundaries use UTC and ties preserve input order", {
  x <- history_fixture()
  x$timestamp <- c("2024-01-01T00:15:00+01:00", "2023-12-31T23:55:00-0100",
                   "2023-12-31 23:15:00")
  week <- decision_timeline(x, "week")
  expect_equal(week$trace_id, c("h1", "h3", "h2"))
  expect_equal(week$period, as.Date(c("2023-12-25", "2023-12-25", "2024-01-01")))
  expect_equal(decision_timeline(x, "year")$period,
               as.Date(c("2023-01-01", "2023-01-01", "2024-01-01")))
  expect_equal(week$candidate_knowledge_refs[[2]], "completed_only")
  expect_equal(nrow(decision_timeline(list())), 0L)
  expect_equal(nrow(intervention_trend(list())), 0L)
  for (bad in c(NA, "not a date", "2026-02-30T00:00:00Z", "2026-02-01T10:00:00+28:00")) {
    x$timestamp[1] <- bad
    expect_error(decision_timeline(x), "timestamp")
  }
})

test_that("JSONL and RDS assign the same UTC period across midnight", {
  trace <- create_decision_trace("t", "a", "n", human_decision = "Hold", rationale = "Draft")
  trace$timestamp <- as.POSIXct("2026-03-01 03:00:00", tz = "Asia/Manila")
  for (suffix in c(".rds", ".jsonl")) {
    path <- tempfile(fileext = suffix)
    append_decision_trace(trace, path)
    records <- read_decision_traces(path)
    expect_equal(decision_timeline(records)$period, as.Date("2026-02-01"))
    if (suffix == ".jsonl") expect_match(records[[1]]$timestamp, "Z$")
  }
})

test_that("trends compare adjacent periods only within each agent and node", {
  x <- history_fixture()
  x$timestamp <- as.Date(c("2025-12-01", "2025-12-31", "2026-01-01"))
  y <- x[1, ]
  y$trace_id <- "gap"
  y$timestamp <- as.Date("2026-03-01")
  other <- x[3, ]
  other$agent_id <- "second"
  other_node <- x[1, ]
  other_node$trace_id <- "new"
  other_node$workflow_node_id <- "review"
  result <- intervention_trend(rbind(y, x, other, other_node))
  expect_equal(result$decisions, c(2, 1, 1, 1, 1))
  expect_equal(result$rule_candidates, rep(1, 5))
  expect_equal(result$change, c(NA, -1, NA, NA, NA))
  expect_equal(result$previous_period[3], as.Date("2026-01-01"))
  expect_true(all(is.na(result$previous_period[4:5])))
  expect_equal(intervention_trend(history_fixture(), "day")$change, c(NA, 0, 0))
})

test_that("rule histories separate recorded transitions from snapshot status", {
  t <- as.POSIXct("2026-01-01", tz = "UTC")
  p <- KnowledgeProposal$new(list(id = "units", type = "rule", raw_statement = "Check."),
    created_at = t, metadata = list(source_trace_ids = c("a", "b")))
  p$discuss("Specify units", timestamp = t + 2)
  p$transition("rejected", timestamp = t + 3)
  q <- KnowledgeProposal$new(list(id = "term", type = "concept", raw_statement = "Term."))
  state <- KnowledgeProposalState$new()
  state$add_proposal(q)
  expect_equal(nrow(rule_evolution(state)), 0)
  state$add_proposal(p)
  result <- rule_evolution(state)
  expect_equal(result$event, c("created", "discussion", "transition"))
  expect_equal(result$status, c(NA, NA, "rejected"))
  expect_equal(result$current_status, rep("rejected", 3))
  expect_equal(result$source_trace_ids[[1]], c("a", "b"))
  expect_equal(result, rule_evolution(list(p$to_list())))
  expect_equal(length(p$history), 2L)
})

test_that("workflow evolution orders snapshots and excludes unapproved proposals", {
  a <- new_workflow_spec()
  b <- new_workflow_spec(rbind(workflow_node("a", "A", human_required = FALSE),
                               workflow_node("b", "B", human_required = FALSE)))
  times <- as.Date(c("2026-03-01", "2026-01-01"))
  result <- workflow_evolution(list(v2 = b, v1 = a), times)
  expect_equal(result$version, c("v1", "v2"))
  expect_equal(result$action_change, c(NA, 1))
  expect_equal(result$gate_change, c(NA, -1))
  expect_error(workflow_evolution(list(a, b), times[1]), "one timestamp")
  state <- WorkflowProposalState$new()
  expect_error(workflow_evolution(state), "No approved")
  state$add_proposal(WorkflowProposal$new("v1", a))
  state$approve_proposal("v1", timestamp = as.POSIXct(times[2]))
  state$add_proposal(WorkflowProposal$new("v2", b))
  state$approve_proposal("v2", timestamp = as.POSIXct(times[1]))
  state$add_proposal(WorkflowProposal$new("draft", b))
  expect_equal(workflow_evolution(state), result)
  expect_error(workflow_evolution(state, times), "supply approval")
})
