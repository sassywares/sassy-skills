---
artifact: revision
r: 1
date: 2026-12-06
status: open
supersedes: []
phases: [P1, P2, P3, P4, P5, P6]
commit: null
---

# R01 — no QA tables; one real run on a cloned repo is the gate

## Asked

> Confirm.
>
> I want you to not add any QA tables anywhere but instead have a final phase
> where we will clone a random repo and run the setup on it and you will present
> to me how the setup went and I will approve or ask for revisions

## Items

- **R01.1 — scope · P1–P5.** Every per-phase QA table is removed, and
  `qa: off` is written in the frontmatter so an executor knows the gate is off
  rather than missing. Removed, in full, the five subsections of the shape:

  ```markdown
  #### QA — P1 (Manual)

  | ID | Check | Mode | Status | Notes |
  |----|-------|------|--------|-------|
  | P1-Q1 | … | Manual | Pending | |
  ```

  and their 19 rows: `P1-Q1`–`P1-Q4`, `P2-Q1`–`P2-Q5`, `P3-Q1`–`P3-Q3`,
  `P4-Q1`–`P4-Q3`, `P5-Q1`–`P5-Q4`. Each phase keeps its `**Review:**` tier and
  its `**Done when:**`; nothing else about a phase changed.
  - Superseded: `` `Done` on a phase means its code was approved and every QA row
    for it is `Done`. `` → `` `Done` on a phase means its code was approved.
    There is no per-phase checklist: the whole plan is judged once, by P6's run
    (R01). ``
- **R01.2 — scope · P6.** A sixth phase is appended: clone a repo the user picks
  into `$TMPDIR`, run `mode:init` on it answering as a person would, run
  `mode:check`, break one value and re-run, then present the questions asked,
  the report as rendered, the config written, and what was left alone — and
  throw the clone away. The user approves or asks for revisions.
- **R01.3 — scope · Constraints.** A fourth constraint records the gate-free
  request, so a later reader does not read the missing tables as an omission.

## Recorded

- Frontmatter: `status: draft` → `active` (the read-back was confirmed in the
  same turn), `qa: off` added.
- `## Phase tracking`: P6 row added; the `Done` line reworded as quoted above.
- `## Phases`: P6 appended.
- `## Constraints`: the gate-free line appended.
- `## Revisions`: this row.

## Sealed by

Not yet — the plan is not implemented. Seals `applied` with the commit that
lands P1–P6; it is plan-only until then.
