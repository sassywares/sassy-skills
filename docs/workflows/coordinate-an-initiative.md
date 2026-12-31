# Coordinate a larger initiative

## Team accounts in separate deliveries

An owner invites a teammate. The teammate signs in and joins with the right permissions. Both get notifications, billing reflects paid seats, and reporting shows who joined and what the team pays.

That's the [same feature you could deliver in one Plan](plan-and-deliver.md). Choose [Goal](../reference.md#planning-and-execution) only if each slice can ship a useful outcome you can verify on its own. Here's one possible split across sign-in, billing, permissions, notifications and reporting:

1. **Invite and join.** An owner with a spare seat invites a teammate. The teammate receives the invitation, signs in and joins with the assigned access. Verify they can open team content but not owner settings. Include the seat check and notifications needed for that flow. Defer new charges and reports unless they're required for it.
2. **Grow a full team.** An owner can add a paid seat and the new teammate can join. Verify the owner sees the cost and a retry doesn't double-charge them.
3. **Reconcile membership and spend.** An owner can compare who joined with the paid seat total. Check the report against both earlier cases.

The first slice crosses several domains. Five domains don't dictate five PRs. If the spare-seat flow isn't useful or safe without everything else, choose one coordinated Plan instead.

## Ask your coding agent

> Write a goal for team accounts covering sign-in, billing, permissions, notifications and reporting. Can we ship invite-and-join for teams with spare seats first? Help me define what each slice delivers and how to verify it. Stop after writing the goal.

Confirm the decisions, dependencies and completion criteria read back from `goal.md`. You now have an active goal in private storage, not three implementations or even three detailed plans. **You request each next step.** Goal doesn't start the next slice for you.

## Take the first slice through delivery

This example uses a repository with pull requests (PRs). Check [project permissions](../configuration.md) first: preparing a slice can run project hooks. Checking and closing a goal can change files, commit and push, not just report findings.

1. **Ask Goal to plan the next slice.** Start from an up-to-date base. Confirm the invite-and-join plan, including the access checks. The goal records `Planned` and you get a private slice plan, for example `01-invite-and-join/plan.md`. Planning stops here.
2. **Request Work on that plan.** Choose [one phase or the full run](plan-and-deliver.md#from-a-plan-to-a-pull-request). Work brings the goal and first plan into the selected checkout and commits phase checkpoints before your code and QA decisions. Try joining as a teammate and check that owner settings stay inaccessible. Report your manual results; don't approve a failed check.
3. **Deliver the slice, not the whole goal.** In a full run, review Ship's default summary after acceptance. If you stopped after individual phases, request Ship once they're complete. Approving delivery can push the branch and open the PR. Ship marks the slice `Shipped` and leaves its PR unmerged, even if watched. Keep it open.
4. **Ask Goal to check the shipped slice on its branch.** It compares the delivery against the whole slice plan. Decide each gap: fix now, defer to a named pending slice, or accept with a reason. Don't defer something essential to safe access. Goal appends a carry-forward entry, marks the slice `Done`, links the PR and pushes the update. For example, record that accepting an invitation consumes a seat only once; the paid-seat slice must preserve that rule.
5. **Review the updated PR and arrange its merge.** `Done` isn't merged. Only after it merges, ask for the next slice on the refreshed base. Its plan inherits earlier decisions and carry-forward. One slice is in flight at a time.

## Before the last merge

Check the final slice as above. There's no later slice to defer a check finding to. With every slice `Done`, earlier PRs merged and the last still open, **ask Goal to close the goal on the last branch**. It checks the whole project against the goal and traces deferred gaps into later plans or explicit acceptances. For example, do the membership report and bill still agree after a retried invitation?

For each gap, choose a fix, accept it with a recorded reason, or request a new slice. Answer whether the product's purpose changed. A new slice keeps the goal active: request a goal revision to add it. Otherwise Goal records `done`. Review the pushed result and any closing hook outcome before authorizing the final merge separately.

```mermaid
flowchart TD
  A[Confirm goal] --> B[Request one slice plan]
  B --> C[Choose Work and approve delivery]
  C --> D[Request check and record carry-forward]
  D --> E{Last slice?}
  E -->|No| F[Merge and refresh base]
  F -->|When requested| B
  E -->|Yes| G[Request whole-goal validation]
  G -->|Needs another slice| H[Keep goal active and revise]
  G -->|Complete| I[Review update before last merge]
```

## If work stops

Use the latest `goal.md` and linked slice plan to [pick up interrupted work](resume-work.md). Finish a draft before starting work. For `Planned`, check outstanding work and delivery; for `Shipped`, request the slice check. If a preparation hook failed, resolve it before retrying. A failed closing hook may leave a pushed update; inspect what persisted before retrying the hook.

If a PR merged before its check, stop. Identify the original PR and request recovery on a dedicated branch from the current base with an open recovery PR. Verify the original delivery and that it still works; don't substitute the recovery diff for missing evidence. Wait for the recovery PR to merge before starting another slice.
