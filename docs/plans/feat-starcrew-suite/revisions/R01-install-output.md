---
artifact: revision
r: 1
date: 2026-12-31
generated_by: sassy-plan@0.19.16
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: [P1]
commit: b0634d990090f73ec911e5c2ae9913d1004c86b2
---

# R01 — Make the installation result useful

## Asked

> it did the install but the output the user saw wasn't particularly helpful

## Items

- **R01.1 — amend · P1.** Clarify the result and next step after installation. P1-Q1 remains pending.
  - Superseded: none — addition to P1's Done when.

## Interview

The documented bootstrap ends with CLI help. The offline rehearsal also prints 24 paths, hashes and raw Overview rows; its project hashes matched. The rehearsal is not a public install or agent conversation.

- **R01-Q1 — Which output should change?** Recommend a short verified CLI success message and the first agent request for both documented installation routes, with a separate concise rehearsal result and diagnostic files. Keep explicit `--help`, bootstrap path output and machine contracts intact. Alternative: change only the lab presentation. No implementation until confirmed.
  - Answer (2027-01-01): “1, I want us to complete the review and track revisions as we go and then implement all revisions in the end instead of stopping the review for now”
  - Confirmed both the actual installation experience and the testing output. Keep the review moving: record revisions as they arise and defer implementation of all accepted revisions until the review ends.

## Recorded

- **R01.1 — applied.** The installation examples now verify the command before showing the next step. The offline rehearsal summarizes the result and keeps diagnostics separate. Offline checks passed for all three layouts in Bash and zsh, refusal cases and installation scope.
- Superseded plan text: none.
