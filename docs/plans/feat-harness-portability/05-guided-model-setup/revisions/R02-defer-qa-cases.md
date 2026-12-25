---
artifact: revision
r: 2
date: 2026-12-25
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: [P1]
commit: b46bff55cfcc0cce25426892f4c470d3d8aed8d0
---

# R02 — defer two read-only QA cases

## Asked

> we're good, ship it

## Items

- **R02.1 — amend · P1.** Defer the no-team-guidance and sole-verified-option cases of P1-Q2 for the read-only review PR, recording them as not run, not passed. No other QA is waived and the parent retirement gate stays unchanged.
  - Superseded in part: “Ask to inspect and recommend models with and without team guidance, with one verified model, and with an unavailable existing pin. The report distinguishes current and proposed choices and sources, recommends only defensible selections, and never proposes a replacement for the pin.”

## Interview

- **R02-Q1 — What happens to the two unproved cases?** “Confirm that you want those two cases deferred and recorded as **not run**, rather than passed. Then I can close out the read-only PR for independent review, without merging it or touching `sassy-agents`.”
  - Answer: “yes”.

## Recorded

The applying commit adds the R02 amendment to P1 and labels the no-team-guidance and sole-verified-option cases **not run — deferred**. It supersedes the requirement for those two cases in the original row: “Ask to inspect and recommend models with and without team guidance, with one verified model, and with an unavailable existing pin. The report distinguishes current and proposed choices and sources, recommends only defensible selections, and never proposes a replacement for the pin.” No pass or waiver is recorded for other pending cases. There is no change to the skill or the parent retirement gate.
