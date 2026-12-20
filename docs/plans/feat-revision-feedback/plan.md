---
type: feat
status: active
created: 2026-12-20
updated: 2026-12-20
---

# Revision feedback and focused fixes

## Intent
Make meaningful plan revisions examine their consequences, while reducing the time spent reviewing bounded corrections.

## Decisions
- D1: Interview and confirm revisions with meaningful scope, design, or cost consequences; straightforward corrections take a short path (user-directed, over confirming every correction: avoid unnecessary friction).
- D2: Record original feedback immediately in open revisions; do not amend the settled plan or implement until a consequential amendment is confirmed; preserve abandoned feedback as dropped (user-approved, over applying it before confirmation: preserve both history and agency).
- D3: Apply a focused correction path to both gate-requested revisions and review or QA findings; classify the actual correction rather than inheriting its original phase tier (user-directed, over a full pass for every correction: reduce latency).
- D4: The executor classifies and reports its chosen path and reason at the next gate, without asking permission to use the fast path (user-directed, over asking first: avoid another gate).
- D5: Bounded high-risk corrections receive a focused independent reviewer, not the full three-agent pass (user-directed, over no independent review or a full pass: retain risk coverage efficiently).
- D6: If a correction needs expansion that changes an agreed decision or has meaningful cost, stop and ask; otherwise escalate review as appropriate and report it (user-approved, over always proceeding: retain scope control).
- D7: Treat security, permissions, privacy, data loss, and irreversible operations as high-risk; uncertain risk gets a focused reviewer (user-approved, over assuming uncertain corrections are low-risk: preserve independent coverage).
- D8: A focused reviewer’s findings get at most one worker pass; report unresolved findings without a recursive review loop (user-approved, over repeated review/fix passes: past runs needed 4–5 rounds and cost too much time and money).
- D9: Re-run a failed QA check addressed by a correction to establish whether it now passes, without a whole-suite rerun or another review cycle (user-approved, over skipping proof: verify the original failure).
- D10: Apply targeted interviews to consequential goal revisions as well as plan revisions (user-approved, over plan-only: consistent treatment of consequential decisions).
- D11: Present the change, likely costs or consequences, and a recommendation; ask only unresolved choices, then confirm the amendment without repeating the original grill (user-approved, over full re-interview: targeted decision-making).
- D12: Prove the paths with representative harness cases and agent-dispatch counts, without a numerical time or cost target (user-directed, over an ungrounded performance target: no baseline).
- D13: Keep the existing tiered quality pass for initial implementation; the faster path applies to subsequent bounded corrections (user-approved, over weakening the initial review: preserve coverage of new work).
- D14: A bounded correction addresses an identifiable issue in already-reviewed work without a new design or material expansion of agreed scope; use the normal cycle when boundedness cannot be established (user-approved, over guessing: protect new work).
- D15: Split one feedback message into one revision per coherent independently decidable change, preserving each change's exact words and shared context; keep related details of one decision together (user-directed, over one revision per message: independent changes must not be clumped).
- D16: Interview answers stay with their revision; resume an interrupted open interview in that revision. Surface dependencies between changes and allow independent acceptance or dropping where possible (user-approved, over coupling all outcomes: preserve individual choices).
- D17: Batch safely compatible approved bounded fixes into one worker dispatch, preserving separate revision records and results; respect dependencies and differing risks (user-approved, over one worker per revision: retain speed without losing traceability).
- D18: If an accepted revision depends on a declined revision, keep it blocked, explain the dependency, and ask whether to rescope it or reconsider the prerequisite; never implement or silently drop it (user-approved, over implicit resolution: preserve choices).
- D19: Show the proposed split and ask about grouping only when genuinely ambiguous; otherwise open separate records and proceed (user-approved, over asking on every split: avoid unnecessary stops).

## Constraints
- Preserve legacy plan and goal revision readability, sealed history, exact feedback, numbering, and existing phase and QA gates.
- Do not alter initial implementation review tiers, add recursive review loops, or claim measured savings without a baseline.
- Remain harness-agnostic and retain the user's control over consequential scope.

## Deferred
- Implementation-time: exact helper and fixture structure, provided the observable contracts and acceptance checks hold.

## Assumptions

## Phase tracking

| Phase | Goal | Status |
|-------|------|--------|
| P1 | Interview and record independent revisions | In progress |
| P2 | Route bounded corrections through focused rework | In progress |

## Phases

### P1 — Interview and record independent revisions

**Goal:** Make plan and goal revision feedback independently decidable and preserve its history through targeted interviews.

**Why this slice:** A multi-change request exercises splitting, user choice, and the revision ledger end to end.

**Review:** logic

**Work (vertical):**
- Update plan and goal revision workflows, format and readers for splitting one message into coherent revisions, verbatim context, interviewing, confirmation, dependencies, interruption and independent outcomes; preserve existing history and migration behavior.
- Align work gates and other affected callers, documentation, and durable offline fixtures; exercise representative harness scenarios, including ambiguous splits, rejection, dependent blocking and resume.

**Done when:** A multi-change request produces independently traceable revisions; consequential amendments are interviewed and confirmed before application; simple corrections use the short path; interrupted or declined work remains truthful and existing histories remain readable.

#### QA — P1

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P1-Q1 | Try feedback with changes to sign-in, sign-up and reset; confirm separate records, targeted questions, individual choices and no unapproved plan changes. | Manual | Pending | |
| P1-Q2 | Interrupt and resume a consequential revision; decline a prerequisite and confirm the dependent change stays blocked and history remains intact. | Manual | Pending | |

### P2 — Route bounded corrections through focused rework

**Goal:** Apply safely bounded corrections with less review overhead without losing high-risk scrutiny or QA proof.

**Why this slice:** Covers the full route from classified feedback through batched worker, risk review and gate report.

**Review:** logic

**Work (vertical):**
- Update cycle classification and all affected callers for bounded versus new work, safe batching, focused high-risk independent review, one findings pass, escalation and per-revision reporting.
- Preserve the initial tiered pass and rerun addressed failing QA; add fixtures and representative harness scenarios that count agent dispatches, prove risk and scope escalation, and check that review loops do not recur.
- Update README, concepts and project instructions as needed; check consistency and skill shape.

**Done when:** Ordinary bounded corrections avoid the full three-agent pass, compatible fixes batch, high-risk and uncertain-risk corrections receive focused independent review, meaningful expansion asks the user, failed QA is re-proved, and initial work remains unchanged.

#### QA — P2

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P2-Q1 | Run a normal bounded correction and a high-risk one; inspect the reports and agent counts for the fast path and the focused independent reviewer. | Manual | Pending | |
| P2-Q2 | Run compatible revisions together and a correction that expands agreed scope; confirm batching, separate outcomes, and a pause before consequential expansion. | Manual | Pending | |

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
