# agentr Architecture

An [operating workspace](../inst/guides/operating_workspace.md) can start
with just AGENTS.md. An external assistant follows project instructions
and reads relevant records for each assignment. The human decides which
procedures deserve repeatable tasks. The optional layers below support
design and review. Application code owns execution and publication.

For diagram-oriented summaries generated from current package-native renderers,
see [conceptual_figures.md](conceptual_figures.md). Start from the
[documentation index](index.md) for the public guides.

## Layers

### Cognitive layer

Implemented as `CognitiveState`, a structured and evolving state container for:

- beliefs
- knowledge
- goals
- task context
- confidence
- update history

The cognitive layer exposes update hooks without prescribing one domain-specific inference algorithm.

### Affective layer

Implemented as `AffectiveState`, which preserves and cleans up the existing emotion code:

- primary affect dimensions
- time-based decay
- inertia-aware updates
- natural-language summaries

### Scaffolding layer

Implemented as `Scaffolder`, which supports:

- persistent task evaluation artifacts
- optional capability-label recommendation
- workflow node ownership and capability labels
- free-form human/model discussion rounds
- candidate node decomposition and non-linear graph suggestions
- workflow-level review
- node-level review
- first-class node and edge editing
- draft and approved agent-spec state
- workflow proposal preview, approval, and supersession
- draft agent-spec proposal creation, discussion, and approval
- iterative workflow refinement

Internally, `Scaffolder` remains the facade while separating:

- workflow mutation helpers
- proposal lifecycle helpers
- dispatch helpers
- prompt-contract helpers

Public agent-design objects include:

- `AgentSpec`
- `SubsystemSpec` as optional diagnostic node-labeling metadata
- `AgentScaffoldState`
- `IntelligentAgent`

Public workflow proposal lifecycle objects remain:

- `WorkflowProposal`
- `WorkflowProposalState`

The package keeps behavior-shaping specs separate from diagnostic labels:

- workflow, memory, knowledge, state, and interface specs shape the design
- optional node-labeling ontologies, including `RWM`, `PG`, `AE`, `IAC`, and `LA`, support review and visualization

Under the current built-in five-module ontology, `RWM` can be refined into:

- `CognitiveConfig`
- `AffectiveConfig`

### LLM bridge layer

Implemented through scaffolder-message helpers that let an external LLM:

- inspect current task and workflow state through `build_scaffolder_prompt()`
- inspect agent-design state through `build_agent_design_prompt()`
- respond with machine-readable JSON actions
- have those actions validated against allowed scaffolder methods and current workflow references
- translate validated actions into concrete `Scaffolder` method calls
- return a normalized dispatch result for downstream orchestration

The bridge is intentionally constrained: it exposes scaffolding methods, not arbitrary code execution.

The dispatch result contains:

- `applied_actions`
- `workflow_after`
- `human_prompts`
- `errors`

Preview flows can also store proposal records without mutating the live workflow. Proposal lifecycle state is explicit: `pending`, `under_discussion`, `approved`, `superseded`, and `rejected`.

Persisted proposal artifacts and proposal state objects are now part of the supported workflow-review model:

- proposals can be validated independently
- proposals can be saved and loaded outside a live `Scaffolder`
- proposals can be visualized directly as graph-ready data

Agent-design proposals now sit alongside workflow proposals inside the scaffolder design loop:

- workflow proposals preserve candidate workflow structure before approval
- agent-spec proposals preserve candidate agent designs before approval
- linked approval can promote both the workflow and the higher-level agent design together

Memory-schema and knowledge proposals follow proposal lifecycles outside the main `Scaffolder` facade:

- memory proposals preserve candidate `MemorySpec` schemas before approval
- constrained message handlers keep model-suggested changes inspectable before they become active specs

## Agent Output

`AgentSpec` is the top-level design artifact. It contains:

- `task`
- `agent_name`
- `summary`
- `subsystems`
- `workflow`
- `knowledge_spec`
- `memory_spec`
- `state_requirements`
- `state_spec`
- `interfaces`
- `interface_spec`
- `autonomy_spec`
- `autonomy_stage`
- `implementation_targets`
- `metadata`

`KnowledgeSpec` can contain narrative items, optional graph-shaped knowledge, and future vector-reference metadata. `MemorySpec` is the preferred structured schema for context, semantic, episodic, and procedural memory, and it can also carry optional graph-shaped memory. `state_spec` remains available for backward-compatible loose-list state descriptions.

`SubsystemSpec` is not direct runtime logic. It stores optional diagnostic
labels for capability coverage, graph coloring, and review. A valid agent
design can omit subsystem labels entirely.

## Workflow Output

Workflow objects remain outputs of reasoning and scaffolding. They are represented by `agentr_workflow_spec` and contain:

- `nodes`
- `edges`
- `task`
- `metadata`

Node records include:

- `confidence`
- `human_required`
- `rule_spec`
- `implementation_hint`
- `complete`
- `review_status`
- `review_notes`
- `review_confidence`
- `owner`
- `automation_status`
- `knowledge_refs`
- `subworkflow_ref`
- `input_schema`
- `output_schema`
- `nested_workflow`

Workflow specs can also be:

- saved and loaded independently
- rendered as Graphviz DOT, DiagrammeR graphs, or SVG for workflow inspection

Workflow ownership and capability labels live in workflow metadata so
workflow-first compatibility remains intact while agent designs can still mark
which actor or ontology label applies to each node. Those labels can be edited
incrementally rather than only replaced wholesale.

`DesignReviewSpec` and the standalone HTML helpers add a review boundary for human inspection. The browser artifact renders workflow graph data, memory schema, narrative knowledge, graph-shaped knowledge, proposal states, and structured feedback schema without turning `agentr` into a runtime execution layer.

For human-maintained task specifications, YAML is the preferred editable source. JSON remains useful for machine interchange and RDS remains useful for R-native persistence or cache artifacts. See [Spec Formats](spec_formats.md).

## Package Boundaries

`agentr` intentionally excludes:

- raw LLM provider clients
- email, Telegram, and X backends
- domain-specific trading/data agents
- autonomous execution engines

These concerns should live in adjacent packages such as `inferencer` and `dispatchr`.
