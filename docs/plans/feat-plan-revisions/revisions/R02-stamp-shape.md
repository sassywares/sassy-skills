---
artifact: revision
r: 2
date: 2026-12-02
generated_by: sassy-plan
status: applied
supersedes: []
phases: [P5, P6]
commit: 280095b
---

# R02 — the version lives in `generated_by`, and provenance is not a gate

## Asked

Not user feedback. P6 was unblocked by building the stamp in
`sassywares/sassy-release` first (the plan's D17 path), and doing that settled
three things the plan's P5 and P6 text had written differently. Recorded here
rather than edited out, so the divergence is visible to the next reader.

## Items

- **R02.1 — gap · P6.** The plan's P6 work said:

  > set `version: <the version being released>` in its `SKILL.md` before the
  > release commit, so the stamp is inside the tag

  Shipped: there is no separate `version:` key. The per-skill version is the
  one D6 already named — `generated_by: <skill>@<version>` — and it is written
  into **every** file of a changed skill, not only `SKILL.md`. A second key
  restating what `generated_by` already says would be two sources of truth for
  one fact, and the one that rots is the one nobody reads.

  - Recorded: `generated_by` carries the version; `skills/<skill>/assets/` is
    excluded, because those files are rendered into a consumer's project and
    the header there would be theirs to own, not ours. The branding key is
    `suite: sassy-skills`, not the package name — it says which suite, and the
    package name already lives in `package.json`.

- **R02.2 — gap · P6.** The plan's P6 spoke of the stamp landing "before the
  release commit". A hand-written version releases without a bump commit, so
  there is no release commit to land before. Shipped: the stamp is written
  before the **push**, in its own commit `chore: stamp skill provenance
  v<version>`, so the tag carries it either way.

  - Recorded: the script commits twice — the version, then the stamps — and
    the tag is cut after both.

- **R02.3 — gap · P6.** The plan's P6 `Done when` required "a missing stamp is
  a named drift in `detect.sh --check`", which contradicts C5: provenance is
  never a gate, and a missing header means legacy, not refusal. Two lines of
  one plan disagreed; C5 is the Decision, so it wins and the check does not
  exist.

  - Recorded: nothing validates a stamp. `docs/concepts.md` says so in the
    provenance entry, and `tests/plan-format.sh` still validates the artifacts
    themselves.

- **R02.4 — amend · P5.** P5's work list named `updated_by` and `version` keys
  the shipped files do not carry. Shipped: three keys, `suite`, `artifact`,
  `generated_by` — the ones a reader actually needs.

  - Superseded:

    > gains `suite`, `artifact`, `generated_by`, `updated_by`, and `version`

  - Current: P5 stamped `suite`, `artifact`, `generated_by` into 66 markdown
    files and left the scripts to P6, which stamps them with a `#` comment
    (a `//` for the `.mjs` tools) in the same shape.

## Recorded

- P5's frontmatter bullet and P6's work and `Done when` now describe what
  shipped; the superseded wording is quoted above.
- P6 is `Done` and the Phase tracking table says so.
- `docs/concepts.md` gained a provenance entry, and `README.md` and
  `AGENTS.md` say who writes a stamp and that nothing gates on it.
- R01 seals with this revision: its last open item was P6's, and P6 is built.
