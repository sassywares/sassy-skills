---
artifact: revision
r: 7
date: 2027-01-01
generated_by: sassy-plan@0.19.16
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: [P4]
commit: d12e3922d478cf16ca6ff14ee804ff6977961b21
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

- **R07.1 — applied.** Read authenticated guidance outside discovery. Prepare the new suite and verified backups privately. Withdraw the old command and detach the intact suite before activating its replacement. Reverse through the same unavailable state. Keep approvals separate and stop at preview if the installation, affected consumers or recovery cannot be protected.
- **Evidence:** Fresh Pi default resource loaders in a disposable dedicated user layout saw 24 Sassy skills → neither → 24 Starcrew skills → neither → 24 Sassy skills, with an unrelated skill throughout. Both CLI bootstraps, eight controller interruptions with fresh disk inspection, collision and changed-source refusals, backup restoration and a deliberately unsafe 48-skill control passed. The 40 upgrade and identity tests, guide, installation scope and plan format checks also passed.
- **Limits:** P4-Q1 remains pending. This proves the dedicated-directory rehearsal, not a shared skill root, live installer, npm registration, stale-reader exclusion or native dispatch binding. No real installation changed.
- **Superseded:** D33’s “Provide access to new upgrade guidance by installing Starcrew alongside the old suite temporarily” and its temporary-overlap assumption in A1. Ownership, recovery and trust requirements still apply.
