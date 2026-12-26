execution_fixture <- function() {
  path <- system.file("extdata", "execution", "runs.jsonl", package = "agentr", mustWork = TRUE)
  read_execution_records(path)
}

test_that("the example separates frequency from human time", {
  x <- execution_fixture()
  summary <- execution_summary(x)
  expect_equal(summary$observations, c(4, 4))
  expect_equal(summary$failed, c(1, 0))
  expect_equal(summary$intervention_rate, c(0.75, 0.25))
  expect_equal(summary$mean_human_minutes, c(3, 4))
  expect_equal(summary$mean_elapsed_minutes, c(10, 11))
  expect_equal(summary$mean_llm_calls, c(0, 1.5))
  expect_equal(summary$retry_rate, c(0.25, 0.5))
  expect_equal(summary$completion_rate, c(0.75, 1))
  change <- compare_automation(x, "v1", "v2")
  expect_equal(change$change[change$metric == "intervention_rate"], -0.5)
  expect_equal(change$change, -compare_automation(x, "v2", "v1")$change)
  expect_error(compare_automation(x, "v1", "other"), "versions")
  expect_error(compare_automation(x, "v1", "v1"), "versions")
  x$workflow_id[1] <- "other"
  expect_error(compare_automation(x, "v1", "v2"), "workflow_id")
  one <- compare_automation(x, "v1", "v2", "draft_check")
  expect_equal(one$before_n, rep(3, 7))
})

test_that("missing values do not masquerade as zero measurements", {
  x <- execution_fixture()
  x$execution_status[1:2] <- c("incomplete", "cancelled")
  x$finished_at[1] <- NA
  x$human_intervention[1] <- NA
  x$llm_calls <- NA
  x$human_minutes[1:4] <- NA
  x$retry_count[1:2] <- NA
  m <- execution_summary(x)
  expect_equal(m$completion_rate[1], 0.25)
  expect_equal(m$elapsed_minutes_n[1], 3)
  expect_equal(m$intervention_rate[1], 2/3)
  expect_equal(m$retry_rate[1], 0.5)
  expect_true(all(is.na(m$mean_llm_calls)))
  expect_equal(m$llm_calls_n, c(0, 0))
  delta <- compare_automation(x, "v1", "v2")
  expect_equal(delta$before_n, c(4, 3, 0, 3, 0, 2, 2))
  expect_true(is.na(delta$change[delta$metric == "mean_human_minutes"]))
})

test_that("node visits never inflate run observations", {
  run <- create_execution_record("r", "project", "v", "completed")
  a <- b <- run
  a$node_id <- "a"
  b$node_id <- "b"
  x <- list(run, a, b)
  expect_equal(execution_summary(x)$observations, 1)
  expect_equal(execution_summary(x, "node")$node_id, c("a", "b"))
  expect_error(execution_summary(list(a, b)), "selected level")
  expect_error(execution_summary(run, "node"), "selected level")
  expect_error(as_execution_data_frame(c(x, list(a))), "Duplicate")
  expect_equal(nrow(as_execution_data_frame(list())), 0)
})

test_that("invalid execution records fail before analysis", {
  make <- function(...) create_execution_record("r", "w", "v", "completed", ...)
  expect_error(make(human_intervention = FALSE, human_minutes = 1), "contradict")
  expect_error(make(human_intervention = 1), "human_intervention")
  expect_error(make(llm_calls = 1.2), "llm_calls")
  expect_error(make(retry_count = -1), "retry_count")
  expect_error(make(human_minutes = Inf), "human_minutes")
  expect_error(make(node_id = ""), "node_id")
  expect_error(make(started_at = "2026-01-01T08:00:00Z",
                    finished_at = "2026-01-01T08:00:00+01:00"), "precedes")
  expect_error(as_execution_data_frame(list(run_id = "r")), "workflow_id")
  expect_error(create_execution_record("r", "w", "v", "running"), "execution_status")
  expect_error(read_execution_records(tempfile()), "does not exist")
})

test_that("JSONL and RDS preserve values and reject duplicate appends", {
  a <- create_execution_record("r", "w", "v", "completed",
    started_at = "2026-03-01T00:00:00.1+08:00", finished_at = "2026-02-28T16:30:00.1Z")
  b <- a
  b$run_id <- "two"
  b$human_minutes <- 0.123456
  for (suffix in c(".jsonl", ".rds")) {
    path <- tempfile(fileext = suffix)
    append_execution_record(a, path)
    if (suffix == ".jsonl") {
      first_line <- readLines(path)
      cat(first_line, file = path)
    }
    append_execution_record(b, path)
    expect_error(append_execution_record(a, path), "Duplicate")
    rows <- read_execution_records(path)
    expect_equal(rows$elapsed_minutes, c(30, 30))
    expect_identical(rows$started_at[1], a$started_at)
    expect_identical(as_execution_data_frame(rows)$started_at, rows$started_at)
    expect_equal(rows$human_minutes, c(NA, 0.123456))
    expect_equal(rows$run_id, c("r", "two"))
    expect_equal(attr(rows$started_at, "tzone"), "UTC")
  }
})
