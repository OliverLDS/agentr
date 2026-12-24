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
