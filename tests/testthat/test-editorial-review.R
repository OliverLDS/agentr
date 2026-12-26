test_that("the editorial fixture reproduces the reviewed population and counts", {
  path <- system.file("extdata", "editorial-review", package = "agentr", mustWork = TRUE)
  workflow <- workflow_spec_from_yaml(file.path(path, "workflow_spec.yaml"))
  decision <- read_decision_traces(file.path(path, "decisions.jsonl"))[[1L]]
  expect_identical(workflow$nodes$id[workflow$nodes$human_required], decision$workflow_node_id)
  expect_identical(decision$human_decision, "Share counts for completed cases only.")
  rows <- read.csv(file.path(path, decision$context$fixture), stringsAsFactors = FALSE)
  expect_equal(sum(!rows$completed), 1L)
  completed <- rows[rows$completed, ]
  expect_equal(nrow(completed), 4L)
  expect_equal(sum(completed$selected == completed$predicted), 3L)
})

test_that("the offline comparison preserves the evidence for a pending rule", {
  source(system.file("examples", "editorial_analysis.R", package = "agentr",
                     mustWork = TRUE), local = TRUE)
  out <- tempfile()
  result <- editorial_analysis(out)
  counts <- read.csv(file.path(out, "counts.csv"))
  expect_equal(counts$change[match(c("nodes", "edges", "human_gates"), counts$metric)],
               c(1, 1, -1))
  roles <- read.csv(file.path(out, "roles.csv"))
  expect_equal(roles$id[roles$human_required_after], "release")
  expect_equal(roles$owner_after[roles$id == "summarize"], "script")
  decisions <- read.csv(file.path(out, "decisions.csv"))
  expect_equal(decisions$trace_id, c("h1", "h2", "h3"))
  expect_equal(sum(decisions$human_decision == "Hold"), 2L)
  candidate <- load_knowledge_proposal(file.path(out, "candidate.rds"))
  expect_equal(candidate$status, "pending")
  expect_equal(candidate$metadata$source_trace_ids, c("h1", "h3"))
  expect_equal(candidate$metadata$source_trace_ids, result$proposal$metadata$source_trace_ids)
  expect_true(all(file.size(file.path(out, c("manual.html", "revised.html", "session.txt"))) > 0))
  expect_error(editorial_analysis(out), "new output directory")
})
