# Run with the checked installation from the handoff root.
library(agentr)
stopifnot(as.character(packageVersion("agentr")) == "0.2.16")
# A recorded choice is evidence of a response, not evidence of its reason.
reply <- create_decision_trace("test", "editor", "recovery",
                               human_decision = "declined_completion",
                               reusable_rule_candidate = FALSE)
stopifnot(is.na(as_decision_data_frame(reply)$rationale),
          decision_summary(reply)$decisions == 1L)
source(system.file("examples", "editorial_analysis.R", package = "agentr", mustWork = TRUE))
source(system.file("examples", "draft_check_analysis.R", package = "agentr", mustWork = TRUE))
editor <- editorial_analysis("editorial")
stopifnot(length(list.files("editorial")) == 11L,
          setequal(editor$proposal$metadata$source_trace_ids, c("h1", "h3")))
graph <- requireNamespace("igraph", quietly = TRUE)
case <- draft_check_analysis("draft", include_graph = graph)
x <- case$overview
stopifnot(length(list.files("draft")) == if (graph) 13L else 11L,
          identical(x$version, c("v1", "v2")),
          all(x$decision_records == c(3, 2)), all(x$observations == 4),
          all(x$completed == c(3, 4)), all(x$intervention_rate == c(.75, .25)),
          all(x$mean_human_minutes == c(3, 4)))
print(x)
