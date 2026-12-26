# Analyze a workflow redesign in R

Which decision moved to a script, and which stayed with the editor?
A count alone cannot answer that question. This example pairs review diagrams
with a table of responsibilities and a record of the editor's reasoning.

## Reproduce the example

Use a clean [v0.2.16 checkout](https://github.com/OliverLDS/agentr/tree/v0.2.16)
to reproduce the extended [example](../inst/examples/editorial_analysis.R).
Record the Git revision and the checksum of the archive you build.
Build with Imports, Suggests and Pandoc available. Use a fresh build directory
if retaining previous checks.

```sh
git rev-parse HEAD
R CMD build .
archive="agentr_0.2.16.tar.gz"
shasum -a 256 "$archive"
R CMD check --no-manual "$archive"
```

In a fresh R session from the build directory, use the checked installation:

```r
.libPaths(c(normalizePath("agentr.Rcheck"), .libPaths()))
library(agentr)
stopifnot(as.character(packageVersion("agentr")) == "0.2.16")
source(system.file("examples", "editorial_analysis.R", package = "agentr",
                   mustWork = TRUE))
out <- tempfile("editorial-results-")
result <- editorial_analysis(out)
print(out)
subset(result$counts, change != 0)
subset(result$roles, owner_transferred, c(id, owner_before, owner_after))
with(result$decisions, table(workflow_node_id, human_decision))
result$proposal$metadata$source_trace_ids
```

For persistent exports, replace `tempfile()` with a **new** directory path
under an existing parent. The example refuses to reuse an existing directory.
The [vignette](../vignettes/editorial-review.Rmd) also runs offline:
`vignette("editorial-review", package = "agentr")`.
Its optional [graph analysis](workflow_spec.md#graph-analysis) uses `igraph`
to compare the original workflow with a hypothetical retry loop. It does
not change the HTML renderer or the exported review files.

For calendar summaries, gaps in decision logs and dated design comparisons,
see [longitudinal analysis](longitudinal_analysis.md).

## Five questions using ordinary R tables

Run after the example above. No application repository or model is needed.

```r
fixtures <- system.file("extdata", "editorial-review", package = "agentr")
old <- load_workflow_spec_yaml(file.path(fixtures, "manual.yaml"))
new <- load_workflow_spec_yaml(file.path(fixtures, "workflow_spec.yaml"))
records <- read_decision_traces(file.path(fixtures, "review_history.jsonl"))

# 1. Which actions still require review?
subset(workflow_responsibility(new), human_required, c(id, owner, rule_spec))

# 2. Which steps changed? Filter on TRUE to exclude unknown transfers.
changes <- diff_workflows(old, new)
subset(changes, change != "unchanged", c(id, change, owner_transferred))

# 3. Where were repeated decisions recorded?
subset(decision_summary(records), repeated)

# 4. What did the reviewer actually say about the recurring candidate?
candidates <- rule_candidate_summary(records)
ids <- candidates$source_trace_ids[[1]]
subset(as_decision_data_frame(records), trace_id %in% ids, c(trace_id, rationale))

# 5. Compare counts without assuming the same node IDs across tasks.
audit <- new_workflow_spec(workflow_node("verify", "Verify totals", owner = "human"),
                           task = "Check an invoice")
designs <- summarize_workflows(list(manual = old, revised = new, audit = audit),
                               domains = c("editorial", "editorial", "billing"))
designs[, c("workflow_id", "domain", "actions", "human_gates")]
```

The first two designs describe the same assignment; the invoice is a
separate toy task. Differences here are not estimates of domain effects.
Keep trace IDs unique per agent and analyze unrelated workflows with reused
node IDs separately. Counts of recorded decisions are not intervention rates.
Rule candidates require a positive flag and an explicit tag. The default
threshold is two distinct records per agent and tag. Review the underlying
rationales for disagreement, missing context and exceptions.

## Check the evidence

| Output | Expected observation |
| --- | --- |
| `manual.html`, `revised.html` | Click the tally and release nodes. Only release retains a human gate in the revised design. |
| `counts.csv` | Nodes 2 to 3, edges 1 to 2, human gates 2 to 1. Change is after minus before. |
| `roles.csv` | Capture is new. Summarize changes from human to script. Release remains human. |
| `designs.csv` | One row per editorial design, with counts and domain. |
| `responsibilities.csv` | Two script-owned actions and one human-owned release step. |
| `history.csv` | Three release decisions, two flagged for rule consideration. |
| `candidates.rds` | Read with `readRDS()`. One recurring tag with source IDs h1 and h3. |
| `decisions.csv` | Three fictional release reviews: Hold, Share, Hold. A selected subset of fields, not a full trace archive. |
| `candidate.rds` | Read with `load_knowledge_proposal()`. Pending, based on h1 and h3. The editor still needs to evaluate exceptions. |
| `session.txt` | Installed package version and R session information. |

The vignette separately replays a **label-only** revision with no change
in counts. It uses a different decision file to explain the completed-case
restriction: three matches among four completed cases (75%). The three
history records are not three more cases in that calculation.

## Interpretation

- `workflow_summary()` counts one design level. It does not execute nodes
  or expand children. Gate counts reflect stored flags, including constructor
  defaults. An explicit missing flag is not evidence of automation.
- `compare_workflows()` does not assume common node IDs. The example's
  additional full join is appropriate only because shared IDs mean the same
  steps here. A missing row on one side is not an unknown owner on both.
- `as_decision_data_frame()` preserves context and candidate references as
  list columns. The rule is written by hand from tagged evidence. A recurring
  rationale can motivate review, not automatic approval or training use.

These are synthetic design comparisons, not productivity, token-use, model
quality or training results. Git preserves revisions; the linked traces
explain judgments. A dependency manager such as targets could recompute the
counts; it would not supply the human rationale.

## Handoff to agentr_intro

The [five editorial inputs](../inst/extdata/editorial-review/) and
[four draft-check inputs](../inst/extdata/execution/) are original synthetic
fixtures under the package MIT license (Oliver Zhou, 2025). The editorial
vignette's [workload comparison](execution_analysis.md) reuses the same
eight runs as the [integrated case study](draft_check.md), not a second sample. Retain the
copyright and MIT permission notice when redistributing substantial portions.
No application checkout, private log, API key or LLM call is needed.

The package owns the example, tests and expected outputs. The manuscript
repository owns prose, interpretation and submission. For publication, pin
the tested release and archive checksum, retain the session information and
verify public availability of the functions actually used. The
[v0.2.10 handoff](paper_handoff_0.2.10.md) identifies the earlier archive
delivered to the manuscript repository. Its checksum applies only to that build.
