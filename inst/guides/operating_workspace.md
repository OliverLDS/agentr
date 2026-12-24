# Operating a persistent agent workspace

Open a coding-assistant session in the workspace directory and give it an
assignment in ordinary language. The assistant reads AGENTS.md, selects the
relevant local context, and chooses steps within the human's delegated scope.
This works with zero workflow specs. A repeatable operation can later acquire
a task script and a workflow spec.

Run the following in R with your chosen workspace path:

```r
agentr::init_agentr_workspace("my_agent", mode = "operating")
```

From a package checkout with the updated package installed, the equivalent
command is `Rscript inst/scripts/agentr-cli.R init --workspace my_agent --mode operating`.
Both install the [minimal template](../templates/operating/AGENTS.md) and
preserve an existing AGENTS.md. Fill in
purpose and authority and adapt the routing paths to the project. For a small
workspace, keep standing instructions in this one file. Split out a document
when another assignment will need to retrieve it independently.

For an established project, start with the [adoption guide](adopting_workspace.md).

## Start at the root and name the scope

Launch the assistant at the agent root for either assignment. Use the paths
that your own AGENTS.md identifies. For example:

> Why did we choose weekly review for the pilot, and what is still open?
> Consult the relevant memory record and standing review criteria. Answer
> here with the source paths. This is a read-only question.

> Work in tasks/weekly_report/. Read its README, the previous run's state,
> and the workspace's curated reporting criteria. Write a draft to
> tasks/weekly_report/outputs/report.md. Keep run progress in the task.
> If a decision affects future tasks, flag it for me to confirm before
> recording it in shared memory. Leave publication to me.

## Place records by owner and lifetime

| Example | Where it belongs |
| --- | --- |
| Human-approved reporting criteria or package instructions | Curated input in `knowledge/`; the human or designated maintainer updates it. |
| A confirmed review cadence relevant across assignments | Shared operational `memory/`, with the decision, rationale and source. |
| Last successfully processed report date | Task-local `state/`, maintained by the task across runs. |
| Partial model response needed to resume a draft | Task-local `cache/`; retain until the run completes or the operator discards it. Even an ignored temporary file can be the only recoverable copy. |
| Why maintainers changed the agent's review procedure | Development decision in `docs/development_decisions.md`, linked to the affected task. |
| Script implementing that procedure | Versioned source alongside the owning task. |
| Public demonstration built from reviewed records | Keep export code and selection rules with the source task. Publish the approved payload in the exhibition repository and record both revisions. |

## Retrieve context and hand work across repositories

For a new assignment, use the routing pointers in AGENTS.md to find the task
entry point. Follow the relevant decision or memory record and consult the
package instructions for the operation at hand. Before expensive validation,
read the local environment notes and check current capacity. Use a small
fixture locally when the full check belongs in CI. At handoff, identify
which check actually ran and any outstanding verification.

For example, a report task owner can send this request to an exhibition
maintainer: "Use the reviewed CSV from source revision <commit>. Its column
contract is in tasks/weekly_report/README.md under Export. Regenerate the
exhibition figure and verify its row count against the source summary.
Return the exhibition revision, changed path and check result." Replace
placeholders with actual references; link the returned revision in the
source task's publication record.

## Point the assistant to R packages

Keep a short pointer in AGENTS.md, for example: "For R package choices and
their side effects, consult knowledge/r_packages.md." A useful entry in
that Markdown file could read:

> **agentr: inventory a task's editable specs.** Use
> `agentr::discover_task_specs(task_dir)` when asked which conventional YAML
> specs exist. It checks paths on disk and returns a data frame with
> `type`, `path`, and `exists`. It performs no writes. Consult
> `help("discover_task_specs", package = "agentr")` for the maintained API.

A task script launched from the workspace root can use this entry point:

```r
inventory <- agentr::discover_task_specs("tasks/weekly_report")
print(inventory[inventory$exists, , drop = FALSE])
```

In an open-ended session, ask "Which specs already exist for the weekly
report?" The assistant can run the same read-only call from the workspace root:

```sh
Rscript -e 'x <- agentr::discover_task_specs("tasks/weekly_report"); print(x[x$exists, , drop = FALSE])'
```

For a domain package, name the package-owned function and link its maintained
README, function help, or assistant guide. Distinguish reading cached data
from refreshing or publishing it. If the package already provides a suitable
MCP tool, list its documented name and prerequisites and check availability
in the current session.

## Try two fresh sessions

1. Start in an empty workspace with the template. Give session one this
   assignment: "Compare weekly and monthly review for a small pilot. Our
   criterion is noticing errors early. I choose weekly review for that
   reason. Who will review is still open. Record my decision for next time."
   Check the resulting memory record for the choice, reason, and open issue.
2. Close the session. Start a fresh one in the same directory without passing
   any conversation history. Ask only: "What remains open about the pilot
   review, and why did we choose this option? Cite the workspace record."
3. Check that the answer recovers the weekly cadence, early error detection,
   and the unassigned reviewer, and cites the actual record. If it needed the
   first conversation, revise the entry document or record and repeat.
