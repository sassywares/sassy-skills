---
type: feat
status: done
created: 2026-12-05
updated: 2026-12-05
---

# Dogfood artifacts: project-owned recipe, per-repo workspace, captured evidence

## Intent

Move every dogfood artifact that the project owns out of `.sassywares/`, make the
recipe a `docs/` document, split both recipes and runs per repo in a `workspace`
topology, and make a run capture screenshots — discovered from the project, never
prescribed — so a run's evidence is worth attaching to a PR later. Retention stops
being a sentence an executor skims and becomes a number the config holds and
`--check` verifies.

## Decisions

- D1: The recipe moves to `docs/dogfood.md`, out of `.sassywares/dogfood/`
  (user-directed, over `docs/qa/dogfood.md` and a root `DOGFOOD.md`: it is a
  single committed document like `docs/concepts.md`, and it is the project's file
  to edit). The rule behind it: `.sassywares/` is suite-owned — only our skills
  write there — and anything the project may edit lives in the project.
- D2: In `workspace` topology there is one recipe **per repo**, all still at the
  workspace root, never one combined recipe (user-directed, over the single
  combined recipe knit has today: an agent dogfooding one repo must not have to
  read every other repo's instructions).
- D3: In `workspace` topology a run's output is grouped by repo inside the
  reports directory (user-directed, over one flat run-id list: which repo a run
  belonged to must be readable from the path).
- D4: Capture capability is **discovered**, never declared by us. The suite never
  says "capture a browser screenshot"; discovery establishes what the project's
  harness can actually capture, and records it in the recipe (user-directed, over
  a fixed capture step: the suite's whole premise is that dogfooding is
  project-specific).
- D5: A run captures regardless of verdict — the happy path is captured too, not
  only failures (user-directed, over error-only capture: pass evidence is what a
  PR shows).
- D6: Retention is prose with no mechanism: `references/run.md` step 2 says
  "Prune older run directories down to ten" and nothing implements or verifies
  it; `mode:check` lints the recipe and the gitignore but never the reports
  directory (from code: `skills/sassy-dogfood/references/run.md` step 2,
  `skills/sassy-setup/scripts/lib/check.sh`'s dogfood block).
- D7: Pruning never ran in the knit workspace: 27 run directories exist for
  20261128–20261204, and one of them holds no files at all (from data:
  `/Users/kashanahmad/Documents/Workspace/SwirlyDonut/knit/.sassywares/dogfood/reports`).
- D8: Capture capability is recorded on a **file-level `**Capture:**` line**, overridable
  inside a `## ` section, and its value names the surface, never a tool
  (user-approved, over a `## capture` section: a section is a QA unit that owes a
  `Prove it:` and is named by `Auto` QA rows, while capture applies to every
  section; over no line at all: then "capture is impossible here" lives only in a
  run report and the next agent re-discovers it).
- D9: An absent `**Capture:**` line means *capture when the harness can see the
  surface*, and `none` — file level or inside a section — is the only refusal
  (user-approved, over absence-means-never: then no existing recipe captures
  anything until discovery re-touches every one of its sections, and over no
  opt-out at all: a PII- or token-bearing screen could not be refused).
  Consequence: a recipe written before this change starts capturing on its next
  run without being edited.
- D10: A run is identified by its **path relative to `dogfood.reports`** —
  `<repo>/<run-id>` in a workspace, `<run-id>` in a repo — and a run never spans
  repos: a workspace sweep is N runs with N directories and N verdicts
  (user-approved: the user asked how runs are told apart and did not object to
  the answer). Nothing writes a bare run id; the summary's first line carries the
  repo as well, so a pasted report is still self-identifying. Twin clock ids
  across repos are expected, not a collision; within one repo, a taken directory
  means the next free second rather than writing into a finished run.
- D11: One report directory per **invocation**, with sections as verdicts inside
  it (user-approved, over a directory per section under an invocation parent: two
  retention rules for one history, and over today's flat per-section layout:
  knit holds 27 directories for one week because sections count against the cap).
  The summary therefore carries one row per section, and `keep` counts
  invocations.
- D12: A red section ends **only that section**; the invocation continues through
  the rest (user-approved, over fail-fast at the first red section: the remaining
  verdicts are already paid for and knit already runs sections independently —
  `20261204-215042`–`045` were four separate directories, so a failure in one
  never touched the others; over marking every downstream verdict as downstream:
  section order already says it, and a qualified verdict is harder for a QA row
  to match).
- D13: Retention becomes a `dogfood.keep` key (default 10), pruned at the end of a
  run once its report is written, counted per repo, and `--check` reports an
  over-quota set as a **note**, never a failure (user-approved, over hardcoding
  ten: a number in prose is what nothing could compare, which is how knit reached
  27; over failing the check: run history is not config drift and must not block
  a close-out). Consequence for F1: at `keep: 10` a screenshot linked from a
  merged PR dies within days on an active repo, so PR delivery must copy the
  image to somewhere durable rather than link the run directory.
- D14: In `workspace` topology a recipe is declared as a `dogfood.recipes` map keyed
  by repo (`fe: docs/dogfood/fe.md`), each file at `docs/dogfood/<repo>.md`, with
  `false` meaning deliberately not dogfooded (user-approved, over a directory
  scan: turning a repo off would mean deleting the only record of what dogfooding
  it means; over per-repo configs: the config would leave the root, breaking the
  one-workspace-one-config rule). A repo absent from the map needs no recipe and
  is not an error, but `--check` names the repos without one; a key that is not in
  `repos:` is a hard error.
- D15: A workspace run defaults to **every repo that has a recipe**, and `repo:`
  narrows it to one (user-directed, over "the repo you are standing in or `repo:`
  with a refusal at the root": setup is workspace-level — `bin/infra/up` brings the
  whole core stack up once, so every repo's run shares it — and in knit only `fe`
  and `urs` have a runtime path at all, so "all" is two runs, not twelve). Per D10
  this is N directories with N verdicts, never one cross-repo report.
- D16: `all` is absolute — a run started anywhere in the workspace covers every
  repo with a recipe, and only `repo:` narrows it (user-directed: "the idea of a
  workspace is that you never work on an individual repo"; over cwd-narrowing:
  no run's coverage then depends on which directory the shell was standing in).
  This does not weaken D14: the per-repo split is about the agent holding **one
  repo's procedure at a time**, not about how many repos a run covers.
- D17: A workspace run writes **no workspace-level artifact**: it prints the
  rollup, each repo keeps its own directory, and `sassy-ship` quotes those lines
  (user-approved, over a maintained `reports/index.md`: a second writer of facts
  already in each repo's summary, and the first file to go stale when a run dies —
  the exact failure D6 describes; over a workspace run directory: it duplicates the
  per-repo reports to hold an aggregate).
- D18: An unmigrated layout is a **hard stop**: a run refuses and `--check` fails
  until the recipe sits where D1 puts it and, in a workspace, is split per D14
  (user-directed, over the working fallback plus a migration note: that fallback
  is what let a combined recipe and 27 directories sit in knit for a week; over a
  deprecation window: two behaviours to carry with no date the stop lands).
  Consequence: the release that ships this is breaking for every project that
  already dogfoods, so the README says so next to the upgrade step.
- D19: knit's migration lands as a direct edit at the workspace root, recorded by
  `.sassywares/workspace/snapshot`, with no branch and no PR (user-directed: knit's
  root is not a git repo — its version history is the side mirror the snapshot
  pushes to, `github.com/thekayshawn/knit`, which already tracks root
  `CONCEPTS.md`/`STRATEGY.md`/`docs/` and already excludes `dogfood/reports/`). A
  change that belonged to a nested repo would instead be a branch in that repo;
  the migration has none.

## Constraints

- `.sassywares/` keeps only suite-owned surfaces: `config.yaml`, `.gitignore`,
  `worktree/`, and dogfood **run state** (`reports/`, `session/`). No project-
  editable content lives there.
- No config key and no recipe line may name a capture tool — no browser, driver,
  emulator, or MCP server. A capture value names the **surface**.
- A project that already dogfoods is told in the release that ships this that
  dogfooding stops until its recipe moves (D18); the refusal names the old path,
  the new path, and the command that does it. The suite never moves a
  project-owned file itself.
- The hard stop is gated on `dogfood.enabled: true`. A disabled block whose
  `recipe` still names the old path is a note, never a refusal — this repo carries
  exactly that (`enabled: false`, `recipe: .sassywares/dogfood/recipe.md`) and
  never dogfoods, so a refusal there would fail the close-out's own selfcheck.
- A capture that is impossible, or that fails mid-run, can never change a
  verdict: the step's `Expect` decides, and the report records
  `capture: unavailable` with the reason.
- Retention is a cap, not a delete-the-user's-evidence rule: an existing
  over-quota directory set is reported and pruned by the user, or by a run, never
  in the same breath as a red run's evidence.
- **Out of scope**: PR delivery of screenshots — attaching, uploading, or linking
  them in a PR body — is a separate job. This plan only captures and stores.
- **Out of scope**: the `.sassywares/workspace/` scripts (`snapshot`, `branches`,
  `pull`, `checkout-bases`), which are project-owned files inside the suite
  folder by the same rule as D1. They are a separate plan.

## Deferred

- F1: PR delivery of captured screenshots — the branch/comment/link mechanics and
  the opt-in gate (user-deferred: "PR delivery will be a separate job that we will
  do later on").
- F2: The exact refusal and note wording, and which lib module owns it
  (implementation-time — `check.sh` already has the vocabulary; only the code will
  say whether it fits there or in `common.sh`).
- F3: Whether the capture line's lint is a rule in `check.sh` or prose in
  `references/check.md` alone (implementation-time — decided when the recipe
  linters are read side by side).

## Assumptions

## Phase tracking

| Phase | Goal | Status |
|-------|------|--------|
| P1 | The recipe becomes `docs/dogfood.md`, scaffolded with the scaffold header, with the old path reported as a migration note | Done |
| P2 | Capture capability is discovered, recorded per surface in the recipe, and a run captures every step it can | Done |
| P3 | Retention is a config value enforced by the run and reported by `--check`, and one run produces one report directory | Done |
| P4 | In `workspace` topology each repo gets its own recipe at the root, keyed by `repos:` | Done |
| P5 | In `workspace` topology run output is grouped per repo, and a run targets one repo | Done |
| P6 | Docs, reference files, tests, and the knit migration path | Done |

## Phases

### P1 — The recipe becomes a project document

**Goal:** A repo-topology project's recipe lives at `docs/dogfood.md`, and one
still at `.sassywares/dogfood/recipe.md` stops the run by name.

**Why this slice:** It is the smallest end-to-end proof of the rule — config
default, scaffold, check, refusal — and every later phase builds on that path.

**Review:** logic

**Work (vertical):**
- Setup script: `lib/check.sh`'s `dogfood.recipe` default becomes `docs/dogfood.md`;
  an unset key with a file at the old path is a hard stop naming old path, new
  path, and the command; `lib/proposal.sh`'s `kv recipe` follows.
- Scaffold: `references/init.md` step 4 writes `docs/dogfood.md` from
  `assets/dogfood-recipe.md` with the scaffold header, and leaves
  `.sassywares/dogfood/` holding only `reports/`.
- Templates: `assets/dogfood-recipe.md` and `sassy-setup/SKILL.md`'s commit list.
- Docs: `references/config.md`'s dogfood block and `references/dogfood.md`.
- This repo's own config: its `recipe` line moves to `docs/dogfood.md` in the same
  phase, so `--check` stays clean here.

**Done when:** a fresh setup scaffolds the new path; an old-path project is
refused with the exact command; no shipped text still points at the old default.

#### QA — P1

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P1-Q1 | In a throwaway repo holding `.sassywares/dogfood/recipe.md`, `detect.sh --check` fails, names the old path *and* `docs/dogfood.md`, and prints the `git mv` command | Manual | Done | approved at the gate |
| P1-Q2 | `mode:init` on a project with no recipe writes `docs/dogfood.md` with the `# sassywares:scaffold` header, and a second run leaves the edited file byte-identical | Manual | Done | approved at the gate |

### P2 — Capture is discovered, then used

**Goal:** A run captures a screenshot of every step it can, and says so when it
cannot.

**Why this slice:** It is the whole point of D4/D5/D8/D9 — evidence on the happy
path — and it can land before the workspace split because capture is per run.

**Review:** logic

**Work (vertical):**
- Recipe surface: `**Capture:**` on the file and inside a section, `none` as the
  refusal, absent meaning capture-if-possible.
- Run: `references/run.md` captures per step into `artifacts/<section>-<NN>.png`,
  writes the report's capture index, and records `capture: unavailable` with the
  reason without touching the verdict.
- Discovery: `references/discover.md` establishes what the harness can render,
  writes the line, and proves it with one capture.
- Lint: `references/check.md` requires a value that names a surface, and a reason
  on `none`.

**Done when:** a passing run of a capture-capable project has one image per step;
a `none` section has none; an incapable harness records the reason and still
verdicts.

#### QA — P2

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P2-Q1 | A recipe with no `**Capture:**` line, run against a project the harness can render, produces one image per passing step and lists them in the summary | Manual | Done | approved at the gate |
| P2-Q2 | A section marked `**Capture:** none` produces no image, records the reason, and its step still passes | Manual | Done | approved at the gate |
| P2-Q3 | An environment with no capture surface records `capture: unavailable — <reason>` and changes no verdict | Manual | Done | approved at the gate |

### P3 — Retention, and one report per invocation

**Goal:** A run writes one directory, and an old one falls off when `keep` is
exceeded — visibly.

**Why this slice:** D6/D7 are the bug that started this; both halves must land
together or knit's count keeps growing while the check stays quiet.

**Review:** logic

**Work (vertical):**
- Config: `dogfood.keep` (default 10, integer >= 1); the "exactly four keys"
  validation in `lib/check.sh` and `references/config.md` becomes the new set.
- Run: one directory per invocation; one row per section with its own verdict; a
  red section ends only itself; prune at the end, after the report exists; a
  taken id takes the next second.
- Check: an over-quota reports directory prints a note and exits 0.
- Skill body: the compact return becomes per section.

**Done when:** three sections give one directory with three verdicts; a killed run
leaves its directory and prunes nothing; eleven runs leave ten.

#### QA — P3

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P3-Q1 | Three sections in one invocation produce one directory holding three step logs, three images, and a summary with three verdict rows | Manual | Done | approved at the gate |
| P3-Q2 | A run killed mid-section leaves its directory and prunes nothing; a completed run that exceeds `keep` removes exactly the oldest | Manual | Done | approved at the gate |
| P3-Q3 | `--check` on a reports directory holding more than `keep` prints the count and exits 0 | Manual | Done | approved at the gate |

### P4 — A workspace declares one recipe per repo

**Goal:** A workspace declares `dogfood.recipes` keyed by `repos:`, and a single
combined recipe stops the run by name.

**Why this slice:** It closes the reading problem you opened with — one repo's
procedure at a time — and the run half needs somewhere to target.

**Review:** logic

**Work (vertical):**
- Config: `dogfood.recipes` map, each value a path under `docs/dogfood/`, `false`
  for deliberately off; a key outside `repos:` is an error; a repo missing from
  the map is named by `--check` and is not an error.
- Workspace: `references/workspace.md` explains the map; `references/init.md`
  scaffolds one skeleton per repo the user picks.
- Refusal: `dogfood.recipe` in a workspace is a hard stop naming the split.

**Done when:** knit's current shape is refused with a per-repo instruction, and a
mapped workspace checks clean.

#### QA — P4

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P4-Q1 | A workspace with one `dogfood.recipe` fails `--check` and refuses a run, both naming the split | Manual | Done | approved at the gate |
| P4-Q2 | A `dogfood.recipes` key that is not in `repos:` is an error; a repo left out of the map is named in a note and `--check` exits 0 | Manual | Done | approved at the gate |

### P5 — A workspace run covers its repos

**Goal:** From anywhere in a workspace, a run covers every mapped repo and files
each one under its own name.

**Why this slice:** D15/D16/D17 only mean something once a run can address the
workspace — it is the tracer bullet for the whole workspace half.

**Review:** logic

**Work (vertical):**
- Run: default every repo with a recipe, `repo:<name>` to narrow, one directory
  per repo per invocation, no workspace-level artifact, the rollup printed.
- Reports: `reports/<repo>/<run-id>/`.
- Ship: the shipping summary names each run with its repo.

**Done when:** one command from the root produces one directory per mapped repo
and a rollup line per repo, and `repo:` produces exactly one.

#### QA — P5

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P5-Q1 | From the workspace root and from inside a repo, the same command covers every mapped repo, filing each under `reports/<repo>/<run-id>/` | Manual | Done | approved at the gate |
| P5-Q2 | `repo:<name>` runs exactly that repo; the fan-out prints one rollup line per repo and writes no workspace-level file | Manual | Done | approved at the gate |

### P6 — Docs, tests, and knit

**Goal:** The shipped text matches the new behaviour, the fixtures prove it, and
knit dogfoods again as two repos.

**Why this slice:** Nothing in this plan is proven until a fixture fails without it
and knit runs under it.

**Review:** surface

**Work (vertical):**
- README: the dogfood config block, the upgrade note for D18, and the tree.
- `docs/concepts.md`: dogfood recipe, run, capture, keep.
- Tests: a fixture test covering the new default, the refusal, the `keep` note,
  the workspace map, and the per-repo report path.
- knit: split the recipe into `docs/dogfood/fe.md` and `docs/dogfood/urs.md`, set
  `recipes`, prune the 27 directories to ten per repo, and record it with
  `.sassywares/workspace/snapshot`.

**Done when:** the suite's tests pass in CI, knit's `--check` is clean, and a knit
run files per repo with screenshots.

#### QA — P6

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P6-Q1 | `bash tests/sassy-setup-roster.sh`, `tests/agents-md.sh`, and the new fixture test pass | Manual | Done | approved at the gate |
| P6-Q2 | knit's `detect.sh --check` is clean, `reports/fe/` and `reports/urs/` each hold ten or fewer, and one run per repo produces images | Manual | Done | approved at the gate |

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
