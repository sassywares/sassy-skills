---
title: Validate new paired hook declarations separately from an existing workspace's pinned lifecycle contract
category: skills
tags: [worktree, workspace, lifecycle, hooks, validation, pins, migration, identity]
created: 2026-12-26
---

## Context

Workspace worktrees now require each lifecycle scope — the root and every
repo-local opt-in — to declare both `create` and `remove`, or neither. Existing
managed workspaces predate that rule: the primary-owned lifecycle state recorded
the exact hook paths that provisioned them, including a blank line for a
single-sided legacy declaration. Applying the new shape rule everywhere would
make those retained groups impossible to retry, list, resume, or remove, while
skipping the rule for configured projects would let a new unpaired scope slip
through. The pin is a record of what was approved and provisioned, not a template
to reconcile back toward the current config.

## Guidance

**Ask two separate questions — new declaration shape, then existing contract
authorization.** `ww_hook_pair_check`
(`skills/sassy-setup/assets/workspace-worktree/_lib.sh:331`) rejects a
single-sided declaration unless it was given an existing workspace root and
branch and `ww_hook_contract_pinned` (`_lib.sh:314`) verifies the managed home,
the scope's recorded contract file, ownership, and exact recorded `create`/`remove`
paths, including an absent side. `detect.sh --check` calls the validator with no
existing contract, so it reports drift (`skills/sassy-setup/scripts/lib/check.sh:645`);
new `create` and `expand` do the same (`create:182-183`, `expand:60`). Only an
existing workspace retry or lifecycle operation passes `--existing`, so legacy
pins remain valid without admitting a new unpaired scope.

**Confirm identity and selection before honoring legacy pins.** `create` reads
the existing manifest read-only, verifies the branch identity and that the
selection matches, and only then calls `ww_hook_pairs_validate --existing`
(`skills/sassy-setup/assets/workspace-worktree/create:163-181`). If the identity
check came second, a different branch sharing the managed slug would be
diagnosed as an unpaired declaration instead of a slug collision, and a changed
selection could be obscured by pin handling. Both checks happen before hooks or
writes; the collision fixture asserts the different-branch diagnosis, no hook
run, and unchanged contracts and manifest (`tests/workspace-worktree.sh:1483-1493`).

**Never auto-add the missing side or rewrite pins.** `--sync` keeps single-sided
declarations verbatim and leaves project scripts untouched; the single-sided
declaration still reports as drift (`tests/workspace-worktree.sh:1431-1456`).
The contract file is written once with exclusive creation on fresh lifecycle
state and compared exactly on later operations (`_lib.sh:393-397`), so adding a
counterpart in primary config without a transition blocks lifecycle work and
leaves the recorded contracts byte-identical
(`tests/workspace-worktree.sh:1495-1501`). For a retained group, leave the
pinned paths in place or plan an authorized retirement while the old paths are
still active. Legacy create-only pins still retry with only their pinned create
hooks, list/resume verify, and legacy remove-only pins still execute pinned
teardown during safe removal (`tests/workspace-worktree.sh:1458-1535`).

**Prove both the refusal and the preservation.** A pair-changing test needs all
four faces: paired and absent declarations pass; every new single-sided root or
member declaration is refused with no hook execution, checkout, or manifest
mutation; sync preserves the declaration without inventing a counterpart; and a
retained legacy group still retries, verifies, and removes with its contracts
byte-identical. Asserting only that check reports drift would leave the
legacy-safe path or the no-rewrite pin protection unpinned.

## Applicability

Any tightening of a lifecycle/config declaration that existing managed artifacts
already recorded a contract for, where automatic migration would break retry,
verification, or teardown. It does not apply to fresh resources with no recorded
contract, or to fields not pinned in private state. The general rule: validate a
new declaration's shape separately from authorizing operations against an
existing recorded contract, verify identity before trusting that record, and
offer no implicit rewrite of it.
