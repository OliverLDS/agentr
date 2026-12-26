## Update from agentr 0.2.8.4 to 0.2.16

This update adds workflow and decision analysis, an offline editorial
vignette with synthetic data, and workspace and review improvements.
Graph analysis uses the optional igraph package. Longitudinal helpers
summarize recorded decisions and proposal histories without running tasks.
Execution analysis compares intervention rates and human time using
externally recorded observations, illustrated by eight synthetic runs.
The draft-check vignette links two workflow designs and five recorded
decisions to those eight runs, with or without optional graph analysis.
Decision traces retain recorded choices even when no rationale was collected.
The examples require no live model, credentials or application checkout.

## Checks for 0.2.16

- Local macOS x86_64, R 4.2.3, 2026-12-26: R CMD check agentr_0.2.16.tar.gz
  returned Status: OK, including examples, tests, both vignettes and PDF manual.
  The CRAN repository index was unreachable during the dependency check.
- R CMD check --as-cran on the same archive: 0 errors, 0 warnings, 1 note.
  The future file timestamp check reported "unable to verify current time".
  It did not identify a future-dated file.

## Previous checks for 0.2.10 only

- Local macOS x86_64, R 4.2.3, 2026-12-26, source archive agentr_0.2.10.tar.gz.
- R CMD check: 0 errors, 0 warnings, 0 notes. Includes the PDF manual.
- R CMD check --as-cran (headless): 0 errors, 0 warnings, 1 note:
  checking for future file timestamps: "unable to verify current time".
  The check could not verify the clock; it did not identify a future-dated file.
- GitHub Actions R CMD check --no-manual --as-cran passed on macOS,
  Windows and Ubuntu R-release and Ubuntu R-devel for the tagged commit:
  https://github.com/OliverLDS/agentr/actions/runs/51886273890

Two tests that inspect source-only documentation skip in the archive.
Both passed separately in the checkout.
