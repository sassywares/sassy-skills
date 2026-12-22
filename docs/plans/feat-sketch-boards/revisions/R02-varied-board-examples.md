---
artifact: revision
r: 2
date: 2026-12-22
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: [P1]
commit: d7f5eb3e403d4ee4441427dd09306ee2f8f1a2b5
---

# R02 — Add varied sketch board examples

## Asked

> Perfect, let's add some more examples with variety, such as an onboarding layout decision between a layout with a sidebar + some variations where maybe the sidebar is replaced by a header or a footer or doesn't exist, just more examples as to how sketches can be utilized

## Items

- **R02.1 — amend · P1.** Add worked examples of an onboarding layout comparison (sidebar, header, footer, and no separate progress navigation) and a before/after page-state decision. Use the existing offline vertical board style and show the actual differences in neutral wireframes. Keep two to three generated options as the usual recommendation, not a cap on requested alternatives. Introduce no workflow changes, dependencies, or product UI.
  - Superseded: none — extends P1's examples without changing their scope or the preview, keep, or revise contract.

## Recorded

The applying commit adds the onboarding layout and empty-state examples, maps all four worked samples to their use cases, and includes the additional boards in the offline fixture checks. Both new boards rendered without horizontal overflow at desktop and phone widths; live manual QA remains pending.
