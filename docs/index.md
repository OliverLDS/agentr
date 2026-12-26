# agentr Documentation

`agentr` helps humans establish persistent agent workspaces and review
repeatable tasks. Start with an assignment in a coding-assistant session.
When a procedure merits review, use the R helpers to describe its steps,
validate the specification and inspect the design before implementation.

## Start Here

A single workspace can support open-ended assignments and repeatable tasks.

- [Start a new agent workspace](../inst/guides/operating_workspace.md)
- [Adopt agentr in an existing repository](../inst/guides/adopting_workspace.md)
- [Evaluate adoption in Xiaowei and Vox](adoption_trials/README.md)
- [Architecture](agent_architecture.md)
- [Workflow Spec](workflow_spec.md)
- [Integrated case: did fewer interruptions save human time?](draft_check.md)
- [Analyze workflows and reproduce the editorial evidence](workflow_analysis.md)
- [Analyze decisions, rules and workflow versions over time](longitudinal_analysis.md)
- [Measure interventions and workload from external run records](execution_analysis.md)
- [Application coverage and 46 paired designs](../examples/evidence/README.md)
- [v0.2.16 replication and manuscript handoff](paper_handoff_0.2.16.md)
- [MemorySpec](memory_spec.md)
- [KnowledgeSpec Lifecycle](knowledge_spec_lifecycle.md)
- [Graph Representations](graph_representations.md)
- [Spec Formats](spec_formats.md)
- [R Function Examples](r_function_examples.md)
- [Offline vignette: reviewing article-structure decisions](../vignettes/editorial-review.Rmd)
- [Case selection and public reproduction commands](editorial_case_selection.md)
- [Package capability and evidence inventory](artifact_inventory.csv)

## Review And Lifecycle

- [Design Review Layer](design_review_layer.md)
- [Proposal Lifecycle](proposal_lifecycle.md)
- [Workflow Scaffolder Message Schema](scaffolder_message_schema.md)
- [Memory Message Schema](memory_message_schema.md)
- [Knowledge Message Schemas](knowledge_message_schema.md)
- [Workspace CLI Lifecycle](workspace_cli_lifecycle.md)
- [Coding Assistant Scaffolding](coding_assistant_scaffolding.md)

## Advanced Concepts

- [Task-Family Design](task_family_design.md)
- [Cold vs Hot Runtime](cold_hot_runtime.md)
- [Capability-Autonomy Landscape](capability_autonomy_landscape.md)
- [Function Index](function_index.md)

## Figures And History

- [Conceptual Figures](conceptual_figures.md)
- [Historical Implementation Plans](archive/plans/index.md)

Package-shipped coding-assistant guides live under `inst/guides/`; see
[Coding Assistant Scaffolding](coding_assistant_scaffolding.md) for how those
guides fit with proposal-state scaffolding and Git-backed spec evolution.
