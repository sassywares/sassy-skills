---
artifact: revision
r: 2
date: 2026-12-07
status: applied
supersedes: []
phases: [P1]
commit: 5bc86aa
---

# R02 — Keep both override forms visible

## Asked

> I think this is perfect. Just make sure that when we generate the config from the setup, we have proper comments in place, or if not that, then we mention the ability for us to have skills as well as scripts here instead of just scripts in documentation or readme or someplace because I don't want a functionality to be buried because I forgot that it existed

## Items

- **R02.1 — amend · P1.** Setup's generated `tickets` block carries comments naming both override forms — `skill:<project-skill> [args…]` and `script:<relative-path>` — as first-class options, not only the script form. If a generated comment cannot carry that, the config reference and README state both forms plainly in the same place they describe the overrides.
  - Superseded: none — it sharpens P1's existing config/setup work (R01.2) with a visibility requirement.

## Recorded

- P1's work gains an R02 line and its Done-when gains the visibility requirement: whichever surface a project reads — the generated `.sassywares/config.yaml` or the docs — must show that an operation can point at a project skill as well as a script, so the capability cannot be missed.
- Nothing about the override contract, its fail-closed rule, or its approval gates changes; this is discoverability only.
- Sealed in `5bc86aa`, the commit that applied it.
