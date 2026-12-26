# Decisions and designs over time

These offline examples use the installed editorial fixtures. They describe
records, not agent execution. Keep one workflow lineage per analysis and
unique trace IDs within each agent.
For intervention rates and human time, use [external run records](execution_analysis.md)
that include runs without human decisions.

## Which periods have recorded reviews?

```r
library(agentr)
case <- system.file("extdata", "editorial-review", package = "agentr", mustWork = TRUE)
records <- read_decision_traces(file.path(case, "review_history.jsonl"))
timeline <- decision_timeline(records, "day")
timeline[, c("period", "trace_id", "human_decision")]
intervention_trend(timeline, "day")
intervention_trend(timeline[c(1, 3), ], "day")
```

The complete history has one decision each day from February 1 to 3.
Removing February 2 makes the February 3 change unknown, not zero.
`previous_period` still points to February 1. Counts are per agent and
node. They are not rates: without run counts or measured durations they
cannot demonstrate workload reductions. Candidate flags are not approvals.

A recovery prompt may record a choice without asking why. From 0.2.16,
leave the rationale absent or null; the decision still
counts, and its rationale is NA in R. Do not infer a reason from the outcome.
Join decisions to runs by workflow ID, version and run ID from context,
counting each run once. Interpret intervention rates only for the observed
prompt, not for all human work. Unknown person-minutes are not zero.

Day, Monday-based week, month (default) and year boundaries use UTC.
Text timestamps need seconds; fractions and offsets such as Z, +0800
and +08:00 are supported. Zone-free text is interpreted as UTC.
Older JSONL writers could emit local times without offsets. For those
files, convert timestamps using the actual source timezone before grouping.
For example, **only** for a known zone-free Manila log:

```r
# rows <- as_decision_data_frame(old_records)
# rows$timestamp <- as.POSIXct(rows$timestamp, format = "%Y-%m-%d %H:%M:%OS",
#                              tz = "Asia/Manila")
# decision_timeline(rows)
```

Do not guess an unknown zone. Native R date-times in newly appended
decision JSONL records are written in UTC. Input order breaks timestamp ties.

## Did discussion lead to a decision?

```r
start <- as.POSIXct("2026-02-04 09:00:00", tz = "UTC")
p <- KnowledgeProposal$new(
  list(id = "completed_only", type = "rule",
       raw_statement = "Exclude drafts from public totals.",
       normalized_statement = "Count completed articles only."),
  metadata = list(source_trace_ids = c("h1", "h3")), created_at = start)
p$discuss("What about withdrawn articles?", timestamp = start + 60)
p$transition("rejected", note = "Clarify scope.", timestamp = start + 120)
rule_evolution(p)[, c("timestamp", "event", "status", "current_status")]
```

This fictional review is separate from the pending proposal in the
vignette. Only explicit transitions populate `status`. The snapshot's
`current_status` is rejected even on the creation row. The function also
accepts a KnowledgeProposalState and filters out non-rule items. It cannot
recover overwritten wording or events missing from the stored history.

## Which design was approved?

```r
before <- load_workflow_spec_yaml(file.path(case, "manual.yaml"))
after <- load_workflow_spec_yaml(file.path(case, "workflow_spec.yaml"))
versions <- workflow_evolution(list(manual = before, revised = after),
                               as.Date(c("2026-01-01", "2026-02-01")))
versions[, c("version", "actions", "human_gates", "gate_change")]
```

These dates are hypothetical. Named snapshots are ordered by supplied
timestamps, not by name. For an existing WorkflowProposalState, use
`workflow_evolution(state)` instead. It uses approved proposals only,
requires valid approval dates and does not invent a baseline from the
current workflow. Use `diff_workflows()` to investigate node-level changes
when IDs are stable.
