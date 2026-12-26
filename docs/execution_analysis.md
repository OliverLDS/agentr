# Measure observed automation

A workflow describes **where review is required**. A decision trace records
**why someone intervened**. To measure **how often** people intervene or
**how long** they spend, collect observations from the external system,
including unsuccessful attempts and runs that need no review. agentr
neither launches the task nor automatically instruments it.

For the same eight runs linked to two designs, five decisions and a
reviewed rule, see the [integrated draft-check case](draft_check.md).

## Compare two versions

```r
library(agentr)
path <- system.file("extdata", "execution", "runs.jsonl", package = "agentr",
                    mustWork = TRUE)
runs <- read_execution_records(path)
execution_summary(runs)
compare_automation(runs, before = "v1", after = "v2", workflow_id = "draft_check")
aggregate(human_minutes ~ workflow_version, runs, sum)
```

The [synthetic input](../inst/extdata/execution/runs.jsonl) is an original
MIT-licensed package example. It is independent of the editorial workflow
and the illustrative design pairs. All eight attempts have complete measurements.

| Measure | v1 | v2 |
| --- | ---: | ---: |
| Attempts | 4 | 4 |
| Completion | 75% | 100% |
| Any human intervention | 75% | 25% |
| Total person-minutes | 12 | 16 |
| Mean person-minutes per attempt | 3 | 4 |
| Mean elapsed minutes | 10 | 11 |
| Mean LLM calls | 0 | 1.5 |
| Attempts with retries | 25% | 50% |
| Mean additional attempts | 0.25 | 0.5 |

Three four-minute interventions became one sixteen-minute intervention.
A change of -0.50 in intervention rate means **50 percentage points lower**.
The single failure in v1 still consumed time. Filtering to successful runs
would answer a different question. Never silently discard failed attempts.

## Logging contract

Write one final observation per workflow, version and run, either from the
orchestrator or by adapting an existing log. Keep the same measurement
window and intervention definition across versions. Use JSON objects,
one per line, not a JSON array. A minimal whole-run observation is:

```json
{"workflow_id":"draft_check","workflow_version":"v2","run_id":"r5","execution_status":"completed","human_intervention":false,"human_minutes":0}
```

| Field | Convention |
| --- | --- |
| `workflow_id`, `workflow_version`, `run_id` | Required strings. Use IDs unique within a workflow version, including across machines. |
| `execution_status` | Required: completed, failed, cancelled, or incomplete at the cutoff. Do not append a later status for the same key. |
| `node_id` | Omit for whole runs. For node records use one row per node per run, aggregating repeated visits. |
| `started_at`, `finished_at` | Timestamps with seconds. Include Z or a numeric offset. Unzoned text is UTC. A missing endpoint means unknown elapsed time. |
| `human_intervention` | Boolean: at least one human intervention, not a count of people or decisions. |
| `human_minutes` | Nonnegative active person-minutes. Sum across people, exclude waiting. Can exceed elapsed time. |
| `llm_calls`, `retry_count` | Nonnegative integers. Count calls across attempts. Count retries after the first attempt. |

Use null or omit optional fields for unknowns. Record zero explicitly
when measured. Additional fields are ignored on import. Do not store
private prompts, credentials or reviewer identities in analytical exports.

## Record and inspect a node

```r
step <- create_execution_record(
  "r5", "draft_check", "v2", "completed", node_id = "inspect",
  started_at = "2026-02-05T08:00:00Z", finished_at = "2026-02-05T08:03:00Z",
  human_intervention = FALSE, human_minutes = 0, llm_calls = 1, retry_count = 0
)
log_file <- tempfile(fileext = ".jsonl")
append_execution_record(step, log_file)
execution_summary(read_execution_records(log_file), level = "node")
```

For small single-writer logs, the append helper checks the existing file
for duplicate keys before writing. JSONL timestamps use UTC with microsecond
precision. RDS append uses a list of records. Read only trusted RDS files.
For an existing data frame, use `as_execution_data_frame()` directly.
For large or concurrent logs, let the application own collection and
provide a consistent snapshot to agentr.

## Denominators and limits

- Whole-run summaries and comparisons exclude node records. Node summaries
  count only runs reporting the particular node. Neither level is inferred
  from the other. Never sum overlapping node durations to estimate run time.
- Completion uses all reported observations. Each other metric uses only
  known values for that field. Inspect the corresponding counts, especially
  `before_n` and `after_n`. No known values means NA, not zero.
- Compare only comparable workloads. Changing case difficulty, missing
  telemetry, exposure windows, or reporting rules can explain a difference.
  No causal or statistical significance claim follows from these summaries.
- For rationales and time-ordered decisions, see [longitudinal analysis](longitudinal_analysis.md).
