---
suite: sassy-skills
artifact: reference
---

# Workspace mode — list, create, and resume selective workspaces

Read the shared sections in `SKILL.md` first. This file is for `git.repo: workspace` only. The workspace's primary config is authoritative across every managed copy.

1. **Resolve the primary workspace and its toolbox.** The toolbox lives at `.sassywares/workspace/worktree/` (`create`, `list`, `resume`, `_lib.sh`). Installing it is setup's job; if it is missing, say to run `sassy-setup`, never hand-run `git worktree`. Config is read from the primary root, even when invoked from inside a managed workspace. `worktrees.enabled: true` is permission: list is read-only; create runs only on a human ask or a run's accepted offer.
2. **List (`list`, the default).** Run `.sassywares/workspace/worktree/list` and print the `SLUG / BRANCH / STATUS / WORKING / SUPPORTING / PATH` table as it prints. `--path` prints managed roots, `--env <slug|branch>` verifies one workspace and prints its identity. A `partial` row is not ready; resume or report it. Exit `3` from `--env` means no match, distinct from a drift/refusal exit `1` and usage exit `2`.
3. **Select before create.** Follow `sassy-setup`'s `references/branching.md`: propose working repos (affected), supporting repos (required dependencies), dependency groups from `worktrees.groups`, and excluded/unrelated repos; wait for the user's confirmation. Pass the confirmed selection as comma lists or repeated flags:

   ```bash
   .sassywares/workspace/worktree/create <branch> \
     [--working repo,repo] [--supporting repo,repo] \
     [--group name] [--exclude repo,repo]
   ```

   Prefer the project's configured `<worktrees.create>` wrapper when present (`detect.sh --worktree-script create`), which runs the same contract with project-specific prepare work. A working repo also appearing in a group stays working; supporting selections deduplicate; a repo both selected and excluded is refused. Unknown groups/repos, a symlinked repo, a branch equal to a configured base, an unavailable base, an existing feature branch held outside the managed root, or an existing workspace with the same branch but a different explicit selection all stop before writing. The toolbox never moves or resets a primary checkout.
4. **Check the identity contract.** stdout is only the identity block: `WT_PATH`, `WT_BRANCH`, `WT_SLUG`, `WT_NAMESPACE`, then `WW_ROOT`, `WW_PATH`, `WW_BRANCH`, `WW_SLUG`, `WW_NAMESPACE`, `WW_WORKSPACE`, `WW_WORKING`, `WW_SUPPORTING`; narration is stderr. Exit `0` without all lines is "workspace is real but unprepared": report the printed block and stop. A non-zero exit is a refusal; give its message verbatim. On a completed workspace, `create <branch>` with no new selection flags verifies the existing workspace and returns the recorded selection; `resume <slug|branch>` does the same without creating anything.
5. **Report.** Name the managed root (`WW_PATH`), branch, namespace, working repos, and supporting repos, and state that the primary checkouts were not switched. For a run, use `WW_PATH` as the working root and `WW_PATH/<repo>` per selected repo, and rebind any plan per `sassy-setup`'s `references/plan-staging.md`. The managed root also carries a copy of the primary config, approved root files, and baseline/identity under `.sassywares/workspace-worktree/`; never edit the baseline or identity. Use `resume` after an interruption so a partial/drifted workspace fails closed instead of being assumed ready. A no-selection `create` on a partial workspace refuses and prints the original approved members to retry with; retrying verifies existing members and completes only missing ones. A stale lock or interrupted copy state refuses without deleting unknown work; resolve it manually (P2 recovery).
6. **Verification and drift.** `resume` and `list --env` verify identity, member registration, and copied-file baselines. If a member was moved, switched branches, detached incorrectly, or a baseline was changed, report the exact refusal and stop; never patch the manifest or move a checkout by hand. `remove` in a workspace reaches only the P1 teardown seam, which refuses and removes nothing; do not work around it with raw `git worktree remove`.

| Rule | Requirement |
|------|-------------|
| Selection is confirmed each time | Never infer working/supporting/exclusion from config `groups` or from the diff without showing the proposal and getting a yes. Groups are reusable named sets, not automatic selections. |
| Primary stays untouched | Managed checkouts live under `worktrees.dir`, never inside the primary workspace. The primary repos' branches, indexes, and files stay unchanged. |
| No copy-back, no removal in P1 | Approved root files are isolated copies with a baseline. Never reconcile or write them back to the primary workspace, never run the snapshot from a managed root, and never remove a workspace in P1. |
| One branch across working repos | Working repos share the confirmed feature branch, each cut from its own resolved base; supporting repos stay detached at their own base. Never force a base or reuse an existing branch from outside the managed root. |
