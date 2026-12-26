---
type: feat
status: active
created: 2026-12-26
updated: 2026-12-27
goal: ../goal.md
slice: S6
---

# Guarded role-model changes

**Withdrawn, not delivered.** [R01](revisions/R01-harness-owned-models.md) withdraws all four phases. The original scope and pending QA below are historical. Model selection and dispatch belong to the harness; this plan authorizes no implementation or live tests.

## Intent

Let people act on S5's recommendations privately: pin or change a role's model, clear their choice to restore native behavior, or follow the session model as it changes. Verify what the role actually uses, not just what was saved. ([Parent goal](../goal.md), S6 and goal revision R02.)

## Decisions

- D1: Keep the five roles and shared workflow portable. The existing full-suite install delivers roles; setup handles missing native wiring. Use the harness's documented capabilities for dispatch, not a suite runner or a second roster. (Parent goal D1–D4, user-directed.)
- D2: Show the effective model and its source. Personal choices may apply across projects or to one project where a private scope is supported. Team guidance can describe role needs, never assign concrete providers or models. Leave native defaults and existing pins alone unless the user explicitly approves the exact change. (Parent D6 and R01, user-approved.)
- D3: Preview the roles, private scope and changes, require explicit approval, and revalidate before writing. Leave settings untouched and explain any unverifiable scope, role, model or approval. Never guess precedence or substitute another provider or model. (Parent S6 and R02, user-approved.)
- D4: Demonstrate pin, change, clear and dynamic follow across two parent models at dispatch in both Pi and Claude Code. Prove preservation on decline and upgrade and separate choices for two users sharing a project. Report unsupported private project scope honestly. (Parent S6 and S5 carry-forward, user-approved.)
- D5: S6 precedes S3. Release-level fresh installation and upgrade proof and the independent S4 cutover audit remain required. This slice does not retire the old distribution. (Parent D5, R02 and S1/S2/S5 carry-forward.)

- D6: Treat current setup as read-only for model changes, not as an existing writer. The reviewed Pi and Claude Code role-file paths did not prove a conditional atomic update or private per-project override. The isolated transaction and dispatch experiments are not a supported integration. (From code and recorded tests: `skills/sassy-setup/references/role-models.md:13–19`, `docs/plans/feat-harness-portability/05-guided-model-setup/p3-evidence.md:11–16,51–57`, `docs/plans/feat-harness-portability/closeout-evidence.md:47–59`.)
- D7: Sassy Skills owns the portable workflow. Harness-specific handling of approval, private storage and dispatch verification must work without a separate Sassy product. An integration is a way to use the harness's documented capabilities, not a dependency on a companion package. (User-approved separation of responsibilities, clarified by the user.)
- D8: The existing Sassy Skills install and setup must suffice for S6. No separate agents install, Pi extensions package or future Claude extensions package may be required for role dispatch or model changes. Those products remain independent and optional. Prove the S6 flows without them in both harnesses; read-only guidance alone does not meet S6. (User-directed over companion packages: avoid recreating the dependency that bundling the agents removes.)

- D9: Bundle supporting scripts in `sassy-setup` where needed to enforce the model-change safeguards using documented harness capabilities. Deliver them with the existing skills install, with no second package or install step. Instructions alone cannot enforce the safeguards. (User-approved, option 1 over an instructions-only approach.)

- D10: Apply role-model preferences only when a Sassy skill dispatches a role. Invoking the same role directly through the harness or from an unrelated workflow must retain its native behavior. Verify both paths with the same role. (User-approved, option 1 over changing every invocation: avoid interfering with unrelated workflows.)

- D11: Keep personal role-model preferences separate per harness, including when the same person works on the same project in both. A choice or clear in Pi must not change what Claude Code uses, or vice versa. (User-approved, option 1 over shared preferences with overrides: available models and providers can differ.)

- D12: When the user omits scope, ask where to apply the change. Offer “All my projects” and “This project only” where supported in the current harness. Explain unsupported scopes; never silently broaden a request. Choosing a scope is not approval to save. (User-approved, option 1 over either default: avoid unintended changes across projects.)

- D13: Where the harness documents and verifies this precedence, a private project choice overrides the same role’s all-projects choice without deleting it. Clearing the project choice reveals the all-projects choice again. Show the resulting choice and source in the preview. If precedence cannot be verified, report the override as unsupported, not emulated. (User-approved, option 1 over mutually exclusive scopes.)

- D14: Immediately after saving, offer a small test dispatch to verify what the affected role actually uses. Disclose possible usage costs and get separate permission before running it. Declining the test leaves the choice saved but unverified; a save receipt is not dispatch evidence. (User-approved, option 1 over waiting for the next real dispatch.)

- D15: If a saved model becomes unavailable, stop the affected dispatch, explain why and offer recovery in place: change the model, clear that preference or follow the session where supported. Keep the saved preference until a new change passes preview, approval and revalidation. Never silently fall back, including to an all-projects choice underneath an unavailable project override. (User-approved, option 1 over requiring a separate setup request.)

- D16: Start with a feasibility gate before building the full workflow. In both Pi and Claude Code, prove trusted approval, private storage and actual model use for a bundled role through Sassy Skills alone. If either harness cannot demonstrate the path, stop and bring back the evidence for reassessment. A partial result does not pass S6. (User-approved over building the shared configuration workflow first: avoid shipping preferences that dispatch cannot honor.)

- D17: Prove the full lifecycle with the real bundled reviewer in both harnesses before expanding to all five roles. Use disposable configurations and separately authorized live calls. This limits upfront cost without reducing final coverage. (User-approved over testing all five roles upfront.)

- D18: Require trusted human confirmation inside the running harness, bound to the exact preview. No external confirmation fallback. If the harness cannot establish operator approval, leave settings unchanged and explain why. This is a P1 requirement in both harnesses, not a reason to waive one. (User-approved over external confirmation to keep the whole flow in the harness.)

- D19: Use four phases: reviewer proof → configuration for all five roles → workflow integration, verification and recovery → coexistence, upgrades and documentation. P1 must pass in both harnesses before P2. (User-approved, keeping the high-risk proof ahead of expansion.)
- D20: Inspect capabilities before offering choices, enforce the rules at save and dispatch, and exercise recovery against actual disposable state rather than testing the wording alone. (From repo learnings: `docs/solutions/skills/let-the-evidence-set-the-question.md:2`, `docs/solutions/skills/a-prose-promise-is-not-a-rule.md:2`, `docs/solutions/testing/run-the-commands-a-stop-prints.md:2`.)

## Constraints

- Preserve project and user installs, existing native definitions and the user's control of them. No personal assignments in Git, manual file edits, shadow definitions or mandatory provider. (Parent constraints, D6 and S1 carry-forward.)
- Wiring adds only approved missing roles. Existing, stale or conflicting definitions are not overwritten or automatically refreshed. Independent context does not establish enforced access. Earlier wiring evidence did not cover verifiably stale provenance. (S1 carry-forward.)
- Earlier authenticated two-harness runs and the integrated offline replay were separate; they did not establish integrated live behavior or every scope. Ordinary QA instructions do not enforce permissions. The earlier plan-format failure was historical evidence, not a result for this slice. (S2 carry-forward.)
- S5 delivered read-only inspection and recommendations. Withdrawn write phases are not passes. Earlier partial check/decline, recommendation and pin, discovery/refusal and byte-comparison evidence stays partial. Recovery did not enable writes. (S5 carry-forward and [close-out evidence](../closeout-evidence.md).)

- Retain S5’s safeguards: neither setup nor wiring authorizes model changes. Reject managed, shared, tracked, ambiguous or untrusted destinations. Revalidate current state and guard against concurrent edits at write time. Preflight every requested role; never apply a smaller set without fresh consent. On partial or uncertain outcomes, stop, inspect and report actual state without blind retry or rollback. (S5 plan D10–D11, Constraints and F3, `05-guided-model-setup/plan.md:27–47`.)

- Keep the active strategy’s boundaries as non-goals (`docs/strategy.md:20–27`):
  - “Never start consequential end-to-end work without the user explicitly choosing it; retain the controls agreed for that workflow.”
  - “Do not require a particular harness, model, model provider, language, audience, or project architecture.”
  - “Keep suite skills updateable as a baseline; let projects extend them through project-owned building blocks.”
  - “Keep project-created artifacts under the user’s control and provide extension points where project-specific behavior belongs.”

## Deferred

- F1: Choose the storage format, helper names and documented harness-specific mechanisms from P1 evidence during implementation. No relaxation of the approval, scope, concurrency or dispatch requirements. (User-approved.)
- F2: Published replacement checks and retirement belong to S3; independent cutover audit belongs to S4. (Parent goal D5 and R02.)

## Assumptions

- None. P1 tests feasibility; it does not assume either harness can pass.

## Phase tracking

| Phase | Goal | Status |
|-------|------|--------|
| P1 | Prove the reviewer lifecycle in both harnesses without companion products | Withdrawn — R01 |
| P2 | Configure all five roles safely | Withdrawn — R01 |
| P3 | Apply, verify and recover choices in Sassy workflows | Withdrawn — R01 |
| P4 | Verify private coexistence, upgrades and documentation in both harnesses | Withdrawn — R01 |

## Phases

### P1 — Prove the reviewer lifecycle

**Goal:** Establish that a user can safely control the bundled reviewer’s actual model in both Pi and Claude Code using Sassy Skills alone.

**Why this slice:** One real role exercises the approval, persistence and dispatch path before it is repeated across the roster.

**Review:** logic

**Work (vertical):**
- Use isolated homes and disposable projects with the candidate skills bundle, no separate agents or companion extensions. Record harness versions, documented capabilities, reviewer identity and native baseline. Leave real settings alone.
- Exercise the smallest complete path for preview, trusted approval, private save with revalidation and dispatch. Verify exact model resolution before the provider request and collect evidence of the actual child model after dispatch. Neither a launch label nor a saved preference suffices.
- Use separately authorized live calls for the lifecycle. Record sanitized evidence for each harness and dispose of fixtures. If either path fails, stop before the full workflow, report the missing capability and return for reassessment. Do not replace live proof with offline fixtures.

**Done when:** Both harnesses independently demonstrate the reviewer lifecycle below without changing unrelated invocations. No work on the other roles starts on a partial result.

#### QA — P1

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P1-Q1 | In each clean harness, inspect the bundled reviewer, decline a proposed pin and then try a stale preview. Neither saves anything. Approve a fresh preview and confirm only private state changes. | Manual | Pending | |
| P1-Q2 | In each harness, authorize live reviewer tests after pinning, changing and clearing. Confirm actual child records match each approved model and then the native baseline. While pinned, invoke the same reviewer outside Sassy and confirm its native behavior is unchanged. | Manual | Pending | |
| P1-Q3 | In each harness, approve follow-session once. Authorize reviewer tests under two different parent models. Confirm the child follows each parent without saving a new pin. | Manual | Pending | |
| P1-Q4 | In each harness, withhold or cancel the operator confirmation, then try reusing a previous approval. Confirm no save. With trusted confirmation unavailable, expect a clear stop and no external prompt or settings change. | Manual | Pending | |

### P2 — Configure all five roles safely

**Goal:** Let the operator inspect, pin, change, clear or follow the session for any selected roles in the current harness.

**Why this slice:** Extend only the proven reviewer path, keeping setup, wiring and personal approvals distinct.

**Review:** logic

**Work (vertical):**
- Require P1 Done. Extend `sassy-setup` and its bundled helpers using the verified capabilities. Retain the optional first-setup invitation, read-only checks, source-aware inspection and S5’s Recommended, Customize and follow-session choices. Recommend only verified options for roles without explicit choices. Never treat team guidance as permission.
- Ask for missing scope. Show harness, roles, destination, current and proposed effective values and sources, including what clearing reveals. Store follow as behavior, not today’s model. Keep the native definitions intact. If no Sassy preference applies, retain native behavior.
- Bind one trusted confirmation to that preview. Revalidate the entire selection, guard against competing edits and consume approval once. Reject expired, changed or ambiguous requests. On uncertain completion, re-inspect and distinguish saved, unchanged and unknown per role. Do not claim a store receipt proves dispatch.
- Exercise the bundled implementation in disposable fixtures, including missing capabilities, competing writers and lost responses. Update the setup contract, automated refusal tests and README with the behavior they actually support.

**Done when:** All five roles support guarded changes individually and as a selection. Unapproved, stale or unverifiable changes do not write; an unexpected partial result is reported, never hidden.

#### QA — P2

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P2-Q1 | In an isolated installation, check setup, request recommendations with an existing pin, then customize all five roles. Confirm setup did not change models, scope is requested and the preview identifies each change. Cancel, compare settings, then approve a fresh request and inspect each result. | Manual | Pending | |
| P2-Q2 | Request a project override above an all-projects choice. Where supported, confirm clearing reveals the original choice. Otherwise confirm the limitation is explained without a save or a wider scope being selected. | Manual | Pending | |
| P2-Q3 | Use the disposable test cases to make one role unavailable, race a competing edit and lose a save response. Confirm no silent subset, stale overwrite, automatic retry or false success. Check shared files and native definitions remain unchanged. | Manual | Pending | |

### P3 — Use and verify choices in Sassy workflows

**Goal:** Dispatch the selected role on the intended model and help the operator recover when the choice cannot be honored.

**Why this slice:** A private setting only helps if actual Sassy callers honor it without changing unrelated invocations.

**Review:** logic

**Work (vertical):**
- Apply the verified path through the shared dispatch contract and its callers. Resolve the current role, harness, scope and exact model before any provider request. Re-resolve follow-session on every dispatch. Do not create a runner, change access controls or select a substitute. Check actual child evidence separately from the requested model.
- After saving, offer an immediate small test with the affected roles and potential usage costs disclosed. Ask separately before dispatching. Distinguish saved but unverified, verified, unavailable and conflicting evidence. On decline, timeout, missing evidence or mismatch, never claim verification or silently change settings.
- Stop an unavailable dispatch and offer change, clear or follow in place with the full P2 safeguards. Test actual recovery outcomes and document the choices and limits.

**Done when:** Real Sassy workflows honor verified choices across the roster, preserve native behavior outside Sassy and offer recovery without silent substitution or unapproved calls.

#### QA — P3

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P3-Q1 | Save a change and decline the test. Confirm no test ran and the result says saved but unverified. On another save approve a test, inspect actual child evidence and compare with a test lacking evidence. Only a confirmed match counts as verified. | Manual | Pending | |
| P3-Q2 | With separately authorized calls in each harness, exercise scout, worker, reviewer, simplifier and validator through Sassy workflows on disposable inputs. Compare actual child models with the choices. Confirm direct native use stays at its baseline and follow-session tracks a parent change. | Manual | Pending | |
| P3-Q3 | Make a saved option unavailable in the fixture. Confirm dispatch stops without using a similar model or a lower-priority choice. Cancel recovery and inspect the unchanged preference. Then approve a supported recovery and verify the next authorized dispatch. | Manual | Pending | |

### P4 — Verify coexistence and upgrades

**Goal:** Prove the integrated candidate works for independent users sharing a project and preserves their settings across upgrades.

**Why this slice:** Isolated role tests alone cannot demonstrate that the installed suite, documentation and previously configured harnesses work together.

**Review:** surface

**Work (vertical):**
- Test the candidate in disposable user and project installs without companion packages. Use two isolated users sharing one fixture project. Compare personal choices, native pins, definition bytes, permissions and shared project state across decline, repeat setup and upgrade. Check isolation between harnesses for the same user.
- Exercise the final candidate in Pi and Claude Code against the P1 lifecycle, P2 safeguards and P3 workflows. Keep versioned, sanitized observations of actual dispatch separate from offline results. Never record credentials, personal configurations or live project data. Remove owned fixtures only.
- Check README, concepts, maintainer guidance and skill references against actual behavior, including unsupported scopes and how to inspect, change, clear or recover without reinstalling. Keep S3 and S4 separate. No release or retirement from this phase.

**Done when:** Both harnesses meet S6 on the integrated candidate, including user and harness isolation, preservation and actual child evidence. Documented limits do not replace missing required proof.

#### QA — P4

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P4-Q1 | Follow the guide in both harnesses without companion packages. Use different choices for two users in one disposable project and for one person across harnesses. Confirm each authorized dispatch uses its own choice and no personal assignment enters shared files. | Manual | Pending | |
| P4-Q2 | In disposable project and user installs, compare existing pins, unrelated settings and stored choices before and after decline, repeated setup and upgrade. Confirm they survive unchanged and native invocations retain their prior behavior. | Manual | Pending | |
| P4-Q3 | Review the final candidate’s separately authorized live results for each harness: reviewer pin, change, clear, follow under two parents, roster coverage and recovery. Check the guide against observed scope support. Report missing evidence as a blocker, not a pass. | Manual | Pending | |

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
| [R01](revisions/R01-harness-owned-models.md) | 2026-12-27 | scope | P1–P4 | Withdraw Sassy-managed model changes and dispatch overrides | applied |
