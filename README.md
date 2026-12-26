# agentr

`agentr` helps people inspect and compare agentic workflows in R. Interactive
diagrams show where human review is required. R data frames let an analyst
compare designs and trace proposed rules back to recorded decisions.
Coding assistants can read the same specifications to implement approved changes.

A persistent agent can also operate directly from a human assignment in a
fresh coding-assistant session. Open-ended assignments and repeatable tasks
can share a workspace and its records. Choose the entry path for your project:

- [Start a new agent workspace](https://github.com/OliverLDS/agentr/blob/main/inst/guides/operating_workspace.md) with a minimal `AGENTS.md`.
- [Adopt agentr in an existing repository](https://github.com/OliverLDS/agentr/blob/main/inst/guides/adopting_workspace.md) by mapping its current commands, tasks, and records.

`agentr` is not a provider-specific LLM client, communication backend,
domain-specific agent, or full execution engine. It supplies the spec shapes,
renderers, validators, prompt contracts, and guidance that make agentic systems
reviewable and portable across downstream runtimes.

## Developing a Repeatable Task

The recommended end-to-end path is coding-assistant scaffolding:

```text
existing task code and docs
-> coding assistant reads agentr guidance
-> assistant infers task-local YAML specs
-> agentr renders review HTML and graph views
-> human reviews specs, diagrams, and outputs
-> assistant revises specs or implementation
-> Git records the evolution
```

The [offline analysis example](https://github.com/OliverLDS/agentr/blob/main/docs/workflow_analysis.md)
uses `diff_workflows()` to identify which responsibility moved to a script
and `rule_candidate_summary()` to retrieve the evidence for a proposed rule.
The [companion analysis](https://github.com/OliverLDS/agentr/tree/main/examples/evidence)
shows how to compare multiple designs. Its scripts live in the repository,
not in the installed R package.
With optional `igraph`, [analyze workflow structure](https://github.com/OliverLDS/agentr/blob/main/docs/workflow_spec.md#graph-analysis)
to find splits, joins, cycles and shortest directed routes.
The [longitudinal example](https://github.com/OliverLDS/agentr/blob/main/docs/longitudinal_analysis.md)
shows how to track recorded decisions and approved designs over time
without treating gaps in the log as zero interventions.
With [external run records](https://github.com/OliverLDS/agentr/blob/main/docs/execution_analysis.md),
compare intervention rates and person-minutes across versions. Fewer
interruptions do not necessarily mean less human work.

**Integrated example:** Run `vignette("draft-check", package = "agentr")`
or follow the [offline walkthrough](https://github.com/OliverLDS/agentr/blob/main/docs/draft_check.md).
Two synthetic designs each have one human gate. Why did fewer reviewed
runs still consume more human time?

Start with:

- Run the offline editorial decision-trace example with `vignette("editorial-review", package = "agentr")` in an installation with vignettes.
- [Coding Assistant Scaffolding](https://github.com/OliverLDS/agentr/blob/main/docs/coding_assistant_scaffolding.md)
- [Full-Stack Task Spec Inference Guide](https://github.com/OliverLDS/agentr/blob/main/inst/guides/full_stack_task_spec_inference.md)
- [Workflow-Only Task Spec Inference Guide](https://github.com/OliverLDS/agentr/blob/main/inst/guides/workflow_only_task_spec_inference.md)
- [WorkflowSpec Inference Guide](https://github.com/OliverLDS/agentr/blob/main/inst/guides/spec_inference/workflow_spec.md)
- [MemorySpec Inference Guide](https://github.com/OliverLDS/agentr/blob/main/inst/guides/spec_inference/memory_spec.md)
- [KnowledgeSpec Inference Guide](https://github.com/OliverLDS/agentr/blob/main/inst/guides/spec_inference/knowledge_spec.md)
- [Task Code Construction Guide](https://github.com/OliverLDS/agentr/blob/main/inst/guides/code_construction/task_code_construction.md)
- [Node Script Construction Guide](https://github.com/OliverLDS/agentr/blob/main/inst/guides/code_construction/node_script_construction.md)

## What agentr Standardizes

`agentr` organizes agentic designs around reviewable specs:

- `WorkflowSpec`: procedural structure, nodes, edges, gates, branches, schemas, nested workflows, and implementation hints.
- `MemorySpec`: context, semantic, episodic, and procedural memory schema.
- `KnowledgeSpec`: developer-supplied narrative knowledge, rules, heuristics, exceptions, and optional graph-shaped knowledge.
- `AgentSpec`: approved higher-level design bundle.
- `DesignReviewSpec`: browser-review data bundle with workflow, memory, knowledge, proposals, and feedback schema.
- Proposal states: explicit review loops for workflow, agent, memory, and knowledge.
- Optional node labels: diagnostic color/ontology labels for understanding workflow nodes.

The current built-in node-label ontology uses `RWM`, `PG`, `AE`, `LA`, and
`IAC`, following the five-module vocabulary from [Lamo Castrillo et al.
(2025)][castrillo2025]. These labels are not required for runtime
execution. They are diagnostic annotations for graph coloring, human review,
and capability discussion. Future labeling ontologies can coexist with the same
workflow specs.

[castrillo2025]: https://arxiv.org/abs/2510.09244v1

## Spec Formats

Use the format that matches the boundary:

- YAML is the preferred human-editable source in task folders.
- JSON is for LLM responses, browser feedback, and machine interchange.
- RDS/R6 is for R-native helper objects, proposal state, validation, and cache artifacts.

For a repeatable task, keep the editable workflow in its own folder.
Add memory and knowledge specs when the task uses those resources. Generate
the preview from the specs and record inference uncertainties as needed.

```text
tasks/<task_id>/docs/
  workflow_spec.yaml
  memory_spec.yaml
  knowledge_spec.yaml
  review.html
  inference_notes.md
```

See [Spec Formats](https://github.com/OliverLDS/agentr/blob/main/docs/spec_formats.md).

## Rendering And Review

`agentr` can render:

- workflow graphs with `render_workflow_graphviz()`
- memory-schema graphs with `render_memory_schema_graphviz()`
- schema-shape graphs with `render_schema_shape_graphviz()`
- knowledge graphs with `render_knowledge_graphviz()`
- integrated task review pages with `export_design_review_html()`, `render_task_preview()`, and `render_task_previews()`

See [Design Review Layer](https://github.com/OliverLDS/agentr/blob/main/docs/design_review_layer.md),
[Workflow Spec](https://github.com/OliverLDS/agentr/blob/main/docs/workflow_spec.md),
[MemorySpec](https://github.com/OliverLDS/agentr/blob/main/docs/memory_spec.md), and
[Graph Representations](https://github.com/OliverLDS/agentr/blob/main/docs/graph_representations.md).

## Documentation

The documentation hub is [docs/index.md](https://github.com/OliverLDS/agentr/blob/main/docs/index.md).

Key pages:

- [Architecture](https://github.com/OliverLDS/agentr/blob/main/docs/agent_architecture.md)
- [Workflow Spec](https://github.com/OliverLDS/agentr/blob/main/docs/workflow_spec.md)
- [MemorySpec](https://github.com/OliverLDS/agentr/blob/main/docs/memory_spec.md)
- [KnowledgeSpec Lifecycle](https://github.com/OliverLDS/agentr/blob/main/docs/knowledge_spec_lifecycle.md)
- [Graph Representations](https://github.com/OliverLDS/agentr/blob/main/docs/graph_representations.md)
- [Proposal Lifecycle](https://github.com/OliverLDS/agentr/blob/main/docs/proposal_lifecycle.md)
- [Workspace CLI Lifecycle](https://github.com/OliverLDS/agentr/blob/main/docs/workspace_cli_lifecycle.md)
- [R Function Examples](https://github.com/OliverLDS/agentr/blob/main/docs/r_function_examples.md)
- [Function Index](https://github.com/OliverLDS/agentr/blob/main/docs/function_index.md)

## Installation

```r
remotes::install_github("OliverLDS/agentr", build_vignettes = TRUE)
```

## Minimal R Inspection Example

The full workflow is usually driven by a coding assistant and task-local specs,
but R helpers are useful for inspection:

```r
library(agentr)

fixture <- system.file("extdata", "editorial-review", package = "agentr",
                       mustWork = TRUE)
task <- tempfile("editorial-")
dir.create(file.path(task, "docs"), recursive = TRUE)
stopifnot(file.copy(file.path(fixture, "workflow_spec.yaml"),
                    task_spec_paths(task)$workflow))
validate_task_specs(task, require = "workflow", stop_on_error = TRUE)
render_task_preview(task, out = file.path(task, "review.html"))
```

For more snippets, see [R Function Examples](https://github.com/OliverLDS/agentr/blob/main/docs/r_function_examples.md).
