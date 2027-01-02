---
suite: sassy-skills
artifact: skill
generated_by: starcrew-goal@1.0.0
name: starcrew-goal
description: >-
  Run a large project or major feature that one plan cannot hold — a migration,
  an epic, a milestone, a whole-app rewrite — as a goal split into slices, each
  of which plans, ships, and is checked on its own. mode:write (default)
  grills and writes the goal; mode:revise splits feedback into independent
  revisions; mode:next plans the next slice via starcrew-plan; mode:check validates a shipped slice and records carry-forward;
  mode:close verifies the whole goal before the last PR merges. Use when work
  is too big for one plan, spans several PRs, or the user says goal, epic,
  milestone, or migration.
argument-hint: "<idea | goal path> [mode:write|revise|next|check|close] [slice:<ID>]"
---

# Starcrew Goal

**Outcome:** a goal folder whose `goal.md` holds the intent, the cross-slice decisions, and a slice table — then, one slice at a time, a slice plan written when that slice starts, shipped through the usual `starcrew-work` → `starcrew-ship` path, checked against its plan, and carried forward; finally the whole goal verified and marked `done`.

**One slice ships at a time, and every slice ships something complete.** A slice is its own plan → work → ship. It never leaves a half-built layer behind for a later slice to finish.

**The user drives every step.** Each mode ends by printing the next instruction, rendered for this harness per the `starcrew-setup` skill's `references/harness.md`; nothing chains on its own. This skill never implements: code changes belong to `starcrew-work`, and `starcrew-cycle`.

**Config.** For configured direct delivery require `useAction` for `push` per affected repo after approval. Use `--context goal` with the connected `--run-id` when supplied, per the `starcrew-setup` skill’s `references/config.md` workflow contract. Precedence: explicit token > session instruction > config > skill default. New goals and slice plans use the project store in the `starcrew-setup` skill's `references/plan-staging.md`; read it before resolving or creating a goal. `artifacts.plans` is their delivery location; `git.repo` and `commit.branch` decide how check and close persist. `hooks.goal.<goal-folder>` decides the project steps `mode:next` and `mode:close` fire — keyed by the goal folder's full name, `<type>-<slug>`.

**Harness.** Asking for a decision, loading another skill, dispatching an agent, and any command you hand the user follow the `starcrew-setup` skill's `references/harness.md`. Read it once per run, before the first of those.

## The goal

A goal is a `<type>-<slug>/` folder: `goal.md` plus one directory per started slice, `NN-<slice-slug>/plan.md`, where `NN` matches the slice ID (`S1` → `01-`) and the plan gets its own `revisions/` with its first revision, like any ordinary Starcrew plan. `references/goal-format.md` owns the `goal.md` format, the slice statuses, and the template — read it before writing or revising `goal.md`.

`goal.md` carries its own frontmatter `status` — `draft` while it is being written, `active` once it is settled, `done` once it is verified — and `references/goal-format.md` owns which mode writes each and which modes read it. A goal is written while it is grilled: `mode:write` creates it as `draft` and appends a section per settled branch, so the file, not the conversation, is the ledger. `mode:write` flips it to `active` only on the confirmed read-back, and `mode:revise` reopens a `done` goal to `active` only when it applies an accepted revision; only first-slice execution lands it in the repo. After landing, use the goal from the selected checkout, then the merged base for future slices.

When reading or resuming an existing goal in any mode, apply “Historical skill names” in the `starcrew-setup` skill's `references/plan-resolution.md` to `goal.md`, nested slice plans and both revision logs. Keep the status check first.

Slice statuses run `Pending` > `Planned` > `Shipped` > `Done`, plus `Blocked`. `mode:next` sets `Planned`, `starcrew-ship` sets `Shipped` (and babysits an open slice PR without merging), `mode:check` sets `Done` and records the delivery PR link when one exists.

## Modes

| Mode | Load | Runs | It ends with |
|---|---|---|---|
| `write` (default) | `references/write.md` | an idea, or an existing goal's first grill | a new `goal.md`, and the `mode:next` command |
| `revise` | `references/revise.md` | feedback on an `active` or `done` goal, between slices, split into independent revisions | the revision records, `goal.md` amended only where confirmed, and the next command |
| `next` | `references/next.md` | previous slice merged; on the base once `before_slice` has run | the `before_slice` hooks run, the slice's plan written, the slice `Planned`, and the work commands |
| `check` | `references/check.md` | on the slice branch after ship, before merge | the slice `Done`, carry-forward appended, pushed with the slice |
| `close` | `references/close.md` | on the last slice's branch after its check, before merge | `status: done` (or `active` with a slice to add), pushed with the last slice, then the `after_close` hooks run |

Resolve the mode: an explicit `mode:` token wins. With none, it is `write` — an idea creates a goal, and a path to a settled goal folder means `mode:revise`. Read the one reference for that mode **and only that one**. If an explicit goal path is missing, stop and report it rather than treating it as an idea; a staged path can disappear when its first slice lands.

**A settled goal is amended, never re-grilled.** `write` creates and `revise` amends: once a goal is `active` or `done`, feedback goes through `mode:revise`, which records one revision per coherent, independently decidable change under the `starcrew-plan` skill's `references/revision-format.md`. `write` on an `active` or `done` goal routes the feedback to `mode:revise` rather than editing in place. A `done` goal stays `done` while revisions are unconfirmed, blocked, or dropped, and reopens to `active` only in the edit that applies an accepted revision. Goal and slice-plan logs have independent lifecycles.

**Every mode reads the goal's `status` before it does anything else.** `write` owns `draft` and is the only mode that may open one. `next`, `check`, and `close` refuse a `draft` goal and send the user back to `mode:write` — `next` before the `before_slice` hooks and the base check, so a half-written goal can never fire a project's hook, and never gets a slice planned against it. `next` names any unconfirmed `open` or `blocked` goal revision and never acts on it; an unrelated ready slice or confirmed accepted revision is not blocked by a sibling, but if the picked slice or done-when is its target, resolve it through `mode:revise` first.

```text
write → next → work → ship → check → next → … → ship → check → close
```

**Check and close only a landed goal.** After checking status, if the goal is still in the project store, stop and point at work on its planned slice rather than validating or editing the staged goal.

## Persisting

`check` and `close` commit on the slice branch so `goal.md` merges with the slice; `mode:revise` persists its confirmed amendment and revision records per `git.repo` the same way. Every mode that edits `goal.md` — `write`, `revise`, `next`, `check`, `close` — sets its frontmatter `updated` to today in that same edit. Persist exactly like `starcrew-ship` steps 4–5, per `git.repo`:

- **A remote** — dispatch a `worker`: *load the `starcrew-commit-push-pr` skill and follow it with `branch:current` and `babysit:off`*, which commits, pushes, and updates the slice's open PR. Under `commit.branch: current` there is no PR: the worker loads `starcrew-commit` with `branch:current`, then pushes the head to its upstream — never forced; a non-fast-forward rejection is a stop-and-report.
- **`workspace`** — commit each affected repo on the run's shared branch, run `<CLI> workspace snapshot` for `goal.md` and the docs at the root, then push each repo. A missing or outdated snapshot script is a blocker: say to run `starcrew-setup`.
- **`none`** — nothing persists. Report that `goal.md` and any fixes are uncommitted, and carry on: the mode still runs its hooks and reports.

Report what actually persisted: commits and pushes, workspace snapshot, or uncommitted changes as applicable. Give only actual PR URLs, never synthetic links; offer a watch only for an actual open PR, not a direct push, no-repo run, or already-merged delivery.

## Hooks

`hooks.goal.<goal-folder>` in the project config, keyed by the goal folder's full name, `<type>-<slug>`, injects the project's own steps. Resolution, entry syntax, ordering, and failure behaviour are the config reference's contract.

| Point | Owner | Fires |
|---|---|---|
| `before_slice` | `mode:next` | after the slice is picked, before the base check and the grill |
| `after_close` | `mode:close` | after the status is persisted, before the report — on `done` and on a goal left `active` |

- **The goal is off-limits; bases end level.** A goal hook never edits `goal.md` or the slice plan, or changes the goal status, `mode`, or `branch`. Anything else is the project's call — switch to the bases, pull, rebase, commit, push, migrate a dev database, seed, notify — provided every base it touches ends level with its remote, which `mode:next` verifies right after `before_slice`. Entries are idempotent.
- **Not PR-keyed.** `commit.branch: current` does not suppress them; they fire in `remote`, `workspace` (once, at the workspace root), and `none`.
- **Fail closed.** A missing skill or a `blocked` result stops that mode, and no plan is written on a blocked `before_slice`; the report names what ran or where it stopped. A `needs-decision` result goes to the user. This skill has no approval gate, so the report is where a hook becomes visible.

## Hard rules

| Rule | Requirement |
|------|-------------|
| Writing never implements | `mode:write`, `mode:revise`, and `mode:next` produce documents only. Fixes in check and close go through `starcrew-cycle`. |
| Complete slices | Push back on any slice that does not ship a working outcome on its own; re-cut it before the goal is written. |
| One slice in flight | Never plan a slice while another is `Planned` or `Shipped`. No parallel slices. |
| Draft is never sliceable | `next`, `check`, and `close` read `status` first and refuse a `draft` goal, sending the user back to `mode:write`. Only `write` opens a draft, and only a confirmed read-back flips it to `active`. |
| Plan at slice start | A slice's plan is grilled and written only when `mode:next` starts it — never upfront. |
| Settled stays settled | The goal's decisions and every carry-forward entry reach each slice grill as settled; they are never re-asked. |
| Carry-forward is append-only | One entry per checked slice; never edit or remove an earlier one. |
| Done is history | A revision never re-cuts, renumbers, or rewrites a `Done` slice or its plan. |
| Revisions are independent | One revision per coherent change; each has its own interview, status, and outcome. A blocked, dropped, or unconfirmed revision is never implemented. |
| No unchosen gaps | A slice or the goal turns `Done` only when every gap is fixed, deferred to a named slice, or accepted with a recorded reason. |
| Never default | Never push to a base branch outside `commit.branch: current`; never force-push. |
| Goal hooks fire in place | `before_slice` runs in `mode:next` after the pick and before the base check and the grill; `after_close` runs in `mode:close` after the persist and before the report. A blocked hook or a missing skill stops that mode, and the report names what ran. |

## Non-goals

No auto-chaining between slices or modes, no parallel slices, no auto mode (a future follow-up), and no dependency on any framework outside this suite.
