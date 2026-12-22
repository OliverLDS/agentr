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

Use curated knowledge for criteria and tool-use guidance, including any MCP
tools the workspace expects. Record which tools a session actually has access
to. Keep operational observations and decisions in memory. Record a change
to the agent's own design in development decisions, with its rationale.
Keep scripts with their tasks. A cache may contain the only copy of in-flight
work; document when it is safe to discard. Avoid reading entire logs when an
index or a focused record answers the question.

For a cross-repository handoff, identify the owner, the exact interface or
document, the requested outcome and how to verify it. Record a revision or
result when it returns. For resource-intensive work, check local capacity
and the project's supported checks; record which ran locally or elsewhere.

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
