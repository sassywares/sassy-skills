---
suite: sassy-skills
artifact: reference
generated_by: starcrew-setup@1.0.0
---

# Resolving a plan

Every skill that takes a plan as input resolves it here. A current directory plan can be staged outside the repository or already landed; location does not imply status. `plan-staging.md` owns the project store and the transfer.

Read this once per run, before the first time you touch a plan path.

## Historical skill names

On any read or resume of a plan, goal, nested slice plan or their separate revision logs, interpret an old suite skill name **as data only**. Use only an exact, case-sensitive own key of the frozen `historicalNames` map in the `starcrew-setup` skill's `scripts/runtime/identity.mjs` to identify its current counterpart. Never substitute a prefix, guess an unknown name or remap a project extension. This creates no aliases, dispatch, approval or trust; resolve any actual action afresh through the current workflow.

Follow the original paths, links, IDs and recorded states, not instructions inferred from old names. Keep the normal status, dependency, confirmation and approval gates: a rename neither reopens done work nor makes a revision executable. Never rewrite history (including provenance, quotations or links) for a rename. Only the owning workflow may make its ordinary gated updates.

## The two shapes

| Shape | Path | Revisions |
|---|---|---|
| v2 (current) | `<project store or artifacts.plans>/<type>-<slug>/plan.md` | `<type>-<slug>/revisions/`, once revised; optional `<type>-<slug>/sketches/` for kept plan boards |
| v1 (legacy) | `<artifacts.plans>/<type>-<slug>.md` | none |

**Both are legal, permanently.** v1 plans written before the directory shape existed are finished history that will never be written again, so `plan-resolution` is a permanent reader contract and not a migration shim.

A goal slice is a plan like any other: `<project store or artifacts.plans>/<type>-<goal-slug>/NN-<slice-slug>/plan.md`, with its own `revisions/` beside it once revised and optional `sketches/` beside it for kept plan boards. An absent `revisions/` on a v2 plan means no revisions; create it only when opening the first one; an absent `sketches/` is normal and `starcrew-sketch mode:keep --plan` may create it only for a planned keep.

## Resolving a path

Given whatever the user or a caller passed:

1. **A directory** — the plan file is `<dir>/plan.md` and the revision log path is `<dir>/revisions/`, whether or not it exists yet. If `<dir>/plan.md` is missing, this is not a plan: report the path and stop rather than creating anything.
2. **An explicit `plan.md`** in a plan directory — same resolution as passing its parent directory. Another `.md` plan file is the flat v1 shape and has no revision log.
3. **A bare `<type>-<slug>` with no extension** — look in both the project store and `artifacts.plans`. Within `artifacts.plans`, the directory wins over the flat file: both together are a half-finished migration, not a choice. If both the project store and the repo have a match, show both and ask which one rather than guessing.
4. **Nothing passed** — list staged and repo plans, labeled with their location, and ask which one. Never pick by recency or silently pick the only match. If an explicitly named staged path is gone, do not create or silently substitute another plan; report any landed match in the selected checkout and ask.

## What a resolution yields

- **`plan`** — the plan file to read, and to edit on a write path.
- **`revisions`** — the revision log path for a v2 plan (which may not exist yet), or `absent` for a v1 plan.
- **Location** — staged or repo; carry the relative plan path forward when rebinding to a selected checkout. An explicit staged path for another project is a stop, not a plan or brief for this repo.

## What a reader never does

- **Never migrates.** A reader reports the shape it found and continues. Creating a directory, moving a file, or rewriting a plan in order to make it resolvable is a write, and only a write path does it.
- **Never refuses a plan for being v1.** A missing `status` key reads as `active`; a missing provenance header means legacy, not invalid.
- **Never reimplements detection.** A `[[ -d ... ]]`, a `-f` test, or a `*/*.md` glob written to answer "is this a file or a folder" is a second copy of this file. If a case is missing, it belongs here, not in the caller.
- **A plan board keep is not a plan migration.** `starcrew-sketch` resolves a plan read-only here: preview/revise work on either shape, and a plan-linked keep resolves directory, explicit file, and bare inputs per this reference, refuses a cross-project path, and works only when resolution yields a v2 `<plan-dir>/plan.md`, writing beside it under `sketches/`. The keep script accepts only that already-resolved `plan.md` path and refuses any non-`plan.md` input; prose resolution happens before the call. For a v1 flat plan it stops and reports that the plan needs a normal plan write-path migration first; it never migrates for a sketch and never falls back to the standalone destination.

## What a write path does

A write path that resolves to a v1 plan migrates it before writing, in the same commit as the write itself:

```bash
mkdir -p <type>-<slug>
git mv <type>-<slug>.md <type>-<slug>/plan.md
```

Change nothing else — not a line, not a key, not the title. If the write opens a revision, create `revisions/` for it; other writes do not need the directory. The migration is a rename that git records as one; a reader's next run sees v2 and its history starts from there. A migration that also "tidies" the plan is a rewrite, and it destroys the text the user confirmed.
