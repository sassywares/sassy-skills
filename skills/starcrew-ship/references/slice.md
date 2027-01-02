---
suite: sassy-skills
artifact: reference
generated_by: starcrew-ship@1.0.0
---

# Target: slice

A plan whose frontmatter carries `slice` (the slice ID) and `goal` (the path to the parent `goal.md`) — one slice of a `starcrew-goal` goal. The goal itself is never closed here: `goal.md`'s `status: done` belongs to `starcrew-goal mode:close` alone, after every slice has been checked.

Before preview or write-back, the slice plan must satisfy the phase completion rule in the body. Otherwise stop and name the unfinished phases or invalid withdrawals; do not set either `done` or `Shipped`. The interrupted close-out exception still checks this rule before repairing the slice row.

## Gate summary lines

- The slice ID and the parent `goal.md` path.
- That the slice's row in `goal.md` becomes `Shipped` and `goal.md` joins the commit.
- That babysit will not merge, and why: `starcrew-goal mode:check` has to run against the open PR first.

## Step 4 — two writes, one commit

The commit worker sets that slice's row to `Shipped` in `goal.md`'s slice tracking table and names `goal.md` in the commit, because `starcrew-commit` stages named files only. It lands in the same edit set as the plan's `status: done`: a slice marked `Shipped` whose plan still reads `active` is a contradiction the next reader has to resolve by hand, and a plan marked `done` whose slice still reads `In progress` sends `mode:check` looking for work that already shipped.

## Babysit

Forward `merge:off` whatever `pr.merge` says or the caller asks for. Never merge: `mode:check` needs the PR open.

## Closing report

End with the next instruction for `starcrew-goal <goal path> mode:check` rendered per the `starcrew-setup` skill's `references/harness.md`, and say in one line that the goal's own `status: done` is still `mode:close`'s to write once every slice is `Done`. When the run carried a ticket, add its one-line closeout result, with the prepared update only when it is incomplete.
