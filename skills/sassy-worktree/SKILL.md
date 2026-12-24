---
suite: sassy-skills
artifact: skill
generated_by: sassy-worktree@0.19.0
name: sassy-worktree
description: >-
  Run more than one agent, or more than one line of work, in the same repo or
  across a workspace: a worktree or selective workspace per branch, each with its
  own derived namespace, created and torn down safely. Use when asked for parallel
  work, a second checkout, or to see what a worktree looks like, and when a run
  offers one and the user accepts.
argument-hint: "[slug] [mode:list|create|resume|remove|expand|reconcile|start|stop]"
---

# Sassy Worktree

**Outcome:** a checkout per branch that a run or a human can use without touching the main one — created and removed without losing work — or a table saying what exists and what is safe to delete.

**Config.** Resolve `.sassywares/config.yaml` (nearest, walking up) per the `sassy-setup` skill's `references/config.md`. `worktrees.enabled` decides whether a checkout is available at all — permission, never an instruction to take one; `worktrees.dir` is read by the scripts, not by you; `worktrees.create` and `worktrees.remove` name the project's own prepare and teardown scripts; in a workspace `worktrees.start` and `worktrees.stop` name the separate project-owned runtime scripts; `worktrees.prune` is not this skill's — `sassy-babysit` reads it to remove the run's own checkout after a merged PR and its `after_merge` hooks. Precedence: explicit token > session instruction > config > skill default. Read the `sassy-setup` skill's `references/worktree.md` before the first mode: it owns the directory, the streams, the refusal, and the script-order rules the scripts implement, and its `references/config.md` Lifecycle owns the two keys' shape and degrade.

**Harness.** Loading another skill, dispatching an agent, and any command you hand the user follow the `sassy-setup` skill's `references/harness.md`. Read it once per run, before the first of those.

## Modes

| Mode | Load | It ends with |
|---|---|---|
| `list` (default) | `references/list.md` (repo) or `references/workspace.md` (workspace) | the table of managed checkouts, as it prints, with each row's state |
| `create` | `references/create.md` (repo) or `references/workspace.md` (workspace) | a ready checkout or selective workspace and its identity, or one reported as real but unprepared |
| `resume` (workspace only) | `references/workspace.md` | a verified existing workspace and its identity, unchanged |
| `expand` (workspace only) | `references/workspace.md` | a read-only preview, or after confirmation and `--apply`, an in-place promotion or added working repo with edits preserved |
| `reconcile` (workspace only) | `references/workspace.md` | a deterministic baseline preview; only after confirmation and `--plan <digest>`, approved copied-surface apply with conflicts writing nothing |
| `start` / `stop` (workspace only) | `references/workspace.md` | ready/stopped through the project's runtime script, or `not-run` when a capability is unavailable |
| `remove` | `references/remove.md` | a deleted checkout or proven delivered workspace, retaining branch refs; guarded preflight reports blockers and never forces |

Resolve topology first: `git.repo: workspace` uses the workspace paths (`references/workspace.md` for list, create, resume, expand, reconcile, start, and stop; `references/remove.md` owns guarded removal and group prune), while a repo uses the single-repo references. Resolve the mode: an explicit `mode:` token wins. With none, it is `list` — the only mode that changes nothing; a request to add a checkout is `create`, to resume/verify a workspace is `resume`, to add a working repo or promote a supporting one is `expand`, to preview/apply copied root changes is `reconcile`, to start/stop the project's runtime is `start`/`stop`, to delete one is `remove`. Read the one reference for that topology and mode **and only that one**.

## Hard rules — every mode

| Rule | Requirement |
|------|-------------|
| The project's scripts are the entry point | A create, remove, start, or stop step runs `<worktrees.create>` / `<worktrees.remove>` / `<worktrees.start>` / `<worktrees.stop>` as `detect.sh --worktree-script` resolves them, never the toolbox directly. The resolver's degrade rule is `references/worktree.md`'s; the keys are `references/config.md`'s Lifecycle. |
| The scripts do the git | Never run `git worktree`, never delete a checkout or workspace by hand. `.sassywares/worktree/*` in a repo or `.sassywares/workspace/worktree/*` in a workspace owns all of it, including `expand`'s preview and confirmed in-place promotion. |
| Topology is explicit | In `workspace` topology, list/create/resume use the selective workspace toolbox; `none` has no worktrees at all — say so in one line and stop. Never create a checkout inside a nested repo to work around it. |
| Enabled is permission | `worktrees.enabled: true` lets a run *offer* a checkout. `create` runs on the user's yes, or on a human asking outright — never because the config allowed it. |
| Ours only | A checkout is managed when it sits under `worktrees.dir` **and** carries `.sassywares/config.yaml`. Never list or remove one that is not — another tool made it, or it was cut before the wiring. `create` says so when that happens. |
| Names come from the script | `WT_NAMESPACE` is derived once. Never build a database name, a compose project, or a device name by hand. |
| The identity is the contract | A repo create must exit `0` **and** print the four `WT_*` lines. A workspace create/resume must exit `0` **and** print the `WT_*` plus `WW_*` lines. Anything else is reported as "checkout is real but unprepared", never filled in from a guess. |
| Never force on your behalf | `--force` skips the dirty and unpushed checks. Only the user's explicit instruction passes it. |
| No judgement | This skill says what exists and what is safe to delete. Whether the work is correct is a different question, and not one it answers. |
| The main checkout is read-only here | Read config from it, list from it, never work in it on a run's behalf. |

## What worktree is not

Not a second clone: the checkouts share one object store and one branch lock, so two worktrees can never hold the same branch — which is the property that makes this safe and a `git clone` per agent unsafe.

Not a runner. In a workspace, runtime start/stop is a separate project-owned contract (`worktrees.start`/`worktrees.stop`) that receives the selection and namespace; `create` never starts or stops it automatically, and an unavailable port or provider is reported as `not-run` rather than blocking checkout or claiming a pass. In a repo the project's `create`/`remove` pair owns the stack, and this skill neither owns it nor guesses at it.
