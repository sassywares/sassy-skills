---
artifact: revision
r: 2
date: 2026-12-07
status: applied
supersedes: []
phases: [P2, P4, P5, P6]
commit: 8d9bdea
---

# R02 — judge the reports path a run would actually use

## Asked

> yes, wrap it up

Not user feedback. The gap was found by the P6 run and was explained to the user
before that reply; the quote is their approval to record and finish it, not the
source of the finding.

## Items

- **R02.1 — gap · P2, P6.** P6 found the reports-ignore check firing for an
  explicit `dogfood.reports` even when dogfood was off and no reports directory
  existed, so a project that could not yet write a report still drifted. The
  first draft of this revision widened the check to the documented default and
  would have made an omitted key drift — new blocking the plan forbids. The
  landed fix is narrowed instead: an explicit key is judged only once a run
  could write there — `enabled: true`, or that path already exists — and stays
  silent with dogfood off and no directory. An omitted key stays unjudged, as
  it always was. This narrows the existing drift; it adds none.
  - Superseded: `` `dogfood.reports` is judged at the path a run would actually
    write: the key when it is set, otherwise its `.sassywares/dogfood/reports`
    default. `` → an explicit key only, and only once a run could write there.
- **R02.2 — amend · Constraints.** The frozen-drift exception records the
  narrowing, and the omitted key is named as still unjudged instead of newly
  drifting. Quote the line it replaces:
  - Superseded: `` The one exception is R02: the reports-ignore drift already
    existed for an explicit `dogfood.reports`, and it now also fires when the
    key is omitted and a run could write to its documented default. Same line,
    same class, same closing. `` → `` The one exception is R02, and it narrows
    rather than widens: the reports-ignore drift already existed for an explicit
    `dogfood.reports`, and it now fires only once a run could write there
    (`enabled: true` or that path exists). An omitted key is still not judged.
    No line changes class and no note becomes drift; same line, same class, same
    closing. ``
- **R02.3 — gap · P4.** The prose is reconciled with the actual behaviour:
  `config.md`, `dogfood.md`, `check.md`, `README.md` and `AGENTS.md` say an
  explicit key is judged once `enabled` is `true` or its path exists, and that
  an omitted key is not judged. The limitation is stated plainly rather than
  hidden: the default still applies to a run and setup adds its ignore line, but
  the check never assumes a key the user did not write. A custom `reports:` path
  is documented as the project's to ignore, since setup's fixed
  `/dogfood/reports/` line covers only the default.
- **R02.4 — amend · P2.** The fixtures use the file and shape setup documents —
  `.sassywares/.gitignore` with `/session/` and `/dogfood/reports/` — and cover
  the three states of an explicit key: dogfood off with no directory is silent,
  an existing directory drifts, and `enabled: true` drifts before a report
  exists. One case proves an omitted key stays nonblocking even with dogfood
  enabled and the default directory present. The fixtures write the ignore file
  by hand; they prove the check's reading, never that a setup run wrote it.
- **R02.5 — amend · P5.** `init.md` makes `.sassywares/.gitignore` setup-owned in
  `repo` topology while keeping the write idempotent: only an absent line is
  added, an existing file is shown and approved before it is extended, and only
  the default path is written. Step 8 commits the file only when setup created
  it or added a line after that approval; a pre-existing file left untouched is
  never staged, and the ask names the whole file because a commit stages it.

## Recorded

- `plan.md`: `updated: 2026-12-07`; the frozen-drift constraint records R02.2;
  the Revisions table gains this row and names P5.
- Code: `skills/sassy-setup/scripts/lib/check.sh` judges only an explicit
  `dogfood.reports`, and only once `enabled` is `true` or the path exists; the
  retention count still falls back to the documented default.
- Tests: `tests/check-findings.sh` covers the three explicit-key states and the
  omitted-key limitation; `tests/sassy-setup-roster.sh` is unchanged.
- Prose: `skills/sassy-setup/SKILL.md`, `references/init.md`,
  `references/check.md`, `references/config.md`, `references/dogfood.md`,
  `README.md`, `AGENTS.md`.
- R01 and R02 are `applied`: R01 in `ac22ce9` (the boundary commit that first
  carried the plan with its edits), R02 in `8d9bdea` (the commit that landed the
  narrowed check, its tests, and the reconciled prose). P1–P6 are `Done` in the
  Phase tracking table.

## Sealed by

Applied in `8d9bdea` — the fix that narrowed the reports-ignore check to an
explicit key a run could actually write to, added the three-state fixture and
its omitted-key control, and reconciled `SKILL.md`, `check.md`, `config.md`,
`dogfood.md`, `init.md`, `README.md` and `AGENTS.md` with it. Sealed in the gate
edit that marked P1–P6 `Done`.
