---
suite: sassy-skills
artifact: reference
generated_by: starcrew-goal@1.0.0
---

# Goal file format

Read this before writing or revising `goal.md`.

## Layout

A goal is a folder under the project store until first-slice execution lands it under `artifacts.plans`:

```text
<project store or artifacts.plans>/<type>-<slug>/
├── goal.md                 # this format
├── revisions/              # append-only: one file per revision (one per coherent change)
├── 01-<slice-slug>/        # S1's plan, written by starcrew-plan when S1 starts
│   ├── plan.md
│   ├── revisions/          # created with the first slice-plan revision
│   └── sketches/           # optional kept boards beside this slice's plan
└── 02-<slice-slug>/        # S2's plan, written when S2 starts
    ├── plan.md
    ├── revisions/          # created with the first slice-plan revision
    └── sketches/           # optional kept boards beside this slice's plan
```

The folder name is `<type>-<slug>`, and that whole name is the key `hooks.goal` uses in the project config — prefix included: `hooks.goal.feat-powersync`. The `slug` alone is the part after the `<type>-`.

- **`type`** is one of `feat fix chore refactor docs test perf ci build` — the Conventional Commit type the goal will ship as. `mode:next` passes it into each slice plan's frontmatter, and `branching.md` reads it there to name the slice branch, so the chain runs goal → slice plan → branch.
- **`slug`** is lowercase ASCII kebab, 2–3 words (ceiling 5), naming the thing that changes, never the activity. It is the folder name minus its `<type>-` prefix.
- **Unique.** Two goals on the same object take a qualifier (`-phase-two`), never a timestamp, because the folder name is the `hooks.goal` key.
- **Undated.** A date in the folder name would land in every `hooks.goal` entry and break when the goal is renamed.

Slice plans keep `NN-<slice-slug>` as their folder name (written via `out:`). `NN` is the slice's order and matches its ID: `S1` → `01-`, `S2` → `02-`. A slice plan is an ordinary sassy plan — a directory holding `plan.md` and, once revised, its own `revisions/`, plus optional `sketches/` for plan-linked boards, the same format as any other — so `starcrew-work`, `starcrew-ship`, and `starcrew-validate` run on it unchanged. A slice's kept board lives beside that slice's `plan.md`, lands with that slice directory, and never sits at the goal folder root or in the standalone `artifacts.sketches`.

A goal is revised exactly like a plan: `mode:revise` splits feedback into one `revisions/R<nn>-<slug>.md` per coherent, independently decidable change, records it immediately as `open` with `confirmed: false`, interviews and confirms consequential amendments before touching `goal.md`, applies the approved change in the applying commit, and seals each revision on its own outcome in the single follow-up seal checkpoint naming that actual applying commit (dropped revisions seal in one edit with their reason). The split, interview, confirmation marker, dependency, and status contract is `starcrew-plan`'s `references/revision-format.md`. Goal revisions live in the goal's own `revisions/`, independent of every slice plan's log. `goal.md` is never rewritten wholesale and no row is ever deleted — a slice that stops being wanted is `Withdrawn — R<nn>`, which is why the reasoning behind a dropped slice outlives the decision. A goal revision is `open`, `blocked`, `applied`, or `dropped`; legacy goal revisions written one-per-turn without the newer optional sections remain readable.

## Frontmatter

Required keys, in this order, and nothing else:

- **`type`** — one of the list above, matching the folder prefix.
- **`status`** — `draft` | `active` | `done`. Each transition has exactly one writer, and no mode sets a status it does not own:

  | Status | Set by | Means | Read by |
  |---|---|---|---|
  | `draft` | `mode:write`, when the file is created | Being grilled. Nothing may slice it | `mode:next`, `mode:check`, `mode:close`, and `starcrew-plan` in caller mode refuse it and send the user back to `mode:write` |
  | `active` | `mode:write`, immediately after the confirmed read-back, or `mode:revise` in the edit that applies an accepted revision to a `done` goal | Settled. Slices may run | `mode:next` |
  | `done` | `mode:close`, once the done-when is verified against the whole tree | Verified as a whole | `mode:next` refuses it; `mode:write` routes settled feedback to `mode:revise`; `mode:revise` records unconfirmed, blocked, or dropped revisions against it without reopening it, and sets it to `active` only in the edit that applies an accepted revision |

  Revising an `active` goal never returns it to `draft`: `mode:revise` records independent revisions and leaves it `active` (or reopens a `done` goal only when an accepted amendment is applied). `draft` means a goal that has never been finished, and nothing else.
- **`created`** — `YYYY-MM-DD`, the day the goal was first written; never changes.
- **`updated`** — `YYYY-MM-DD`; set to today on every material revision, in the same edit. `mode:write`, `mode:revise`, `mode:next`, `mode:check`, and `mode:close` all set it whenever they edit the file.

The H1 title stays: frontmatter does not render on GitHub, so the heading is what a reader sees.

## Rules

- **No open questions.** Like a plan, the goal has no open-questions section. Every goal-level branch is a decision, a constraint, a deferred item, or an assumption.
- **Goal level only.** Decisions here are the ones that bind more than one slice. Anything one slice can settle alone is deferred to that slice's grill.
- **Slices stay surface level.** A slice outline says what ships and how you know; its plan says how. Never write phases, QA rows, or file-by-file work into `goal.md`.
- **Every slice ships something complete.** A slice that leaves a half-built layer — a schema nobody reads, an API nobody calls — is not a slice. Re-cut it until each one ships a working outcome on its own.
- **Carry-forward is append-only.** One entry per checked slice, added by `mode:check`, never edited afterward. Later slices read it as settled ground; a correction is a new entry.
- **Done slices are history.** A revision never re-cuts, renumbers, or rewrites a `Done` slice or its plan.
- **Written while it is grilled.** `mode:write` creates the folder and `goal.md` with `status: draft` and every section heading in place before the first question, then appends each section as its branch settles — the section order above is the interview order, so the file grows top to bottom. Creating it first and filling it as you go is what keeps the ledger in the file rather than only in the conversation, where a compaction erases it.
- **Append, never rewrite.** Once the file exists, the only permitted operations are: append a section or a row; replace a single superseded decision in the same turn the user reopens it; set `updated`; and flip `status`. A full-file rewrite is forbidden — it costs the run quadratically, and worse, it replaces the text the user actually confirmed with a fresh paraphrase. If a branch is reopened, the old bullet goes in the same edit, or the file keeps two answers and the later one is a guess.
- **`draft` is the first thing written and the last thing that leaves.** A goal exists with an unsettled status at no point, and it turns `active` only after the read-back is confirmed — never mid-grill, and never to unblock a slice.

## Slice statuses

| Status | Set by | Meaning |
|---|---|---|
| `Pending` | `mode:write` | Outlined; no plan yet |
| `Planned` | `mode:next` | Plan written; work not shipped |
| `Shipped` | `starcrew-ship` | Close-out committed and PR open |
| `Done` | `mode:check` | Checked against its plan; every gap fixed, deferred, or accepted |
| `Blocked` | any mode | Cannot proceed; the Plan cell or a note says why |

Order: `Pending` > `Planned` > `Shipped` > `Done`. Only one slice is ever `Planned` or `Shipped` at a time.

## Template

```markdown
---
type: feat
status: draft
created: YYYY-MM-DD
updated: YYYY-MM-DD
---

# <Goal title>

## Intent
One paragraph: the outcome when the whole goal lands, and why it is worth a multi-slice effort.

## Done when
Goal-level acceptance — what `mode:close` checks against the whole tree.
- G1: … (e.g. every screen reads from the local database)
- G2: … (repo-wide checks too, e.g. "no imports of the HTTP client remain")

## Decisions
Cross-slice decisions only, each with provenance from the interview ledger.
- D1: … (user-directed, over <alternative>: <reason>)
- D2: … (from code: `path/to/file.ts:12`)

## Constraints
Non-goals and anything that must not change.

## Landscape
Per domain: what changes, where, and the blast radius.

| Domain | What changes | Where | Blast radius |
|---|---|---|---|
| Sync | … | `src/sync/client.ts:40` | … |

## Risks
Known issues, unknowns, and spikes, each with the slice that retires it.

## Coexistence
How the app runs mid-goal: what old and new run side by side, which flags gate what, and when each is removed.

## Slice tracking

| ID | Slice | Ships | Depends | Plan | Status |
|----|-------|-------|---------|------|--------|
| S1 | … | … | — | — | Pending |
| S2 | … | … | S1 | — | Pending |

The Plan cell holds the plan link once written, and the PR link once `mode:check` records it: `[plan](01-slug/plan.md) · [PR](<url>)`.

## Slices

### S1 — <short name>

**Ships:** One sentence: the complete outcome a user or the system has when this merges.

**Scope:** The domains and areas it touches, surface level.

**Done when:** Plain-language acceptance for this slice only.

### S2 — <short name>
…

## Carry-forward
Append-only. One entry per checked slice, added by `mode:check`.

### S1 — <date>
- **Changed vs plan:** …
- **New decisions / constraints:** … (they bind later slices)
- **Impact on later slices:** S3 — …
- **Gaps:** deferred to S2 — …; accepted — … (reason)

## Deferred
- F1: … (user-deferred — to S3's grill)

## Assumptions
- A1: … (user-delegated)

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
```

Omit Risks, Deferred, or Assumptions only when empty. Carry-forward starts empty with its one-line note. `## Revisions` is last in the file, even when empty; one row per revision file with status `open`, `blocked`, `applied`, or `dropped`. A goal written before this index stays readable without one; the first write that opens a revision appends it last.
