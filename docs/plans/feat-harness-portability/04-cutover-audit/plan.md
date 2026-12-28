---
type: feat
status: done
created: 2026-12-27
updated: 2026-12-28
goal: ../goal.md
slice: S4
---

# Independently audit the cutover

## Intent

Trace the live instructions a user or agent follows from installation through setup, role dispatch and downstream handoffs. Verify each reference against the shipped bundle or documented harness and clear misleading instructions before goal close. (Goal G4, S4.)

## Decisions

- D1: An independent reviewer or validator audits the final cross-repository workflow after cutover, recording findings by file and line. Include Markdown, routing blocks, templates, examples, scripts, tests and public install/update guidance. Distinguish historical records and the legacy migration notice from active wiring instructions. Resolve findings that misdirect users before closing the goal. (User-directed: goal D5, S4.)
- D2: Preserve the existing installer and both scopes. The bundle delivers five roles, not native registration. Setup previews and wires approved missing definitions only, without replacing or shadowing existing ones. (Goal D1–D2, S1 carry-forward.)
- D3: Check skill handoffs as well as role instructions against the running harness's documented capabilities. Independent context is distinct from enforced access; no invented fallback runner. (Goal D3–D4, S1–S2 carry-forward.)
- D4: Advice and decline do not change settings. Explicitly approved model changes use documented native configuration; the harness owns subsequent dispatch. S6 was withdrawn, superseding S5's separate write-slice requirement. (Goal D6, R03–R04, S3 carry-forward.)

- D5: Fix misleading live instructions in the repositories that own them (Sassy Skills, Pi Extensions and the legacy distribution), rather than just reporting external findings. Verify the corrections where users receive them before archival. A local candidate is not a published fix. (User-approved: “yes, fix them”; the public Pi Extensions README at `46c560a:60–64` still directs users to the retired installer.)
- D6: Publish corrections through each repository's normal review and release gates first, then have an independent reviewer or validator check the public results. Do not wait for a combined pre-publication review. If the audit finds another misleading instruction, fix it, publish and recheck before passing. (User-directed: option 1, verify what users actually receive.)
- D7: Audit live references against published source, package contents and documented harness capabilities. Do not repeat S3's runtime install, upgrade, setup or dispatch tests or claim a new runtime pass. (User-directed: option 1, reference and artifact audit over fresh runtime testing.)
- D8: Fix implementation defects within S4 when they prevent the documented workflow from working, rather than stopping for a separate scope decision on each defect. Exclude unrelated improvements. Apply this to both initial corrections and independent findings. Use logic review for core changes, prove the fix with a targeted disposable regression case, then publish and independently recheck it under D6. This targeted proof does not replace or repeat S3. (User-directed: option 1; review and fixture rules from `AGENTS.md` and the plan format.)

## Constraints

- Preserve user control of native definitions and avoid harness, model or provider dependencies. (Goal Constraints.)
- S1's earlier wiring, S2's limited live proof and offline replay, S5's partial or unrun scenarios, and S3's scripted offline evidence are not fresh end-to-end tests. Keep their recorded limits; S3's accepted evidence gap is not a new test pass. (S1, S2, S5 and S3 carry-forward.)
- Follow-up #28 merged at `d844a42`. Keep the legacy repository writable until this audit passes. Preserve versions, tags and history. (S3 carry-forward and S3 plan D8–D9.)

- Pi Extensions ships README and concept changes through its own reviewed push to `main` and automatic patch release, not the Skills PR. No manual tags. (From code: `sassy-pi-extensions/AGENTS.md:177–191`.)
- Skills releases only after a PR merges to `main`. If Skills needs a consumer-facing correction, verify the resulting release before final audit, using a follow-up for the evidence as in S3. Manual QA applies throughout. (From code: `.sassywares/config.yaml:47,70,115–116`; S3 D10.)
- Keep approval gates, project-owned extensions and artifacts under user control. No new harness, model, provider, language, audience or architecture requirement, no unrelated redesign and no changes to personal settings. Record public evidence without credentials. (`docs/strategy.md:20–27`, goal constraints.)
- A declined or failed delivery, incomplete evidence or changed target is not a pass. Keep the old repo writable until cleared. On interruption check actual public state before retrying; do not repeat a successful publication or archive operation. (D6, S3 retirement gate.)

## Deferred

## Assumptions

## Phase tracking

| Phase | Goal | Status |
|-------|------|--------|
| P1 | Publish corrections where users get their instructions | Done |
| P2 | Independently verify the published workflow | Done |
| P3 | Archive the legacy repository after the audit passes | Done |

## Phases

### P1 — Correct the live instructions

**Goal:** Publish the fixes users need to follow the bundled workflow.

**Why this slice:** Pi Extensions still directs new users to a retired installer.

**Review:** surface

**Work (vertical):**
- Compare public instructions in the three repositories with their shipped contents. Review the Pi Extensions candidate `de19727` against current upstream and correct the install, roster, grounding and profile guidance as needed. Preserve unrelated work and historical records.
- Use each owner's review and delivery gates (D5–D6). Keep legacy corrections to migration guidance, with no new legacy release. Record source commits, public links and affected package versions in this slice's `evidence.md`. A local branch, pending release or failed publication is not delivery.

**Done when:** Known corrections are publicly available and the legacy repository is still writable.

#### QA — P1

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P1-Q1 | Follow the published Pi Extensions quick start to Skills setup, not a separate installer. Compare each corrected source and affected package with the recorded delivery. | Manual | Done | User confirmed the published route and delivery comparison: “approved all”. |

### P2 — Verify the published workflow independently

**Goal:** Establish whether every live instruction leads to an available file, step or capability.

**Why this slice:** The corrections must work together across distribution channels, not just in isolated diffs.

**Review:** surface

**Work (vertical):**
- Have a reviewer or validator independent of the fixes trace the D1 inventory from both installation scopes and legacy migration through setup, optional native model choices, dispatch, grounding and downstream skill handoffs. Check D2–D4 against published artifacts and documented harness behavior, not local assumptions.
- Record coverage, source revisions, versions, file and line findings, targets, corrections and independent rechecks in `evidence.md`. Distinguish historical references and negative fixtures from live instructions. Keep prior evidence limits explicit.
- Missing or stale evidence, unavailable independent review or unresolved misleading instructions block a pass. Resume against current public artifacts and repeat affected checks after publication (D6).
- For any D8 blocker, record the failing case, targeted fix and regression result with the published correction. The person or agent making the fix cannot certify it.

**Done when:** The independent audit is recorded against the published versions with no unverified live pointers or unresolved misdirection.

#### QA — P2

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P2-Q1 | Inspect the independent report for coverage of all three repositories, a verifiable destination for each live pointer and a published resolution for every finding. Confirm no fresh runtime pass is claimed. | Manual | Done | User accepted the independent reference and artifact report: “approved all”. No S3 replay. |
| P2-Q2 | For each workflow-blocking bug, check the targeted regression evidence and independent recheck of the published fix. If none, confirm the report identifies no such blockers. | Manual | Done | User confirmed the targeted regression evidence and published rechecks: “approved all”. |

### P3 — Archive the legacy repository

**Goal:** Leave a readable migration route without an active second distribution.

**Why this slice:** Archival ends routine edits, so the migration route must be verified first.

**Review:** surface

**Work (vertical):**
- Require the independent pass and P2 approval and QA. Confirm the audited guidance is still current before archiving `sassywares/sassy-agents` on GitHub. If it changed, recheck before proceeding.
- Record public archive state, migration destination, retained history and tags, and continued availability of deprecated npm versions. No deletion, unpublishing or new legacy release.

**Done when:** The repository is read-only, its migration notice works and historical releases remain accessible.

#### QA — P3

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P3-Q1 | Confirm GitHub shows the repository as archived, follow its notice to the verified guide, and compare retained tags and deprecated package versions with the pre-archive record. | Manual | Done | User accepted the post-archive verification: “yes”. Read-only archive, live guide, seven tags and eight deprecated versions verified. |
