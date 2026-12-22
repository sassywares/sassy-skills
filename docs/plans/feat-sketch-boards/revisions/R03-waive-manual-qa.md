---
artifact: revision
r: 3
date: 2026-12-22
generated_by: sassy-plan@0.18.2
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: [P1, P2, P3]
commit: a6dd24f3c9d131ca5c8d0b52dd3c1ba611b7bef7
---

# R03 — waive the unrun manual QA and ship P1–P3

## Asked

> Have the manual checks passed, or do you explicitly want to waive them and ship?

The user replied verbatim:

> waive and ship

## Items

- **R03.1 — scope · P1, P2, P3.** Waive the four manual harness rows rather
  than run them: set `qa: off` in the plan frontmatter, remove all three QA
  subsection tables, and mark all three approved phases Done under this
  explicit waiver. This is a waiver, not a claim that QA passed — no QA row is
  marked passed.

  Removed in full, all three QA subsections as they stood before this revision:

  ```markdown
  #### QA — P1

  | ID | Check | Mode | Status | Notes |
  |---|---|---|---|---|
  | P1-Q1 | Ask for sign-in, sign-up, and reset screens in a throwaway project, open the board offline, ask for a copy change, and confirm the current board reflects it while the project stays unchanged. | Manual | Pending | |

  #### QA — P2

  | ID | Check | Mode | Status | Notes |
  |---|---|---|---|---|
  | P2-Q1 | In a disposable project, preview a board without keeping it, then keep the chosen version. Keep a revised version in a separate file and verify the original stays unchanged. Repeat with a configured sketches folder and verify each kept file lands only in its intended location. | Manual | Pending | |

  #### QA — P3

  | ID | Check | Mode | Status | Notes |
  |---|---|---|---|---|
  | P3-Q1 | Keep a staged plan's auth board, then start the plan in another checkout. Verify the relative link opens there and compare the approved copy and behavior against the plan alone. | Manual | Pending | |
  | P3-Q2 | Attach the first visual reference to an active plan with no change to approved behavior; verify no revision or phase change. Then give new feedback on the kept board. Verify the original is byte-for-byte unchanged at its original path and that the new version's distinct link and any approved requirement changes are traceable through a plan revision. | Manual | Pending | |
  ```

  - Superseded: `` | P1 | Show a temporary board on request | In progress | ``,
    `` | P2 | Keep an explicitly requested standalone board | In progress | ``,
    and `` | P3 | Carry a kept board with its plan and preserve its history |
    In progress | `` → `` | P1 | Show a temporary board on request | Done | ``,
    `` | P2 | Keep an explicitly requested standalone board | Done | ``, and
    `` | P3 | Carry a kept board with its plan and preserve its history | Done
    | ``.

## Interview

- **R03-Q1 — whether the unrun manual checks passed or the user explicitly
  waives them and ships.** The four manual harness rows (`P1-Q1`, `P2-Q1`,
  `P3-Q1`, `P3-Q2`) had not been run. Recommendation: run the scenarios before
  closing the phases; cost of waiving: no manual runtime proof for those four
  scenarios.
  - Answer: `waive and ship` (recorded verbatim in `## Asked`). The user
    explicitly chose to waive the four unrun manual harness rows and ship
    without running them. This is a waiver, not a claim that QA passed; the
    rationale recorded for the plan is that the four manual harness rows were
    not run and the user directed shipping anyway.
  - Confirmed: yes — the user's explicit reply `waive and ship` confirms the
    waiver before the plan is changed.

## Recorded

Sealed against `a6dd24f3c9d131ca5c8d0b52dd3c1ba611b7bef7`, the commit that set `qa: off`, removed all three manual QA tables, and marked P1–P3 Done under the user's explicit waiver. The four manual harness rows (`P1-Q1`, `P2-Q1`, `P3-Q1`, `P3-Q2`) were waived and not run; no QA check was marked passed. The plan's `status: done` is set by the closing `sassy-ship` commit.
