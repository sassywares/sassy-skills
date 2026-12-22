---
artifact: revision
r: 1
date: 2026-12-21
generated_by: sassy-plan@0.18.3
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: [P1, P2]
commit: 47eea28
---

# R01 — waive the unrun manual QA and ship P1 and P2

## Asked

Asked whether to waive the unrun manual QA or run it, the user replied verbatim:

> just ship
>
> Continue
>
> Continue

## Items

- **R01.1 — scope · P1, P2.** Waive the four manual harness scenarios rather
  than run them: set `qa: off` in the plan frontmatter, remove both QA tables,
  and mark both approved phases Done under this explicit waiver. This is a
  waiver, not a claim that QA passed — no QA row is marked passed.

  Removed in full, both QA subsections as they stood before this revision:

  ```markdown
  #### QA — P1

  | ID | Check | Mode | Status | Notes |
  |----|-------|------|--------|-------|
  | P1-Q1 | Try feedback with changes to sign-in, sign-up and reset; confirm separate records, targeted questions, individual choices and no unapproved plan changes. | Manual | Pending | |
  | P1-Q2 | Interrupt and resume a consequential revision; decline a prerequisite and confirm the dependent change stays blocked and history remains intact. | Manual | Pending | |

  #### QA — P2

  | ID | Check | Mode | Status | Notes |
  |----|-------|------|--------|-------|
  | P2-Q1 | Run a normal bounded correction and a high-risk one; inspect the reports and agent counts for the fast path and the focused independent reviewer. | Manual | Pending | |
  | P2-Q2 | Run compatible revisions together and a correction that expands agreed scope; confirm batching, separate outcomes, and a pause before consequential expansion. | Manual | Pending | |
  ```

  - Superseded: `` | P1 | Interview and record independent revisions | In
    progress | `` and `` | P2 | Route bounded corrections through focused
    rework | In progress | `` → `` | P1 | Interview and record independent
    revisions | Done | `` and `` | P2 | Route bounded corrections through
    focused rework | Done | ``.

## Interview

- **R01-Q1 — whether to waive the four unrun manual harness scenarios or run
  them.** The four manual harness scenarios (`P1-Q1`, `P1-Q2`, `P2-Q1`,
  `P2-Q2`) had not been run. Recommendation: run the scenarios before closing
  the phases; cost of waiving: no manual runtime proof for those four
  scenarios.
  - Answer: `just ship` followed by `Continue` twice (recorded verbatim in
    `## Asked`). The user explicitly chose to waive the four unrun manual
    harness scenarios and ship without running them. This is a waiver, not a
    claim that QA passed; the rationale recorded for the plan is that the four
    manual harness scenarios were not run and the user directed shipping
    anyway.
  - Confirmed: yes — the user's explicit replies `just ship`, `Continue`,
    `Continue` confirm the waiver before the plan is changed.

## Recorded

- Applied in the plan-only checkpoint commit `47eea28`.
- Frontmatter: added `qa: off`, bumped `updated` to 2026-12-21.
- `## Phase tracking`: P1 and P2 changed from In progress to Done under the
  user's explicit waiver; no QA row was marked passed.
- `## Phases`: both `#### QA — P1` and `#### QA — P2` subsections (four manual
  rows: `P1-Q1`, `P1-Q2`, `P2-Q1`, `P2-Q2`) removed and quoted in full above.
- `## Revisions`: this row.
