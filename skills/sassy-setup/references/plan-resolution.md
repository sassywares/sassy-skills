---
suite: sassy-skills
artifact: reference
generated_by: sassy-setup@0.17.5
---

# Resolving a plan

Every skill that takes a plan as input resolves it here. There is one rule, and it has two shapes.

Read this once per run, before the first time you touch a plan path.

## The two shapes

| Shape | Path | Revisions |
|---|---|---|
| v2 (current) | `<artifacts.plans>/<type>-<slug>/plan.md` | `<type>-<slug>/revisions/`, once revised |
| v1 (legacy) | `<artifacts.plans>/<type>-<slug>.md` | none |

**Both are legal, permanently.** v1 plans written before the directory shape existed are finished history that will never be written again, so `plan-resolution` is a permanent reader contract and not a migration shim.

A goal slice is a plan like any other: `<artifacts.plans>/<type>-<goal-slug>/NN-<slice-slug>/plan.md`, with its own `revisions/` beside it once revised. An absent `revisions/` on a v2 plan means no revisions; create it only when opening the first one.

## Resolving a path

Given whatever the user or a caller passed:

1. **A directory** — the plan file is `<dir>/plan.md` and the revision log path is `<dir>/revisions/`, whether or not it exists yet. If `<dir>/plan.md` is missing, this is not a plan: report the path and stop rather than creating anything.
2. **A `.md` file** — that file is the plan, and it has no revision log (v1).
3. **A bare `<type>-<slug>` with no extension** — resolve under `artifacts.plans` by trying the directory first, then the flat file. The directory wins when both exist, because a flat file beside a directory of the same name is a half-finished migration, not a choice.
4. **Nothing passed** — list the plans under `artifacts.plans`, both shapes, and ask which one. Never pick the newest, the most recently modified, or the only one you found without saying so.

## What a resolution yields

- **`plan`** — the plan file to read, and to edit on a write path.
- **`revisions`** — the revision log path for a v2 plan (which may not exist yet), or `absent` for a v1 plan.

## What a reader never does

- **Never migrates.** A reader reports the shape it found and continues. Creating a directory, moving a file, or rewriting a plan in order to make it resolvable is a write, and only a write path does it.
- **Never refuses a plan for being v1.** A missing `status` key reads as `active`; a missing provenance header means legacy, not invalid.
- **Never reimplements detection.** A `[[ -d ... ]]`, a `-f` test, or a `*/*.md` glob written to answer "is this a file or a folder" is a second copy of this file. If a case is missing, it belongs here, not in the caller.

## What a write path does

A write path that resolves to a v1 plan migrates it before writing, in the same commit as the write itself:

```bash
mkdir -p <type>-<slug>
git mv <type>-<slug>.md <type>-<slug>/plan.md
```

Change nothing else — not a line, not a key, not the title. If the write opens a revision, create `revisions/` for it; other writes do not need the directory. The migration is a rename that git records as one; a reader's next run sees v2 and its history starts from there. A migration that also "tidies" the plan is a rewrite, and it destroys the text the user confirmed.
