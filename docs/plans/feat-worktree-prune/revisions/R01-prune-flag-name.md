---
artifact: revision
r: 1
date: 2026-12-08
generated_by: sassy-plan
status: open
supersedes: []
phases: [P1]
commit: null
---

# R01 — the opt-in should be named `worktrees.prune`

## Asked

> I think the flag should just be worktrees.prune and if it's on it's on if it's not on it's not on i think that would be the better approach what do you think

Confirmation on the follow-up: "yes".

The user's point is the shape of the switch, not the behavior it turns on: one boolean that reads as on or off, with nothing else riding on it. Every guard and ordering rule the brief already settled stands unchanged.

## Items

- **R01.1 — amend · P1.** The opt-in key is `worktrees.prune`, a boolean, default `false` — on means the cleanup happens, off or absent means it does not, with no second mode, no value other than `true`/`false`, and no extra key beside it.
  - Superseded: `worktrees.remove_after_merge` wherever `plan.md` named it — D1's key line and the P1 config/schema work bullet — and the lines that describe the value's behaviour without naming it (D8's invalid-value clause and the QA rows that set or break the key) gained the new name, so no reader can find the old one.

## Recorded

- Every line of `plan.md` that named the key now names `worktrees.prune`. The trigger (an observed merge, including an already-merged PR, after every `after_merge` hook succeeds), the identity guard (only the managed checkout the run is standing in), the project's `remove` script with the slug and no `--force`, the main checkout as the single config source, the fail-closed reporting, and the absence of any background sweep or bulk path are all unchanged.
- Plan-only: nothing in `plan.md`'s scope moved, so no phase was added or withdrawn. The rename reaches code at P1 — the checkpoint commit `74f07a8` still ships `worktrees.remove_after_merge` in `.sassywares/config.yaml`, the `--check` accepted-leaf set, `cleanup-worktree`, `sassy-babysit/SKILL.md`, `README.md`, `docs/concepts.md`, `AGENTS.md`, the worktree references, and both tests — so this revision stays `open` and its `commit` stays `null` until that rename is committed.
