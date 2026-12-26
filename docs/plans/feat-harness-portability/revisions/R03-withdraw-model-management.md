---
artifact: revision
r: 3
date: 2026-12-27
status: applied
confirmed: true
supersedes: [R02.1]
depends_on: []
phases: ["slice table", "S6"]
commit: ed085135cbd0b150cfa4e5194b549b0e47eb85ec
---

# R03 — Withdraw suite-managed model changes

## Asked

> yes

## Shared context

> yes, make sure the agents can write the models if the users want, I think we blocked write access for no reason

## Items

- **R03.1 — scope · slice table and S6.** Withdraw the unshipped S6, preserve its plan and history, and restore S5 as S3's direct prerequisite. The S5 carry-forward requirement for a separate guarded-write slice is superseded, not a pass. Keep the release checks and S4 audit intact.

## Interview

- **R03-Q1 — Withdraw S6 and make S3 next?** The recommendation was to stop building a Sassy preferences and routing system. S5 already shipped recommendations. S3 and S4 still need their own evidence.
  - Confirmation: “yes” to “Shall I withdraw S6 and make S3 the next slice?” The remaining request concerns native edits, not S6.

## Recorded

R03.1 applied in `ed085135cbd0b150cfa4e5194b549b0e47eb85ec`. S3's prerequisite changed from `S6` to `S5`. The S6 row formerly read:

> | S6 | Guarded role-model changes | Users can pin, change, clear or follow the session model privately and verify what each role actually uses. | S5 | — | Pending |

S6 is withdrawn, not delivered. Its [plan revision](../06-guarded-role-models/revisions/R01-harness-owned-models.md) records the four withdrawals. The S5 carry-forward instruction “Formalize the separate guarded-write slice before starting retirement.” no longer applies. S3's release verification and S4's audit remain required.
