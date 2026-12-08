---
type: feat
status: active
created: 2026-12-08
updated: 2026-12-08
---

# Worktree prune: remove this run's checkout after a merged PR

## Intent

A merged PR used to leave the run's managed checkout behind, because nothing acted on the merge the run had just observed, so every run accumulated one more worktree. This work adds an opt-in boolean key that lets `sassy-babysit` remove exactly the managed checkout the run is standing in, once it has observed the PR merged and every `after_merge` hook has succeeded. It removes nothing else: not another checkout, not a branch, never by force, and never in the background. The implementation is already checkpoint-committed on `feat-auto-worktree-cleanup` (`74f07a8`); this plan records its intent and gates so the run has a ledger before the flag's name changes.

## Decisions

- D1: The opt-in is `worktrees.prune`, a boolean, default `false`. (R01) Absent or `false` removes nothing; it is the user's yes to the cleanup. (user-directed, settled brief; from code: `.sassywares/config.yaml:99`)
- D2: The trigger is the merge the run observed — one this run merged, or one already merged when the run started — and only after every resolved `after_merge` hook has succeeded. A hook that fails or blocks means no removal. (user-directed, settled brief; from code: `skills/sassy-babysit/SKILL.md:65`)
- D3: The cleanup is the run's **last filesystem action**, because the checkout it removes is the one the run was working in; the report afterwards comes from the main checkout. (user-directed, settled brief; from code: `skills/sassy-babysit/SKILL.md:65`)
- D4: It removes only the run's own managed checkout: `list --env <head>` names the checkout for the PR head, and its physical path must equal the checkout the run is standing in. A checkout the run did not take — even one holding the same repo — is left in place. (user-directed, settled brief; from code: `skills/sassy-babysit/scripts/cleanup-worktree:100-115`)
- D5: Removal goes through the project's configured `worktrees.remove` script, resolved by `detect.sh --worktree-script remove`, with the slug and **no** `--force`. A dirty tree, unpushed commits, or a failed project step leaves the checkout; the branch always survives. (user-directed, settled brief; from code: `skills/sassy-babysit/scripts/cleanup-worktree:130-143`)
- D6: The opt-in and `worktrees.remove` are read from the **main checkout's** `.sassywares/config.yaml`, the same copy the toolbox reads, so a stale copy in the run's checkout can never enable, disable, or redirect the removal. (user-directed, settled brief; from code: `skills/sassy-babysit/scripts/cleanup-worktree:71-79`)
- D7: `list --env` prints its no-match as exit `3`, distinct from an ambiguous or broken lookup's `1`, so the cleanup treats "nothing there" as the no-op it is and never swallows a real failure. (from code: `skills/sassy-setup/assets/worktree/list:26-29`, `tests/worktree-create.sh`)
- D8: Failure posture is fail-closed and reported: an invalid `worktrees.prune` value (R01), an ambiguous lookup, a missing toolbox file, or a refusing project script leaves the checkout and the branch in place with a diagnostic, and is never retried with force. (from code: `skills/sassy-babysit/scripts/cleanup-worktree:72-79`)
- D9: There is **no background pass, no list walk, and no bulk path** — one checkout per run. Removing several stays `list`, one confirmation, then one `remove <slug>` per checkout. (user-directed, settled brief; from code: `skills/sassy-setup/references/worktree.md:208-247`)
- D10: This key is the one standing exception to "config is permission": the switch is the user's yes, so the merge does not re-ask — while still touching only the checkout the run took. (user-directed; `AGENTS.md` Conventions, Config is permission)

## Constraints

- The suite stays project-agnostic: nothing Sassywares-specific enters `skills/`.
- The cleanup must never read the run checkout's config, never remove a checkout the run did not take, and never pass `--force`.
- The fixture in `tests/worktree-cleanup.sh` writes the arguments its `remove` stub receives, so adding `--force` or a bulk path fails the suite rather than passing quietly.
- `# worktree-version:` and `WT_VERSION` move together if the toolbox changes at all.
- `.sassywares/config.yaml` stays the only user-editable file under `.sassywares/`; the toolbox is suite-owned and read-only.

## Phase tracking

| Phase | Goal | Status |
|-------|------|--------|
| P1 | The opt-in key, its cleanup script, the babysit ordering, the docs, and the proof land together | Done |

Status values: `Pending` | `In progress` | `Blocked` | `Done`

`Done` on a phase means its code was approved and every QA row for it is `Done`.

## Phases

### P1 — Opt-in post-merge cleanup of the run's own checkout

**Goal:** After `sassy-babysit` observes its PR merged and every `after_merge` hook succeeds, a run with the opt-in enabled removes its own managed checkout through the project's `remove` script, without force and without touching anything else.

**Why this slice:** The key, the script, the skill's ordering, the docs, and the proof are one behavior end to end — a key nobody reads, or a script the skill never calls, is not half the feature, it is none of it.

**Review:** logic

**Work (vertical):**
- Config/schema: `worktrees.prune` (R01) as an accepted boolean leaf in `skills/sassy-setup/scripts/lib/check.sh`, its row and small example in `skills/sassy-setup/references/config.md`, and the worktree reference's removal contract in `skills/sassy-setup/references/worktree.md`.
- Toolbox: `list --env`'s no-match becomes exit `3` in `skills/sassy-setup/assets/worktree/list` and the vendored `.sassywares/worktree/list`.
- Script: `skills/sassy-babysit/scripts/cleanup-worktree` — reads the main checkout's config, proves the run is standing in the managed checkout for `<head>`, resolves the project's `remove`, runs it with the slug and no `--force`, and reports a refusal or failure.
- Skill: `skills/sassy-babysit/SKILL.md` runs the cleanup after the `after_merge` hooks on an observed merge (including an already-merged PR), as the run's last filesystem action, and reports from the main checkout.
- Docs: `README.md`, `docs/concepts.md`, and `AGENTS.md` describe the opt-in, its guards, and the absence of a sweep.
- Tests/config: `tests/worktree-cleanup.sh` (the removal contract end to end), plus `tests/worktree-create.sh`'s exit-`3` pin and the roster test's check/sync cases for the key.

**Done when:** With the opt-in `true`, a run standing in its managed checkout removes it after the merge and its hooks, runs the project's `remove` with one slug and no `--force`, leaves the branch, and names the main checkout to continue from; with the key absent or `false`, with a failed hook, with a dirty checkout, from a second checkout, or with a broken lookup, nothing is removed and the reason is reported.

#### QA — P1

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P1-Q1 | With `worktrees.prune: false` (and with the key absent) (R01), babysit a PR to merge from a managed worktree: the checkout still exists and the report says the key is off | Manual | Done | passed — user confirmed "all approved, all good" at the gate, 2026-12-08. Set up: a throwaway repo with `worktrees.enabled: true`, its own `origin`, and one open PR from a run worktree. Passing looks like: after the merge, `git worktree list` still shows the run's checkout. |
| P1-Q2 | With the key `true`, a run that merges its PR has its own checkout removed after the `after_merge` hook, the branch still resolves, and the report names the main checkout | Manual | Done | passed — user confirmed "all approved, all good" at the gate, 2026-12-08. Same fixture plus an `after_merge` hook that succeeds. Passing looks like: the run's path is gone from `git worktree list`, `git branch --list <head>` still lists it, and the report says where to continue. |
| P1-Q3 | With the key `true` but a failing (or blocking) `after_merge` hook, the checkout is left and the failure is reported as the reason | Manual | Done | passed — user confirmed "all approved, all good" at the gate, 2026-12-08. Point the hook at a command that exits non-zero. Passing looks like: the checkout is still listed and no removal is claimed. |
| P1-Q4 | A dirty checkout, or a project `remove` that refuses, leaves the checkout in place and is reported without a forced retry | Manual | Done | passed — user confirmed "all approved, all good" at the gate, 2026-12-08. Dirty the run's checkout with one uncommitted file. Passing looks like: the checkout survives, the report names the refusal, and no `--force` appears anywhere in the output. |
| P1-Q5 | A second managed checkout of the same repo, on another branch, is untouched by a run that merges its own PR | Manual | Done | passed — user confirmed "all approved, all good" at the gate, 2026-12-08. Create two checkouts; merge only the first PR. Passing looks like: the other checkout is still listed and unmodified. |
| P1-Q6 | The key's effect is read from the main checkout: flipping it only in the run's own copy changes nothing | Manual | Done | passed — user confirmed "all approved, all good" at the gate, 2026-12-08. Set the run copy to `false` while the main copy says `true` (and the reverse). Passing looks like: the outcome follows the main checkout every time. |
| P1-Q7 | An invalid `worktrees.prune` value (`maybe`) (R01) leaves the checkout in place and reports the value; `detect.sh --check` names the key as drift | Manual | Done | passed — user confirmed "all approved, all good" at the gate, 2026-12-08. Passing looks like: no removal, a diagnostic quoting the value, and one drift line from `--check`. |

## Revisions

Every turn of feedback after the read-back opens one file under `revisions/`. This table is the index; the file is the record.

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
| R01 | 2026-12-08 | amend | P1 | the opt-in is named `worktrees.prune`; scope unchanged | applied |
