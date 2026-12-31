# Plan and deliver a feature

## Team accounts in one delivery

An owner invites a teammate. The teammate signs in and joins with the right permissions. Both get notifications, billing reflects paid seats, and reporting shows who joined and what the team pays.

Suppose the first paying customer needs **all of that together**. Use [Plan](../reference.md#planning-and-execution). One plan can have several work phases without turning sign-in, billing, permissions, notifications and reporting into five pull requests (PRs) or five releases.

Could teams with spare seats use invite-and-join **before** you deliver paid expansion and reporting? Compare [the same scope as a Goal](coordinate-an-initiative.md). The difference is what you can ship and verify independently, not how many folders change.

## Ask your coding agent

> Plan team accounts as one delivery. Cover sign-in, permissions, notifications, seat billing and reporting. Help me decide when a seat becomes billable and how to test it. Stop after planning.

Plan checks the project and writes a private `plan.md` as you settle decisions. For example, you might decide that **accepting**, not sending, an invitation counts a seat. Ask for checks covering an expired invitation and an acceptance retried twice. Confirm the summary read back from the file to make the draft active. This doesn't authorize implementation. Choose to stop and keep the path, or explicitly start Work.

## From a plan to a pull request

This example uses one repository and a feature branch. If you stopped after planning, give your agent the plan path when you're ready to start.

1. **Choose how far to go.** Work normally runs all remaining phases. Ask for just one phase if you want to review it and stop. Work resolves the branch and checkout before moving the plan into the project.
2. **Review the checkpoints.** A first phase might build invitation acceptance; a second might connect seat charges and reports. Work commits each phase **before** approval. These are local checkpoints on the same branch, not accepted changes or separate deliveries.
3. **Approve code and report checks.** In the full run you decide once at the end; in a one-phase run you decide after that phase. Review the automatic evidence and report each manual result yourself. Did a retried acceptance still produce one membership and one billable seat? Ask for a change if not. A one-phase run stops with a report.
4. **Decide whether to deliver.** After code and checks pass and selected revisions are resolved, the full run goes to [Ship](../reference.md#shipping). If you worked phase by phase, request Ship separately. By default it shows the proposed changes, delivery target and project actions and waits. Check these before approving. Ship can update docs, mark the completed plan `done`, commit, push and open or update the PR. A PR isn't a merge: check the [merge permissions](../reference.md#gates-and-controls) and actual result.

```mermaid
flowchart TD
  A[Confirm plan] --> B{Start Work?}
  B -->|No| C[Keep the plan]
  B -->|Yes| D[Commit phase checkpoints]
  D --> E{Code and checks accepted?}
  E -->|No| F[Resolve feedback or pause]
  E -->|One phase only| G[Stop with a report]
  E -->|Full run ready| H[Review shipping summary]
  H -->|Approve| I[Deliver one PR]
```

## If work stops

- **Missing manual result?** The phase stays in progress. Use the plan path in the chosen checkout, not the old private path, and [resume at the approval step](resume-work.md) if the checkpoint is intact.
- **A check fails?** Recheck the affected case after correction. A second failure blocks the run. Changes to the agreed requirements are recorded in `revisions/` beside the plan; resolve the open decision rather than editing the checklist to pass.
- **Delivery interrupted?** Check the working tree, commits and remote PR before retrying. A `done` edit left on disk by a failed commit doesn't prove delivery. Keep unrelated changes intact.

For a new look at the actual diff before delivery, ask for a [review of existing changes](review-changes.md).
