---
suite: sassy-skills
artifact: reference
generated_by: starcrew-plan@1.0.0
---

# Plan file format

Read this before writing the plan file. Reading one never writes it — the `starcrew-setup` skill's `references/plan-resolution.md` owns how a plan path is resolved, including the legacy flat shape.

## Where a plan lives

A plan is a directory from the moment it is created, never a file that becomes one later:

```text
<project store or artifacts.plans>/<type>-<slug>/
├── plan.md          # this format
├── revisions/       # append-only revision log, created with the first revision
└── sketches/        # optional kept plan boards, created only by plan-linked keep
```

A plan without revisions needs no `revisions/` directory; create it when opening the first revision. An existing empty directory is also valid. `sketches/` is optional and exists only after `starcrew-sketch mode:keep` with this plan; it travels with the plan directory when a staged plan or goal slice lands, with no separate transfer. A v1 flat plan has no plan directory and cannot hold a plan-linked board without a normal migration, never done for a sketch.

The directory name is the plan's identity and it never changes. `status` flips `draft` to `active` in place, so the path the user was handed at the framing step still points at the plan after the read-back, and a revision never moves it. At execution `starcrew-work` transfers the directory without renaming it and reports the new absolute path.

- **`type`** is one of `feat fix chore refactor docs test perf ci build` — the Conventional Commit type the work will ship as — and a standalone plan's directory prefix must equal the frontmatter `type`.
- **`slug`** is lowercase ASCII kebab, 2–3 words (ceiling 5), naming the thing that changes, never the activity: `worktree-cut`, not `cutting-the-worktree-half`.
- **No date, no `-plan` suffix, no phase numbers.** The date is frontmatter, because the name must survive a revision, and a rename breaks every reference to it.
- **Never overwrite another plan.** Two concurrent plans on the same object take a qualifier (`-phase-two`), never a timestamp.
- **A caller passing `out:<path>` owns the name.** A slice plan is `<goal-folder>/NN-<slice-slug>/plan.md`, and the caller's path wins over every rule here.

## The frontmatter

Keys, in this order: `type`, `status`, `created`, and `updated` are required; `qa` and the four ticket keys are optional; `goal` and `slice` are added for a slice plan. Only `type`, `status`, `created`, `updated`, and `qa` are described here; the ticket keys are the next section and the slice keys the one after it.

- **`type`** — matches the filename prefix and names the commit type the work will ship as. For a standalone plan the prefix must equal it; for a slice plan it equals the parent `goal.md`'s `type`, which the caller passes.
- **`status`** — `draft` | `active` | `done`. Each transition has exactly one writer, and no executor sets a status it does not own:

  | Status | Set by | Means | Read by |
  |---|---|---|---|
  | `draft` | `starcrew-plan`, at the framing step | Being grilled. Nothing may run on it | `starcrew-work`, `starcrew-validate`, and `starcrew-ship` refuse it and send the user back to `starcrew-plan` |
  | `active` | `starcrew-plan`, immediately after the confirmed read-back, or `mode:revise` in the edit that applies an accepted amendment to a `done` plan | Settled. The executors may run | `starcrew-work` |
  | `done` | `starcrew-ship`, in the commit that closes the plan out | Closed out | `starcrew-ship` does not close it twice; `starcrew-work` refuses it; `starcrew-plan mode:revise` records revisions against it without reopening it, and reopens it to `active` only in the edit that applies an accepted amendment |

  `done` records that the close-out ran. A plan earns it with no separate verification pass: a plan is one co-located piece of work whose per-phase code approval and QA tables already gate it, which is why anything multi-slice is a goal instead. A plan whose phases are all `Done` but which was never closed out stays `active` — that is the honest reading, and the file says it without anyone having to ask.

  **A plan with no `status` key predates this contract** — including every plan written before it existed. Treat it as `active`: it was written to run, and refusing it would strand work the suite already shipped. The next edit that touches it adds the key.
- **`created`** — `YYYY-MM-DD`, the day the plan was first written; never changes.
- **`updated`** — `YYYY-MM-DD`; a revision sets it to today in the same edit, a first reference-only sketch attachment (below) sets it in that edit, and every executor that writes a phase status or a QA row result bumps it too.

**`qa`** is a gate switch, not a record of mode. Write `qa: off` only when the user asked for a plan with no QA gates at all, which also means no QA tables anywhere in the file; omit the key otherwise, and the QA gate is on. Never write `on`, `auto`, or `manual`. A check's mode lives only in the row `Mode` column, where rows freely mix `Auto` and `Manual`.

### Ticket identity

A plan that settles a ticket carries four optional flat keys, in the order above, after `qa` and before `goal`/`slice`. They are the ticket's identity as entry returned it, never a reconstruction from the branch, the diff, or a pasted body:

| Key | Value | Writer | Reader |
|---|---|---|---|
| `ticket` | the primary ticket's id, exactly as the tracker returned it | `starcrew-plan`, when ticket entry settled one before the plan's read-back | `starcrew-work` (execution re-read and branch naming), `starcrew-ship` (close-out re-read) |
| `ticket_url` | the URL the tracker returned for that id | the same `starcrew-plan` edit as `ticket` | `starcrew-work`, `starcrew-ship`; `starcrew-commit-push-pr` for the PR's `Related` link |
| `ticket_tracker` | the tracker label from the config, or the name the ticket's source gave; `unknown` when neither names one | the same `starcrew-plan` edit | `starcrew-work`, `starcrew-ship` |
| `ticket_source` | `supplied`, `found`, or `created` — the `source` entry returned | the same `starcrew-plan` edit | `starcrew-work`, `starcrew-ship`, so a re-read returns the same five fields |

- **Written together or not at all.** `ticket` and `ticket_url` always land in the same edit; a partial pair is a broken plan, not a partial identity. `ticket_tracker` and `ticket_source` land with them; the tracker may be `unknown`, the source may never be.
- **Only from a real read.** The identity comes from the five fields `starcrew-ticket` returned. If the ticket was unreadable and the user chose to continue without it, the plan carries no ticket keys. Never invent an id, a URL, a tracker name, a source, or a branch.
- **Ticket-less plans are unchanged.** All four keys are omitted for a plan with no ticket, which is also how every plan written before these keys existed reads. A missing key is ticket-less or legacy, never an error and never a migration trigger.
- **A later ticket is a revision.** A plan written ticket-less that gains ticket work takes the keys in the commit that applies the revision, and the revision's `## Recorded` names the identity it added. The writer is still `starcrew-plan`; no executor writes these keys.
- **Scope is not a key.** The agreed scope is the plan body's `**Agreed scope:**` line, never frontmatter: a plan that settled a ticket opens with that line as the first line under `## Intent`, one or two sentences the user agreed to, written by `starcrew-plan` in the same edit that opens the draft. It is what a re-read compares the ticket against. A statement of intent that is not the agreed scope stays in the rest of `## Intent`.
- **A scope mismatch is a conflict, not an edit.** When a re-read finds the ticket asking for something the line does not say, the run shows both, asks which is authoritative, and pauses ticket-based execution until they match. An accepted change is a plan revision (`starcrew-plan mode:revise`) that quotes the old line and replaces it; a declined or unapprovable one leaves the line as it is and the run paused, unless the user explicitly says the ticket is no longer the source of truth (D7, D33). No executor writes this line. A plan with no `**Agreed scope:**` line is legacy or ticket-less: a re-read then compares the ticket with `## Intent` and the phases and surfaces any difference as the same conflict, never as an implicit match.

Slice plans add `goal` (relative path to the parent `goal.md`) and `slice` (the slice ID, e.g. `S1`).

The H1 title stays: frontmatter does not render on GitHub, so the heading is what a reader sees.

## Revisions

Every plan carries this index, last in the file, even when it is empty. One row per revision file — a split feedback turn therefore adds one row per independently decidable change — added in the same edit that opens the revision and updated in the same edit its status changes or it seals — never removed: `R`, `date`, the class it turned out to be (`amend`, `gap`, `scope`, or `mixed`), the phases it names, a one-line summary, and its `status` (`open`, `blocked`, `applied`, or `dropped`). The files themselves live in `revisions/`, and `references/revision-format.md` owns their split, interview, dependency, and sealing contract. A plan with revisions but no index predates this contract; a write path appends the empty index first, and readers remain compatible with it.

A line in the body carries no revision number until a revision is what put it there. A reader who wants the reasoning behind a line finds `R<nn>` on it, then opens that file. A plan with an empty index is a plan nobody has revised, which is a perfectly normal state and not a missing section.

## Sketches (optional)

A plan may carry one optional `## Sketches` section, placed immediately before `## Revisions` (or at the end of the body when the plan has no `## Revisions` index yet). It is a reference-only list of kept boards that live beside the plan in `sketches/`; it is never requirements, never work, and never build input. Exact approved copy and behavior live in the plan body's own text, and the board is only an optional visual aid.

```markdown
## Sketches

- [<label>](sketches/<file>.html) — optional visual aid; not requirements.
```

- **Links are relative and safe.** Each link is relative from `plan.md` (`sketches/<file>.html`), never absolute and never an `artifacts.sketches` path. The file name is one portable slug: letters, digits, `-` or `_`, ending in `.html` (`[A-Za-z0-9][A-Za-z0-9_-]*\.html`); no spaces, brackets, parentheses, or other Markdown-target characters. Each link points at a regular HTML file in this plan directory's `sketches/` — never a symlink or an escaping path. `starcrew-plan` validates the relative link and that file before recording it; an unsafe, missing, symlinked, or escaping target is a refusal, never a rewritten link.
- **Only `starcrew-plan` writes the plan.** `starcrew-sketch mode:keep` with `plan:<path>` saves and locks the HTML file under `<plan-directory>/sketches/` and returns the link. `starcrew-plan` appends the link and, when needed while drafting, records the decision that cites the board as its visual aid. Draft append uses the normal ledger allowance in the next section.
- **First reference-only attachment to an active plan — named allowance.** `starcrew-plan <resolved plan.md> mode:attach-sketch sketch:<relative-link>` is the one entry for this case. When an `active` plan has no approved sketch reference yet and the confirmed link passes the relative-link guard above, it appends the optional `## Sketches` heading/link immediately before `## Revisions` (or at the end of the body if no index exists) and sets `updated` to today, without opening a formal revision, adding an index row, changing any phase or status, resetting approval, rewriting any existing line, creating code, or dispatching implementation or QA. A `draft` records it through the normal draft ledger append; a `done` plan changes only through a revision. This is the one narrow append exception after the read-back, and it is plan-only history: `starcrew-work` never turns a `## Sketches` entry into work. Setting the heading and first link in one append touches no other plan text, and the allowance is never reused for a later link or real feedback.
- **Later board changes are revisions.** Once an approved sketch reference exists, switching its link is a normal `starcrew-plan mode:revise` revision that quotes the old link and records the new one; using feedback on a board to change approved requirements is also a normal revision, quoting the old requirements. Originals are never rewritten or deleted: a revised board is a new file, the old link stays in the revision record, and the original board remains readable at its original path. A revision whose only items move or annotate a sketch reference and change no approved requirements is plan-only — no implementation or QA runs; a revision changing approved requirements follows the normal actual-change classification in `references/revision-format.md`.
- **v1 flat plans stay flat.** A flat `<type>-<slug>.md` plan has no plan directory or `sketches/`; a plan-linked keep refuses it rather than migrating, and a standalone sketch is never copied in.

## Written while the interview runs

The plan is written while the grill is still running, as `status: draft`: at its staged path, or at its existing path for an existing delivered v2 or v1 plan, with a v1 plan following the explicit migration in `plan-resolution.md` before the first write. The frontmatter and every section heading come first — plus the `**Agreed scope:**` line and the four ticket keys when entry already settled a ticket — then each section is appended as its branch settles. The file grows in the section order above, which is the interview's own order.

Once it exists, the only permitted operations are: append a section, a row, or a decision (including the optional `## Sketches` heading/link for a kept board while drafting); replace a single superseded decision in the same turn the user reopens it; set `updated`; and flip `status` on the confirmed read-back. After the read-back, every append or replacement is a revision that quotes the text it replaced (`references/revision-format.md`) — any later sketch link or real feedback included — and the sole non-revision append is the first reference-only sketch attachment through `mode:attach-sketch` named above; before the read-back, a reopened branch replaces its own line in the same turn. A full-file rewrite is forbidden — it costs the run quadratically, and it swaps the text the user confirmed for a fresh paraphrase, which is the one thing the draft exists to prevent. When the user reopens a branch, the old bullet goes in the same edit as the new one.

The draft is never deleted. Every option the picker offers keeps the plan it was handed, because a plan is the record of decisions the user made and deleting it takes the reasoning with it. A run that ends without executing leaves an `active` plan on disk, which is the honest state of work that was settled and not started.

## No open questions

The plan has no open-questions section. Every branch the interview found is a decision, a deferred item, or an assumption — the file already holds the ledger as it stood at the confirmed read-back. If you find an open branch while appending, stop and ask it before that branch's line goes in.

## Phase splitting rules

1. **Vertical first.** Prefer "ship a thin slice of feature X across all its layers" over "do all the database, then all the API, then all the UI".
2. **One goal per phase.** If naming the goal needs two sentences, split the phase.
3. **Follow-ups are new phases.** Polish, edge cases, and the next user journey get their own phase even if they touch the same files.
4. **Readable.** 3–8 phases for a typical feature. Merge only when a split leaves a phase with no meaningful thing to verify.
5. **No dump sections.** Anything executable lives under a phase. No giant task list outside the phases.

## Review — the phase's change tier

Every phase names the depth of quality work its initial implementation needs with a `**Review:**` line. The executor passes it to `starcrew-cycle`, which runs that tier's agents for the initial implementation. `**Review:**` describes initial implementation of the phase only: corrections to already-reviewed work — chosen findings, failed QA rows, or accepted revisions that reach code — are classified by their actual correction and risk on `starcrew-cycle`'s focused correction path, never by this tier. Only when a correction's boundedness cannot be established does it run the normal cycle at the tier its own files earn (see `references/revision-format.md`).

- **`logic`** — core code and anything that can change runtime behavior: product source, UI and styles, schemas and migrations, public contracts, behavior-changing config. Simplifier + reviewer + validator, then one fix pass.
- **`surface`** — everything that is not core code: docs, Markdown, comments, copy/i18n strings, tests, fixtures, formatting. Reviewer only, then one fix pass.
- **`none`** — machine-generated or mechanical: lockfiles, generated or vendored files, formatter churn, mass renames. No review; the worker's own checks are the record.

Default to `logic` when unsure. The tier is a declaration, not a trap: a `surface` phase that turns out to touch core code is promoted to `logic` by the executor, so declaring it optimistically costs nothing. The template shows `logic`; a missing line is read as `logic`.

## QA — part of the gate

Every phase gets a QA table. Each row's `Mode` is `Auto` or `Manual`, and the choice is not a preference:

- **`Manual` is the default.** Write each row so a person can run it without reading code — what to set up, what to do, and what passing looks like.
- **`Auto` needs two things**: the project's `dogfood.enabled` is `true` (per the `starcrew-setup` skill's `references/dogfood.md`) **and** the row names a recipe section whose `**Prove it:**` names a step. One without the other stays `Manual`. A section whose `**Prove it:**` says `none` has no machine verdict by design — its rows are `Manual`, and writing `Auto` against it is a gate that proves nothing.
- An `Auto` row names the recipe **section**, never a command. Commands belong in the recipe; copied into a row they rot one row at a time.

A row stays `Manual` when the answer is genuinely a human's:

| The check is… | Because |
|---|---|
| subjective | "does this look right", "does this feel intuitive", "is this the right product decision" |
| physical or sensory | audio, haptics, camera, mic, a real device, a push to a real phone |
| irreversible or third-party | payments, mail actually sent, shared or staging data touched |
| unobservable | no artifact an agent can inspect |
| unprovable | no check exists yet |

On doubt, `Manual`. A false `Auto` pass is unrecoverable; a `Manual` row is merely slower.

**An `Auto` check must have been seen failing once** — break the thing, watch the check fail, restore it — before the row is recorded. A check nobody has watched fail is not a check.

QA is a completion gate, not a separate track: a phase turns `Done` only when the code is approved and every QA row for that phase passes. `Manual` rows belong to the user, and the agent records what it hears. `Auto` rows are settled by a `starcrew-dogfood` run and its report, never by an opinion.

The user may ask in plain language for a plan with no QA gates, in which case omit every `#### QA — P<NN>` subsection and set `qa: off` in the frontmatter. An executor runs a QA gate unless that key says `off`.

## Plan file format

```markdown
---
type: feat
status: draft
created: YYYY-MM-DD
updated: YYYY-MM-DD
---

# <Plan title>

## Intent
One short paragraph: what we are building and why.

## Decisions
- D1: … (user-directed, over <alternative>: <reason>)
- D2: … (from code: `path/to/file.ts:12`)

Every decision carries its provenance from the interview ledger.

## Constraints
Anything that must not change, non-goals, and risks. (Omit if none.)

## Deferred
- F1: … (user-deferred — <when or by whom>)
- F2: … (implementation-time — <what only the code will answer>)

(Omit if none.)

## Assumptions
- A1: … (user-delegated)

Items the user handed to the agent's recommendation, or left open when they ended the interview. (Omit if none.)

## Phase tracking

| Phase | Goal | Status |
|-------|------|--------|
| P1 | … | Pending |
| P2 | … | Pending |

Status values: `Pending` | `In progress` | `Blocked` | `Done` | `Withdrawn — R<nn>`

`Done` on a phase means its code was approved and every applicable QA row for it is `Done`.

A phase marked `Withdrawn — R<nn>` is out of delivery scope only when that plan's revision log and index agree on the named `applied` revision, the revision's `phases:` includes that phase and a `scope` item targeting that exact phase records its withdrawal, and the named applying commit (or workspace delivery and root snapshot) is verifiable as the change that withdrew that phase. A bare status, a different phase's revision, or an unsealed or unverifiable revision does not count: stop and reconcile the record, never assume the phase is either complete or executable. Keep the withdrawn phase and its QA readable without running them, marking them `Done`, or counting them as conformance gaps. Any surviving criteria or changes explicitly retained elsewhere in the current plan still count. New work for a withdrawn phase needs an accepted scope revision before it can execute.

A plan is ready for full close-out only when at least one in-scope phase is `Done` and every in-scope phase is `Done`. A valid withdrawal does not satisfy QA and does not make an all-withdrawn plan a finished delivery. This test supplements, never bypasses, applicable QA and unresolved revision gates.

## Phases

### P1 — <short goal name>

**Goal:** One sentence. The only main goal for this phase.

**Why this slice:** One sentence on the tracer bullet (end-to-end for this goal).

**Review:** logic

**Work (vertical):**
- Database: …
- Backend: …
- Frontend: …
- Tests/config: …

Omit empty layers. Do not put the next goal's work here. The `**Review:**` line follows the work: a phase with any core-code layer is `logic`; a docs, copy, test, or fixture phase is `surface`; generated or formatter-only churn is `none`.

**Done when:** Plain-language acceptance for this phase only.

#### QA — P1 (Auto)

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P1-Q1 | Searching "wool socks" returns matching products | Auto (catalog) | Pending | |
| P1-Q2 | The empty state reads well | Manual | Pending | |

### P2 — <short goal name>
…
```

An optional `## Sketches` section, when present, sits here immediately before the revisions index:

```markdown
## Sketches

- [Auth flow](sketches/auth-flow.html) — optional visual aid; not requirements.
```

…and last in the file, after the final phase, the index. It is added when the first revision opens, updated whenever a revision's status changes or it seals, and never removed:

```markdown
## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
```

`qa: off` is added to the frontmatter only for a gate-free plan.

Every phase has at least one QA row. Status values there are `Pending` | `Done` | `Blocked`: a `Manual` row is `Done` once the user ran that check and confirmed it passed, an `Auto` row is `Done` once a dogfood run passed and its run id is in `Notes`, `Blocked` carries a note saying what failed, and anything unreported stays `Pending`. The frontmatter's `qa: off` is the only thing that removes the gate for executors; its absence leaves the gate on.
