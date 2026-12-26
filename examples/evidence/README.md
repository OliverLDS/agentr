# Workflow evidence for agentr

Snapshot: 2026-12-26. The audit used v0.2.10. The scripts and tables
were first published in the v0.2.11 repository, not the installed package.
Both source extractions reproduced the saved tables with v0.2.11 through v0.2.15.
They run no application tasks.

## 1. Application coverage

[application_counts.csv](application_counts.csv) is a read-only compatibility
audit of task-local designs, not a trial of agent performance. We enumerated
`tasks/*/docs/workflow_spec.yaml` only. No child specifications, private
decision logs, runtime caches, or previous design versions were analyzed.
Local checkout HEADs were Xiaowei 241938e, Zelina 25409ee and Vox 365bde0.
These identify repositories, not necessarily versions of untracked inputs.

| Application | Files imported / found | Actions | Human gates | Explicit llm_assisted |
| --- | ---: | ---: | ---: | ---: |
| Xiaowei | 1 / 1 | 14 | 1 | 0 |
| Zelina | 8 / 8 | 104 | 3 | 10 |
| Vox | 0 / 9 | unknown | unknown | unknown |

The nine imported workflows have 118 actions and three resource nodes.
All 121 nodes have explicit Boolean gate flags. Gate and assistance counts
can overlap. Owner labels on all raw nodes are not action-level gate counts.

Vox lists 57 nodes without explicit edge tables. Only one has a gate flag.
Of 57 entries, 27 literally label the owner as script; other entries include
local vocabulary and omissions. The one explicit action has script ownership
and no required human gate. Its automation label
`deterministic_with_optional_llm` is not an agentr status. Only its ID,
label, owner and gate were projected into an isolated action for role inspection.
This is **not** a successful workflow import. No routing, automation status
or missing flags were inferred. Do not compare Vox gate rates with other apps.

## 2. Reproduce the paired analysis

From this directory, in a clean output location, run:

```sh
Rscript --vanilla analyze_pairs.R results
```

Base R reads [design_counts.csv](design_counts.csv). Inspect
`results/totals.csv`, `results/changes.csv` and `results/gate_changes.pdf`.
No private sources are needed to reproduce this stage.

| Top-level measure | Before total | After total | Median paired change |
| --- | ---: | ---: | ---: |
| Actions | 748 | 910 | +3 |
| Edges | 1,074 | 1,464 | +7 |
| Human-gate flags | 714 | 446 | -5 |
| Unspecified owners | 725 | 879 | +3 |

Of 46 paired designs, 42 had more actions and fewer gates. Two had the
same action count and fewer gates; two had more actions and more gates.
An explicitly marked gate is not a measured intervention. Owners are
unspecified for 1,604 of 1,658 actions. Stable node identities were not
established across versions, so neither role transfers nor edge changes
at particular nodes are inferred. Differences may reflect modeling
granularity. These are illustrative scenarios, not longitudinal data,
independent samples of organizations or evidence of productivity gains.

## Source audit for authorized users

The 46 files were all matches for `*/*workflows*.json` under the local
Cognaptus case input directory at the snapshot. The extractor uses sorted
paths for anonymous case IDs, not folder dates as observation dates.
It verifies two distinct stages using workflow IDs (old/new, pre/post or
original/improved), checks for duplicate files, imports both designs and
checks gate flags against the raw Boolean values. It checks paired deltas
against the independent difference of the two summary rows. Cases are
identified by position within this snapshot only.

Run from this directory with the checked package loaded and environment
variables pointing to the three workspace roots and the case input root:

```r
library(agentr)
stopifnot(as.character(packageVersion("agentr")) %in% c("0.2.10", "0.2.11", "0.2.12", "0.2.13", "0.2.14", "0.2.15", "0.2.16"))
source("audit_workspaces.R")
source("extract_pairs.R")
roots <- c(Xiaowei = Sys.getenv("XIAOWEI_ROOT"), Zelina = Sys.getenv("ZELINA_ROOT"),
           Vox = Sys.getenv("VOX_ROOT"))
cases <- Sys.getenv("CASE_ROOT")
stopifnot(all(nzchar(c(roots, cases))))
stopifnot(isTRUE(all.equal(audit_workspaces(roots), read.csv("application_counts.csv"))))
stopifnot(isTRUE(all.equal(extract_pairs(cases), read.csv("design_counts.csv"))))
```

Full extraction requires the original snapshot. Live checkouts can drift.
The owner cleared the named summaries and derived counts for this release.
This does not grant permission to redistribute the private sources.
The synthetic installed
editorial example is separate and does not depend on these sources.

## Private operational follow-up (v0.2.16)

The [handoff](../../docs/paper_handoff_0.2.16.md) describes a separate
observational sample. It is not part of the cleared application design
counts. Do not publish its rows or results without separate clearance.
