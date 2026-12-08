---
artifact: revision
r: 1
date: 2026-12-07
status: applied
supersedes: []
phases: [P1, P2]
commit: 9f60609
---

# R01 — Ticket grounding

## Asked

> The existing foothold is required. We should remove that and then wait for this plan to implement it end-to-end and then
>
> You can then make the rest of the changes

The user confirmed removing the existing debug instruction now, updating the plan, and fixing the identified plan-format issues without implementing the ticket workflow.

## Items

- **R01.1 — amend · P2.** Remove the premature debug ticket-identity instruction now; P2 implements the debugging handoff as part of the end-to-end workflow.
  - Superseded: none — clarifies P2's existing handoff work.
- **R01.2 — amend · P1.** Update setup's config reference, proposal, checker and compatibility coverage together for the optional tracker setting.
  - Superseded: none — clarifies P1's existing setup work.
- **R01.3 — amend · P2.** Update the plan-format contract for any new ticket fields, naming their writers and readers.
  - Superseded: none — clarifies P2's existing plan persistence work.
- **R01.4 — amend · P2.** Remove the empty assumptions heading to conform to the plan format.
  - Superseded: `## Assumptions` (an empty section).

## Recorded

- P1 and P2 carry the integration details; the empty assumptions heading is removed. The debug instruction is removed pending P2.
- Sealed in `9f60609`, the P2 commit that completed the plan-format contract and the debugging ticket handoff (R01.1, R01.3); R01.2's setup integration and R01.4's heading removal landed with P1 in `800d5f4`.
