---
artifact: revision
r: 1
date: 2026-12-25
generated_by: sassy-plan@0.19.4
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: [P2, P3, P4]
commit: c860b07f3f438e7d0a97f4721afddc044aaf4fca
---

# R01 — ship read-only guidance

## Asked

> let's just ship it

## Items

- **R01.1 — scope · P2.** Withdraw the settings-write phase from this candidate. Preserve its original approval and concurrency requirements for a future write path. Do not ship a route that previews, applies, or clears a concrete model assignment.
  - Superseded: “Approved assignments and clearing take effect through the native mechanism; unapproved, unsupported, stale, and blocked requests make no unapproved edits, and an unexpected partial write is reported honestly.”
- **R01.2 — scope · P3.** Withdraw live write, migration and coexistence proof from this candidate, not from the future write work. Keep the blocked evidence and original QA rows intact; the withdrawal is not a QA pass.
  - Superseded: “Both harnesses independently prove the S5 outcome without shared changes, plain unsupported-scope reporting is backed by the relevant version, and known gaps are not presented as passes.”
- **R01.3 — scope · P4.** Add a read-only release phase to remove the candidate's reachable settings-write outcome, align public guidance and focused tests, and prove native skill discovery, inspection, evidence-based recommendations, and no changes in ordinary scoped Pi and Claude Code sessions. Existing pins stay intact. Keep the setup invitation opt-in and independent of routine checks. Do not change the parent goal or authorize S3 in this plan revision.
  - Superseded: none — new phase; P1 remains in scope.

## Interview

- **R01-Q1 — What ships?** Present the read-only inspection and recommendation flow; defer saving and clearing to a follow-up, preserve the write safeguard, and finish read-only QA before opening a PR. This does not pass blocked write checks or authorize legacy archival.
  - Answer: “yes” to that exact read-only scope and QA-before-PR sequence.

## Recorded

The applying commit withdrew P2 and P3, preserved their unpassed QA and the future write safeguard, added D11/F3 and P4, and removed the candidate’s write route and simulator. P2's superseded release criterion was: “Approved assignments and clearing take effect through the native mechanism; unapproved, unsupported, stale, and blocked requests make no unapproved edits, and an unexpected partial write is reported honestly.” P3's was: “Both harnesses independently prove the S5 outcome without shared changes, plain unsupported-scope reporting is backed by the relevant version, and known gaps are not presented as passes.” P1 and the parent gate are unchanged. This seal records the applied scope and code, not a QA pass or authorization to merge or retire the legacy repo.
