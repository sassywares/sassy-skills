# Investigate a bug

An owner sees two seat charges after a teammate retries an invitation. You know the symptom, not whether the problem is in the invitation, billing or just the display. Use [Debug](../reference.md#planning-and-execution) to establish the cause **before changing code**. If you don't yet know how the project runs, [find the test command first](first-look.md).

## Ask your coding agent

> Investigate why accepting the same team invitation twice shows two seat charges. I expected one. Use test data only, never a live billing account. Show me the evidence and proposed fix before editing code.

Supply the smallest reproduction you have: the steps, expected result, observed result and sanitized error or failing test. Leave out credentials, customer details and real payment data. Reproducing a failure can run tests; if no safe test environment exists, stop rather than retrying a real charge.

## Decide at the diagnosis

Look for a chain from trigger to symptom with file and line references, confidence, affected files, risks and recommended tests. Two rows on screen don't prove two charges. Does the test record two billing requests or display one request twice?

Even if you asked for a fix up front, Debug waits for your choice:

1. **Fix now.** Work starts with a regression test, then makes the smallest correction and runs the applicable quality checks.
2. **Write a plan.** If billing rules need a product decision, take the diagnosis into [planning](plan-and-deliver.md) rather than patching on a guess.
3. **Hand off.** Save the diagnosis and proposed fix for [another session](resume-work.md). You start that session.
4. **Stop here.** Keep the diagnosis without a code change or commit.

## If you choose a fix

In a Git project, Work makes a local checkpoint **before** asking for code approval. Review the change against the cause and the regression test. A direct fix has no plan checklist. Ask for changes if the test hides duplicates rather than proving only one billing request was made.

After code approval, Debug brings you to [Ship](../reference.md#shipping). Its default summary waits for your separate decision. Approving can update documentation, commit and push, and open or update a pull request under the project's delivery policy. Stopping at the summary doesn't undo local commits.

```mermaid
flowchart TD
  A[Reproduce and trace the cause] --> B{Your choice}
  B -->|Plan| C[Settle scope]
  B -->|Hand off| D[Save context and stop]
  B -->|Stop| E[Keep the diagnosis]
  B -->|Fix| F[Regression test and local fix]
  F --> G[Review checkpoint]
  G -->|Approve code| H[Decide whether to ship]
```

## If the evidence runs out

Ask which link is unproven. After two or three unsuccessful hypotheses or three failed fix attempts, reassess the investigation rather than trying more patches. A blocked fix doesn't ship. Keep the debug summary and any checkpoint identifier. To resume, give your agent the reproduction, summary and current branch, and ask it to verify what's still failing before more edits.
