# Review existing changes

The team invitation change is already written. Before delivery, you want a second look at what the diff could break. Choose [Review](../reference.md#code-quality) for defects, regressions, security, project rules and design conventions. If your question is whether the work matches a particular plan, ask for validation against that plan instead.

## Ask your coding agent

> Review my current branch against its base. Pay particular attention to who can accept a team invitation. Show me the findings and ask which to fix before changing anything.

You can also name a pull request or a set of files. Confirm the comparison is the one you intended. For feedback without a fix step, ask for **findings only, no edits**.

## Decide what to fix

Look for issues introduced by the change, with evidence and consequences. For example, does the new acceptance path verify that the signed-in account matches the invitee, or could another account claim the invitation? Ask which changed lines make that possible. A preference about wording isn't the same as an access failure.

By default Review groups findings by severity. If there are no critical findings or warnings, it summarizes the checks and stops. Otherwise choose **critical only**, **all actionable** (critical and warning), **specific findings**, or **none**. For a specific fix, identify the finding, not just the file. Asking for automatic fixes instead allows critical findings and warnings to be addressed without that choice.

Selected corrections can edit files. A bounded permissions fix gets focused independent review because of its risk. If the fix requires a new decision, such as whether invitations can be transferred, that change waits for your answer.

```mermaid
flowchart TD
  A[Review the named changes] --> B{Actionable findings?}
  B -->|No| C[Read summary and stop]
  B -->|Yes| D{Choose fixes}
  D -->|None| E[Keep findings only]
  D -->|Selected| F[Apply scoped fixes]
  F --> G[Inspect uncommitted diff and open items]
```

## Check the result or pick it up later

Review reports fixes and unresolved findings with reasons. **It doesn't commit, push or open a pull request.** Inspect the local diff and the test evidence. For the invitation example, check that the intended account can still join and a different account can't.

If a correction remains open, don't assume another review pass will fix it. Save the finding, branch and commit alongside the report. On return, check for intervening edits and confirm the issue still applies. If the original scope is unclear, stop and name the exact comparison again. [Resume from the current checkout](resume-work.md) or decide separately how to deliver the changes.
