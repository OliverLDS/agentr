draft_example <- function() {
  env <- new.env()
  sys.source(system.file("examples", "draft_check_analysis.R", package = "agentr",
                         mustWork = TRUE), envir = env)
  env$draft_check_analysis
}

test_that("linked designs, decisions and observations retain different units", {
  run <- draft_example()
  out <- tempfile()
  x <- run(out, include_graph = FALSE)
  expect_equal(x$overview$human_gates, c(1, 1))
  expect_equal(x$overview$decision_records, c(3, 2))
  expect_equal(x$overview$interventions, c(3, 1))
  expect_equal(x$overview$observations, c(4, 4))
  expect_equal(x$overview$completed, c(3, 4))
  expect_equal(x$overview$mean_human_minutes, c(3, 4))
  expect_equal(x$overview$intervention_rate, c(.75, .25))
  expect_equal(x$runs$decision_count, c(1, 1, 1, 0, 0, 0, 2, 0))
  expect_equal(x$roles$id[x$roles$owner_transferred %in% TRUE], "check")
  expect_true(all(is.na(x$monthly$change)))
  rule <- load_knowledge_proposal(file.path(out, "rule.rds"))
  expect_equal(rule$metadata$source_trace_ids, c("d1", "d2"))
  expect_equal(rule_evolution(rule)$event, c("created", "discussion", "transition"))
  expect_equal(rule$status, "approved")
  expect_lt(rule$approved_at, x$versions$timestamp[2])
  expect_equal(read.csv(file.path(out, "overview.csv")), x$overview)
  expect_equal(length(list.files(out)), 11)
  expect_error(run(out, include_graph = FALSE), "new output")
})

test_that("optional graph metrics expose the moved review route", {
  skip_if_not_installed("igraph")
  out <- tempfile()
  x <- draft_example()(out, include_graph = TRUE)
  expect_equal(length(list.files(out)), 13)
  expect_equal(x$topology$change[x$topology$metric == "nodes"], 1)
  expect_equal(x$topology$change[x$topology$metric == "splits"], 0)
  checks <- subset(x$centrality, id == "check")
  expect_equal(checks$betweenness, c(0, 2))
})

test_that("bad evidence links fail before any export", {
  run <- draft_example()
  input <- system.file("extdata", "execution", package = "agentr", mustWork = TRUE)
  copy <- tempfile()
  dir.create(copy)
  stopifnot(all(file.copy(list.files(input, full.names = TRUE), copy)))
  file <- file.path(copy, "decisions.jsonl")
  original <- readLines(file)
  out <- tempfile()
  check <- function(lines, pattern) {
    writeLines(lines, file)
    expect_error(run(out, include_graph = FALSE, inputs = copy), pattern)
    expect_false(dir.exists(out))
  }
  check(sub("run1", "unknown", original), "Unmatched")
  check(sub("escalate", "check", original), "human gate")
  check(sub("10:06:00", "11:06:00", original), "outside run")
  check(original[-1], "coverage")
})
