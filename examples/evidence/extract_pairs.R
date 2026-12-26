# Optional private-source step. Returns numeric design counts, not workflow text.
extract_pairs <- function(root) {
  files <- sort(Sys.glob(file.path(root, "*", "*workflows*.json")), method = "radix")
  if (!length(files)) stop("No paired workflow files found.")
  if (anyDuplicated(tools::md5sum(files))) stop("Duplicate source file.")
  extract <- function(i) {
    raw <- jsonlite::read_json(files[i])$workflows
    stopifnot(length(raw) == 2L)
    ids <- vapply(raw, function(x) x$workflow_id, character(1))
    # The improved document case uses the original ID plus an improved suffix.
    before <- grepl("_(pre|old)_", ids) | ids == "case_1_workflow"
    after <- grepl("_(post|new)_|_improved$", ids)
    stopifnot(sum(before) == 1L, sum(after) == 1L, !any(before & after))
    designs <- agentr::article_workflow_specs_from_json(files[i])
    stopifnot(length(designs) == 2L, setequal(names(designs), ids))
    pair <- designs[ids[c(which(before), which(after))]]
    counts <- agentr::summarize_workflows(pair)
    # Guard against implicit human_required defaults and mixed resource kinds.
    for (j in 1:2) {
      input <- raw[[match(names(pair)[j], ids)]]
      flags <- vapply(input$nodes, function(n) n$human_required, logical(1))
      stopifnot(!anyNA(flags), length(flags) == counts$actions[j],
                sum(flags) == counts$human_gates[j], length(input$edges) == counts$edges[j])
    }
    delta <- agentr::compare_workflows(pair[[1]], pair[[2]])
    stopifnot(all(delta$change == unlist(counts[2, delta$metric] - counts[1, delta$metric])))
    data.frame(case = sprintf("C%02d", i), stage = c("before", "after"),
               counts[c("actions", "edges", "human_gates", "owner_unspecified")])
  }
  do.call(rbind, lapply(seq_along(files), extract))
}
