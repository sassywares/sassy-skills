---
artifact: revision
r: 9
date: 2027-01-02
generated_by: sassy-plan@0.19.16
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: [P5]
commit: d7abe9b5e98ab3fcfd5de655cdfc44ef3443d7dd
---

# R09 — Reuse the existing publishing workflow

## Asked

> 2: Let's reuse what publishing workflows we can and wrap this up

## Shared context

> 1: 1
> 2: Let's reuse what publishing workflows we can and wrap this up

## Items

- **R09.1 — amend · P5.** Reuse the existing tag workflow and release checks where applicable. Distinguish the new package’s publisher registration from the old package’s. Keep account changes and the public cutover separately gated.
  - Superseded: none — clarifies P5 delivery, not a new publishing route.

## Recorded

- **R09.1 — applied.** Retain the tag-driven workflow and its first-release hold in the separate close-out dispatcher. Document the required per-package publisher binding, exact-tag review controls, bootstrap stop and human verification before approving the job.
- All nine offline publication guard tests passed. The checked-in workflow did not change. This does not establish live protections or publisher configuration. No bootstrap, GitHub settings, rename, merge, publication or single-operator exception authorized.
