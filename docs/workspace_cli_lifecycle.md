# Workspace CLI Lifecycle

`agentr` includes generic workspace helpers and a thin CLI wrapper for manual LLM-assisted design loops. The utilities are intentionally workspace-scoped and domain-neutral: they do not contain downstream project names, paths, or task content.

The lifecycle is:

```text
initialize workspace
-> build prompt
-> user sends prompt to an external LLM
-> user saves constrained JSON response
-> agentr applies response into proposal state
-> human reviews, revises, approves, or rejects proposals
-> agentr exports review HTML or implementation handoff prompt
```

This is still scaffolding. The CLI does not execute the approved agent, call tools, place orders, run production jobs, or manage a runtime loop.

## Workspace Layout

For daily assignments across fresh coding-assistant sessions, use
`init_agentr_workspace(workspace, mode = "operating")` or CLI
`init --workspace PATH --mode operating`. This installs a minimal
`AGENTS.md` and preserves existing instructions. See the
[operating guide](../inst/guides/operating_workspace.md).

The default lifecycle mode creates the following directories.

| Directory | Purpose |
| --- | --- |
| `specs/` | Approved design specs such as `workflow_spec.yaml`, `memory_spec.yaml`, and `knowledge_spec.yaml` (with JSON or `.rds` cache copies optional) |
| `proposal_states/` | Workflow, memory, knowledge, and scaffolder states. Graph data belongs to knowledge or memory specs. |
| `prompts/initial/` | Initial prompt files for manual LLM calls |
| `prompts/revision/` | Revision prompt files from current state plus human feedback |
| `prompts/implementation/` | Implementation handoff prompts |
| `responses/` | JSON responses saved from external LLM calls |
| `reviews/` | Standalone design-review HTML |
| `traces/` | Optional decision and reflection traces |
| `handoffs/` | Additional handoff artifacts |

This generic workspace layout is separate from downstream task-local layouts.
When a coding assistant infers specs beside executable task code, prefer
`tasks/<task_id>/docs/workflow_spec.yaml`, `memory_spec.yaml`, and
`knowledge_spec.yaml` as editable sources of truth.

## R Functions

```r
library(agentr)

workspace <- "my_agent_design"
init_agentr_workspace(workspace, comment = "Design workspace for a paper-review agent.")

build_initial_spec_prompt(
  workspace,
  target = "workflow",
  comment = "Design a workflow for reading a paper and extracting schema fields."
)

# User sends prompts/initial/workflow_initial_prompt.md to an external LLM,
# saves the JSON response under responses/workflow_initial.json, then:
apply_initial_spec_message(
  workspace,
  target = "workflow",
  message = file.path(workspace, "responses", "workflow_initial.json")
)
```

Supported initial prompt targets are `workflow`, `agent`, `memory`, and `knowledge`.

Revision prompts use approved/current state plus a human comment:

```r
build_revision_prompt(
  workspace,
  target = "memory",
  comment = "Separate lifecycle state from task-specific state."
)

apply_revision_message(
  workspace,
  target = "memory",
  message = file.path(workspace, "responses", "memory_revision.json")
)
```

Workflow node details can be scoped to one node. This is useful when the top-level workflow is broadly right, but a human wants to refine a node's input schema, output schema, or nested lower-level workflow:

```r
build_revision_prompt(
  workspace,
  target = "workflow",
  node_id = "node_interpret",
  comment = "Revise only this node's schema and nested workflow."
)

apply_node_detail_message(
  workspace,
  node_id = "node_interpret",
  message = file.path(workspace, "responses", "node_interpret_detail.json")
)
```

Workflow revision responses are previewed and stored as workflow proposals. They do not mutate the approved workflow until an explicit approval call is made.

```r
list_workspace_proposals(workspace, type = "workflow")
list_workspace_proposals(workspace, type = "memory")
# After review, use the exact IDs returned by your workspace. For example:
# approve_workspace_proposal(workspace, type = "workflow", proposal_id = "proposal_1")
# reject_workspace_proposal(workspace, type = "memory", proposal_id = "memory_proposal_2")
```

Review and handoff artifacts are generated from approved specs and available proposal states:

```r
export_workspace_design_review(workspace)
build_workspace_implementation_prompt(workspace, language = "R")
```

## CLI Wrapper

From R, locate the installed script with
`system.file("scripts", "agentr-cli.R", package = "agentr")`.
The examples below use its source checkout path:

```text
inst/scripts/agentr-cli.R
```

It is a thin shell-facing wrapper around the exported R functions.

```sh
Rscript inst/scripts/agentr-cli.R --help
Rscript inst/scripts/agentr-cli.R init --workspace my_agent_design --comment "Generic review workspace"
Rscript inst/scripts/agentr-cli.R build-initial-prompt --workspace my_agent_design --target workflow --comment task.txt
Rscript inst/scripts/agentr-cli.R apply-initial-message --workspace my_agent_design --target workflow --message responses/workflow_initial.json
Rscript inst/scripts/agentr-cli.R build-revision-prompt --workspace my_agent_design --target knowledge --comment feedback.txt
Rscript inst/scripts/agentr-cli.R apply-revision-message --workspace my_agent_design --target knowledge --message responses/knowledge_revision.json
Rscript inst/scripts/agentr-cli.R build-revision-prompt --workspace my_agent_design --target workflow --node-id node_interpret --comment node_feedback.txt
Rscript inst/scripts/agentr-cli.R apply-node-detail-message --workspace my_agent_design --node-id node_interpret --message responses/node_interpret_detail.json
Rscript inst/scripts/agentr-cli.R list-proposals --workspace my_agent_design --type knowledge
Rscript inst/scripts/agentr-cli.R approve-proposal --workspace my_agent_design --type knowledge --proposal-id ki_proposal_1
Rscript inst/scripts/agentr-cli.R export-review --workspace my_agent_design --graph-layout process --edge-style orthogonal
Rscript inst/scripts/agentr-cli.R build-handoff --workspace my_agent_design
```

Every command supports `--help` after the command name:

```sh
Rscript inst/scripts/agentr-cli.R build-revision-prompt --help
```

## Proposal Boundaries

Approval is an explicit boundary:

- `apply_initial_spec_message()` and `apply_revision_message()` parse and apply constrained JSON actions into proposal state.
- Workflow revisions use `preview_scaffolder_message()` and store a `WorkflowProposal`.
- Memory revisions use `apply_memory_message()` into `MemoryProposalState`.
- Knowledge revisions use `apply_knowledge_message()` into `KnowledgeProposalState`.
- Approved specs are updated only by `approve_workspace_proposal()` or an explicit approved-agent-spec action supported by the scaffolder bridge.

## Renderer Note

The design-review workflow graph wraps long SVG node labels with `<tspan>`
lines and increases node height by wrapped line count. Node ids remain internal
keys and appear in the detail inspector, not as visible graph labels. Clicking
a node or edge populates the inspector. Nested workflows are marked with a
small badge. Click the badge to open an embedded subworkflow in a modal
with its own inspector, resource panel and feedback form.

Wide graphs retain their intrinsic SVG width and scroll horizontally inside
the workflow panel. Use `--graph-layout process` for workflows with branches
or backward edges. Use the default category theme to distinguish human gates,
deterministic automation, and external stochastic LLM steps, or switch to the
subsystem theme for `RWM`, `PG`, `AE`, `LA`, and `IAC` coloring.
