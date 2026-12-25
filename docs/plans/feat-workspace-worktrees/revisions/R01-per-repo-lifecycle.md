---
artifact: revision
r: 1
date: 2026-12-25
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: [P1, P2, P3, P4]
commit: bcddb0a83b289c1bb310a782466849fb834f3564
---

# R01 — Workspace lifecycle belongs to individual repositories

## Asked

> The problem here is that the fields such as copy and create and start and stop, all those were about single-repo worktrees, but in a workspace we have multiple repos, which means we would need separate scripts per repo, so our config's shape would have to be different

## Items

- **R01.1 — amend · P1–P4.** Use workspace-root and repo-local `create`/`remove` scripts, with workspace repo membership explicitly opt-in. Use read-only copy declarations in the root create script to retain the toolbox’s copy validation, preview and baseline; repo scripts own other repo-local preparation. Keep shared workspace policy and root-file reconciliation distinct. This affects setup validation and preview, checkout/expansion, runtime coordination, guarded group teardown, and the Knit pilot. Existing single-repo configuration is unchanged.
  - Supersedes D8 in part: “Starting the selected runtime is a separate user action through a workspace-level, project-owned entry point; Sassy supplies the workspace identity and selected repos rather than encoding the project's stack.” Explicit runtime start and a workspace-level user action still stand; runtime commands are project-owned and not suite config keys.

## Interview

- **R01-Q1 — Who owns shared runtime resources?** Recommendation: keep shared selection and root copies under workspace policy and declare optional lifecycle scripts and local copy policies per member. Keep a single group start/stop action, but let a named member such as Knit’s `infra` own shared dependencies, with declared order rather than duplicate side effects or an implicit global override. Alternative: a distinct optional workspace-level shared-service hook alongside member hooks. Consequences: this changes the unreleased workspace schema, script resolution and lifecycle fixtures, so pause the Knit pilot until the design is confirmed and proven offline.

  - Follow-up (verbatim):

    > instead of having a root.copy flag, we can keep the same single-repo script setup and have the instructions be there for the root, say worktrees.create points to whatever needs to be copied and whatnot from the root, and then the per-repo-scripts do the per-repo things
    >
    > absense of a repo from the list means worktrees for it are disabled
    >
    > Does that make sense? Also, we only specify create and remove as the two scripts in repos, so in workspaces do we really need to specify stop and start as well? What is the reasoning behind it?

  - Settled direction from the follow-up: use root `worktrees.create`/`remove` for root work rather than a public `root.copy` key; use per-repo scripts for member work, and make absence from the member map an opt-out for both working and supporting checkouts. A selected required dependency missing from the map is a blocker, not permission to use its primary checkout. Preserve copy preview and reconciliation with baseline-aware toolbox support for root scripts, rather than guessing which arbitrary script writes to reconcile.
- **R01-Q2 — Does Sassy own runtime start/stop?** Recommendation: keep only `create`/`remove` in the workspace and member config. `create` prepares files, never starts services. The project’s standalone runtime command receives the resolved workspace identity and remains an explicit user action. During guarded group removal, `remove` is responsible for verified teardown of its own resources. Add `start`/`stop` config only if Sassy is meant to offer a uniform independent runtime command and must discover the adapter itself. The confirmation below settles the design; Knit still needs its own approval.

- **Dispatch clarification:** The current standalone repo scaffold wraps its own `.sassywares/worktree/create`; the workspace scaffold calls the workspace toolbox once. The workspace toolbox should keep ownership of Git operations for the whole group, then invoke each repo’s preparation script with the verified member checkout and workspace identity. A member script does not call either Git create entry point again. Standalone and workspace modes can share a repo-owned preparation helper without sharing their Git wrappers.

- **Confirmation:** “sure, let's do it” — apply the workspace lifecycle amendment, not the superseded Knit setup preview.

### Superseded plan lines

> - D8: Creating the worktree leaves it ready to edit without starting services. Starting the selected runtime is a separate user action through a workspace-level, project-owned entry point; Sassy supplies the workspace identity and selected repos rather than encoding the project's stack. (user-approved)

> - Expose one project-owned workspace start/stop path separate from checkout creation. Pass confirmed workspace identity and selection; document how a project reports blocked capabilities and how QA records a required test as not run.

> - Add guarded group removal and final auto-prune under the primary workspace's flag. Prove identity, verify every repo and workspace file, and use the project-owned teardown for runtime resources. Report blockers and post-preflight partial failure without undoing delivery.

> - After offline proof and specific approval for the live run, agree the core-stack member selection and the test operation. Preview the setup changes; keep Knit-specific runtime support in Knit. No test pushes, provider changes, or copying secrets.

## Recorded

- **R01.1 applied.** Workspace members explicitly opt in via `worktrees.repos`. The toolbox owns Git; the primary root hook declares copied files and the primary root and member hooks prepare or tear down only the verified managed workspace. Standalone wrappers retain their contract. Runtime entry points remain in the project, outside Sassy config.
- **Offline proof.** The disposable workspace fixture verified hook ordering, config check/sync without hook execution, changed copy and lifecycle contracts failing closed, retry without overwriting edits or repeating completed hooks, expansion preparing only additions, and guarded reverse teardown preserving branch refs. Standalone worktree, cleanup, and toolbox-check regression fixtures passed. The focused reviewer’s findings were addressed by the publish-order fix and failure-path fixtures.
- **Not accepted or shipped.** Manual plan QA remains pending. Knit setup and the live pilot require their own approvals; no Knit checkout, build, service operation, data check, or push was made.
