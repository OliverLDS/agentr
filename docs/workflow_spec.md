# Workflow Spec

`WorkflowSpec` captures procedural knowledge: what a task does, how steps
depend on one another, where review gates exist, and which details still need
human judgment or external implementation.

## Graph Analysis

With optional `igraph`, use these functions on a top-level workflow or
Scaffolder. The analysis does not change the design or the HTML renderer.

```r
library(agentr)
flow <- load_workflow_spec_yaml(system.file("extdata", "editorial-review",
  "workflow_spec.yaml", package = "agentr", mustWork = TRUE))
workflow_complexity(flow)
workflow_centrality(flow)
workflow_paths(flow, "capture", "release")$path[[1]]
revision <- flow
revision$edges <- rbind(flow$edges, workflow_edge("release", "summarize", "retry"))
subset(compare_workflow_complexity(flow, revision), change != 0)
```

The original three actions form a chain. The new return edge makes
summarize and release mutually reachable. It does not prove any retry
actually occurred. Use observed traces for questions about frequency.

- The default `scope = "process"` keeps actions and status markers.
  `scope = "all"` also includes resources. Excluded nodes are not bypassed;
  children are not expanded. All retained edges follow the recorded direction.
- Parallel edges count once per ordered pair. Self-retries count once per
  node and contribute to cyclic components, not degree or density.
  A split has multiple successors even without branch annotations. In contrast,
  `workflow_summary()` counts raw edges and explicitly marked branch points.
- A diamond can have positive cycle rank but no directed cycle. Use
  `cyclic_components` for groups permitting a return, not a count of routes.
- Betweenness splits credit across tied shortest paths. The route helper
  returns one example, preferring earlier nodes in design order. Neither
  helper evaluates guards or predicts elapsed time.

### Same counts, different routing

Both designs below have four nodes and four edges. One splits and rejoins;
the other can send a draft back for another pass. Counts of actions and
edges alone cannot distinguish them.

```r
steps <- rbind(workflow_node("start", "Receive", human_required = FALSE),
               workflow_node("draft", "Draft", human_required = FALSE),
               workflow_node("check", "Check"),
               workflow_node("finish", "Finish", human_required = FALSE))
parallel_checks <- new_workflow_spec(steps, rbind(
  workflow_edge("start", "draft"), workflow_edge("start", "check"),
  workflow_edge("draft", "finish"), workflow_edge("check", "finish")))
rework <- new_workflow_spec(steps, rbind(
  workflow_edge("start", "draft"), workflow_edge("draft", "check"),
  workflow_edge("check", "draft", "retry"), workflow_edge("check", "finish")))
compare_workflow_complexity(parallel_checks, rework)
workflow_paths(parallel_checks, "start", "finish")$hops  # 2
workflow_paths(rework, "start", "finish")$hops           # 3
```

Both have cycle rank one. Only the rework design has a directed cycle.
The shortest path is not a schedule: a join could require both upstream
steps even though a route passes through just one.

## Nodes

Create nodes with `workflow_node()`. Important fields include:

- `id` and `label`
- `confidence`
- `human_required`
- `rule_spec`
- `implementation_hint`
- `owner`
- `automation_status`
- `knowledge_refs`
- `node_kind`
- `input_schema` and `output_schema`
- `subworkflow_ref` and `nested_workflow`

Reserve `human_required = TRUE` for real human decision or review gates.
External scripts, UI automation steps, and external LLM interactions are not
human gates merely because they execute outside the local R process.

External LLM steps should remain visible as first-class nodes. A GUI-backed
step may be labeled `ChatGPT`; another implementation may use a different chat
UI or an API-backed model node.

Use `node_kind = "status"` for visible status, mode, checkpoint, or error
markers that affect workflow review but are not executable actions and are not
knowledge or memory resources. Status nodes stay in the workflow graph and can
connect to recovery or manual-review actions without drawing failure edges from
every possible upstream action.

Status nodes may be concrete runtime states or synthetic review markers. If a
status node is synthetic, say so in `review_notes`. Do not add one when a single
human gate or action node already makes the behavior clear.

## Edges And Branches

Create edges with `workflow_edge()`. Core fields include `from`, `to`,
`relation`, `confidence`, and `notes`. Real conditional fan-out edges may also
use:

- `condition`
- `branch_group`
- `mutually_exclusive`

These fields are preserved by serialization and the HTML review renderer so
exclusive branch paths remain visible rather than collapsing into ordinary
sequential edges. Do not use `condition` for an internal guard on an otherwise
sequential step, such as "first iteration only" or "if cache exists". Put that
guard in the target node's `rule_spec`, `implementation_hint`, `review_notes`,
or in edge `notes`; otherwise the review renderer will treat the edge as
branch-like metadata.

Retry or fallback self-edges should normally use `relation = "retry"` or
`relation = "fallback"` with branch metadata left empty unless the code truly
fans out to multiple alternative successor nodes.

## Nested Workflows

Use `subworkflow_ref` when a node points to a stable task-local child spec such
as:

```text
tasks/<task_id>/nodes/<subworkflow_node_id>/docs/workflow_spec.yaml
```

`render_task_preview()` resolves task-local `subworkflow_ref` paths when the
referenced child spec exists and embeds the child workflow into the standalone
review bundle. Use `nested_workflow` only for already-combined review bundles
or programmatic fixtures, not as the preferred editable source.

Subworkflow nodes receive a lightweight badge in the graph. Clicking the badge
opens the embedded child workflow in a modal. If the referenced child workflow
was not embedded, the modal shows the unresolved reference path.

## Editable YAML

Prefer task-local YAML as the editable source:

```r
workflow <- load_workflow_spec_yaml("docs/workflow_spec.yaml")
validate_workflow_spec(workflow)
save_workflow_spec_yaml(workflow, "docs/workflow_spec.yaml")
```

JSON is useful for machine interchange. RDS is useful for R-native
persistence or cache artifacts. See [Spec Formats](spec_formats.md).

## Review Rendering

```r
workflow <- load_workflow_spec_yaml("docs/workflow_spec.yaml")
export_design_review_html(
  workflow,
  path = "docs/review.html",
  graph_layout = "process",
  edge_style = "orthogonal"
)
```

The standalone HTML graph wraps labels, keeps node ids in the inspector,
supports node and edge clicks, marks nested workflows, and scrolls
horizontally when the graph is wider than its panel. Use `process` layout for
branches or backward edges. `grid`, `layered`, and `swimlane` remain available
for simpler views.

## Schema Shape Rendering

Workflow nodes can carry `input_schema` and `output_schema` fields. Use
`schema_shape_graph_data()` when another renderer needs graph-ready node and
edge tables. Use `render_schema_shape_graphviz()` for standalone DOT,
DiagrammeR, or SVG output:

```r
node <- workflow$nodes[workflow$nodes$id == "node_3", ]
dot <- render_schema_shape_graphviz(
  node$output_schema[[1]],
  root_label = "node_3 output_schema",
  as = "dot"
)
```

This renderer visualizes schema structure for review. It does not validate
the schema as JSON Schema.
