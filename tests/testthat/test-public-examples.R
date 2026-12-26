test_that("each exported object has a public help example", {
  man <- test_path("..", "..", "man")
  skip_if_not(dir.exists(man), "Rd sources are checked in the source tree")
  exports <- getNamespaceExports("agentr")
  covered <- vapply(exports, function(name) {
    path <- file.path(man, paste0(name, ".Rd"))
    file.exists(path) && any(startsWith(readLines(path), "\\examples{"))
  }, logical(1))
  expect_equal(exports[!covered], character())
})

test_that("a one-node workflow needs no explicit edges", {
  flow <- new_workflow_spec(workflow_node("check", "Check totals"))
  expect_identical(flow$nodes$id, "check")
  expect_identical(nrow(flow$edges), 0L)
  expect_identical(flow$edges$condition, character())
  expect_identical(flow$edges$mutually_exclusive, logical())
  flow$edges <- flow$edges[c("from", "to", "relation", "confidence", "notes")]
  expect_identical(nrow(validate_workflow_spec(flow)$edges), 0L)
})
