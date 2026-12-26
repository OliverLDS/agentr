# agentr 0.2.10: evidence handoff, 2026-12-26

The manuscript repository owns prose, interpretation, citations and submission.
This is a companion to [tag v0.2.10](https://github.com/OliverLDS/agentr/tree/v0.2.10),
commit `6f2a4823e0d98e9470e91dbea68c2341cce3d566`. The companion audit is
not part of the tagged archive. The exact delivered source archive has SHA-256
`7ad4389929e5936fafa84c9892a5360e3baa3299dc7315a444174792500027e4`.
Rebuilds can differ in timestamps and rendered content.

## Verification from the delivered directory

Use R with Imports and Suggests installed, Pandoc and a working TeX installation.
Use a fresh copy of the bundle. The commands below create new results locally.
The source archive contains the vignette at `vignettes/editorial-review.Rmd`.

```sh
shasum -a 256 -c SHA256SUMS
R CMD check agentr_0.2.10.tar.gz
R_LIBS=agentr.Rcheck Rscript --vanilla -e 'library(agentr); stopifnot(as.character(packageVersion("agentr")) == "0.2.10"); source(system.file("doc/editorial-review.R", package="agentr", mustWork=TRUE)); stopifnot(report$agreement == 0.75); replica <- editorial_analysis("replay"); print(replica$history)'
(cd evidence && Rscript --vanilla analyze_pairs.R ../paired-replay)
```

Inspect the checked vignette HTML in `agentr.Rcheck/agentr/doc/`.
Compare values, not binary equality of regenerated files: timestamps,
R session information and PDF metadata vary. The manifest verifies the
delivered bytes. The ordinary check log is `00check.log` (status OK).
`as-cran.log` records one note about unverifiable current time, with no
errors or warnings. Both checks included the PDF manual. The two tests
requiring source documentation passed separately in the checkout.
[Release CI](https://github.com/OliverLDS/agentr/actions/runs/51886273890)
passed on four jobs. Paths in the inventory and workflow guide refer to the
package checkout. The application and paired evidence scripts are separate
companion files under `evidence/` in the handoff and `examples/evidence/`
in the development checkout.

## Three different kinds of evidence

1. **Synthetic editorial example** (`editorial/`, 11 outputs). Two actions
   become three; the tally moves to a script while release remains a human
   gate. The proposed rule is pending and links to h1 and h3. An independent
   completed-case calculation agrees with ordinary R (3/4). This is not
   model accuracy on a live application. Five original synthetic inputs
   under `inst/extdata/editorial-review/` are covered by the package MIT
   license (Oliver Zhou, 2025); retain the copyright and permission notice.
2. **Application snapshot** (`evidence/application_counts.csv`). Nine of 18
   task specs imported. Vox lacks explicit edges in all nine files; the
   partial role inspection is not a workflow result. See `evidence/README.md`
   for eligibility, checkout identifiers, and limits. No task ran.
3. **Illustrative pairs** (`paired/`). From 46 anonymous pairs, 42 show
   more actions and fewer gate flags. Two show more gates. Report all cases.
   The included counts reproduce the analysis, not source extraction.
   Neither the applications nor these cases measure labor, execution
   frequency, productivity or assistant token savings. There was no
   independent domain expert adjudication of the inferred designs.

Application and case sources are not redistributed. The owner subsequently
cleared the named summaries and derived counts for the v0.2.11 repository.
Do not include
local check logs in a public supplement without inspecting machine paths.

## Availability

[The R Journal](https://journal.r-project.org/submissions.html) requires
CRAN or Bioconductor availability. The [CRAN listing](https://cran.r-project.org/package=agentr)
checked during preparation showed 0.2.8.4, not the analytical release.
Use the pinned archive for replication. Verify availability of 0.2.10 or
a compatible successor before relying on public installation instructions.
