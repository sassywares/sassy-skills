# Pick up interrupted work

You remember finishing the invitation code, but not whether anyone checked it or pushed the branch. Start with **what's on disk now**. A saved plan tracks decisions and checks. A [Handoff](../reference.md#planning-and-execution) is an optional note from an earlier session, not a backup of your edits or permission to continue.

## Ask your coding agent

Open the original checkout, including the same worktree if you used one. If you have a handoff, provide its absolute path with this request:

> Read this handoff and compare it with the current checkout. Tell me what changed, what is unfinished and what my options are. Wait for me to choose.

Reading it checks the directory, branch, commit, uncommitted changes, plan phase status and key file locations. You get the reason for the work, progress, mismatches, risks and suggested next steps. Nothing is edited or started just because the note lists a next step.

**No handoff?** Give your agent the plan or goal path instead:

> Compare this plan with the current branch, commits and local changes. Which decision or check is still missing? Report only; don't restart work.

## Choose the right point to resume

- **Still drafting?** Return to Plan or Goal to finish the unanswered questions and confirm the summary. A draft isn't executable.
- **Confirmed but not started?** Use the private plan path you kept. Work transfers it into the project only after choosing the branch and checkout. Once transferred, use the new path. A missing old path isn't a reason to create a second plan.
- **Phase in progress?** Check the phase checkpoint and any uncommitted edits. When you request Work, choose between returning to approval and rerunning the phase's implementation and checks. If only the manual invite test is missing, return to approval and report the actual result. Don't repeat completed work. Ask for a single phase if you want to stop there; the default run continues through remaining phases to the shipping decision.
- **Phase done?** Check pending revisions and the remaining phases. A completed phase isn't proof of delivery. Compare the recorded commit with the actual push or pull request before requesting [delivery](plan-and-deliver.md).
- **Part of a larger goal?** Follow the [slice and final checks](coordinate-an-initiative.md) in `goal.md`. A shipped slice still needs checking; the last checked slice still needs whole-goal validation before merge.

```mermaid
flowchart TD
  A[Open the original checkout] --> B{Handoff available?}
  B -->|Yes| C[Compare note with current state]
  B -->|No| D[Inspect saved plan or goal and history]
  C --> E[Resolve mismatches]
  D --> E
  E --> F[Choose the next step or stop]
```

## If the records disagree

A new commit, missing file or unexpected edit may change which step is safe. Check who made it, verify the worktree and preserve local changes. Don't reset files or assume a previous approval still applies. If a handoff is unreadable, stop that read and locate the correct file. Without a saved record, reconstruct the scope from the diff, history and your own decisions before authorizing work.

## Before leaving a session

If you want a handoff, **ask for one**. Planning, working and shipping don't create one automatically. For example:

> Write a handoff for a fresh session. Include the invitation changes, what remains untested and the decision about seat billing. Don't start the next task.

Writing can update the plan's progress and other project records. The handoff itself is a temporary file outside the repository under `/tmp/sassywares/handoffs/`, not a commit. Keep the returned path and continuation instructions. You open the next session yourself; the file may not survive cleanup or exist on another machine.
