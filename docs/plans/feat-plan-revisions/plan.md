---
suite: sassy-skills
artifact: plan
generated_by: sassy-plan
type: feat
status: active
created: 2026-12-02
updated: 2026-12-02
qa: off
---

# Durable plans: revisions, provenance, and one executor

## Intent

Make the plan a durable artifact with a history. Today a plan is a flat file that the picker deletes when it hands work off, executors are forbidden from touching it, and every post-execution correction ("actually, the surface-level UI needed a redesign") lands on a dirty tree with nothing recorded — so the plan matches the code only by accident, and a plan edit destroys the intent behind the line it replaced. This plan gives a plan a directory, an append-only revision log, and a provenance header saying which skill version wrote and last touched it; it gives goals the same treaty, since a goal is already a directory and its slices are already plans; and it collapses the two executors into one, because `sassy-work` and `sassy-lfg` are the same run with a different stopping point.

## Decisions

- D1: A plan is a directory from creation — `<artifacts.plans>/<type>-<slug>/plan.md` plus `revisions/`; the draft opens at that final path and the confirmed read-back flips `status` to `active` in place. (user-directed, over "flat file until the first revision": a mid-life rename breaks every reference to the plan)
- D2: A plan is never deleted. The picker loses "keep the plan" and becomes stop / execute. (user-directed)
- D3: One revision file per turn with atomic items inside; `open` → sealed (`applied` | `dropped`) in exactly one edit; further feedback is a new revision that supersedes the prior item. (user-directed)
- D4: `plan.md` stays the current truth and may replace a line only when the revision that caused it quotes the superseded text. (user-directed)
- D5: Every file the suite authors carries a provenance header — YAML frontmatter for Markdown, `#` comments for shell and YAML, JSON exempt — and never a file it merely edits (`README.md`, `AGENTS.md`). (user-directed)
- D6: Per-skill version stamped at release (`sassy-plan@0.16.0`); `suite: sassy-skills` is branding with no version, because a constant cannot rot. (user-directed; the value is `sassy-skills`, see R02.1)
- D7: Migration runs on write paths only. Readers detect an old shape, report it, and never mutate the file. (user-directed)
- D8: The skill that owns an artifact's format is its only writer — `sassy-plan` for plans and revisions, `sassy-goal` for goals. (derived: makes `generated_by`'s version the format authority, which is what D6 is for)
- D9: Goals follow the same treaty — `goal.md` plus `revisions/`, and each slice becomes `NN-<slug>/plan.md` with its own `revisions/`. A revision belongs to the artifact it revises, never to its parent. (user-directed)
- D10: `sassy-lfg` is removed. `sassy-work` is the only executor, and its default is the old LFG behaviour — every phase not `Done`, then the close-out through `sassy-ship`. Variation is a mode, not a second skill. (user-directed: "one way to work with different modes")
- D11: Two modes, named by what the run does. `mode:ship` is the default and is the whole plan in one invocation: every phase not `Done`, then one gate carrying code approval, then `sassy-ship`. `mode:phase` runs one phase and stops at that phase's gate. There is no third mode for "run everything, stop before ship": that is `mode:ship` with the shipping summary declined at `sassy-ship`'s gate. (user-directed, over a `mode:plan`; amended — `mode:ship` carries a single gate at the end of the plan, not one per phase)
- D12: `mode:phase` runs exactly one phase per invocation and stops; the next phase is a new run. It does not cycle with a gate between phases. (user-approved, over a gate loop in one session: the run ends where a human naturally stops and the context stays small)
- D13: `phase:<n>` survives as a selector, never a stopping mode — matching `sassy-goal`'s `slice:<ID>`. `mode:ship phase:2` starts at 2 and runs to the end; `mode:phase phase:2` runs phase 2 only. (user-approved)
- D14: The tree is clean before any revision is applied. The work that a revision is about is committed first, so the revision's own diff is exactly the revision and attribution survives. (user-directed)
- D15: Both modes run one process: per phase not `Done` — cycle, commit at the boundary, and in `mode:phase` gate there, while `mode:ship` continues to the next phase; `mode:ship` gates once at the end of the plan and then closes out. The commit always precedes any gate, so a checkpoint is never an acceptance in either mode and `sassy-work`'s "gate before commit" becomes "gate before `Done`". The phase commit's subject names its phase. (user-directed: "same process in both, with phase just gating after each phase and ship gating only once in the end")
- D16: A brief is ephemeral and is never revised. It runs one cycle, commits, and gates; the first feedback promotes it to a one-phase plan and the revision lands there, so nothing is revised without a ledger and nothing throwaway leaves a directory behind. (user-directed, over "briefs become plans on entry")
- D17: The version stamp ships upstream first — `sassywares/sassy-release` gains it, this repo refreshes the vendored `bin/release`, and only then does the stamping work run. The plan may sit `active` with that phase `Blocked` until the upstream tag exists. (user-directed, over patching the vendored copy or deferring stamping)
- D18: A slice plan is a plan like any other — `NN-<slug>/plan.md` plus `NN-<slug>/revisions/` inside the goal folder — so the "ordinary sassy plan" rule in `goal-format.md` stays literally true and no reader needs a goal special-case. Migration stays lazy: each artifact migrates on its first write, one commit. (user-directed)
- D19: One plan, not three. A partial ship would leave the repo half-speaking its own language, with a v1 file indistinguishable from a skill nobody updated; the only piece that cannot land with it is the version stamp, which D17 already puts last behind a `Blocked`. (user-directed, over splitting format from provenance and goals)

## Constraints

- C1: A run that must not ship can no longer rely on the default. Every caller that depended on `sassy-work` stopping early — `sassy-debug`'s brief path, `sassy-goal`'s printed commands, `sassy-handoff`'s resume line — passes the stopping mode explicitly. (from code: `sassy-debug/SKILL.md`, `sassy-goal/references/next.md`, `sassy-handoff/references/write.md`)
- C2: The goal folder's name is `hooks.goal`'s key, so its contents change and its identity must not. (from code: `sassy-setup/references/config.md`)
- C3: `sassy-ship`'s own gate is unchanged by D10, so the new default still stops for a human before docs, commit, push, or PR. (from code: `sassy-ship/SKILL.md`)
- C4: v1 plans are permanent residents. The three finished plans under `docs/plans/` will never be written again, so both shapes are a permanent reader contract, not a migration shim. (from D7 and D18)
- C5: No `format` integer, and provenance is never a gate. A missing header means legacy, not refusal; a version that cannot be known is written `@unknown`, never guessed. (from D6)
- C6: Shape detection is never reimplemented. One resolution contract in `sassy-setup`'s references, and every reader points at it. (derived from C4: five copies of "is this a file or a folder" drift within a month)

## Deferred

- F1: Back-filling the three v1 plans to the new shape — never; they are finished history, and a retroactive layout change is the rewrite this plan exists to prevent. (user-deferred)
- F2: How `bin/release` decides which skills changed — the diff base is the highest `v*` tag on origin, and whether that survives a prerelease or an interrupted run is only answerable when the upstream change is written. (implementation-time)

## Assumptions

- A1: The resolution contract lives at `skills/sassy-setup/references/plan-resolution.md`, because the repo's convention puts suite-wide facts in `sassy-setup`'s references. (user-delegated)
- A2: Revision files are `revisions/R<nn>-<slug>.md`, two-digit, mirroring the `NN-<slug>` slice convention so ordering is lexical. (user-delegated)
- A3: The provenance keys lead the frontmatter — `suite`, `artifact`, `generated_by`, then the format keys — so a header written by any skill reads the same. (user-delegated)

## Phase tracking

| Phase | Goal | Status |
|-------|------|--------|
| P1 | A plan can be a directory — writer, one resolution contract, every reader | Done |
| P2 | The revision log | Done |
| P3 | One executor | Done |
| P4 | Goals in the same shape | Done |
| P5 | Provenance headers on every file the suite authors | Done |
| P6 | Version stamping | Done |
| P7 | Tests for the format and the header | Done |

## Phases

### P1 — A plan can be a directory

**Goal:** A plan written today lands at `<artifacts.plans>/<type>-<slug>/plan.md` with a `revisions/` sibling, and every skill that takes a plan path accepts both shapes.

**Why this slice:** The shape and its readers ship together, so no skill is ever handed a directory it cannot resolve.

**Review:** logic

**Work (vertical):**
- Format: `sassy-plan/references/plan-format.md` — the path becomes a directory, `revisions/` is created empty, `status` and the create-then-fill discipline are untouched, `out:<path>` callers resolve to `<out>/plan.md`.
- Contract: new `sassy-setup/references/plan-resolution.md` — given a plan path, resolve to the plan file and its revisions directory; a `.md` file is v1, a directory is v2; both are legal forever (C4).
- Readers: every skill that resolves a plan path points at that contract instead of matching a filename — `sassy-work`, `sassy-ship`, `sassy-validate`, `sassy-debug`, `sassy-handoff`, `sassy-goal` (all modes), `sassy-scout`, `sassy-dogfood`, and the rest of the 22 sites.
- Writer: `sassy-plan` creates the directory and the empty `revisions/` at the framing step, never a flat file.
- Migration: a write path that finds a v1 plan migrates it in one commit — `git mv` to `<type>-<slug>/plan.md`, `mkdir revisions/`, no line touched; readers report and never migrate (D7).
- Docs: README's plan-path examples and `docs/concepts.md`'s plan entry move in this commit.

**Done when:** A new plan lands in a directory with an empty `revisions/`, every skill handed either a v1 file or a v2 directory resolves it the same way, and a run that writes to a v1 plan migrates it in one commit without changing a line of it.

### P2 — The revision log

**Goal:** Post-execution feedback becomes a file on disk that quotes what it superseded, and `plan.md` never loses a line silently.

**Why this slice:** This is the mechanism the whole plan exists for; it needs the directory from P1 and nothing else.

**Review:** logic

**Work (vertical):**
- Format: the revision file — frontmatter (`artifact: revision`, `r`, `date`, `generated_by`, `status`, `supersedes`, `commit`) and the body sections (verbatim quote of what was asked, the atomic items with class and phase, what `plan.md` now says).
- Revise path: `sassy-plan mode:revise` — opens `revisions/R<nn>-<slug>.md` from the gate's feedback, records each item as `amend` (appends to a phase's Done-when), `gap` (a plan-vs-code gap on its owning phase), or `scope` (appends a phase, or marks one `Withdrawn — R<nn>`), seals to `applied`/`dropped` in one edit, replaces the `plan.md` line only with the superseded text quoted, and bumps `updated` and the index table.
- Superseding: a reopened item is a new revision with `supersedes: [R<nn>.<item>]`; a sealed revision is never reopened or edited.
- Executors: `sassy-work` calls `mode:revise` at its gate and waits; `sassy-plan` is the only writer of plan and revision content (D8).
- Commit: the revision's plan line, its revision file, and its code land in one commit, on the clean tree D14 guarantees.
- Docs: `docs/concepts.md` gains revision, item, and seal; README's plan sections name the log.

**Done when:** Feedback on a `mode:ship` run produces exactly one new revision file, the `plan.md` line it changed quotes what it replaced, the index table names it, one commit carries plan plus revision plus code, and a second round produces `R02` that supersedes without touching `R01`.

### P3 — One executor

**Goal:** `sassy-work` is the only way to run a plan, with `mode:ship` as its default.

**Why this slice:** Everything downstream reads one input type and one stopping rule, so this removes the last place where two skills can disagree about what "running a plan" means.

**Review:** logic

**Work (vertical):**
- Body: `sassy-work/SKILL.md` — one process loop (D15), `mode:ship` default and `mode:phase`, `phase:<n>` as a selector, the boundary commit whose subject names the phase, gate-before-`Done`, and the brief promotion path (D16).
- Removal: delete `skills/sassy-lfg/`, its roster line, its routing-block row, and its entry in README's tables, diagram, and workflows prose.
- Callers: `sassy-debug` passes `mode:phase`; `sassy-goal/references/next.md` prints one command; `sassy-handoff`'s resume line names the mode.
- Surface: the other files naming `sassy-lfg` — `sassy-commit`, `sassy-commit-push-pr`, `sassy-cycle`, `sassy-dogfood`, `sassy-plan`, `sassy-ship`, `sassy-setup`'s references — plus the `commit.branch` comment in the config template, which `sassy-skills-selfcheck`'s `detect.sh --sync` would otherwise restore.
- Config/validation: `tests/sassy-setup-roster.sh` and `publish.yml`'s roster check pass against the new roster.

**Done when:** `/sassy-work <plan>` runs every phase not `Done`, commits each boundary, gates once, and closes out; `mode:phase` stops after one phase; no file in the repo names `sassy-lfg`; the roster test and publish validation pass.

### P4 — Goals in the same shape

**Goal:** A goal folder holds `goal.md`, a `revisions/` log, and slice directories that are ordinary plans.

**Why this slice:** A goal is a directory and its slices are plans, so once P1–P3 land, the only thing left is applying them one level up.

**Review:** logic

**Work (vertical):**
- Format: `sassy-goal/references/goal-format.md` — the layout becomes `goal.md`, `revisions/`, `NN-<slug>/plan.md` with its own `revisions/`; slice statuses and the append-only carry-forward are unchanged.
- Modes: `mode:write` creates `revisions/` and rewrites in place; a goal-level change writes a goal revision and the affected slice records it as a pointer, never by editing the other artifact's log (D9); `mode:next` passes `out:<goal-folder>/NN-<slug>`; `mode:check` and `mode:close` keep their writers.
- Migration: an existing goal folder migrates lazily, per artifact, one commit.
- Config: `hooks.goal`'s key is the folder name and is untouched (C2); `detect.sh --check` accepts the new contents.
- Docs: README's goal sections and `docs/concepts.md`'s goal, slice, and carry-forward entries.

**Done when:** A slice lands at `NN-<slug>/plan.md` with its own log, a goal-level change that withdraws a slice exists as a goal revision that the slice plan points at, and `detect.sh --check` accepts a goal folder with the new contents.

### P5 — Provenance headers on every file the suite authors

**Goal:** Any suite file states which skill version wrote it and which last touched it.

**Why this slice:** It is a mechanical pass over one set of files, and it is only correct once every writer exists.

**Review:** surface

**Work (vertical):**
- Frontmatter: every `skills/**/SKILL.md` and `skills/**/references/*.md` gains `suite`, `artifact`, `generated_by` — the three keys a reader needs, and the version arrives in `generated_by` at release (R02.4).
- Comments: suite-authored shell under `skills/**/scripts/` takes a `#` comment in the same shape; the `.mjs` tools take `//`. Both land with the version, in P6 (R01.3).
- Exempt: JSON (`skills-lock.json` is machine-owned), `README.md`, `AGENTS.md`, and `docs/**` — files the suite merely edits keep no header.
- Validation: `publish.yml` still validates `name` and `description`; the header sits around them, not inside.

**Done when:** Every file under `skills/` plus the suite-authored shell and YAML carries a header, no file outside that set gained one, and a publish dry run validates.

### P6 — Version stamping

**Status:** Done.

**Goal:** A release writes the version into the skills it changed, so `generated_by` names a real release.

**Why this slice:** It is the one piece that cannot land with the rest, and it is deliberately last so nothing here depends on it.

**Review:** logic

**Work (vertical):**
- Upstream: `sassywares/sassy-release` v2 — before the push, stamp every file of each skill the release ships with `generated_by: <skill>@<version>`: frontmatter in Markdown, `#` (or `//` for JS) after any shebang, `assets/` excluded. A patch bump restamps the skills that changed since the highest tag; a hand-written version restamps all of them. The stamps are their own commit, so the tag carries them (R02.1, R02.2).
- Vendored: `bin/release` refreshed to `# sassy-release v2`, and this release stamped all 22 skills at `@0.17.0` — the first release after the header existed.
- Check: none. Provenance is never a gate (C5, R02.3).
- Docs: `README.md`'s maintenance section, `AGENTS.md`'s releasing bullets, and `docs/concepts.md`'s provenance entry say what a stamp means and who writes it.

**Done when:** A release stamps the skills it ships, an unchanged skill keeps its previous stamp, a changed skill carries the new version in the tag — and a missing stamp changes nothing about whether a run proceeds.

### P7 — Tests for the format and the header

**Goal:** The revision log's invariants are machine-checked, and the three v1 plans prove the reader contract.

**Why this slice:** The format is new, so its invariants are exactly the ones nobody has tripped over yet.

**Review:** surface

**Work (vertical):**
- `tests/plan-format.sh`: R numbers are contiguous; every `Withdrawn — R<nn>` names an existing revision; no phase is both `Withdrawn` and `Done`; every `supersedes` resolves to a real sealed item; the index table and `revisions/` name the same set.
- Reader contract: the same test runs a v1 fixture and a v2 fixture through the resolution contract and asserts both resolve, and that both of the repo's real v1 plans still resolve untouched.
- Header: `generated_by` parses as `<skill>@<version>`, and a missing header is reported as legacy rather than as an error.

**Done when:** The test fails when a revision is missing from the index, when a `supersedes` invents an item, and when a `Withdrawn` names nothing — and passes on the three existing v1 plans.

## Revisions

Every turn of feedback after the read-back opens one file under `revisions/`. This table is the index; the file is the record.

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
| R01 | 2026-12-02 | mixed | P1 P3 P5 P7 | four execution-time gaps, recorded not rewritten | applied |
| R02 | 2026-12-02 | mixed | P5 P6 | the version lives in `generated_by`; provenance is not a gate | applied |
