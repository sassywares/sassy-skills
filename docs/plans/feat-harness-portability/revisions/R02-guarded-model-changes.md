---
artifact: revision
r: 2
date: 2026-12-26
status: applied
confirmed: true
supersedes: [R01.1]
depends_on: []
phases: ["slice table", "S6"]
commit: 4cf459cec0c97e0119af6488e85028f875953789
---

# R02 — Require guarded role-model changes before retirement

## Asked

> Sure, go ahead

## Items

- **R02.1 — scope · slice table and S6 outline.** Add S6 after S5 for the private model changes and native dispatch proof that S5 did not deliver. Replace S3's direct dependency on S5 with S6. This supersedes only the scheduling part of R01.1. Keep D6, the completed slices and their carry-forward, S3's release checks and S4's independent audit intact.

## Interview

- **R02-Q1 — Where should the remaining write requirements land?** The earlier approved split kept inspection and recommendations in S5 and reserved guarded changes for a separate slice. S5's merged check records that distinction. The recommendation was to make the follow-up a prerequisite for retirement, so S3 must wait for actual dispatch and private coexistence proof in Pi and Claude Code, not just the offline experiments.

  > Should I start a goal revision to add **S6 — Guarded role-model changes** and make **S3 — Retire the separate distribution** depend on it?

  - Confirmation: “Sure, go ahead” approves the proposed S6 and S3 dependency. This changes the goal only. It does not choose an implementation, approve any settings changes, or authorize retirement.

## Recorded

R02.1 applied in `4cf459cec0c97e0119af6488e85028f875953789`. S6 is pending and depends on S5. S3's Depends cell changed from `S5` to `S6`; S4 still depends on S3. The S6 outline carries forward the private choice, approval, preservation and dispatch requirements. No completed slice, slice plan or setting changed.
