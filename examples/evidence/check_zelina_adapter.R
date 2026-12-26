# Run from evidence/ with agentr 0.2.16. No private data required.
root <- tempfile("sample-")
state <- file.path(root, "tasks", "write_new_blog_article", "state")
stopifnot(dir.create(state, recursive = TRUE))
keys <- sprintf("1234.%05d", 1:30)
logs <- paste("2026-12-23T09:05:00+0800", keys, "fixture", sep = "\t")
writeLines(c(rep("skip", 1257), logs), file.path(state, "article_record_log.tsv"))
plans <- vapply(rev(keys), function(key) {
  jsonlite::toJSON(list(arxiv_id_group = key, selected_structure_labels = "test",
    recorded_at = "2026-12-23T01:00:00+0000", decision_trace_version = "article_structure_v2"),
    auto_unbox = TRUE)
}, "")
run <- function(plan_rows, expect_error = FALSE) {
  writeLines(c(rep("skip", 1297), plan_rows), file.path(state, "article_structure_plan_log.jsonl"))
  out <- tempfile(tmpdir = root)
  result <- system2(file.path(R.home("bin"), "Rscript"),
                    c("--vanilla", "zelina_observations.R", shQuote(root), shQuote(out)),
                    stdout = FALSE, stderr = FALSE)
  if (expect_error) return(stopifnot(result != 0, !dir.exists(out)))
  stopifnot(result == 0)
  read.csv(file.path(out, "completions.csv"))
}
rows <- run(plans)
stopifnot(identical(rows$plan_id, sprintf("p%02d", 30:1)),
          all(rows$plan_to_log_seconds == 300), all(is.na(rows$human_intervention)))
partial <- run(sub(keys[1], "another", plans, fixed = TRUE))
stopifnot(sum(is.na(partial$plan_id)) == 1L)
run(c(plans[-1], plans[2]), TRUE)
run(sub("01:00:00", "02:00:00", plans), TRUE)
