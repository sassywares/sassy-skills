---
artifact: revision
r: 7
date: 2027-01-01
generated_by: sassy-plan@0.19.16
status: open
confirmed: true
supersedes: []
depends_on: []
phases: [P4]
commit: null
---

# R07 — Upgrade without overlapping installations

## Asked

> 1

## Items

- **R07.1 — amend · P4.** Replace D33’s temporary overlap with private preparation and a guarded, reversible switch. Verify interruption and rollback with independent discovery, not just flags on the upgrade session.
  - Superseded: D33’s “Provide access to new upgrade guidance by installing Starcrew alongside the old suite temporarily” and the corresponding P4 overlap procedure. Preserve the original ownership, approval, trust and recovery boundaries.

## Interview

- **R07-Q1 — Exposure during interruption.** An independent Pi session found all 48 skills while the upgrade session was paused. Option 1: “Design a no-overlap upgrade. Prepare Starcrew outside discovery, verify backups, switch installations through a guarded procedure, and retain rollback capability. Prove interruption safety before release.” Option 2: retain temporary overlap only on hosts enforcing continuous exclusive isolation.
  - Answer (2027-01-01): “1”. Confirmed option 1. A pause with no active suite is preferable to exposing a partial or mixed installation. This approves the design and disposable verification, not a live installation change or a public cutover.

## Recorded
