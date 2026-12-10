---
suite: sassy-skills
artifact: reference
generated_by: sassy-goal@0.18.0
---

# Mode: revise — one turn of feedback on a settled goal

**One turn, one revision file.** A goal is revised the same way a plan is: `goal.md` stays the current truth, and `revisions/` keeps what it used to say. Read the `sassy-plan` skill's `references/revision-format.md` before writing a line of it — the file shape, the three item classes, and the seal are the same, and this mode only adds what is different about a goal.

## Steps

1. **Precondition.** Read `goal.md`. A `draft` goal is not revisable — it is still being grilled, so send the user back to `mode:write`. Check both staged and landed work per `plan-staging.md`. If a slice is being grilled or is `Planned` or `Shipped`, say which and stop: a goal's shape is settled between slices, not under one.
2. **Open the file.** `revisions/R<nn>-<slug>.md`, `nn` the next free number in the goal's own folder, `status: open`, with the user's words verbatim under `## Asked`. Slice plans keep their own `revisions/` and are never touched from here: a revision belongs to the artifact whose line it changes, so a change to a slice's plan is that plan's revision, not the goal's.
3. **Split it into items**, each `amend`, `gap`, or `scope`, and each naming what it targets in `goal.md` — a cross-slice decision, the landscape, the coexistence rules, the done-when, the non-goals, or the slice table.
4. **Apply it to `goal.md`.** Append a decision or a carry-forward entry; amend the done-when; add a slice to the table; mark a slice `Withdrawn — R<nn>` with its reason, never deleting a row. If `status` is `done`, set it to `active` in this same edit — a revised goal is no longer verified as a whole.
5. **Record it.** Add the row to `goal.md`'s `## Revisions`, set `updated`, and seal in one edit once the change is persisted — `status`, `commit`, `## Recorded`.
6. **Report** the revision path, the items, and the next command: `mode:next` when the change adds or reshapes a slice, or `mode:check` when it only narrows what a shipped slice must prove.

## What it may not do

- Delete a slice row, a decision, a carry-forward entry, or a revision. Withdrawal is a status, not a deletion.
- Plan a slice, write a slice plan, or run work. A revision changes what the goal asks for; `mode:next` is what acts on it.
- Touch a slice plan's `plan.md` or its `revisions/`. That plan's own revision does that, from `sassy-plan mode:revise`.
- Reopen a sealed revision. A second change to the same thing is a new file with `supersedes: [R02.1]`.
