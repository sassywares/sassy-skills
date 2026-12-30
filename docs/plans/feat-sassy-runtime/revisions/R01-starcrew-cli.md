---
artifact: revision
r: 1
date: 2026-12-30
generated_by: sassy-plan@0.19.13
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: [P8]
commit: ccfa55fe45bf795e8184041f088d7e54cc081faf
---

# R01 — Starcrew CLI

## Asked

> starcrew is fucking perfect

> yes, plan a follow-up

## Shared context

> yes, plan a follow-up, we can use pinkshift's readme as a blueprint as well, rethink our lines and branding a little, ship it properly, the current readme is just ass, it's not for the end user at all
>
> Ideally, I would not have the flows in README's, I would have references in README's for different flows. For example, you need to implement five different things across five different domains, and you don't know how to do it. Use the goal, and you do this, and then that's a reference, and it takes you to some other doc. And in that doc, you can see everything plan out your flowcharts and everything. And so, same would be the case with the others. And the README, we just follow the blueprint for pink shift as the blueprint for R's. That is the right approach
>
> And then for each skill, we essentially keep documentation file and we keep maybe add it to agents or
> something that whenever we update the scale, we also update the documentation against it so the documentation
> never rots. Essentially, what happens is that we keep a suite or we keep user-oriented docs against each
> skill as to when that skill is used, what it does, and how can it be beneficial. And then this is different
> from the skill itself. This is just a user-oriented documentation about the skill. We can decide on a
> blueprint for which each documentation against the skill would look like and then reuse that across all.
> That's the right approach

## Items

- **R01.1 — amend · P8.** Resolve F1 to Starcrew (`starcrew`) and verify the installed command in both delivery forms. The prior CLI name was not approved. Suite, repository, package, skill prefixes and the user documentation redesign are a separate plan.
  - Superseded P8-Q2 note: User approved manual QA, 2026-12-30. F1 resolved by delegated choice: Pinklane (`pinklane`). Both install forms verified; see docs/runtime-release-proof.md.

## Interview

- **R01-Q1 — scope.** "Before I touch anything, shall we finalize `starcrew` as the CLI name for this release and leave the repository, package and skill renaming for a dedicated follow-up, as originally planned?" Changing the default requires rechecking registration, help, examples and collisions; keep project integrations name-independent.
  - Answer: “yes, plan a follow-up” — user confirmed Starcrew for the CLI only. No repeat of the previously approved manual QA requested; re-prove final naming separately.

## Recorded

- R01.1 applied in `ccfa55fe45bf795e8184041f088d7e54cc081faf`: Starcrew (`starcrew`) is the approved CLI name, not a suite rename. Updated registration, examples and release evidence. Verified the two user installation forms, alternate names, collisions, uninstall and Pi rehearsal in isolated fixtures.
- Superseded P8-Q2: User approved manual QA, 2026-12-30. F1 resolved by delegated choice: Pinklane (`pinklane`). Both install forms verified; see docs/runtime-release-proof.md.
- Current P8-Q2: User approved manual QA, 2026-12-30. R01.1 corrects F1: the user confirmed Starcrew (`starcrew`) for the CLI only; see revision and release proof for verification.
