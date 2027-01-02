---
suite: sassy-skills
artifact: reference
generated_by: starcrew-goal@1.0.0
---

# Mode: revise — feedback on a settled goal

**One revision per coherent, independently decidable change.** A goal is revised the same way a plan is: `goal.md` stays the current truth, and `revisions/` keeps what it used to say. Read the `starcrew-plan` skill's `references/revision-format.md` before writing a line of it — the split, the file shape, the three item classes, the targeted interview, dependencies, independent outcomes, and the seal are the same. This mode only adds what is different about a goal.

## Steps

1. **Precondition.** Read `goal.md`. A `draft` goal is not revisable — it is still being grilled, so send the user back to `mode:write`. Check both staged and landed work per `plan-staging.md`. If a slice is being grilled or is `Planned` or `Shipped`, say which and stop: a goal's shape is settled between slices, not under one.
2. **Open the revisions.** Follow the `starcrew-plan` skill's `references/revision-format.md`: split the feedback into coherent, independently decidable changes, preserve exact words and shared context, and open each `revisions/R<nn>-<slug>.md` immediately with the next free number in the goal's own folder, `status: open`, `confirmed: false`, `commit: null`, `depends_on`, and items naming what each targets in `goal.md` — a cross-slice decision, the landscape, the coexistence rules, the done-when, the non-goals, or the slice table. Do not edit `goal.md` yet.
3. **Interview and mark confirmation as the contract says.** Follow the `starcrew-plan` skill's `references/revision-format.md` for the short path, targeted interview, durable `confirmed: true` marker, resume, decline, and dependency blocking. Never answer for the user or edit `goal.md` before confirmation is recorded in the revision.
4. **Apply cleared items to `goal.md`.** Append a decision or a carry-forward entry; amend the done-when; add a slice to the table; mark a slice `Withdrawn — R<nn>` with its reason, never deleting a row. If `status` is `done`, set it to `active` in the same edit that applies an accepted amendment — a goal with no accepted amendment stays as it was, including `done` when every revision was unconfirmed, blocked, or dropped.
5. **Record it.** If the goal has no `## Revisions` index (a legacy goal), append the index from `goal-format.md` last before adding rows. Add one row per revision file as it opens, update its row on every status change, and set `updated` when `goal.md` changes. Apply approved goal edits in the applying commit, then seal `applied` in the single follow-up seal checkpoint naming that actual applying commit and `## Recorded` (never inside the applying commit itself); seal `dropped` in one edit with its reason and `commit: null`; `blocked` is not sealed and uses `## Blocked`. Keep document-only metadata to each revision's own record so sibling records never leak.
6. **Report** every revision path with its status/outcome (applied, confirmed awaiting persistence, open unconfirmed, blocked, dropped), the items, and the next instruction rendered per the `starcrew-setup` skill's `references/harness.md`: `mode:next` when a change adds or reshapes a slice, or `mode:check` when it only narrows what a shipped slice must prove. If any accepted goal revision remains blocked, report the dependency and the rescope-or-reconsider question instead of handing over a command that would implement it.

## What it may not do

- Delete a slice row, a decision, a carry-forward entry, or a revision. Withdrawal is a status, not a deletion.
- Plan a slice, write a slice plan, or run work. A revision changes what the goal asks for; `mode:next` is what acts on it.
- Touch a slice plan's `plan.md` or its `revisions/`. A goal revision and a slice-plan revision are independent records with independent lifecycles: a goal-level change writes a goal revision and the affected slice records it as a pointer, never by editing the other artifact's log. A change to a slice plan is that plan's revision through `starcrew-plan mode:revise`.
- Reopen a sealed revision. A second change to the same thing is a new file with `supersedes: [R02.1]`.
- Implement an unconfirmed, blocked, or dropped revision.
- Queue a goal revision as worker work. Goal amendments are document-only; `mode:next` and `mode:check` carry their effect into slice plans, and only a slice plan's code-reaching revisions enter `starcrew-work`'s revision scheduler.
