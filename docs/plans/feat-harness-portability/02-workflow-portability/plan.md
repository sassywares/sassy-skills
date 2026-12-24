---
type: feat
status: active
created: 2026-12-23
updated: 2026-12-25
goal: ../goal.md
slice: S2
---

# Workflow portability

## Intent

Audit the whole suite so its shared workflows and roles name the capabilities they need rather than assuming a harness, command, tool, model, or provider. Prove representative planning, grounding, handoff, and delegated QA in two harnesses with documented delegation, and show what happens when a required capability is unavailable. (Settled in the parent goal, S2.)

Initial audit leads: named question tools in `skills/sassy-plan/references/interview.md:50`, hard-coded resume syntax in `skills/sassy-handoff/references/write.md:31`, and project-skill discovery in `skills/sassy-setup/scripts/lib/common.sh:48` and `skills/sassy-setup/scripts/lib/ticket.sh:56`. The installer's own storage and lock mechanics are a separate concern from how a running harness resolves a capability. (Grounded in the fresh `main` checkout; these are leads, not completed audit findings.)

## Decisions

- D1: Keep `npx skills add sassywares/sassy-skills` for project and user installs; assets are delivered by the install, and setup completes native wiring only for approved, genuinely missing roles from that bundle. No separate download or registration prerequisite before the CLI exits. (User-directed in goal D1–D2 and S1 carry-forward.)
- D2: Audit the full suite's workflows as well as the shared role instructions. The harness's own documentation governs commands, discovery, dispatch, and documented alternatives; the suite supplies role, task, and result contracts, not a generic runner, fallback matrix, or native templates. (User-directed in goal D3–D4; boundary established in S1.)
- D3: Use the worktree-keyed shared grounding contract, pass the brief's path, not its contents, and load only the selected role once. Prefer direct native loading; one embedded role copy is the last resort when dictated by the documented native format. Reject unsafe or stale briefs rather than substituting old paths. (Inherited from S1's dispatch and grounding contracts.)
- D4: Show packaging, native wiring, separate child context, and enforced access as distinct evidence. Stop when a required capability is unavailable; never count same-context work as independent or instruction-only read-only as enforced. (Inherited from S1 carry-forward and the S2 done-when.)
- D5: Use Pi and Claude Code for S2's live proof, not as suite runtime dependencies. Their documented differences in native discovery, scope, and tool restrictions make the same portable contracts testable under different conditions. (User-approved over choosing a different harness pair.)
- D6: Keep `.agents/skills/<name>/SKILL.md` as the project-owned location for hooks and ticket skill overrides. Use one shared project resolver for checks and execution, not the harness's personal or native skill search. No new configurable paths in S2. Preserve existing configs; never let a same-named personal skill take the place of a project extension. (User-approved over adding project-relative path options; existing contract in `skills/sassy-setup/references/config.md:445`.)
- D7: Run the same full representative workflow in both Pi and Claude Code: planning, shared grounding, delegated QA, and handoff in both directions. Exercise unavailable capabilities and preservation of existing agent definitions in each. Cover both project and user installs in disposable fixtures; distinguish fixture checks from actual native runs. (User-directed: option 1 over split coverage, to establish portability before retirement.)
- D8: Resolve invocation syntax, reload instructions, and question tools from the running harness's documentation through the shared harness reference, not a hard-coded matrix. Give a copyable command when verified; otherwise give the skill name and arguments without guessing syntax. This is presentation only, not permission to bypass an approval or substitute for an unavailable capability. (User-directed: option 1 over always showing neutral instructions.)
- D9: Add repeatable offline regression tests for hard-coded harness commands, native tool assumptions, and obsolete separate agent installation paths in shared workflows. Cover newly added skills and prove the guard catches deliberately broken examples without rejecting legitimate documentation examples or installer-owned paths. Keep these checks distinct from live proof. (User-directed: option 1 over a manual-only audit.)
- D10: Resolve the nearest eligible project skill walking up from the applicable project context through the configured project or workspace root, inclusive. Never continue above it or follow a path that escapes it. Missing or unsafe project extensions stop the affected operation without invoking a personal skill or generic fallback. Preserve nested discovery rather than requiring every skill to sit beside the config. (User-directed: option 1 over config-directory-only lookup. Current unbounded walk: `skills/sassy-setup/scripts/lib/common.sh:48–58`.)

## Constraints

- Preserve user and project scopes and effective-role resolution across applicable precedence and trust. Never have setup overwrite, refresh, merge, or shadow existing definitions; report ambiguous roles individually and proceed only with other safe approved additions. Do not widen permissions or trust. Preserve upstream attribution. (Goal constraints and S1 approved boundary.)
- The suite must not require a particular harness, model, or provider. Test harnesses are evidence, not runtime dependencies. (Goal constraints; `docs/strategy.md`, Boundaries.)
- S1's isolated Pi wire and dispatch proof predates final wording, did not include a verifiably stale earlier bundled role, and did not prove a second harness. Do not report those gaps as completed coverage. (S1 carry-forward.)
- Keep one slice in flight and do not start implementation from this planning run. (Goal controls and current user request.)

## Deferred

- F1: Verify the released replacement before redirecting and retiring the separate distribution, preserving history and tags. (Assigned to S3 by the goal.)
- F2: Independently audit the actual post-cutover live paths and resolve findings before closure. (Assigned to S4 by goal D5.)

## Phase tracking

| Phase | Goal | Status |
|-------|------|--------|
| P1 | Make user-facing instructions portable | Done |
| P2 | Bound project extension discovery | Done |
| P3 | Align delegation and guard against regressions | Done |
| P4 | Prove the workflow on both harnesses | Done |

## Phases

### P1 — Portable instructions

**Goal:** Give users verified instructions for the current harness without hard-coding its commands into a workflow.

**Why this slice:** A plan or handoff must be usable by the receiving session even when a different harness wrote it.

**Review:** logic

**Work (vertical):**
- Inventory shared skills, references, routing blocks, generated templates, examples, scripts, tests and public guides. Distinguish live instructions from historical material, installer storage contracts and labelled examples. Track disposition through P3, including any changes to role assets.
- Centralize documented invocation, question, reload and discovery rules in the setup harness reference. Apply D8 across callers, including planning, skill authoring, setup, next-step commands and handoffs. Keep a request for a decision blocking even without a dedicated question tool. Preserve the user's approval gates and distinguish an unknown command spelling from a missing required capability.
- Keep handoffs as data with portable skill names, arguments and paths. Render instructions for the reader, never execute a next step on read, and preserve existing handoff readability. Synchronize routing/template versions, consumer documentation and tests with each behavior change.

**Done when:** The suite no longer requires a hard-coded native UI or slash syntax, and a fresh reader can act on a handoff without borrowing the writer's native commands.

#### QA — P1

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P1-Q1 | In a disposable project, compare a documented invocation with one whose spelling is unknown. Expect the verified command in the first case and just the skill name and arguments in the second. Without a question tool, verify the interview still waits for an answer. | Manual | Done | User accepted the reported gate evidence: documented and neutral instructions were observed in the handoff runs; both planners waited for confirmation. No separate toggle of question-tool availability is claimed. |
| P1-Q2 | Generate project guidance and read a prior handoff in a fresh session. Verify guidance does not mandate a specific harness, reports drift where relevant and waits before continuing. | Manual | Done | User accepted the v6 routing and drift fixtures plus fresh-session handoffs with no automatic next step. |

### P2 — Project-owned extensions

**Goal:** Ensure setup, hooks and ticket operations agree on which project extension can run.

**Why this slice:** The current upward search can leave the project even when the configured name is valid.

**Review:** logic

**Work (vertical):**
- Apply D6 and D10 to the shared resolver, checks, configuration validation and execution instructions. Use the same project context and root for each lookup. Keep extension arguments, hook ordering, suite-skill exclusions and ticket no-fallback behavior. Report the failing name and boundary without executing a substitute.
- Test nested precedence, root inclusion, same-name personal and parent entries, missing files, traversal and escaping links using disposable repositories and workspaces. Keep legitimate installer-owned storage, project pin checks, user-scope checks and ticket script overrides distinct from extension lookup. Update the config reference and README to explain the boundary and how to place a previously out-of-bounds extension inside it.

**Done when:** In-bounds hooks and ticket skills still resolve consistently; a missing or unsafe extension cannot be supplied by an unrelated ancestor or personal install.

#### QA — P2

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P2-Q1 | In repository and workspace fixtures, put distinct same-name fake skills at nested, root and outside locations. Check that validation and execution select the nearest eligible one, then the root when the nested one is absent. | Manual | Done | User accepted project-skill fixtures for nested and root selection in repo and workspace shapes; proof is at the shared resolver/check boundary. |
| P2-Q2 | Leave only outside or escaping candidates. Verify both hook and ticket operations stop, with no substitute called. Check project pins and user-scope inventory still report their own states. | Manual | Done | User accepted the escaping and outside lookup refusals, ticket no-fallback checks, and separate roster/pin checks on disposable fixtures. |

### P3 — Portable delegation and regression tests

**Goal:** Preserve the same task, role and result requirements across all dispatch sites and catch known portability regressions offline.

**Why this slice:** A portable reference is insufficient if a caller quietly assumes a particular tool, permission model or parallel execution.

**Review:** logic

**Work (vertical):**
- Complete the inventory across all five roles and the skills that dispatch them. Apply D2–D4 to delegation, shared grounding, QA, focused corrections and any documented alternatives. Keep tier, independence, write and enforcement requirements intact. Do not confuse unavailable concurrency with unavailable independence. Preserve existing bounded exceptions without introducing new fallbacks.
- Apply D9 to shared instructions and assets, including new skills. Inject one violation at a time into disposable copies and verify actionable file and line reports; prove legitimate examples and installer paths pass. Check the suite's existing wiring, roster, routing, role delivery, ticket and quality-path fixtures. Verify changed skills against the skill-authoring checklist. Record audit coverage and limits; a text check is not live dispatch.

**Done when:** Shared callers express capability requirements consistently, no open portability findings remain in the S2 inventory, and offline checks reject the seeded regressions without requiring a live harness.

#### QA — P3

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P3-Q1 | Run the offline checks on a clean copy, then inject a fixed command, a required native tool and an old agent install step separately, including in a new skill. Expect each offending location to be named, and legitimate examples to pass. | Manual | Done | User accepted the D9 guard and seeded mutations in `tests/agent-wiring.sh`, rerun on the integrated tree. |
| P3-Q2 | Inspect the audit record and fixture results. Verify a stale or unsafe brief is not consumed, an inline action is not counted as independent QA, and a missing required permission or capability stops the step. | Manual | Done | User accepted the grounding and dispatch fixtures and both live enforced-access stops. Ordinary native review was independent with instruction-only access. |

### P4 — Two-harness proof

**Goal:** Demonstrate D7 in Pi and Claude Code on live candidate `68b311e`, with the exercised paths compared and the offline fixture replayed at integration `e3a29dc` (R01). Record the scope and SHA of each proof; neither verifies the released artifact.

**Why this slice:** Successful packaging or a passing prose test cannot establish that either harness ran the intended role.

**Review:** surface

**Work (vertical):**
- Prepare reproducible disposable projects and isolated user stores, with fake data, local origins and no real consumers. Exercise project and user installs and compare effective role resolution before and after setup, approval, decline and repeat. Include existing same-name definitions and mixed safe and conflicting roles. Only claim stale provenance if verified. Do not alter real user roles, trust or permissions for proof.
- Run planning, scout grounding, path-only handoff to delegated QA and a fresh-session handoff in each direction. Verify actual results, independence and access separately. Exercise a missing required capability in each harness. Record the candidate revision, harness versions, relevant documentation, scope, observed outcomes and limitations without secrets. Distinguish offline fixtures from live evidence. If a run fails or cannot be performed, report the blocker, not a pass. Re-prove affected cases after corrections and clean up fixtures.

**Done when:** Both harnesses demonstrate the same representative workflow and truthful failure behavior. Both scope fixtures pass and existing roles remain intact. This is candidate evidence, not release verification or authority to retire the old distribution.

#### QA — P4

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P4-Q1 | On each harness, verify isolated project and user installs, approved missing-only wiring, decline and repeat. Confirm existing definitions are unchanged and an ambiguous role does not block unrelated safe additions. | Manual | Done | User accepted both install scopes per harness and live wiring in Pi user and Claude project scope, with the Pi reviewer retry using an externally rendered exact-byte preview. The full live scope matrix and stale provenance were not established. |
| P4-Q2 | On both harnesses, run the same small planning and delegated QA scenario. Verify a fresh scout brief reaches the intended QA role by path, the role loads once, and evidence distinguishes child context from enforced access. Require an unavailable capability and verify an honest stop. | Manual | Done | User accepted R01 evidence: both planners reached confirmed staged read-back, native scout and reviewer ran in separate contexts with a path-only brief, and zero children ran when required enforcement was unavailable. |
| P4-Q3 | Write in Pi and read in Claude Code, then reverse. Check each fresh session reconstructs state, offers locally valid next steps and waits for the user. Confirm the evidence names both runs and the fixtures are cleaned up. | Manual | Done | User accepted R01 evidence: both live handoff directions waited at the next-step choice; owned fixtures and shared files were removed, isolated sign-ins retained. |

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
| [R01](revisions/R01-accept-live-evidence.md) | 2026-12-25 | amend | P4 | Accept pre-integration live proof plus the integrated comparison and replay | applied |
