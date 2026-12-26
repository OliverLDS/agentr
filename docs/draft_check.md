# Did fewer interruptions save human time?

Run the [integrated vignette](../vignettes/draft-check.Rmd) with
`vignette("draft-check", package = "agentr")` in an installation with
vignettes. The [example script](../inst/examples/draft_check_analysis.R)
also works without installing vignettes. It uses only synthetic package
fixtures and calls no external services.

## Reproduce

```r
library(agentr)
source(system.file("examples", "draft_check_analysis.R", package = "agentr",
                   mustWork = TRUE))
out <- tempfile("draft-check-")
case <- draft_check_analysis(out)
case$overview
list.files(out)
rule <- load_knowledge_proposal(file.path(out, "rule.rds"))
rule_evolution(rule)
```

To keep results, replace `tempfile()` with a new path under an existing
directory. The example refuses to overwrite an existing folder.
Pass `include_graph = FALSE` to skip optional igraph analysis.

## What to inspect

| Files | Question |
| --- | --- |
| `v1.html`, `v2.html` | Which branch can reach a human reviewer? Click the check and escalation nodes. |
| `versions.csv`, `roles.csv` | Which node moved from human to LLM ownership? |
| `decisions.csv`, `monthly.csv` | Which judgments occurred at which gate? |
| `rule.rds` | Which prior decisions supported the fictional approval? |
| `runs.csv` | Which run has two decisions, and how much time did it consume? |
| `overview.csv`, `comparison.csv` | How do the observed denominators and measures differ? |
| `session.txt` | Which package and R versions generated the results? |
| `topology.csv`, `centrality.csv` | Optional: did the position of the check change? |

The eleven core files, plus two optional graph tables, are separate from
the [article-structure example](workflow_analysis.md). The eight-run log is
shared with [execution analysis](execution_analysis.md); it is not a second
independent sample.

## Expected results

| Unit | v1 | v2 |
| --- | ---: | ---: |
| Design actions | 3 | 4 |
| Human gates | 1 | 1 |
| Recorded decisions | 3 | 2 |
| Runs with a human intervention | 3 of 4 | 1 of 4 |
| Completed runs | 3 of 4 | 4 of 4 |
| Total person-minutes | 12 | 16 |
| Mean person-minutes per run | 3 | 4 |

The gate moves from `check` to `escalate`. The example links the
`verify_units` rule to d1 and d2 from v1 only. The scripted proposal history
represents fictional human judgment, not a rule inferred or approved by R.
The rule predates v2. Both v2 decisions concern run3. Counting them as
two separate interventions or adding the run's minutes twice gives the
wrong answer.

## Evidence contract

Each [decision](../inst/extdata/execution/decisions.jsonl) carries
`workflow_id`, `workflow_version` and `run_id` in its existing context.
These identify one [run](../inst/extdata/execution/runs.jsonl); run IDs alone
repeat across versions. The script verifies the version active at run start,
the gate in that design, the trace timestamp within the run, and agreement
between observed intervention flags and trace coverage. It counts records
within runs before calculating workload, retaining runs without decisions.

These checks assume complete logs for this fixture. They are not general
requirements on real agents: unplanned interventions and missing traces
can occur. Establish coverage and comparable observation windows before
drawing conclusions. Eight fictional attempts cannot establish a causal
effect, estimate deployment performance, or show that a rule was followed.

The [four input files](../inst/extdata/execution/) are original synthetic
fixtures under the package MIT license (Oliver Zhou, 2025). Retain the
copyright and permission notice when redistributing substantial portions.
