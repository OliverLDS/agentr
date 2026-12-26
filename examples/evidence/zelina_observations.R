# Private, read-only source adapter. Recorded completions are not an attempt cohort.
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2L || file.exists(args[2])) stop("Supply Zelina root and a new private output directory.")
library(agentr)
stopifnot(as.character(packageVersion("agentr")) == "0.2.16")
state <- file.path(args[1], "tasks", "write_new_blog_article", "state")
window <- function(name, start) {
  con <- file(file.path(state, name), "rt")
  on.exit(close(con))
  # Skip the prefix in bounded chunks without parsing historical decisions.
  left <- start - 1L
  while (left > 0L) {
    n <- min(left, 50L)
    stopifnot(length(readLines(con, n)) == n)
    left <- left - n
  }
  lines <- readLines(con, 30L)
  stopifnot(length(lines) == 30L)
  lines
}
log <- window("article_record_log.tsv", 1258L)
plans <- window("article_structure_plan_log.jsonl", 1298L)
# Never infer numeric types: a trailing zero can be part of a source ID.
records <- strsplit(log, "\t", fixed = TRUE)
stopifnot(all(lengths(records) == 3L))
key <- vapply(records, "[[", "", 2L)
events <- lapply(plans, jsonlite::fromJSON, simplifyVector = FALSE)
field <- function(name) vapply(events, function(e) {
  x <- unlist(e[[name]], use.names = FALSE)
  stopifnot(is.character(x), length(x) == 1L, !is.na(x), nzchar(trimws(x)))
  x
}, "")
group <- field("arxiv_id_group")
choice <- field("selected_structure_labels")
stopifnot(all(nzchar(trimws(key))), !anyDuplicated(key), !anyDuplicated(group),
          all(field("decision_trace_version") == "article_structure_v2"))
clock <- function(x) {
  stopifnot(all(grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}[+-][0-9]{4}$", x)))
  t <- as.POSIXct(x, format = "%Y-%m-%dT%H:%M:%S%z", tz = "UTC")
  stopifnot(!anyNA(t))
  t
}
finished <- clock(vapply(records, "[[", "", 1L))
planned <- clock(field("recorded_at"))
link <- match(key, group)
gap <- as.numeric(difftime(finished, planned[link], units = "secs"))
stopifnot(all(gap[!is.na(gap)] >= 0), any(!is.na(link)))

# Only export ordinal IDs and relative times. No texts, source keys or filenames.
origin <- min(finished, planned)
relative <- function(t) as.numeric(difftime(t, origin, units = "secs"))
ids <- sprintf("p%02d", seq_along(group))
decisions <- data.frame(plan_id = ids, at_seconds = relative(planned),
                        actor = "LLM", choice_id = match(choice, unique(choice)))
runs <- lapply(seq_along(key), function(i) {
  create_execution_record(sprintf("c%02d", i), "article_completion", "unknown", "completed")
})
rows <- as_execution_data_frame(runs)
rows$at_seconds <- relative(finished)
rows$plan_id <- ids[link]
rows$plan_to_log_seconds <- gap
summary <- execution_summary(runs)
stopifnot(summary$intervention_n == 0L, summary$human_minutes_n == 0L,
          summary$elapsed_minutes_n == 0L)
evidence <- data.frame(completions = length(key), plans = length(group),
                       distinct_choices = length(unique(choice)), linked = sum(!is.na(link)),
                       unmatched_completions = sum(is.na(link)), unmatched_plans = sum(!group %in% key),
                       median_seconds = median(gap, na.rm = TRUE),
                       min_seconds = min(gap, na.rm = TRUE), max_seconds = max(gap, na.rm = TRUE),
                       intervention_n = summary$intervention_n, human_minutes_n = summary$human_minutes_n)
out <- args[2]
stopifnot(dir.create(out, mode = "0700", recursive = TRUE))
write.csv(rows, file.path(out, "completions.csv"), row.names = FALSE)
write.csv(decisions, file.path(out, "model_decisions.csv"), row.names = FALSE)
write.csv(evidence, file.path(out, "summary.csv"), row.names = FALSE)
capture.output(sessionInfo(), file = file.path(out, "session.txt"))
print(evidence)
