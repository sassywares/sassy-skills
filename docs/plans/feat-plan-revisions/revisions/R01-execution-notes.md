---
artifact: revision
r: 1
date: 2026-12-02
generated_by: sassy-plan
status: applied
supersedes: []
phases: [P1, P3, P5, P7]
commit: 280095b
---

# R01 — what executing the plan taught it

## Asked

Not user feedback. These are gaps found while running P1–P5 and P7: places where
the plan, as written, would have produced a worse result than the tree did. Each
is recorded rather than quietly corrected, so a later reader can see that the
plan said one thing and the execution did another on purpose.

## Items

- **R01.1 — gap · P1.** The plan put the picker's no-delete change in P3; P1
  shipped it. P1 is what makes deletion destructive — before it, deleting a
  draft took one file; after it, the same delete takes a `revisions/` folder
  with it. Shipping P1 with the old picker would have been shipping the bug P3
  was meant to fix.
  - Recorded: P1 is "a plan can be a directory, and nothing deletes it".
- **R01.2 — gap · P3.** The plan carried `sassy-lfg`'s "nothing is committed
  until the gate" into the single executor. The tree does not: commits land at
  every phase boundary, *before* any gate, because a revision's diff is only
  exactly the revision when the tree is clean when the gate opens.
  - Recorded: a boundary commit is a checkpoint, not an acceptance; `Done` is
    still the gate's word alone.
- **R01.3 — gap · P5.** P5 stamped YAML provenance into every markdown file the
  suite authors — 66 of them — and deliberately did **not** stamp the shell and
  `.mjs` tools under `skills/sassy-setup/scripts/`, which P6 will reach with a
  `#` comment carrying the version. A versionless comment on a shipped script
  is noise; a versioned one is what makes "which detector wrote this config"
  answerable.
  - Recorded: P5's scope is markdown; the scripts move in P6, with the version.
- **R01.4 — gap · P7.** P7 was written as "tests for the format and the
  header". `tests/plan-format.sh` tests the format's invariants against real
  plans and against fixtures that break exactly one rule each. There is no
  header test yet: a header is provenance, and C5 says provenance is never a
  gate, so a test that failed a build over a missing `generated_by` would be the
  gate the plan forbids.
  - Recorded: P7 covers the log's invariants; header presence is checked by
    nothing, on purpose.

## Recorded

- P1 through P7 are `Done` in the Phase tracking table.
- The four items above are how the tree reads today; each one's plan line was
  replaced in the commit that applied it, with the superseded wording quoted
  here.
- P6 was the last open item — it waited on a `sassywares/sassy-release`
  checkout, which exists now, and it landed in `280095b` (R02 records what that
  release settled). Nothing in this revision is unbuilt.
