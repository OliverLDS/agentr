# Analyze a workflow redesign in R

Which decision moved to a script, and which stayed with the editor?
A count alone cannot answer that question. This example pairs review diagrams
with a table of responsibilities and a record of the editor's reasoning.

## Reproduce the example

Use a clean [v0.2.9 checkout](https://github.com/OliverLDS/agentr/tree/v0.2.9)
to reproduce [the example](../inst/examples/editorial_analysis.R).
Record the Git revision and the checksum of the archive you build.
Build with Imports, Suggests and
Pandoc available. Use a fresh build directory if retaining previous checks.

```sh
git describe --tags --exact-match HEAD
git rev-parse HEAD
R CMD build .
shasum -a 256 agentr_0.2.9.tar.gz
R CMD check --no-manual agentr_0.2.9.tar.gz
```

In a fresh R session from the build directory, use the checked installation:

```r
.libPaths(c(normalizePath("agentr.Rcheck"), .libPaths()))
library(agentr)
stopifnot(as.character(packageVersion("agentr")) == "0.2.9")
source(system.file("examples", "editorial_analysis.R", package = "agentr",
                   mustWork = TRUE))
out <- tempfile("editorial-results-")
result <- editorial_analysis(out)
print(out)
subset(result$counts, change != 0)
result$roles
with(result$decisions, table(workflow_node_id, human_decision))
result$proposal$metadata$source_trace_ids
```

For persistent exports, replace `tempfile()` with a **new** directory path
under an existing parent. The example refuses to reuse an existing directory.
The [vignette](../vignettes/editorial-review.Rmd) also runs offline:
`vignette("editorial-review", package = "agentr")`.

## Check the evidence

| Output | Expected observation |
| --- | --- |
| `manual.html`, `revised.html` | Click the tally and release nodes. Only release retains a human gate in the revised design. |
| `counts.csv` | Nodes 2 to 3, edges 1 to 2, human gates 2 to 1. Change is after minus before. |
| `roles.csv` | Capture is new. Summarize changes from human to script. Release remains human. |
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

The [five inputs](../inst/extdata/editorial-review/) are original synthetic
fixtures under the package MIT license (Oliver Zhou, 2025). Retain the
copyright and MIT permission notice when redistributing substantial portions.
No application checkout, private log, API key or LLM call is needed.

The package owns the example, tests and expected outputs. The manuscript
repository owns prose, interpretation and submission. For publication, pin
the tested release and archive checksum, retain the session information and
verify public availability of the functions actually used. The
[0.2.8.6 handoff](paper_handoff_0.2.8.6.md) is historical, not verification
of this analysis.
