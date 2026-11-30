---
type: feat
status: done
created: 2026-11-30
updated: 2026-11-30
---

# Add the project anchors: docs/strategy.md, docs/concepts.md, and an AGENTS.md routing block

## Intent

A freshly wired project can run the whole suite and still have nothing on file saying what it is for, and an agent that was never told to load a skill has no idea the suite exists. This adds the two missing anchors — `docs/strategy.md`, written and revised by a new `sassy-strategy` skill and read wherever direction is decided, and `docs/concepts.md` beside it — and has `sassy-setup` write a versioned routing block into the project's `AGENTS.md`, so the suite, its anchors, and its gates are visible whether or not anyone invokes a skill.

## Decisions

- D1: Strategy is a **separate skill**, `sassy-strategy`, not a `sassy-docs` mode. (user-directed, over `sassy-docs mode:strategy`: docs is truth-maintenance with a never-rewrite hard rule, while strategy is authored intent where revision rewrites on purpose.)
- D2: The doc is `docs/strategy.md` with a locked section order — Purpose, Positioning, Users, Boundaries (+ a `_Resist a change when:_` line), Key metrics, Tracks — under a five-minute read, with `status: draft|active`, `created`, and `updated` in frontmatter and no dates in prose. (user-directed)
- D3: Metrics stay, 3–5, each a one-line definition and where it is measured. (user-confirmed; kept from `ce-strategy` as the one section a dogfood or validate run could measure against.)
- D4: `sassy-strategy` takes `mode:write` (default: new or revise) and `mode:check` (read-only fit verdict on a plan, goal, proposal, or diff). (user-confirmed)
- D5: The strategy is read only where direction is **decided** — `sassy-plan`, `sassy-goal` (`mode:write`, plus one question at `mode:close`), `sassy-docs mode:review` (reports, never rewrites), and `sassy-setup mode:check` (presence note). Executors — `sassy-work`, `sassy-lfg`, `sassy-review`, `sassy-ship`, `sassy-debug`, `sassy-commit*`, `sassy-babysit`, `sassy-worktree`, `sassy-handoff` — never read it. (user-directed)
- D6: A conflict is a question, never a veto: quote the strategy line, then offer *change the work*, *make it a track* (a revision), or *override* (recorded in the plan with provenance). A second override on the same boundary earns exactly one offer to revise. (user-confirmed)
- D7: Both documents live under `docs/` — `docs/strategy.md` and `docs/concepts.md` — as `artifacts.strategy` (new) and `artifacts.concepts` (default changed); a root `CONCEPTS.md` is still accepted, and no existing config is migrated. (user-directed, over root-level files: all suite outputs then share one home, and the AGENTS.md block is what makes a config-resolved path discoverable.)
- D8: `sassy-setup` **offers** to run the interview in its own run (the dogfood-`discover` precedent) and never authors a word of it; declining leaves the project wired with the report naming `/sassy-strategy`. (user-confirmed)
- D9: At the end of `mode:write`, `sassy-strategy` offers to seed a `README.md` when none exists — title, the one-paragraph what-this-is from Purpose/Positioning, and install/run slots left as TODOs, never invented. (user-directed)
- D10: The AGENTS.md block is one shipped asset used two ways (full file when absent, appended block when present), marker-delimited `<!-- sassywares:skills v1 -->`, rendered from the resolved `artifacts.*` paths, roughly 17 grouped rows, and it names `docs/strategy.md` even when the file is absent, with the `/sassy-strategy` note. Create-or-append, idempotent, diff-and-ask on any difference. (user-confirmed)
- D11: `detect.sh --check` reports a missing or stale block as a **note**, never drift; `--sync --write` is the updater. AGENTS.md only — no per-harness fork, and a project's `CLAUDE.md` is never touched. (user-confirmed)
- D12: `CONCEPTS.md` stops shipping in the npm `files` list, since `bin/release-ignore` already treats `docs/` as dev-only. (user-confirmed)
- D13: Setup's write boundary and step-8 commit list gain `AGENTS.md` — the file it created or appended, and never a line of it that was already there. (user-confirmed)
- D14: The shared anchor rules live in `sassy-setup/references/anchors.md`. (user-directed, over `sassy-strategy/references/anchor.md`: four skills read it, and it is the same class of shared surface as `branching.md` and `harness.md`, so a reader that already resolves config from `sassy-setup` does not learn a second home.)
- D15: Tests: every name in `assets/roster` must appear in the block, and a new `tests/agents-md.sh` proves the append, the no-op, the stale-version replacement, and that nothing outside the markers is touched. (user-confirmed)
- D16: Topology. `repo` writes the block at the project root. `workspace` writes it at the workspace root always and appends it to a nested repo only when that repo already has an `AGENTS.md`, naming both lists in the report — one config, one `docs/`, one block, and no `AGENTS.md` invented in a repo that never kept one. `none` writes it at the root. No topology commits it: workspace rides the next snapshot, `none` commits nothing by design. (user-directed, over a block in every nested repo: N files to keep current, in repos that did not ask for one.)
- D17: Revise is section-scoped. `sassy-strategy <doc> <section>` reopens one of the six canonical sections and leaves every other line alone; a bare invocation on an existing file summarizes what is on file in 3–5 lines, checks it against the repo since `updated`, then asks which section to open. Matching is case-insensitive against the six headings only, and an unrecognized word is a usage error that lists them — no fuzzy guess and no alias table, because nothing predates this file. (user-directed, over a full pass per revision: revision is usually one rotten section, and full-pass friction is how a strategy doc stops being revised at all.)
- D18: `sassy-overview identify` gains no key for the anchors. Presence is already owned by `sassy-setup --check` and the routing block, every consumer reads `artifacts.strategy` from config, and an intent has no source file to attribute it to. If anchors ever belong in identify, extending the existing `wired` key is the honest route, not a new factual key. (user-confirmed, over a `strategy` key: it would widen a golden-output contract for a question no caller asks.)

## Constraints

- The strategy is never a veto and never blocks a run; it changes the question asked, nothing else.
- No roadmap, no dates, no feature list, no backlog, no status in `docs/strategy.md` — direction only.
- An existing `AGENTS.md` is never rewritten: only the marked block is written, replaced, or removed from the stage list.
- No migration of an existing config's `artifacts.concepts`; the detector prefers `docs/concepts.md` and accepts a root `CONCEPTS.md`.
- No per-harness agent-file fork and no `CLAUDE.md` edit.
- The suite stays project-agnostic: the shipped templates and the block carry no Sassywares-specific content.
- New skill plus consumer-facing changes = a **minor** version bump, shipped through `sassy-ship`.

## Deferred

- F1: A `sassy-review` lens for "this diff contradicts a boundary" — deferred until the plan and goal paths show the boundaries are sharp. (user-deferred — after the anchors have run for a while.)

## Assumptions

## Phase tracking

| Phase | Goal | Status |
|-------|------|--------|
| P1 | The glossary default is `docs/concepts.md`, and a root `CONCEPTS.md` still validates | Done |
| P2 | `docs/strategy.md` can be written and revised by `sassy-strategy`, with `artifacts.strategy` validated | Done |
| P3 | The suite reads the strategy where direction is decided, and never blocks on it | Done |
| P4 | Every wired project's `AGENTS.md` carries a rendered, versioned routing block | Done |
| P5 | `0.15.0` is set and the release closes out | Done |

Status values: `Pending` | `In progress` | `Blocked` | `Done`

`Done` on a phase means its code was approved and every QA row for it is `Done`.

## Phases

### P1 — Move the glossary under docs

**Goal:** `docs/concepts.md` is the default glossary, and a root `CONCEPTS.md` still validates.

**Why this slice:** it settles every path the later phases cite — the block's anchors, the config examples, the docs sweep — and it is verifiable on its own by running the detector three ways.

**Review:** logic

**Work (vertical):**
- Detector — `skills/sassy-setup/scripts/detect.sh`: `pick_artifact` prefers `docs/concepts.md` and falls back to an existing root `CONCEPTS.md`; the `knowledge.read` default becomes `[docs/solutions, docs/concepts.md]`; the `artifacts.concepts` error message names the new default; `--check` accepts both.
- Config docs — `skills/sassy-setup/references/config.md`: the two default rows and the example block.
- This repo — `git mv CONCEPTS.md docs/concepts.md`; `.sassywares/config.yaml` `concepts:` and `knowledge.read`; `package.json` `files` drops `CONCEPTS.md`; `AGENTS.md`'s tree and its five references.
- Skill references — `sassy-compound/references/concepts.md` (the configured path, never the literal filename); `sassy-docs/references/review.md`'s example row.
- Docs — `README.md`'s config example.
- Tests — `tests/sassy-setup-roster.sh` if it pins a concepts path.

**Done when:** `detect.sh --root . --check` passes on this repo with the file at `docs/concepts.md`; a fixture whose config says `concepts: CONCEPTS.md` still passes; a fresh detector run emits `docs/concepts.md`; `npm pack --dry-run` lists no `CONCEPTS.md`; `grep -rn CONCEPTS.md skills/` returns only the legacy-fallback line.

#### QA — P1

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P1-Q1 | `detect.sh --root . --check` on this repo reports the config matches the tree, with the glossary at `docs/concepts.md` | Manual | Done | approved by the user at the gate, 2026-11-30 |
| P1-Q2 | A throwaway config with `concepts: CONCEPTS.md` and a root file still passes `--check` | Manual | Done | approved by the user at the gate, 2026-11-30 |
| P1-Q3 | `detect.sh` on an empty folder emits `docs/concepts.md` for both `artifacts.concepts` and `knowledge.read` | Manual | Done | approved by the user at the gate, 2026-11-30 |
| P1-Q4 | `npm pack --dry-run` lists no `CONCEPTS.md` | Manual | Done | approved by the user at the gate, 2026-11-30 |
| P1-Q5 | `bash tests/sassy-setup-roster.sh` passes | Manual | Done | approved by the user at the gate, 2026-11-30 |

### P2 — Write the strategy

**Goal:** a project can get a settled `docs/strategy.md` from the new skill, and the key that points at it is validated.

**Why this slice:** the file has to exist and be revisable before anything can read it; a skill plus its format plus its config key is the thinnest complete layer.

**Review:** logic

**Work (vertical):**
- Skill — `skills/sassy-strategy/SKILL.md`; `references/write.md` (ground in the repo, show a model to correct, interview with the pushback rules, the three-to-five proposal stress test, draft in chat, one edit pass, then write; the section-argument contract; the README-seed offer); `references/check.md` (the read-only fit verdict); `references/strategy-format.md` (sections, frontmatter, `draft`→`active`, the six canonical names).
- Shared rules — `skills/sassy-setup/references/anchors.md`: where the file is, what counts as a conflict, the three outs, the override rule, and the `draft`-is-not-settled reader rule.
- Detector — emit and validate `artifacts.strategy` (default `docs/strategy.md`, relative, inside the project).
- Config docs — `references/config.md` gains the artifact row.
- Roster — `skills/sassy-setup/assets/roster` gains `sassy-strategy`, sorted.
- Docs — README's skill table and config block; `docs/concepts.md` gains **Strategy**.

**Done when:** a scratch project gets the file opened at `docs/strategy.md` as `draft`, appended per settled section, and flipped to `active` only on the confirmed read-back; `sassy-strategy <doc> tracks` reopens one section and leaves every other byte alone; an unknown section name is a usage error listing the six; `--check` rejects an absolute or escaping `artifacts.strategy`; the roster test passes; the README seed is offered only when no README exists and never invents a command.

#### QA — P2

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P2-Q1 | On a scratch repo with no strategy, the skill writes `docs/strategy.md` — all six sections, no `{{…}}`, `status: active` only after the read-back | Manual | Done | approved by the user at the gate, 2026-11-30 |
| P2-Q2 | `sassy-strategy docs/strategy.md users` changes only the Users section; `git diff` shows no other hunk | Manual | Done | approved by the user at the gate, 2026-11-30 |
| P2-Q3 | An unknown section name is a usage error that lists the six canonical names | Manual | Done | approved by the user at the gate, 2026-11-30 |
| P2-Q4 | `--check` fails an `artifacts.strategy` of `../strategy.md` and passes `docs/strategy.md` | Manual | Done | approved by the user at the gate, 2026-11-30 |
| P2-Q5 | `bash tests/sassy-setup-roster.sh` passes with `sassy-strategy` in the roster | Manual | Done | approved by the user at the gate, 2026-11-30 |

### P3 — Read the strategy where direction is decided

**Goal:** plan, goal, docs, and setup consult the anchor, and none of them can block a run on it.

**Why this slice:** a document nobody reads changes nothing; this is where it earns its keep, and it ships as behavior an agent can be seen doing.

**Review:** surface

**Work (vertical):**
- `sassy-plan` — the Ground step reads `sassy-setup/references/anchors.md` and the strategy; `references/interview.md`'s Contradiction lens cites it and the Non-goals sweep row is pre-filled from Boundaries.
- `sassy-goal` — `references/write.md` reads it at the start; `references/close.md` asks the one "did this change what the product is for?" question and offers a revision.
- `sassy-docs` — `references/review.md` gains a report-only row: a `draft` strategy, an `updated` far behind the work, or a Track with no commits behind it, each naming `/sassy-strategy`. It never edits the file.
- `sassy-setup` — `references/init.md` gains the offer (the dogfood-`discover` precedent, never authoring a word); `references/check.md` and `SKILL.md`'s report gain the presence note.
- Docs — README's "Why this suite" and Workflows; `docs/concepts.md` gains **Anchor** and **Conflict**.

**Done when:** a plan run on a request a Boundary names quotes that line and offers the three outs; taking the override records it in the plan with provenance and the run continues; a second override on the same line earns exactly one revision offer; a `draft` strategy is reported as unsettled, never enforced; docs review reports a stale strategy and edits nothing.

#### QA — P3

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P3-Q1 | A plan run against a Boundary that names the request quotes the line and offers change / new track / override | Manual | Done | approved by the user at the gate, 2026-11-30 |
| P3-Q2 | A `draft` strategy changes nothing in the plan's behavior and is reported as unsettled | Manual | Done | approved by the user at the gate, 2026-11-30 |
| P3-Q3 | `sassy-docs` reports a stale strategy by name and leaves the file unedited | Manual | Done | approved by the user at the gate, 2026-11-30 |
| P3-Q4 | `sassy-setup --check` notes an absent strategy without failing the check | Manual | Done | approved by the user at the gate, 2026-11-30 |
| P3-Q5 | `sassy-goal mode:close` asks the strategy question once and offers a revision | Manual | Done | approved by the user at the gate, 2026-11-30 |

### P4 — Write the routing block

**Goal:** every wired project's `AGENTS.md` carries a rendered, versioned block that setup creates, appends, and refreshes without touching another line.

**Why this slice:** it is the half that works when nobody invokes a skill, and it can only ship once the roster, the paths, and `sassy-strategy` are final.

**Review:** logic

**Work (vertical):**
- Asset — `skills/sassy-setup/assets/agents-md.md`: the full-file template and the marker-delimited block, with `{{…}}` placeholders for the resolved paths.
- `references/init.md` step 5 — create-or-append, rendered from the resolved `artifacts.*`, anchors named with the absent note, diff-and-ask on any difference, and the `workspace` / `none` rules from D16.
- `SKILL.md` — outcome, hard rules (**No silent overwrite** extended to the block; the write boundary and the step-8 commit list gain `AGENTS.md`), and the report lines for what was created, appended, skipped, or left alone.
- `scripts/detect.sh` — the block note (missing or stale is a note, never drift) and `--sync --write` replacing the block in place, leaving every byte outside the markers identical.
- `references/workspace.md` — the root always, a nested repo only where an `AGENTS.md` already exists, both lists in the report, nothing committed.
- Tests — `tests/agents-md.sh` (create, append, no-op, stale replace, outside bytes identical, no leftover placeholders); `tests/sassy-setup-roster.sh` asserts every roster name appears in the block.
- Docs — README's Setup and Project config sections; `docs/concepts.md` gains **Routing block**; this repo's `AGENTS.md` gains it in the architecture tree and the test list.

**Done when:** a fixture with no `AGENTS.md` gets one from the template with no `{{…}}` left; a fixture that has one is byte-identical outside the appended block; a second run changes nothing; a hand-edited block is shown and asked, never clobbered; `--check` prints the note and never drift; `--sync --write` moves `v1` to a newer version and touches nothing outside the markers; workspace and `none` behave as D16 says; both tests pass.

#### QA — P4

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P4-Q1 | A project with no `AGENTS.md` gets one containing the block, with no `{{…}}` and the resolved anchor paths | Manual | Done | approved by the user at the gate, 2026-11-30 |
| P4-Q2 | A project that already has one is byte-identical outside the appended block, and a second run changes nothing | Manual | Done | approved by the user at the gate, 2026-11-30 |
| P4-Q3 | A hand-edited block is shown as a diff and asked about; declining leaves it untouched | Manual | Done | approved by the user at the gate, 2026-11-30 |
| P4-Q4 | `--check` notes a missing or stale block without failing, and `--sync --write` replaces it | Manual | Done | approved by the user at the gate, 2026-11-30 |
| P4-Q5 | `bash tests/agents-md.sh` and `bash tests/sassy-setup-roster.sh` pass | Manual | Done | approved by the user at the gate, 2026-11-30 |

### P5 — Release 0.15.0

**Goal:** the new skill ships as a minor release and every consumer syncs.

**Why this slice:** the repo sets a minor by hand for a new skill, and keeping that edit out of P2's commit is why it is its own phase; one push releases the whole plan.

**Review:** none

**Work (vertical):**
- `package.json` — `version: 0.15.0`.
- Close-out — `sassy-ship`, which compounds, runs `sassy-docs mode:review` over the whole change, commits, and pushes; the `after_push` hook runs the release, the self-check, and the consumer sync.

**Done when:** the push lands on `main`, `v0.15.0` is tagged and matches `package.json`, npm shows `0.15.0`, and the consumer sync reports each consumer's verdict.

#### QA — P5

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P5-Q1 | `npm view @sassywares/skills version` returns `0.15.0` | Manual | Done | approved by the user at the gate before the push, 2026-11-30; confirms after the release |
| P5-Q2 | `git ls-remote --tags origin v0.15.0` returns a tag, and it matches `package.json` | Manual | Done | approved by the user at the gate before the push, 2026-11-30; confirms after the release |
| P5-Q3 | The consumer sync report names every consumer's verdict, or says `already current` | Manual | Done | approved by the user at the gate before the push, 2026-11-30; confirms after the close-out |
