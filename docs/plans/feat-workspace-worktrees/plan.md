---
type: feat
status: active
created: 2026-12-23
updated: 2026-12-25
---

# Workspace worktrees

## Intent

Let users set up and manage one isolated workspace per feature across affected repositories, without switching their primary checkouts. Use Knit as the representative workspace.

## Decisions

- D1: Create feature worktrees for affected repositories and isolated base checkouts for required dependencies. Omit unrelated repositories. Prefer this to replicating every repo or sharing writable paths into the original workspace: keep isolation without paying for every checkout. (user-approved)
- D2: Retain the shared feature branch name across affected repos, respecting each repository's own base. (user-directed; existing workspace branching contract: `skills/sassy-setup/references/branching.md:216–230`)
- D3: Setup discovers dependencies with the project and records reusable project-defined groups. For each task the agent proposes working repos, supporting repos and exclusions, and the user confirms before creation. Avoid both an unconditional dependency graph that overprovisions optional features and repeated discovery from scratch. (user-approved; e.g. Knit’s `bin/infra/up:22–35` supports optional profiles)
- D4: The current snapshot exclusion checks for a directory at each child's `.git`. A linked worktree instead has a file there. Never treat linked repos as workspace files or publish their contents into the workspace mirror. (from code: `skills/sassy-setup/assets/snapshot:193–206`)

- D5: At creation, copy approved workspace-level files from the local primary workspace, excluding repositories, secrets, runtime state and generated files. Keep edits to plans, docs, scripts and other workspace files isolated, discoverable and explicitly reconcilable back to the primary workspace without overwriting concurrent changes. No shared writable links and no snapshot mirror prerequisite. (user-approved)

- D6: Reconcile at ship as part of shipping approval, and independently on request, rather than waiting for removal or relying on manual sync. Record a creation baseline; show workspace changes, add new files, propose deletions, preserve primary-only changes, accept identical results and surface divergent edits for resolution. Snapshot from the primary workspace after reconciliation, never the selective copy. Refuse to discard unreconciled work at removal without explicit authorization. (user-approved; existing ship flow: `skills/sassy-ship/SKILL.md:65`)

- D7: Separate checkout availability from integration readiness. An unavailable provider-approved origin or occupied fixed port blocks only the dependent flow or test, not creation, coding, or unrelated checks. Identify the blocker and report the check as not run; never silently stop another app, change a provider allowlist, or claim a pass. The user can explicitly free the endpoint and retry. (user-approved; Knit example: `docs/handbooks/real-stack-ui-test-harness-handbook.md:62–64`)

- D8 (R01): Create hooks prepare the managed checkout without starting services. The project owns its separate runtime commands and reads verified workspace identity and selection from the toolbox. There are no Sassy runtime keys.

- D9: Expand an existing workspace on user confirmation, either by promoting a supporting checkout in place or by adding an omitted repo as a working repo. Show the proposed feature branch and existing edits before changing anything. A branch held elsewhere is a conflict, never an implicit move; leave both checkouts intact. Do not require rebuilding the workspace or restarting services just to expand Git scope. (user-approved)

- D10: Keep completed checkouts after partial creation or expansion rather than automatically rolling them back. Report readiness and blockers per repo; never mark a partial request complete. On retry verify checkout identity, preserve edits and resume only the missing work. (user-approved)

- D11: Honor the primary workspace's `worktrees.prune` setting. With `true`, the run may remove its workspace as a group only when every PR in its delivery is confirmed merged (no PR required for unchanged members), all post-merge hooks succeeded, and workspace-wide preflight finds no dirty checkouts, undelivered commits, or unreconciled workspace files. Blocked or unknown states retain the workspace with a reason. Off or unset means manual removal. Preflight all members before removing any, never force automatic removal, retain branches, and leave unrelated workspaces alone. (user-approved; single-repo precedent: `skills/sassy-setup/references/worktree.md:211–237`)

- D12: Offer workspace worktrees during normal eligible `sassy-work` runs when enabled, rather than requiring an explicit request. Present the proposed working and supporting repos for confirmation. Resume in the already selected managed workspace without re-asking; disabled or declined uses the existing in-place workflow. (user-directed)

- D13: Prove one real side-by-side runtime on Knit after offline lifecycle fixtures pass and the user approves the live run. Prove the selected integration works without disturbing the original; when a required provider endpoint is unavailable, prove the blocked/not-run report instead of changing provider settings or pushing test branches. (user-directed)

- D14: Leave existing workspaces unchanged unless a user explicitly enables workspace worktrees. Setup previews reusable dependencies, lifecycle entries, and the tooling/config changes before write approval; subsequent eligible runs offer a workspace worktree. (user-approved)

## Constraints

- Preserve the existing safety rules: prove ownership and use the primary project's authoritative configuration before teardown, never trust the workspace being removed (from code: `docs/solutions/skills/a-teardown-of-the-runs-own-checkout-reads-the-authoritative-copy.md:10–26`).
- Setup checks must detect stale toolbox files as drift, not report an optional upgrade (from code: `docs/solutions/skills/stale-toolbox-is-drift-not-an-upgrade.md:10–19`).
- Preserve the suite's user approval and project ownership rules. No mandatory command runner, GitHub-only workspace lifecycle, compose conventions, provider writes, secret copying, automatic service start, or implicit resource sharing. The pilot's project-specific adapter belongs in Knit, not the suite.
- Keep single-repo and disabled workspaces unchanged. Only offer a new workspace checkout under the existing new-branch policy; explicit in-place work retains its current behavior. No background prune or sweep.
- Verify canonical ownership and paths before writes and refuse overlaps, escapes, symlinks into the primary tree, and ambiguous identities. Preview and read-only list change nothing. Never adopt or reset an unrelated checkout or branch. Serialize competing operations on the same workspace and revalidate before mutation; a stale, competing or interrupted operation leaves visible state rather than gaining permission or claiming success.
- Worktree creation never carries uncommitted changes from the primary checkout. Supporting repos are isolated from their resolved bases, without feature branches unless promoted. Surface a dirty or diverged supporting checkout and preserve any edits or new commits before promotion or removal. A required repo/base that cannot be resolved stays blocked; an unavailable runtime integration does not block editing or verify that test.
- Workspace-root state and local runtime output are distinct. Never reconcile or publish credentials, transient files, generated output, private worktree metadata, or linked repos to the workspace snapshot mirror. Recheck approved files against their baseline and the current primary state before reconciliation; keep both changes on conflict and do not snapshot a partial or unapproved update.
- Remove only the proven managed workspace. Before changing anything, check all members and workspace files, including unpublished commits in supporting checkouts. Keep branch refs. A later teardown failure can leave a partial removal: report what remains and make retries safe, never force as recovery. Automatic pruning is the last operation after successful delivery, hooks and root reconciliation; it may stop but must not undo delivery.

## Deferred

- F1: Config and manifest spelling, the lock and journal mechanics, and the precise Knit runtime configuration are implementation details. Choose them against the approved ownership, recovery and readiness behavior; do not broaden it.

## Assumptions

- None needed for read-back.

## Phase tracking

| Phase | Goal | Status |
|-------|------|--------|
| P1 | Configure, create, list and resume a selective workspace | Done |
| P2 | Extend or recover a workspace and start runtime separately | Done |
| P3 | Reconcile, ship and clean up as a workspace | Done |
| P4 | Prove one live side-by-side runtime on Knit | Done |

## Phases

### P1 — Configure and create one managed workspace

**Goal:** Offer and create a selective workspace without switching any original checkout.

**Why this slice:** A two-base fixture proves an end-to-end checkout can be selected, cut, used and rediscovered.

**Work (vertical):**
- Add setup preview, opt-in, dependency groups, installed-tool checks and project-owned lifecycle extension points under existing topology and branch rules.
- Reuse the workspace's branch name and per-repo base resolution. Preflight the confirmed member roles and bases; place matching repo paths under one workspace root and record a durable managed identity and approved root-file baseline. Copy an approved, nonsecret set of root files.
- Wire read-only list and verified resume from the primary or managed copy, plus normal-run offer and safe plan landing in the chosen workspace. Keep exclusions intact and the original tree unchanged.
- Add local-bare-origin fixtures for two bases, supporting and excluded repos, setup preview/refusal, opt-in/decline/resume and single-repo regression. Document setup and playbook behavior in README and the shared references.

**Review:** logic

**R01:** Only entries in `worktrees.repos` enable member checkouts. The workspace toolbox owns Git, reads copy declarations from the trusted root create script without running it, and calls the root and repo-local scripts against verified managed paths. Standalone wrappers are unchanged.

**R02:** At the workspace root and separately for each enabled repo, declare both `create` and `remove` or neither. A hook with nothing to do is an explicit no-op; standalone wrappers are unchanged. Report incomplete pairs before setup or new work changes anything. Preserve existing workspaces' pinned lifecycle contracts rather than inventing or silently adopting a missing hook.

**Done when:** One normal run can preview and confirm a selective workspace, land an approved plan there, list it and resume it, without moving primary branches, starting services or copying disallowed files.

#### QA — P1

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P1-Q1 | In a disposable workspace, decline first and see no worktree writes; then accept working repos on different bases, one supporting repo and one exclusion. Inspect the branch and paths, and resume without another prompt. | Manual | Done | User accepted fixture evidence for different bases, selective membership and matching resume. The live-harness decline interaction was not rerun. |

### P2 — Expand, recover and start separately

**Goal:** Continue work safely after scope grows or an operation stops partway.

**Why this slice:** Retry and role promotion exercise the same durable identity normal creation needs.

**Work (vertical):**
- Support confirmed in-place promotion and adding an omitted working repo. Preview existing edits and refuse a branch held elsewhere without moving it.
- Keep valid members after partial failures and allow verified retries. Exercise unavailable refs, collisions, concurrent attempts, identity drift and interruption; never overwrite edits or clean up a different checkout.
- **R01**, superseding “Expose one project-owned workspace start/stop path separate from checkout creation.” The project owns independent runtime commands; no `worktrees.start` or `worktrees.stop` keys. Use verified identity and selection from `list --env` and report blocked dependent checks as not run.
- Test a partial create, an interrupted expansion, retry idempotence and a fixed-endpoint blocker using disposable fixtures.

**Review:** logic

**Done when:** A partial operation is visible and recoverable, expansion preserves existing work, and an unavailable integration leaves editing and unrelated checks usable.

#### QA — P2

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P2-Q1 | After a simulated repo failure, leave an edit in the successful member and retry. Verify only the missing member is added and the edit survives. Promote a supporting repo and check that an occupied feature branch is reported, not moved. | Manual | Done | User accepted disposable interruption and retry evidence: existing edits/commits survived, missing work resumed, and a branch held elsewhere did not move. |
| P2-Q2 | With a required endpoint occupied, request runtime start or its dependent check. Verify the existing process stays up, the affected check is not run, and a check without that dependency works. | Manual | Done | User accepted the live Knit guard result: pilot startup was not run on occupied port 19090; existing resources and the primary service stayed up. |

### P3 — Reconcile, ship and remove

**Goal:** Preserve project changes through delivery and manage cleanup for the whole workspace.

**Why this slice:** Shipping must exercise the baseline, confirm each affected repo's delivery independently, and only then hand off to prune.

**Work (vertical):**
- Implement standalone and ship-time reconciliation preview, baseline comparison, additions/deletions and conflict handling. Validate again before applying under approval. Snapshot the primary workspace only; prevent selective roots and linked repos from becoming snapshot sources or payload.
- Ship only affected working repos separately, retaining per-repo bases and hook order. Track the complete set of delivery outcomes, distinguish unchanged members from missing or pending results, and suppress per-repo prune of grouped members.
- Add guarded group removal and final auto-prune under the primary workspace's flag. Prove identity, verify every repo and workspace file, and run each configured member `remove` then the root `remove` before touching Git checkouts (R01). Report blockers and post-preflight partial failure without undoing delivery.
- Test simultaneous root-file edits, unchanged and divergent cases, repeated reconciliation, snapshot exclusions, one PR merged while another is open, failures/unknown in hooks or merge state, and dirty, unpublished or unreconciled work; test disabled and enabled prune separately without contacting real providers.

**Review:** logic

**Done when:** Reconciliation never overwrites divergent changes or leaks workspace contents, one merge cannot prune a group, and the completed opt-in delivery can safely remove just its workspace without deleting branch refs.

#### QA — P3

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P3-Q1 | Edit one copied file in both workspaces and a different file only in the worktree. Verify the conflict preserves both versions and blocks ship-time snapshot until resolved; preview and confirm the safe change independently. | Manual | Done | User accepted disposable reconcile evidence: both conflict versions survived, snapshot remained blocked, and a separate digest-approved change applied. |
| P3-Q2 | On a test delivery, observe that the first merge does not remove any member. Observe that a failed hook or unpublished member prevents prune, and that a fully delivered clean opt-in run removes only its own workspace. | Manual | Done | User accepted simulated PR evidence: pending delivery, hook failure and unpublished work blocked prune; eligible cleanup removed only its own group and kept branch refs. No live PR needed for this fixture. |

### P4 — Knit pilot

**Goal:** Prove one real selective worktree runtime can coexist with the primary Knit runtime.

**Why this slice:** A runnable stack and a test write prove more than separate directories or health checks alone.

**Work (vertical):**
- After offline proof and specific approval for the live run, agree the core-stack member selection and the test operation. Preview the revised R01 setup before touching Knit; the earlier setup preview is superseded. Keep independent runtime commands in Knit. No test pushes, provider changes, or copying secrets.
- Observe the primary stack and a selective worktree stack running concurrently. Perform one controlled local test write through the worktree runtime and prove its effect is absent in the primary stack. Check that stopping the worktree runtime leaves the primary one working.
- Exercise the unavailable fixed-endpoint case without changing provider settings; prove the integration is reported as not run and that unrelated work continues. Clean up only approved pilot state and report both successes and blocked paths.

**Review:** logic

**Done when:** A report names the working and supporting checkouts, runtime checks, local data isolation, any provider blocker, and what was removed or retained, with no change to primary repo branches or unsanctioned service state.

#### QA — P4

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P4-Q1 | With both Knit runtimes running, confirm a local test write is visible in the worktree and absent in the original; stop the worktree runtime and confirm the original still works. | Manual | Done | User approved live Knit evidence: `fe`/`urs` working; `infra`/`knit-db`/`uss` supporting. Pilot API write/read succeeded, approved read-only primary count was 0, and primary readiness passed after pilot-only runtime teardown. Image, checkouts and refs retained; no pilot push. |
| P4-Q2 | With a fixed endpoint unavailable, observe a named blocker and a not-run result, without stopping the primary app or changing provider settings. | Manual | Done | User approved the live occupied-port guard: port 19090 named, startup not run, owner and primary untouched, no provider changes. |

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
| R01 | 2026-12-25 | amend | P1–P4 | Root and repo-local lifecycle hooks, opt-in members, and project-owned runtime | applied |
| R02 | 2026-12-25 | amend | P1, P3, P4 | Pair workspace lifecycle hooks at root and per repo | applied |
