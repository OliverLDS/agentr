# Replication handoff for agentr_intro: 0.2.16

Package: [v0.2.16](https://github.com/OliverLDS/agentr/tree/v0.2.16).
The companion scripts ship in the Git repository, not the R archive.
The manuscript repository owns
interpretation, citations, prose and submission. This supersedes the
0.2.15 handoff for replication; do not combine outputs across releases.

## Offline replay

From a fresh copy of the delivered directory with R, package Imports and
Suggests, Pandoc and TeX available (keep output directories absent):

```sh
shasum -a 256 -c SHA256SUMS
R CMD check agentr_0.2.16.tar.gz
R_LIBS=agentr.Rcheck Rscript --vanilla evidence/replay.R
(cd evidence && Rscript --vanilla analyze_pairs.R ../paired)
(cd evidence && R_LIBS=../agentr.Rcheck Rscript --vanilla check_zelina_adapter.R)
```

The supplied source archive SHA-256 is
`8813cdd41668d86065ce5cda27563b4b8658c21d8e1a2cffa74b869539557d43`.
Compare results with the supplied `reference/` tables, not regenerated HTML, PDF or session metadata byte for
byte. Both vignettes are under `vignettes/` in the source archive and
`agentr.Rcheck/agentr/doc/` after checking. Local R 4.2.3 ordinary check
passed examples, tests, both vignettes and PDF manual; the dependency
index was unreachable in that run. A separate network-enabled
`R CMD check --as-cran` passed dependency checks with zero errors,
zero warnings and one note ("unable to verify current time" in the
timestamp check). This does not certify CRAN acceptance. Verify
public availability of a compatible version before submission.

## Evidence map

| Input and output | Reproduction target | Interpretation |
| --- | --- | --- |
| `editorial-review.Rmd`, `editorial/` | 11 files; agreement 3/4 on complete cases; h1 and h3 support a pending rule | Ordinary R computes the statistic. The package records ownership, review and evidence. A dependency scheduler could rebuild tables but would not supply these decisions. |
| `draft-check.Rmd`, `draft/overview.csv` | Four attempts per version; 3 vs 2 decisions; 3 vs 1 interrupted runs; mean person-minutes 3 vs 4 | Synthetic counterexample, not a measured improvement. The same eight runs appear in the execution guide. Two optional graph tables require igraph. |
| `evidence/design_counts.csv`, `paired/` | 42 of 46 pairs have more actions and fewer gate flags; two have more gates | Illustrative designs. Owners unspecified for 1,604/1,658 actions. No execution or role-transfer inference. |
| `evidence/application_counts.csv` | Xiaowei 1/1, Zelina 8/8 and Vox 0/9 imported | Design compatibility only. Missing explicit edges prevent full Vox import. |

Original fixtures under `inst/extdata/editorial-review/` and
`inst/extdata/execution/` are synthetic, MIT (Oliver Zhou, 2025); retain
copyright and permission notices. Application and paired counts were
cleared for the package repository, not the private inputs. The two
count tables support replay, not independent source verification.
Consult the bundled `artifact_inventory.csv` for scope. Its paths refer to
the package checkout, not this directory.

The adapter test uses temporary synthetic files only. The replay checks
that a decision with no rationale counts once and its reason stays missing.

## Restricted Zelina follow-up

Not needed for public replay. From the bundle with authorized access to
the original local snapshot, set ZELINA_ROOT and run:

```sh
R_LIBS=agentr.Rcheck Rscript --vanilla evidence/zelina_observations.R "$ZELINA_ROOT" "$PRIVATE_OUTPUT"
```

Set PRIVATE_OUTPUT to a new directory outside the paper checkout.
The 2026-12-26 snapshot used the last 30 physical entries in each of two
`tasks/write_new_blog_article/state/` logs: lines 1258-1287 of
`article_record_log.tsv` (including header in numbering) and 1298-1327
of `article_structure_plan_log.jsonl`. These fixed windows tolerate
appends, not rewrites. Local state postdates the checkout HEAD and is
not recoverable from that Git revision alone.

Match exact text source groups, unique within each window, not row
positions. Preserve unmatched entries. Reject duplicates and backwards
times. Without a shared attempt ID the link cannot exclude retries
or prove a unique run. See `run_workflow_new_blog_article.sh`
(`maybe_prompt_manual_completion` and `node_append_workflow_log`) and
`nodes/append_article_structure_plan_json.R`. Both normal and manual
completion use the same log format. One article is not a batch execution.

`completions.csv` describes logged article completions only, not all starts.
`model_decisions.csv` records ordered LLM structure selections with local
choice codes, not human judgments. Join on nonmissing plan IDs. Both use
seconds from the earliest sampled event. `summary.csv` reports coverage
and plan-to-log intervals, **not** total runtime. Unknown workflow version,
human involvement and effort cannot be recovered. Zero known measurements
does not mean zero interventions. Do not report success rates, causal
effects or productivity savings. For those questions collect prospective
attempt IDs, version, start/end, all outcomes, explicit intervention flags,
measured person-minutes and separately attributed human decisions.

No operational rows or statistics are supplied for redistribution. Keep
the new observations private pending separate approval.

## Prospective collection is separate

Zelina commit `c370c08` introduced per-attempt logging. Do not pool those
attempts with historical completions or treat mocked tests as observations.
At a quiet cutoff after 30-50 consecutive attempts, request one consolidated
snapshot including unfinished attempts from the application owner. Do not
concatenate cumulative snapshots. Read it with `read_execution_records()`
and report `execution_summary()` by workflow version, including unknowns.
Use `read_decision_traces()` for recovery replies when available. Match
on workflow ID, version and run ID, not on timestamps. A missing rationale
is NA in 0.2.16; the reply still counts. A reply measures only engagement
with that prompt, not all human work. Person-minutes remain unmeasured.
No prospective results are claimed in this bundle.
