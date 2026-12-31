# Goal: deliver a large change in slices

## When to use it

Use **Goal** (`starcrew-goal`) when a migration or feature needs several separately deliverable changes. If all the phases belong in one delivery, use [Plan](plan.md) instead.

## What you get

A `goal.md` with the outcome, shared decisions, and what each slice ships and depends on. For team accounts, “invite and join with spare seats” could ship first; billing can follow without reopening the invitation decisions. This is a record for the team, not an implementation.

## Try it

> Use starcrew-goal to plan team accounts across several deliveries. Could we ship invite-and-join for teams with spare seats first? Help me settle what each slice delivers and depends on. Stop after writing the goal.

## What happens

1. **Write:** Goal reads project evidence and records decisions in a private draft. Confirm the read-back to make it active. Between slices, only confirmed revisions amend it.
2. **Plan one slice:** Ask separately after earlier PRs merge or you confirm delivery where Goal can't check it. Work implements the slice plan and [Ship](ship.md) delivers it without merging its PR.
3. **Check the slice:** Ask Goal to compare the delivery with its plan on the slice branch before merging. Choose what to fix, defer to a named slice, or accept with a reason. Goal records what later slices need. `Done` isn't merged; arrange the merge separately before starting the next slice.
4. **Close the goal:** After the last check and before the final PR merges, ask Goal to verify the overall outcome and account for deferred gaps. It asks how to resolve remaining gaps and whether the product's purpose changed. A new slice keeps the goal active and needs a revision. Otherwise Goal marks it `done`. If you babysit the open final PR, use `merge:off` until Close has successfully committed and pushed the goal update. Review it before arranging the merge.

## What changes and when it asks

Nothing chains automatically. Writing and planning save documents, not code; Work lands them in the chosen checkout. Goal may fetch and check PR state. Authorized project hooks can run before slice planning and after closing, even if the goal stays active. Their effects are project-defined.

Check and close can delegate fixes you choose. Landed goal updates, including confirmed revisions between slices, can be committed and pushed. PR delivery updates the open PR without merging; direct push has no PR. Workspaces include a root snapshot. Without Git, edits stay uncommitted.

## If it goes wrong

- **Draft or slice already in flight:** Resume writing the draft, or finish Work, Ship, or the check for the current slice. An unmerged earlier PR or out-of-date base can block the next slice.
- **Merged before the check:** Identify the original PR and recover on a branch from the refreshed base with an open recovery PR. Check the original delivery, not just the recovery diff. If the last PR merged before Close could publish its update, run Close on a new branch from the base and open a separate PR for it.
- **Hook blocked:** Fix a blocked pre-slice hook before retrying; no slice plan was written. A closing hook can fail after the goal update has already been persisted. Keep that result and resolve the hook separately.

## Related workflows and skills

- [Coordinate a larger initiative](../workflows/coordinate-an-initiative.md)
- [Plan one delivery](plan.md)
- [Ship approved work](ship.md)
