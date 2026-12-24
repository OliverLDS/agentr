# Package evidence for the agentr introduction

Release [v0.2.8.6](https://github.com/OliverLDS/agentr/tree/v0.2.8.6)
contains the executable comparison in `vignettes/editorial-review.Rmd`.
The manuscript team controls interpretation, manuscript prose and submission.

## Reproduce from the handoff directory

Use R with the package's Imports and Suggests installed, Pandoc for knitting,
and a LaTeX engine for the PDF manual. From the directory containing the
delivered source archive:

```sh
shasum -a 256 -c SHA256SUMS
R CMD check agentr_0.2.8.6.tar.gz
R_LIBS=agentr.Rcheck Rscript --vanilla -e 'stopifnot(as.character(packageVersion("agentr")) == "0.2.8.6"); library(agentr); example(discover_task_specs); source(system.file("doc/editorial-review.R", package="agentr", mustWork=TRUE), echo=TRUE)'
```

The check installs the package in its check directory, runs examples and
tests, checks help and runs and rebuilds the vignette. The tested archive
also includes the knitted HTML; open `agentr.Rcheck/agentr/doc/editorial-review.html`.
For a regular installation use `vignette("editorial-review", package="agentr")`.

Verified on macOS x86_64, R 4.2.3: full `R CMD check` status OK, including
help, runnable examples, vignette rebuild and PDF manual. The test suite
reported 806 passes and one source-only documentation check skipped in the
archive; that check passed separately in the checkout. The installed
vignette script also reproduced 0.75 in a fresh R process. The archive
SHA-256 is `314777649c686b15de3716785e6b16b103c2553c86db1e4e35943db4cebc151d`.

## Inputs and expected results

All three files under `inst/extdata/editorial-review/` are original
synthetic package fixtures covered by agentr's MIT license (copyright
Oliver Zhou, 2025). Retain the copyright and MIT permission notice when
redistributing copies or substantial portions.

| Input | What a reader can verify |
| --- | --- |
| workflow_spec.yaml | Three nodes, two edges, one human review gate named release. |
| decisions.jsonl | One fictional decision tied to release: share counts for completed cases only. |
| choices.csv | Five cases, four completed, three matching predictions among those four. Both the plain-R script and the reviewed analysis give 0.75. |

The upstream [Zelina exhibition](https://github.com/OliverLDS/article-structure-decision-trace-demo/tree/c0acef8cea2d14b5fe44bf646168c1c2c6b7692c)
is separate evidence. See the [case selection record](https://github.com/OliverLDS/agentr/blob/v0.2.8.6/docs/editorial_case_selection.md)
for its clean-checkout reproduction. Its six-case synthetic holdout gave
five label matches. Its private operational logs and upstream assets are
outside this handoff and its redistribution grant.

The vignette demonstrates retrieval of a human rationale by workflow node
and equality of the numerical summaries. It supplies no comparative timing,
article-quality measure or executed targets benchmark. The targets dependency
example is a design illustration. The two [adoption trials](https://github.com/OliverLDS/agentr/blob/v0.2.8.6/docs/adoption_trials/README.md)
assess read-only navigation on specific tasks.

## Journal availability

On 2026-12-24 the [CRAN source index](https://cran.r-project.org/src/contrib/PACKAGES.gz)
listed agentr 0.2.8.4. The Bioconductor release software index had no agentr
entry. CRAN availability satisfies the repository-listing condition in
[The R Journal submission guidelines](https://journal.r-project.org/submissions.html).
The paper vignette requires this later Git release. Recheck the public
version at submission and identify the version actually used in the paper.
