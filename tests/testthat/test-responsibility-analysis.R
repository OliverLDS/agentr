test_that("owners are independent of gates and resources are not actions", {
  x <- new_workflow_spec(rbind(
    workflow_node("input", "Input", node_kind = "file"),
    workflow_node("check", "Check", owner = "script", human_required = TRUE),
    workflow_node("draft", "Draft", human_required = FALSE, owner = "")
  ))
  roles <- workflow_responsibility(x)
  expect_equal(roles$id, c("check", "draft"))
  expect_equal(roles$owner, c("script", NA_character_))
  expect_equal(roles$human_required, c(TRUE, FALSE))
})

test_that("stable IDs distinguish transfers, edits, new and missing nodes", {
  a <- new_workflow_spec(rbind(
    workflow_node("a", "A", owner = "human"),
    workflow_node("b", "B"),
    workflow_node("c", "C"),
    workflow_node("d", "D", owner = "script"),
    workflow_node("e", "E", owner = "script")
  ))
  b <- new_workflow_spec(rbind(a$nodes[c(5, 4, 2, 1), ], workflow_node("f", "F")))
  b$nodes$label[2] <- "Edited"
  b$nodes$owner[3:4] <- "script"
  diff <- diff_workflows(a, b)
  expect_equal(diff$id, letters[1:6])
  expect_equal(diff$change, c("modified", "modified", "removed", "modified", "unchanged", "added"))
  expect_equal(diff$owner_transferred, c(TRUE, NA, NA, FALSE, FALSE, NA))
  expect_equal(diff$changed_fields, c("owner", "owner", NA, "label", "", NA))
})

test_that("decision counts and candidate evidence respect agent boundaries", {
  a <- create_decision_trace("one", "a", "release", human_decision = "Hold",
    rationale = "Missing units", candidate_knowledge_refs = c("units", "units", "quality"))
  b <- a
  b$trace_id <- "two"
  b$workflow_node_id <- "draft"
  b$candidate_knowledge_refs <- "units"
  c1 <- a
  c1$agent_id <- "b"
  d <- a
  d$trace_id <- "three"
  d$reusable_rule_candidate <- FALSE
  e <- a
  e$trace_id <- "four"
  e$reusable_rule_candidate <- NULL
  rows <- as_decision_data_frame(list(a, b, c1, d, e))
  history <- decision_summary(rows)
  expect_equal(history$decisions, c(3, 1, 1))
  expect_equal(history$repeated, c(TRUE, FALSE, FALSE))
  expect_equal(history$rule_candidates, c(1, 1, 1))
  expect_equal(history$flag_unspecified, c(1, 0, 0))
  rules <- rule_candidate_summary(rows)
  expect_equal(rules$candidate_id, "units")
  expect_equal(rules$evidence_count, 2)
  expect_equal(rules$source_trace_ids[[1]], c("one", "two"))
  expect_equal(rules$workflow_node_ids[[1]], c("release", "draft"))
  expect_equal(nrow(rule_candidate_summary(rows, 1)), 4)
  expect_equal(nrow(rule_candidate_summary(rows, 3)), 0)
  expect_equal(nrow(rule_candidate_summary(list())), 0)
  expect_equal(nrow(decision_summary(list())), 0)
  expect_error(decision_summary(list(a, a)), "Duplicate")
  expect_error(rule_candidate_summary(a, 1.5), "positive integer")
})

test_that("workflow collections retain domain and order without aligning nodes", {
  a <- new_workflow_spec(task = "Audit")
  b <- new_workflow_spec(workflow_node("b", "B", human_required = FALSE))
  x <- summarize_workflows(list(z = a, y = b), c("audit", "writing"))
  expect_equal(x$workflow_id, c("z", "y"))
  expect_equal(x$task, c("Audit", NA))
  expect_equal(x$domain, c("audit", "writing"))
  expect_equal(x$human_gates, c(1, 0))
  expect_equal(summarize_workflows(list(a))$workflow_id, "workflow_1")
  expect_error(summarize_workflows(list()), "nonempty")
  expect_error(summarize_workflows(list(a, b), "one"), "domain")
  expect_error(summarize_workflows(list(a = a, a = b)), "unique")
  expect_error(summarize_workflows(list(broken = list())), "Workflow broken")
})
