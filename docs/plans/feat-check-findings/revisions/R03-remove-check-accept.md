---
artifact: revision
r: 3
date: 2026-12-07
status: applied
supersedes: []
phases: [P1, P3, P4, P5, P6]
commit: 9669abc
---

# R03 — remove `check.accept` and the generated check block

## Asked

> Remove check.accept and the generated check: config block; keep useful
> nonblocking findings without persistent suppressions, add safe
> compatibility/explicit cleanup for existing configs. … Remove new generated
> Check comment section too: user objects to checker internals in user config,
> and no check block should be generated.

## Items

- **R03.1 — scope · P1, P3, P4, P5.** The accept half of D7, D8, D10 and D16
  no longer describes the suite. `check.accept` is removed: every action is
  reported on every run, declining one is never a failure, and no config value
  records the decision or suppresses the line. The third class, the verdict
  line, the label set, and the prose report stay as P1, P2 and P5 defined them;
  the accepted clause and the stale-accept action are gone.
- **R03.2 — gap · P1, P4.** An older config that still carries `check.accept`
  is compatible, never drift. `--check` reports one nonblocking cleanup action
  labelled `check.accept`, and `--sync --write` keeps the block byte for byte
  in every shape it was documented or written in — an inline list, a block
  list, and a block header with a trailing comment. The template no longer
  generates any check block or Check comment section; the sync carries over the
  one the file already has.
- **R03.3 — amend · P4, P5.** The cleanup is explicit and user-approved only:
  setup deletes the block when the user asks and shows the deletion first, and
  a sync never deletes it. The report names it under **Needs your call** with an
  offer, matching its action class; an action that records a decision already
  made is named without a recurring offer. The stale "accept closing" prose in
  `config.md` and `dogfood.md` is removed.
- **R03.4 — amend · P6.** `tests/check-findings.sh` gains durable fixtures for
  the documented legacy shapes and proves the block survives `--sync --write`
  while no Check section is generated. The rest of the classification contract
  is unchanged.

## Recorded

- `plan.md`: the Revisions table gains this row and a note under Decisions
  records that R03 supersedes the accept half of D7, D8, D10 and D16. The
  historical decisions are left in place, not rewritten.
- Code: `skills/sassy-setup/scripts/lib/check.sh`, `agents-md.sh`,
  `proposal.sh`, and `common.sh`.
- Tests: `tests/check-findings.sh`.
- Prose: `skills/sassy-setup/SKILL.md`, `references/check.md`,
  `references/config.md`, `references/dogfood.md`, `references/init.md`,
  `README.md`, `docs/concepts.md`, `AGENTS.md`, and
  `.agents/skills/sassy-skills-closeout/`.

## Sealed by

Applied in `9669abc` — the removal change that dropped `check.accept` and the
generated Check block, preserved every documented legacy shape through
`--sync --write`, made the deletion explicit and user-approved, and reconciled
the code, tests, references, README, `AGENTS.md`, concepts, and close-out. All
four items are implemented; P1–P6 stay `Done` in the Phase tracking table.
