# Choosing the offline R example

Zelina's exhibition supplies a reproducible baseline. From a clean checkout
of [the public snapshot](https://github.com/OliverLDS/article-structure-decision-trace-demo/tree/c0acef8cea2d14b5fe44bf646168c1c2c6b7692c),
run the following from its root:

```sh
Rscript --vanilla test_demo.R
Rscript --vanilla run_demo.R
```

At this revision the assertions passed, the chronological split was 18/6,
and five of six synthetic holdout predictions agreed with the recorded label.
Four crossed the illustrative local-action threshold; three of those four
matched. These commands run offline with nnet installed. The dated
operational aggregates use different inputs; the public snapshot omits the
private records needed to regenerate them.

We selected the editorial case because it has a public teaching example
and a concrete review question: which rows and outputs did the human allow
into the exhibition? The [package vignette](../vignettes/editorial-review.Rmd)
uses an original example decision to demonstrate agentr's workflow and trace
APIs. The upstream classifier and its accuracy are independent of agentr.

The Vox inflation-release preview remains a candidate for illustrating
cross-package analysis. Its documented procedure reads a local vintage-data
cache and depends on compatible investdatar configuration and investlabr
APIs. A reproducible public version would first need a distributable vintage
fixture and a tested package setup. We did not run the Vox pipeline for this
selection.
