topology_fixture <- function() {
  ids <- c("start", "10", "2", "end", "alone")
  nodes <- do.call(rbind, lapply(ids, function(id) workflow_node(id, id)))
  edges <- rbind(workflow_edge("start", "2"), workflow_edge("start", "10"),
                 workflow_edge("10", "end"), workflow_edge("2", "end"),
                 workflow_edge("start", "10", "alternate"))
  new_workflow_spec(nodes, edges)
}

test_that("directed diamonds have a split and join but no directed cycle", {
  skip_if_not_installed("igraph")
  x <- topology_fixture()
  m <- workflow_complexity(x)
  expect_equal(m$nodes, 5)
  expect_equal(m$edges, 4)
  expect_equal(m$density, 0.2)
  expect_equal(m$splits, 1)
  expect_equal(m$joins, 1)
  expect_equal(m$isolates, 1)
  expect_equal(m$sources, 2)
  expect_equal(m$sinks, 2)
  expect_equal(m$weak_components, 2)
  expect_equal(m$strong_components, 5)
  expect_equal(m$cyclic_components, 0)
  expect_equal(m$cycle_rank, 1)
  roles <- workflow_centrality(x)
  expect_equal(roles$id, x$nodes$id)
  expect_equal(roles$in_degree, c(0, 1, 1, 2, 0))
  expect_equal(roles$out_degree, c(2, 1, 1, 0, 0))
  expect_equal(roles$betweenness, c(0, 0.5, 0.5, 0, 0))
  expect_equal(nrow(x$edges), 5L)
})

test_that("paths follow direction and break ties by node order", {
  skip_if_not_installed("igraph")
  x <- topology_fixture()
  route <- workflow_paths(x, "start", "end")
  expect_equal(route$path[[1]], c("start", "10", "end"))
  expect_equal(route$hops, 2)
  reverse <- workflow_paths(x, "end", "start")
  expect_false(reverse$reachable)
  expect_equal(reverse$hops, Inf)
  expect_identical(reverse$path[[1]], character())
  expect_equal(workflow_paths(x, "alone", "alone")$hops, 0)
  expect_error(workflow_paths(x, "other", "end"), "scope")
})

test_that("retries and directed cycles are measured separately", {
  skip_if_not_installed("igraph")
  old <- topology_fixture()
  x <- old
  x$edges <- rbind(x$edges, workflow_edge("end", "start"),
                   workflow_edge("alone", "alone", "retry"),
                   workflow_edge("alone", "alone", "repeat"),
                   workflow_edge("10", "10", "retry"))
  m <- workflow_complexity(x)
  expect_equal(m$cyclic_components, 2)
  expect_equal(m$self_loops, 2)
  expect_equal(m$strong_components, 2)
  expect_equal(m$cycle_rank, 2)
  expect_equal(workflow_paths(x, "end", "10")$path[[1]], c("end", "start", "10"))
  delta <- compare_workflow_complexity(old, x)
  expect_equal(delta$change[delta$metric == "edges"], 1)
  expect_equal(delta$change[delta$metric == "density"], 0.05)
})

test_that("resources are opt-in and never bypassed", {
  skip_if_not_installed("igraph")
  file <- workflow_node("file", "File", node_kind = "file")
  x <- new_workflow_spec(rbind(workflow_node("a", "A"), file,
                               workflow_node("s", "Status", node_kind = "status")),
                         rbind(workflow_edge("a", "file"), workflow_edge("file", "s")))
  expect_equal(workflow_complexity(x)$nodes, 2)
  expect_false(workflow_paths(x, "a", "s")$reachable)
  expect_equal(workflow_paths(x, "a", "s", "all")$hops, 2)
  expect_equal(workflow_centrality(x, "all")$betweenness, c(0, 1, 0))
  expect_error(workflow_paths(x, "file", "s"), "scope")
  only <- new_workflow_spec(file)
  expect_equal(workflow_complexity(only)$nodes, 0)
  expect_equal(workflow_complexity(only, "all")$density, 0)
  expect_equal(nrow(workflow_centrality(only)), 0)
  x$edges$from[1] <- ""
  expect_error(workflow_complexity(x), "nonempty")
})
