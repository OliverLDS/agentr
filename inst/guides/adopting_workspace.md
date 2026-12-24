# Adopt agentr in an existing repository

Open the coding assistant at the repository root. The first assignment can
be read-only:

> Read the root README and any existing agent instructions. Pick one typical
> assignment. Trace its human command to the task entry point and identify
> the inputs it reads, the records it writes, and who owns each. Propose the
> smallest documentation change that would help a fresh session do this.
> Leave the working tree untouched and cite the paths you inspected.

1. **Map the existing project.** Inspect the relevant CLI dispatch, task
   README, script and a representative record or index. For each resource,
   identify its current path, writer, consumers and recovery needs. Note
   discrepancies between the docs and code for human review.
2. **Agree on entry instructions.** Keep working paths and commands. If a
   README already routes assignments well, a short root AGENTS.md can point
   directly to its relevant sections. If there are existing instructions,
   propose a focused edit. For a missing entry file, the operating initializer
   can supply a [starting template](../templates/operating/AGENTS.md).
3. **Try an assignment in a fresh session.** For example, ask which command
   produces the weekly report, where an interrupted run resumes, and which
   repository owns publication. Check the answer against the actual task.
   Add a missing pointer where the search failed. Consider moving files only
   when a concrete ownership or recovery problem warrants the migration.

Start with one task; more tasks can adopt these conventions independently.
See the [operating guide](operating_workspace.md) for assignment examples,
record placement, and handoffs.
