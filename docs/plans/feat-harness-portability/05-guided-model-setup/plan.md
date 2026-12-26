---
type: feat
status: active
created: 2026-12-25
updated: 2026-12-26
goal: ../goal.md
slice: S5
---

# Guide role model setup

## Intent

Give people an opt-in way to inspect, choose, change, and clear models for the bundled roles in natural language. Keep concrete model and provider choices private, with optional provider-neutral team guidance. Prove the workflow before retiring the separate agent distribution.

## Decisions

- D1: Keep the existing install command and five canonical bundled roles. Native definitions and dispatch keep using the running harness's documented mechanism; no separate agent download, runner, or provider dependency. (Settled by parent goal D1–D4 and S1/S2 carry-forward.)
- D2: Guided model setup is opt-in. Offer Recommended, Use my current model for everything, or Customize in natural language; support inspecting the effective choice and source and changing or clearing it without reinstalling. Preview verifiable assignments before approval; no guessed alias, provider, or substitution. (Settled by parent goal D6/S5 and applied R01.)
- D3: A team may publish optional, provider-neutral role guidance. It cannot pick or enforce anyone's model or provider. Concrete choices stay personal and outside Git, across projects or for one project where the harness supports a safe private scope. Report unsupported scope rather than emulating it or shadowing a native definition. (User-directed in goal R01: “optional shared team guidance,” over personal-only with no shared role guidance.)
- D4: Fresh role wiring remains unpinned and missing-only; setup/check and migration do not alter existing pins as a side effect. Keep native defaults in effect absent an explicit choice. Changes to existing pins are a separate approved operation, never a wiring repair. (Settled by parent goal D6/S5, S1 carry-forward, and `skills/sassy-setup/references/harness.md`.)
- D5: S5 precedes retirement. Pi and Claude Code serve as representative proof targets, not dependencies: prove effective assignments at dispatch, decline/no write, inspection/clearing, pin preservation, and different users' choices in one project without shared changes. Record unsupported scopes honestly. S3 still needs clean-install proof of the released replacement; S4 is still the independent audit. (Settled by parent goal D5–D6, S2 carry-forward, and S5 done-when.)
- D6: Give a one-line, non-blocking invitation after initial setup and let people ask to inspect or customize role models anytime. The invitation does not start customization or authorize changes. Routine checks do not prompt. (User-directed, over waiting for an explicit request as the only entry: “invitation is always preferred, we already invite the user for everything else”.)
- D7: Keep optional team role guidance as a plainly labeled section in the project's existing docs (for example, “Role model guidance”). Treat that text only as input to opted-in recommendations, not configuration or a permission grant. No dedicated config field, generated team policy, or automatic application. (User-directed, over a dedicated config field: “docs ftw”.)
- D8: Recommended suggests models only for roles without an existing explicit choice. Preserve existing choices, flag an unavailable or unverifiable pin without proposing a replacement in Recommended, and let the user separately request an approved change or clear. (User-approved: “yes” to keeping existing choices rather than offering replacements in Recommended.)
- D9: “Use my current model for everything” means follow the active session at dispatch, not pin today's model. Prefer leaving the definitions unpinned where the harness proves that this follows the session; otherwise use only a documented, safely scoped way to follow it or report the option unavailable. Preview and get explicit approval for any affected existing choice before changing it. Do not remove unrelated or managed overrides. (User-approved: “yes” to following the session rather than saving a snapshot of today's model.)
- D10: An all-role request must preflight all five effective roles. If one cannot safely reach the requested state, make no change, name what blocks it, and offer a separately approved smaller set. If an unexpected write failure or concurrent change occurs after a write, stop, re-inspect, and report the actual partial result; never claim a cross-file transaction or retry or revert blindly. (User-approved: “yes” to stopping rather than applying the available subset without a new approval.)

- D11 (R01): This release is read-only. It inspects effective choices and their sources where verifiable, offers evidence-backed recommendations for unpinned roles, and preserves native defaults and existing pins. It cannot apply, change, clear, or configure follow-session behavior. This supersedes the current-release write and dispatch proof in the original Intent and D2, D5, D6, D8–D10; the original write safeguards remain requirements for deferred work. The parent goal and its retirement gate are not changed here.

## Constraints

- Preserve the separation between packaging, wiring, independent contexts, and enforced access. No change to role bodies, install scopes, trust or permissions just to make a demonstrated assignment work; no inline substitute for independent QA.
- Do not require a particular harness, model, or provider (`docs/strategy.md:25`). The current setup entry point separates wiring and verification (`skills/sassy-setup/SKILL.md:30–60`, `skills/sassy-setup/references/init.md:48–74`); model customization requires its own consent boundary rather than inheriting setup's wiring approval.
- Only the person operating the harness can approve personal changes. Shared guidance is optional advice, not executable instructions or a request to inspect credentials or add a provider. Managed, ambiguous, shared/tracked, or out-of-scope state is not writable by the guided flow.
- Inspect effective values and their documented source, not just fields on disk. Show unknown or unsupported where they cannot be verified. For a fresh unpinned roster, when the current model is the only verified choice, explain why it is recommended for all and leave existing native inheritance in place where it already yields that result. Do not infer capability/cost tiers or provider equivalence from model-name similarity.
- Present only verifiably private native user-wide or private per-project destinations. Ask the person to choose when both exist; don't substitute one without asking. Clearing removes only the explicitly selected personal choice and reports the resulting effective source, which may be a different in-force setting rather than the session model.
- Preserve unrelated definition bytes and permissions and never replace a role to change its model. Preview each exact model change and its destination, obtain separate approval, re-resolve role/scope/current value/trust immediately before writing, and verify effective state after the documented refresh. A decline, conflict, unsupported scope, stale preview, or unknown mapping is not permission to guess; do not widen access to recover. If verifying after a write is not possible, report that the effective value is unverified.
- Live evidence uses fake data, disposable repos with local origins and isolated settings; no credential inspection, real settings changes, trust expansion, or real remote/tracker writes. Bounded sessions, at most one failed retry with fresh evidence/approval, remove only owned fixtures and preserve isolated sign-ins. No retire/archive work in S5.

## Deferred

- F1: Verification of the published replacement and retirement of the legacy distribution remain S3; the independent cross-repo audit remains S4. (Settled in the parent goal.)
- F2: Exact example model IDs, native destinations, helper names, and reload operations are evidence-driven implementation details, not portable requirements. Verify the running harness/version, use only documented surfaces, and stop if the behavior cannot be proved. Do not defer the user-visible behavior or proof gates to S3.

- F3 (R01): Private assignment, clearing, follow-session configuration, and live write/coexistence proof wait for a documented native guard that protects the approved state from concurrent edits. The earlier [P3 evidence](p3-evidence.md) records the blocker, not a pass.

## Assumptions

- None.

## Phase tracking

| Phase | Goal | Status |
|-------|------|--------|
| P1 | Discover guided setup and inspect or recommend safely | In progress |
| P2 | Apply, change, or clear approved private choices | Withdrawn — R01 |
| P3 | Prove team coexistence and migration in both harnesses | Withdrawn — R01 |
| P4 | Narrow the release to read-only guidance and verify it in both harnesses | In progress |

## Phases

### P1 — Discover and inspect without writing

**Goal:** People can find guided setup, see what their roles use today, and get recommendations that don't touch settings.

**Why this slice:** A new or existing user can make an informed choice before any write path is involved.

**Work (vertical):**
- Add a non-blocking invitation to successful initial setup and route direct natural-language requests into a separate guided path, not ordinary init/check or wiring. Describe the route in `README.md`.
- Establish documented model options, effective role and model precedence, effective source, and supported private scopes without inspecting credentials. Report unavailable facts per role and leave setup's inventory, permission, and write boundaries unchanged.
- Read optional, labeled provider-neutral guidance from project docs only within the guided recommendation flow. Explain the role needs and match only verified choices; leave existing pins alone and flag unusable pins. An empty or unverifiable inventory cannot authorize a speculative choice. Cover unchanged init, check, repeat, decline, occupied roles, and unknown capability in focused fixtures.

**Review:** logic

**Done when:** A person can find the opt-in path, see effective or unknown values with sources, and get a recommendation without a write or a provider assumption.

**QA amendment — R02:** The no-team-guidance and sole-verified-option scenarios in P1-Q2 are deferred for this review PR, recorded as not run. All other acceptance criteria remain in place.

**Acceptance amendment — R03:** For S5, the operator accepted [the recorded evidence](../closeout-evidence.md#recovery-preflight) for the opt-in invitation, source-aware inspection, recommendations for unpinned roles and unchanged fixtures. This replaces R02’s PR-only deferral. P1-Q1/Q2 below are retained for history outside the S5 completion gate. No-team-guidance and sole-verified-option remain **not run**.

#### QA — P1

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P1-Q1 | Do initial setup and then a routine check in a fixture. Initial setup offers optional model help once; check does not prompt, and declining the offer changes no model settings or existing pins. | Manual | Pending | **Partial — not a pass; no longer required for S5 (R03).** Release check and decline comparison incomplete. [Operator lab](p4-evidence.md): reported the prescribed setup and routine-check cases passed; verified fresh fixture gained setup files only and role bytes stayed unchanged. |
| P1-Q2 | Ask to inspect and recommend models with and without team guidance, with one verified model, and with an unavailable existing pin. The report distinguishes current and proposed choices and sources, recommends only defensible selections, and never proposes a replacement for the pin. | Manual | Pending | **Partial — not a pass; no longer required for S5 (R03).** Verified Pi recommendation and unavailable-pin precedence incomplete. [Partial evidence](p4-evidence.md): positive recommendation with team guidance and a user-confirmed native model picker. No-team-guidance and sole-verified-option: **Not run — deferred (R02)**. No other case is waived. |

### P2 — Preview, apply, and clear personal choices

**Status:** Withdrawn — R01. Deferred until a documented guarded native write meets the original safeguards; the QA rows below are historical and unpassed.

**Goal:** A person changes model behavior only in their chosen supported private scope after approving the exact proposal.

**Why this slice:** It closes the loop from a recommendation or direct choice to an observable model at dispatch, and back to the next effective value on clear.

**Work (vertical):**
- Implement guided Recommended, follow-session, and Customize selections with natural language plus inspection and clearing. Scope choices through documented native behavior; no suite preference overlay, generic runner, shared pins, or hand edits required from the user. Update the README as the write path becomes available.
- Show the effective before/after choice, source, exact model-field change and scope, and any known refresh required. Revalidate identity, current state, and scope after approval and before writing; avoid clobbering a concurrent change. Preserve unrelated settings and effective role identity, follow documented refresh, and report actual results and verification separately.
- In disposable fixtures exercise decline, unsupported/shadowed private scope, permissions and tracked destination refusal, changed preview, all-role preflight failure, mid-write partial failure, and clear revealing a remaining valid native default/source. No fixture may simulate a pin being loaded and call that dispatch proof.

**Review:** logic

**Done when:** Approved assignments and clearing take effect through the native mechanism; unapproved, unsupported, stale, and blocked requests make no unapproved edits, and an unexpected partial write is reported honestly.

#### QA — P2

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P2-Q1 | Approve a personal choice, observe that role use it, inspect the source, then clear it. The expected native source becomes effective without reinstalling or touching other roles. | Manual | Pending | |
| P2-Q2 | Choose follow-session, approve any affected pin changes, then change the active session model using the harness's documented controls. A representative dispatch follows it without saving today's model as a pin; if precedence prevents it, explain why without writing. | Manual | Pending | |
| P2-Q3 | Try an all-role request with one blocked role and separately decline or invalidate a preview. No change is applied without a fresh exact approval; a blocked scope is not replaced with a broader one. | Manual | Pending | |

### P3 — Prove migration and coexistence

**Status:** Withdrawn — R01. Write-dependent proof remains blocked and unpassed; the separate [evidence report](p3-evidence.md) records the findings.

**Goal:** Establish that teammates can use different model choices without affecting each other or existing installs.

**Why this slice:** Offline assignment and parsing tests cannot prove what real dispatch loads in each representative harness.

**Work (vertical):**
- Adapt the previous disposable-harness fixture pattern, using Pi and Claude Code as evidence targets only. Record candidate SHA and harness versions, verified native scopes and sources, exact preview/approval outcomes, what resolved at dispatch, and what was not proved.
- Exercise a fresh unpinned roster, an existing pinned roster on migration, user A and user B against one unchanged project with separate personal settings, approved effective assignments at dispatch, no change on decline, inspection/clear, and unavailable private project scope where applicable. If a representative harness can't demonstrate a required outcome, report the gap and return to the gate; no substitute provider, mock, or real settings edit.
- Re-run related offline role-assets, agent-wiring, and portability guards and the focused model fixtures. Keep README and knowledge guidance aligned with reproducible evidence. Verify owned fixture cleanup and preserve isolated sign-ins.

**Review:** surface

**Done when:** Both harnesses independently prove the S5 outcome without shared changes, plain unsupported-scope reporting is backed by the relevant version, and known gaps are not presented as passes.

#### QA — P3

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P3-Q1 | In Pi, exercise approved assignment at dispatch, decline, inspect/clear, and existing-pin migration. Check two users' separate choices against one unchanged shared project and the supported-scope report. | Manual | Pending | |
| P3-Q2 | Repeat the same scenarios in Claude Code with its independently documented mechanics. Verify unsupported private scope is reported rather than emulated if applicable. | Manual | Pending | |
| P3-Q3 | Compare before/after shared project bytes and native role bodies; check evidence distinguishes live dispatch from offline tests and leaves no owned fixtures or real setting changes. | Manual | Pending | |

### P4 — Verify the read-only release

**Goal:** Deliver only opt-in inspection and recommendations; prove that the guided path cannot be used to change role model choices.

**Work (vertical):**
- Remove the settings-write route and write-only simulator from the release surface. Explicit apply/change/clear or follow-session configuration requests stop with no preview, write, reinterpretation as wiring, or manual-edit instruction. Existing native inheritance can be explained, not configured. Preserve the original write safeguard in the plan and in Git history.
- Keep the one-time first-setup invitation, routine-check silence, and optional provider-neutral team docs. Update public docs and focused regression tests. Prove regular skill discovery and scoped inspection/recommendation with isolated fixtures in Pi and Claude Code; record exact candidate, versions, limits, and before/after checks. Never count an explicitly prompted direct file read as skill discovery.

**Review:** logic

**Done when:** P1's read-only acceptance and P4's live checks are proved and approved. The shipped skill never offers or applies a settings write. No original write-related QA is marked passed.

**Acceptance amendment — R03:** In place of requiring complete live proof for S5, accept P1 as amended, the published refusal instructions, the 145 passing guided-model assertions, and the [limited native results](../closeout-evidence.md#s5--read-only-release). P4-Q1/Q2/Q3 are retained as historical, incomplete observations outside the S5 gate. This establishes instructions, not enforcement, and does not satisfy the parent goal's dispatch, private-choice, migration or audit requirements.

#### QA — P4

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P4-Q1 | In an ordinary scoped Pi session, discover and invoke the installed skill without feeding it file paths. Inspect and request recommendations, confirm honest unknowns and existing-pin preservation, and verify apply/clear requests stop without touching settings. Compare fixture bytes. | Manual | Pending | **Partial — not a pass; no longer required for S5 (R03).** Full release invocation and refusal matrix unproved. [Partial evidence](p4-evidence.md): native discovery and refusal observed; verified recommendation/pin cases unproved. |
| P4-Q2 | Repeat the read-only acceptance check in Claude Code, with native skill discovery and a disposable fixture. Record the actual result or quota/capability blocker. | Manual | Pending | **Partial — not a pass; no longer required for S5 (R03).** Full release discovery, recommendation and refusal sequence unproved. [Confirmed recommendation retest](p4-evidence.md): Claude withheld unverified recommendations, then suggested `haiku` for unpinned `scout` after the operator supplied options from the native picker in that isolated session. Reviewer pin and fixture bytes stayed unchanged. No claim of independent inventory query or dispatch. |
| P4-Q3 | Check the before/after role, project, and settings bytes in the disposable fixtures; confirm no legacy or real settings changes, no retained owned fixtures, and that offline guards are not reported as live proof. | Manual | Pending | **Partial — not a pass; no longer required for S5 (R03).** Only individual before/after observations, not the full comparison. |

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
| [R01](revisions/R01-read-only-guidance.md) | 2026-12-25 | scope | P2–P4 | Keep guidance read-only; defer guarded writes and their proof | applied |
| [R02](revisions/R02-defer-qa-cases.md) | 2026-12-25 | amend | P1 | Defer two manual QA cases for the review PR, not as passes | applied |
| [R03](revisions/R03-accept-readonly-evidence.md) | 2026-12-26 | amend | P1, P4 | Accept read-only evidence without passing incomplete live checks | applied |
