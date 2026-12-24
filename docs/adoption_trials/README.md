# Existing-workspace adoption trials

The question is whether a fresh assistant can follow the [existing adoption guidance](../../inst/guides/adopting_workspace.md) to answer a representative assignment using the application's own entry points. Zelina supplies a reference example: its root instructions route assignments to the relevant owner and task, and its repository map distinguishes durable state from recoverable outputs. A README or an existing command may serve the same purpose elsewhere.

## Run independently

Copy the [Xiaowei instructions](xiaowei.md) into a fresh session at the Xiaowei root and the [Vox instructions](vox.md) into a separate fresh session at the Vox root. Use the same agentr guide snapshot for both. The application sessions own their trials. Keep earlier conversations, Zelina's answers and the other trial's findings out of the baseline context. Each application returns one [four-field report](report_template.md). Record actual reads and any human intervention as they happen.

## Baseline results

Both application owners returned independent reports. The following comparison
summarizes their observations. Zelina served as the reference case.

| | [Xiaowei report](xiaowei_result.md) | [Vox report](vox_result.md) |
| --- | --- | --- |
| Assignment | Locate the vocabulary command and its durable records. | Identify the inputs and effects of an as-of inflation preview. |
| Evidence path | Root README, CLI dispatcher, task wrapper, R runtime and saved record fields. | Root README, CLI dispatcher, task implementation and the external R package that resolves cache paths. |
| Friction | Task README described implemented scoring as future work. The session resolved the discrepancy locally. | The input locations required following configuration into investdatar. The session resolved them without opening private caches. |
| Smallest improvement | None needed. | None needed. |

Both read-only assignments succeeded without a root AGENTS.md, human hints,
application edits, or retries. Retain the existing adoption guidance: it
already directs assistants to follow the dispatcher and check documentation
against the implementation. Xiaowei's stale README is a local maintenance
finding. Vox's cross-repository search establishes how the reader paths
were found; the trial did not test whether an extra pointer would save time.
These results cover task discovery and explanation. Neither session ran
the operational task or measured performance against a different guide.
