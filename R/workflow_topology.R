# The graph uses vertex positions internally, never labels or numeric-looking IDs.
.workflow_topology <- function(x, scope) {
  if (!requireNamespace("igraph", quietly = TRUE)) {
    stop("Workflow graph analysis requires the optional package 'igraph'.", call. = FALSE)
  }
  if (inherits(x, "Scaffolder")) x <- x$workflow_spec()
  spec <- validate_workflow_spec(x, warn_missing_knowledge = FALSE)
  nodes <- spec$nodes
  edges <- spec$edges
  ids <- c(nodes$id, edges$from, edges$to)
  if (anyNA(ids) || any(!nzchar(trimws(ids)))) {
    stop("Graph analysis requires nonempty node IDs and edge endpoints.", call. = FALSE)
  }
  if (scope == "process") {
    nodes <- nodes[nodes$node_kind %in% c("action", "status"), , drop = FALSE]
  }
  edges <- unique(edges[edges$from %in% nodes$id & edges$to %in% nodes$id,
                        c("from", "to"), drop = FALSE])
  self <- edges$from == edges$to
  graph <- igraph::graph_from_data_frame(edges[!self, , drop = FALSE],
    directed = TRUE, vertices = data.frame(name = as.character(nodes$id)))
  list(graph = graph, nodes = nodes, loops = edges$from[self])
}

#' Measure the directed structure of a workflow
#'
#' Uses the optional igraph package. Analyzes the top level only. Edges
#' point from source to target as supplied, regardless of relation or
#' condition. Parallel edges are collapsed. Self-loops count once per
#' affected node but are excluded from degrees, density and cycle rank.
#'
#' @param x A workflow specification or Scaffolder.
#' @param scope Use actions and status nodes only ("process"), or include
#'   resources ("all"). Excluded nodes are not bypassed by new edges.
#' @return A one-row data frame. Edges count distinct non-self arcs.
#'   Density is edges divided by n*(n-1), or zero for fewer than two nodes.
#'   Sources and sinks have zero in- or out-degree (isolates count as both).
#'   Splits and joins have more than one successor or predecessor.
#'   Weak components ignore direction; strong components require mutual
#'   reachability. Cyclic components count strong components with more than
#'   one node or a self-loop. Cycle rank is edges minus nodes plus weak
#'   components, ignoring direction but retaining opposing arcs separately.
#'   This is not a count of directed loops or executable paths.
#' @examples
#' if (requireNamespace("igraph", quietly = TRUE)) {
#'   flow <- new_workflow_spec()
#'   workflow_complexity(flow)
#' }
#' @export
workflow_complexity <- function(x, scope = c("process", "all")) {
  net <- .workflow_topology(x, match.arg(scope))
  g <- net$graph
  n <- igraph::vcount(g)
  m <- igraph::ecount(g)
  incoming <- igraph::degree(g, mode = "in")
  outgoing <- igraph::degree(g, mode = "out")
  weak <- igraph::components(g, mode = "weak")$no
  strong <- igraph::components(g, mode = "strong")
  cyclic <- strong$csize > 1L
  cyclic[strong$membership[net$nodes$id %in% net$loops]] <- TRUE
  data.frame(
    nodes = n, edges = m, self_loops = length(net$loops),
    density = if (n < 2) 0 else m / (n * (n - 1)),
    sources = sum(incoming == 0), sinks = sum(outgoing == 0),
    isolates = sum(incoming + outgoing == 0),
    splits = sum(outgoing > 1), joins = sum(incoming > 1),
    weak_components = weak, strong_components = strong$no,
    cyclic_components = sum(cyclic), cycle_rank = m - n + weak
  )
}

#' Inspect node centrality in a workflow
#'
#' Uses the optional igraph package and the same unweighted graph as
#' [workflow_complexity()]. A high score does not demonstrate a runtime delay.
#'
#' @inheritParams workflow_complexity
#' @return One row per included node in design order. In- and out-degree
#'   count distinct other neighbors. Betweenness sums the fraction of directed
#'   shortest paths passing through the node for each ordered pair of other
#'   nodes, without normalization. Unreachable pairs contribute zero.
#' @examples
#' if (requireNamespace("igraph", quietly = TRUE)) {
#'   flow <- new_workflow_spec()
#'   workflow_centrality(flow)
#' }
#' @export
workflow_centrality <- function(x, scope = c("process", "all")) {
  net <- .workflow_topology(x, match.arg(scope))
  g <- net$graph
  data.frame(id = net$nodes$id, label = net$nodes$label,
             in_degree = unname(igraph::degree(g, mode = "in")),
             out_degree = unname(igraph::degree(g, mode = "out")),
             betweenness = unname(igraph::betweenness(g, directed = TRUE, normalized = FALSE)),
             row.names = NULL)
}

#' Trace a shortest directed route through a workflow
#'
#' Uses the optional igraph package and the graph of [workflow_complexity()].
#' Returns one route, breaking ties by node order at each step. Does not
#' simulate guards, estimate duration or enumerate all possible paths.
#'
#' @inheritParams workflow_complexity
#' @param from,to Single included node IDs. Equal endpoints give zero hops.
#' @return One row with from, to, reachable, hops and a path list column
#'   of node IDs. Unreachable pairs have infinite hops and an empty path.
#' @examples
#' if (requireNamespace("igraph", quietly = TRUE)) {
#'   flow <- new_workflow_spec(rbind(workflow_node("a", "Start"),
#'     workflow_node("b", "Review")), workflow_edge("a", "b"))
#'   workflow_paths(flow, "a", "b")
#' }
#' @export
workflow_paths <- function(x, from, to, scope = c("process", "all")) {
  net <- .workflow_topology(x, match.arg(scope))
  ids <- as.character(net$nodes$id)
  endpoint <- function(id) {
    if (!is.character(id) || length(id) != 1L || !id %in% ids) {
      stop("Both endpoints must be single node IDs in the selected scope.", call. = FALSE)
    }
    match(id, ids)
  }
  start <- endpoint(from)
  end <- endpoint(to)
  # Reverse distances decrease strictly along the chosen route, even in cycles.
  distance <- as.numeric(igraph::distances(net$graph, v = end, mode = "in"))
  hops <- distance[start]
  path <- character()
  if (is.finite(hops)) {
    route <- integer(hops + 1L)
    route[1] <- start
    for (i in seq_len(hops)) {
      next_ids <- as.integer(igraph::neighbors(net$graph, route[i], mode = "out"))
      route[i + 1L] <- min(next_ids[distance[next_ids] == hops - i])
    }
    path <- ids[route]
  }
  data.frame(from = from, to = to, reachable = is.finite(hops),
             hops = hops, path = I(list(path)))
}

#' Compare workflow graph structure across designs
#'
#' @inheritParams workflow_complexity
#' @param before,after Workflow specifications or Scaffolders.
#' @return One row per [workflow_complexity()] metric with before, after
#'   and change (after minus before). No matching node IDs are needed.
#' @examples
#' if (requireNamespace("igraph", quietly = TRUE)) {
#'   old <- new_workflow_spec()
#'   new <- new_workflow_spec(edges = workflow_edge("task", "task", "retry"))
#'   compare_workflow_complexity(old, new)
#' }
#' @export
compare_workflow_complexity <- function(before, after, scope = c("process", "all")) {
  scope <- match.arg(scope)
  old <- unlist(workflow_complexity(before, scope))
  new <- unlist(workflow_complexity(after, scope))
  data.frame(metric = names(old), before = old, after = new,
             change = new - old, row.names = NULL)
}
