---
suite: sassy-skills
artifact: reference
generated_by: starcrew-setup@1.0.0
---

# Dogfood

Agent QA: a stored procedure that proves a change actually works in the running
product, not just in the diff. `starcrew-dogfood` executes it, `starcrew-plan` writes
automated QA rows against it, `starcrew-work` gates on it, and `starcrew-ship` refuses
to open a PR with it red.

The reference is deliberately tooling-agnostic. Nothing here names a browser, a
driver, or an MCP server: a recipe is steps and expectations, and whatever the
harness has connected at run time is what satisfies them.

## Why a procedure, and not a command

A single command cannot say "seed first, boot the simulator, wait for the health
endpoint, then re-auth if the token is stale" — and that ordering is the entire
project-specific knowledge. It is also what every fresh agent otherwise
re-derives, differently, every time.

So the config stores a **pointer and a switch**, never commands. Commands live in
the recipe because only the recipe can express their order, their prerequisites,
and what counts as success between them. A command copied into the config would
duplicate `package.json` or a `Makefile` and drift from it silently.

## Config

```yaml
dogfood:
  enabled: false                                   # false = every QA row is Manual
  recipe: docs/dogfood.md                          # the procedure — the project's document
  # recipes:                                       # workspace only: one per repo, keyed by repos:
  #   web: docs/dogfood/web.md                     # a path, or false — deliberately not dogfooded
  reports: .sassywares/dogfood/reports             # run logs and artifacts; never committed
  timeout: 900                                     # whole procedure, seconds
  keep: 10                                         # run directories kept per repo
```

| Key | Default | Meaning |
|-----|---------|---------|
| `dogfood.enabled` | `false` | `true` lets `starcrew-plan` write `Mode: Auto` QA rows. `false` forbids them. Absent means `false`: no block is today's behavior — manual QA |
| `dogfood.recipe` | `docs/dogfood.md` | A `repo` topology's procedure. Relative to the config. Point it at an existing runbook only if that runbook is already in this format. In a workspace it is drift — `recipes:` replaces it |
| `dogfood.recipes` | `{}` | `workspace` only: repo folder → that repo's procedure at `docs/dogfood/<repo>.md`, or `false` for a repo that is deliberately not dogfooded. Keyed by `repos:` |
| `dogfood.reports` | `.sassywares/dogfood/reports` | Where a run writes its summary, step logs, and artifacts. `--check` judges an explicit key in a `repo` topology once `enabled` is `true` or that path exists; an omitted key is not judged. A custom path needs its own ignore line — setup writes only the default's |
| `dogfood.timeout` | `900` | Wall-clock for one whole run. A timeout is a failure, never a hang |
| `dogfood.keep` | `10` | How many run directories one repo keeps — invocations, not sections. A legacy `<id>-<label>` directory counts as one run. The next completed green run prunes oldest-first; over quota is a `--check` note, never drift |

`enabled` is written explicitly by `starcrew-setup`, never left to inference, so a
teammate reads the decision instead of guessing at it. `enabled: true` is not a
promise that a check exists: an unfinished recipe degrades to Manual rows
(see *Two gates*), which is why the switch alone can never make a gate lie.

## Files

```text
docs/
└── dogfood.md         the procedure — the project's, committed and reviewed like code
.sassywares/
├── config.yaml
├── .gitignore         /session/, /tickets/sessions/, and /dogfood/reports/ — setup-owned
├── session/           cookie jar, storage state, token — shared, never committed
└── dogfood/
    └── reports/       run output — never committed
```

**The recipe is a project document, not suite state.** It sits in `docs/` beside
the plans, the glossary, and the strategy because the project writes and reviews
it; `.sassywares/` is suite-owned, and the only project-shaped thing that ever
lives there is run output (`reports/`, `session/`), which is gitignored. So
`docs/dogfood.md` is committed and reviewed like code, and a recipe is never
planted inside `.sassywares/`.

**A workspace holds one map, at its root:** `recipes:` keyed by `repos:`, each
value `docs/dogfood/<repo>.md` or `false`, never a single `recipe:`. See
[`workspace.md`](workspace.md).

**Migrating an older project.** The recipe used to live at
`.sassywares/dogfood/recipe.md`. A project still there is told exactly what to
do, and the suite never moves the file itself — it is the project's:

```bash
mkdir -p docs && git mv .sassywares/dogfood/recipe.md docs/dogfood.md
# then, under dogfood: in .sassywares/config.yaml
#   recipe: docs/dogfood.md
```

In a `workspace` the same file gets the workspace form instead: one
`docs/dogfood/<repo>.md` per repo, declared as the `recipes:` map, with the
reader deciding which sections belong to which repo. It prints no command — the
single-file move above would restore one combined recipe, the shape a workspace
no longer has — and the old file stays until every section is distributed.

With `dogfood.enabled: true` the old path is **drift** and `--check` fails: a run
would keep appending to a file the rule no longer calls the recipe, and a planner
would write Auto rows against it. Dogfooding is stopped until the recipe moves.
With `dogfood.enabled: false` it is an **action** and the check still exits 0 —
nothing reads the file, so it cannot block a close-out. In a `repo` the action
prints the move above and the `recipe:` config line; in a
`workspace` with no `recipes:` map written yet it is the same action carrying
the per-repo split and **no command**, because the single-file move would
restore one combined recipe. Once that map is written the leftover file is a
**note** either way: the split is under way, so keep it until every section is
distributed and delete it yourself.

The ignore lines are setup-owned, and setup adds them on every `repo`
run so turning dogfood on later does not begin with drift. `--check` requires
the reports line once a run could actually write there — an explicit
`reports:` key with `enabled: true` or that directory already present — and
reports it missing as drift, because a project that "helpfully" removes it
commits screenshots by accident. With dogfood off and no reports directory the
line is not yet required and the check is silent.

**A limitation, stated plainly:** `--check` does not judge an omitted
`reports:` key, even with `enabled: true` or the `.sassywares/dogfood/reports`
default already on disk. The default still applies to a run, and setup writes
the default's ignore line, but the check never assumes a key the user did not
write — it must not invent drift for a path nobody configured. A project that
removes the line or skips setup is therefore not flagged until it writes the
key. A custom `reports:` path is the project's to ignore: setup's fixed
`/dogfood/reports/` line does not cover it, and `--check` judges it only once
the explicit key is paired with `enabled: true` or an existing directory. The
`.sassywares/session` line is checked once that directory exists.

## Recipe format

```markdown
# Dogfood — <project>

**Never** production. Local or staging only.

**Set up once:** `bun install` — shared by every section below.

**Reset:** `bun run db:reset`

**Uncovered:** mobile (unit tests only)

**Out of scope:** admin — decided against

## catalog — a search returns matching products

**Preview:** the catalog page, in a browser

**Capture:** the catalog page

**Upstream:** `api.example.com` — a service this run does not control. Down is
`env`, never a retry.

1. **Do** `bun run db:seed -- --fixtures catalog-small`
   **Expect** `seeded 12 products`
2. **Do** `bun dev &`, then poll `curl -fsS localhost:3000/healthz`
   **Expect** `ok` within 60s
3. **Do** open `/catalog` and sign in as `DOGFOOD_USER`
   **Expect** the header shows that email; a 401 means the token env var is stale
4. **Do** search "wool socks", open the first result
   **Expect** the detail page titles match the search term
5. **Do** `bun run e2e -- --grep catalog`
   **Expect** exit 0

**Prove it:** step 5 — its exit code is the verdict.

## mobile — no runtime path yet

**Capture:** none — the app never starts in this repo; its capture surface arrives
with its runtime check.

**Uncovered:** 100+ unit tests that never start the app; a later discovery builds its
runtime check.

**Prove it:** none
```

**A section is one testable area** — `catalog`, `auth`, `mobile`, `api`. A QA row
names a section; it never restates a step.

**Every step has `Do` and `Expect`.** Without an `Expect` it is a suggestion, not
a check, and `--check` reports it as drift. `Do` is a command *or* an
instruction ("open `/catalog`, sign in as `DOGFOOD_USER`") — the instruction is
why the recipe outlives whatever tool the agent happens to have this quarter.

**One `Prove it:` per section**, naming a step (`step 5`) or saying `none`. A
named step's exit code is the verdict; `none` is a legal, explicit "this surface
has no machine verdict" — the section still records what a person should check,
and every QA row for it stays `Manual`.

**Steps after the `Prove it:` step are cleanup.** They always run, they never
change the exit code, and that is where a process is stopped and its state
released. Putting teardown before the verdict means a failed run leaves the stack
running. Steps before
it set up state and assert along the way; the prove step is the machine-readable
answer. A section without one has no verdict.

### File level and section level

`**Preview:**`, `**Upstream:**`, `**Set up once:**`, `**Reset:**`, and `**Capture:**` can be
written at file level **or inside a `## ` section**. A section's own value wins for that section;
the file-level value is the default every section inherits.

- **One surface: keep it flat.** File-level lines, one section — the shape most
  projects want, and nothing below changes it.
- **Several surfaces: nest.** Each app's address and backend belong in that app's
  section. A file-level `**Preview:**` on a five-app project can only describe one of
  them, which is how a recipe ends up talking about the web app while claiming to
  describe the project.

`**Uncovered:**` and `**Out of scope:**` stay **file level** — they are the inventory of
surfaces, not a description of one. Each name in that inventory still needs its own
section (see `**Uncovered:**` below).

**One `**Preview:**` line**, optional: **what you look at**, not the command that
starts it. The command belongs in the section's steps, where its `Expect` can be
checked — and no step has to consume this line: a suite that starts its own server
never visits the address a human would. The result — a URL, a simulator, a window — is the project's own answer
to "what is the address", and it is why the suite never has to assume a browser.

`$WT_PATH`, `$WT_BRANCH`, `$WT_SLUG`, and `$WT_NAMESPACE` reach a recipe only as
the environment the caller exports — nothing substitutes them into a step. A
recipe must also run in the **main checkout**, where no worktree exists, so every
value it needs has to resolve in both places.

| Project | Preview line |
|---|---|
| Web | `the page the app serves — open it in a browser` |
| Mobile | `simulator "$WT_NAMESPACE"` — booted by the project's `create` script |
| Desktop | `the app window is already open` |
| CLI | *(none — there is nothing to look at)* |

**One `**Capture:**` line**, optional, is **what a run should photograph**, never
the thing that photographs it. It names a surface — `the catalog page`, `the
checkout screen`, `the CLI output` — and never a browser, driver, emulator, or
MCP server: which harness tool takes the picture changes with the machine, and
the recipe must outlive it. There is no default tool and nothing is installed for
it; a run uses what the harness already has.

- **Absent means capture when the harness can see the surface.** An existing
  recipe needs no edit to start capturing; a run that cannot see or save the
  surface records `capture: unavailable — <reason>` and the verdict stands.
- **`none` is the only refusal**, and it carries a reason:
  `**Capture:** none — the billing screen shows card data and is never recorded`.
  A section's own `none` wins for that section.
- **Capture never changes a verdict.** The step's `Expect` and the section's
  `Prove it:` decide; a capture that fails or is impossible is written down, never
  retried into a pass, and the happy path is captured too — pass evidence is what
  a PR shows.

**`**Upstream:**` and `**Uncovered:**`** are optional header lines that make the
two dangerous facts visible without reading every step: which third-party services
the recipe depends on, and which parts have no machine verdict at all. `Uncovered`
may name a sub-area of a covered surface — "the web surface's auth and write
flows" — which is where a third-party rule usually lands.

**`**Out of scope:**` is different from `**Uncovered:**`** and the difference is the
whole point: `Uncovered` means *no path yet* — a later discovery is expected to ask
again — while `Out of scope` means *decided against*, and a later discovery must
leave it alone. Without the two words, "we have not built this" and "we do not want
this" read the same, and discovery asks about both for ever. A section
with no verdict ends `**Prove it:** none`, so a plan keeps its rows `Manual`
instead of inventing an Auto row for a check that does not exist.

Prose, like every other line here: no tool, no schema.

**Rules.**

- Ordered, numbered, **append-only**: add steps at the end of their section;
  never reorder or renumber. A removal carries its one-line why in the commit.
- **Env var names only.** Never a credential, a token, or a session cookie. If a
  step needs one, it names the variable and the project's own gitignored env file
  holds the value.
- **Local or staging only.** A recipe that names production is a bug.
- **A prerequisite carries its command.** *Set up once* is commands, not prose: a
  required Node, JDK, or database names the command that provides it (`nvm use 24`)
  as well as the requirement. A run may not improvise activation, so a stated
  requirement with no command only works on machines that happen to be ready.
- **No dependency churn.** *Set up once* installs frozen when a lockfile exists.
  A broke lockfile is `env`; repairing it silently re-resolves versions and makes
  every checkout dirty.
- **No third-party mutation.** A step never registers a user, sends mail, or
  writes to a shared service. Log in by hand and copy the session in.
- **The happy path plus its checks.** Debris ("metro holds 8081") is a learning,
  not a step: it goes to `artifacts.solutions` via `starcrew-compound`, which
  scouting already reads. This is what keeps a busy project's recipe at forty
  lines instead of becoming a wiki.
- **No harness tools.** Never "use Playwright" or "use the Chrome MCP" — a driver,
  MCP server, or emulator is a harness choice, not a procedure. Ordinary shell
  utilities (`curl`, `lsof`, `grep`) are fine: they are how a step is written.

## Sessions, and a second checkout

Authentication is the one thing that cannot be standardized: a cookie jar, a
storage-state file, a bearer token, a client certificate, a device-code flow —
each project is different, and the mechanism is *discovered* rather than
configured. Two things follow, and they are all this file says about it:

- **Session material lives in `.sassywares/session/`**, gitignored with the same
  setup-owned file as the reports. The suite never inspects what is in there. A
  step that needs a credential names an env var or points at that directory and
  never carries a value.
- **The procedure says how it is obtained and used** — in *Set up once*, in
  `**Preview:**`, or in a plain section of its own. `mode:discover` writes it
  once, after finding out what actually works, and `mode:run` stops with an
  env-class report when the session is missing
  rather than retrying against a login page.

A worktree gets a fresh, empty `session/`. When a project's provider registers a
single callback URL, a second checkout usually cannot log in on its own, so the
usual answer is to copy or link the main checkout's session in the create script's
after-the-checkout slot. Worth writing down, because a **cookie** is host-scoped and
crosses ports freely while a **`localStorage`** session is origin-scoped, port
included, and has to be injected per origin — the difference looks like a broken
transplant when it is only the wrong mechanism.

## Reports

```text
.sassywares/dogfood/reports/
└── 20260514-093107/                 run id: YYYYMMDD-HHMMSS, sorts chronologically
    ├── summary.md                   one row per section; the only file read whole
    ├── steps/                       every section's logs, one directory per invocation
    │   ├── catalog-01.log           <section>-<NN> — a file name is a citation
    │   ├── catalog-05.log
    │   └── checkout-02.log
    └── artifacts/                   every section's captures, same naming
        ├── catalog-01.png           <section>-<NN>.png — the step's capture
        ├── catalog-03-header.png
        └── checkout-02.png
```

**One directory per invocation, one row per section.** A run that executes three
sections writes one run directory holding all three sections' logs and captures,
and one verdict row per section. A run is never one directory per section: `keep`
counts directories per bucket, and sections inside a run are its rows.

The run id is `YYYYMMDD-HHMMSS`. A directory written by an older release may
carry a legacy `-<label>` suffix (`20261204-215042-messages`, `20261130-101637-od`):
its first 15 characters are still the clock, so it sorts in place and counts as
one run. A new run never writes a label.

**In a workspace the run is filed under its repo:** `reports/<repo>/<run-id>/`,
never `reports/<run-id>/` and never a workspace-level summary — the path says which
repo the run belonged to, and the summary's first line carries it too
(`# Dogfood run <run-id> — <repo>`), so a pasted run is self-identifying. The tree
above is one run directory — `summary.md`, `steps/`, `artifacts/` — in whichever
bucket the run was filed. What a run covers, and the rollup it prints, are
`run.md` §1 and §7.

```markdown
# Dogfood run 20260514-093107 — <repo>

**status:** failed
**class:** code
**recipe:** docs/dogfood.md @ a91f3c2
**started:** 09:31:07  **finished:** 09:33:41

| Section | Verdict | Class | Failing step | Capture |
|---|---|---|---|---|
| catalog | pass | — | — | `artifacts/catalog-01.png` |
| checkout | **fail** | code | `checkout-4` exit 1 | `artifacts/checkout-02.png` |
| auth | pass | — | — | `none — the section refuses capture` |

**Prove it:** catalog-5 → exit 0; checkout-4 → exit 1; auth-3 → exit 0.
**Artifacts:** `artifacts/catalog-01.png`, `artifacts/checkout-02.png`, `artifacts/checkout-04-trace.zip`
**Next:** re-run `section:checkout` from checkout-4, not checkout-1.
```

**The `Capture` cell is the index.** It lists the images the section produced,
`none — <reason>` when the section refused capture, or `capture: unavailable —
<reason>` when the harness could not see or save a surface. A capture is taken
on the happy path too, and it never changes a `Verdict`: the step's `Expect` and
the section's `Prove it:` decide. The reports directory — images included — stays
gitignored, so a capture is evidence for this run, never a file a commit links.

`summary.md` is created at the start with `status: running` and every target
section's row `pending`, and finalized on exit. A killed session therefore leaves
an accurate breadcrumb, and the next one reads one file to know where it stopped.

- **`status`** — `running` | `pass` | `failed`. `pass` only when every row is
  `pass`; any red row makes the run `failed`.
- **A section verdict** — `pending` | `pass` | `failed`, taken from that section's
  `Prove it:` step alone. A red section ends **itself**, never the run: the
  invocation continues through the remaining sections, so three sections give
  three verdicts in one directory.
- **`class`** — `code` (a finding for the rework cycle) | `env` (the environment
  cannot produce a verdict: a missing dependency, exit 75 or 127, or a third-party
  service nobody in this run owns being down — report and park, never loop) |
  `recipe` (the procedure itself is stale: a renamed script, a dead URL, a step
  that cannot be followed). `recipe` is the rot signal: the run proposes a
  one-line diff and never quietly improvises around it. A failed section carries
  its own class; the run's `class` is the first failed section's, in recipe order.
- **A preflight or bring-up failure** has no step id: its log is `steps/00-setup.log`
  and the run gets one `setup` row instead of the sections. It is a verdict about
  the environment, so it still gets a `class`, and no section runs.
- **One log per executed step**, capped head-and-tail (~64 KB) with a
  `[truncated N lines]` marker, so a runaway loop cannot fill the disk.
- **One capture per step where the harness can see the surface**, at
  `artifacts/<section>-<NN>.png`, labeled with a suffix when a step needs more
  than one. A section marked `**Capture:** none` writes none and its reason goes in
  the index; an impossible or failed capture is `capture: unavailable — <reason>`.
- **Redaction happens before the write.** Every value of an env var the recipe
  names is masked, plus a token-shape pass. A recipe that "stores creds" must not
  leave them in a log an agent will later paste into a report.
- **The agent never reads a log whole.** It reads `summary.md`, then the last
  ~600 characters of the failing step. An agent that reads a 40k-line log dies of
  a missing semicolon.
- **Reports are pruned to `dogfood.keep`, after a complete green run.** One
  directory is one invocation, so `keep` counts directories per bucket — in a
  workspace an invocation writes one per repo — never sections. The
  ordering key is the run id: `YYYYMMDD-HHMMSS` is fixed-width, so a lexical sort
  is chronological and "oldest" is the first name — even for an older directory
  with a legacy `-<label>` suffix, which counts as one run, as *Reports* defines.
  Pruning runs as the **last**
  step, only once `summary.md` says `status: pass`, once per bucket — `reports/` in a repo
  topology, `reports/<repo>/` in a workspace, so each repo is capped by itself
  — and it removes the oldest names first until `keep` remain, never the
  directory it is writing into. A killed run never reaches that step and prunes
  nothing; a `failed` run leaves the whole set alone, because a cap is not a
  license to delete a red run's evidence. A workspace's flat `reports/` bucket is
  not a bucket any run maintains: it is a half-migrated layout that has to be
  moved into `reports/<repo>/`, so `--check` keeps reporting it rather than
  skipping it like a repo that is not dogfooded. The exact command is in
  [`run.md`](../../starcrew-dogfood/references/run.md).
- **Nothing is committed here, so nothing must survive.** The durable record is
  the QA row's note — `catalog-5 exit 1, run 20260514-093107` — which never
  depends on a path that will be deleted.
- **Never committed.** Not the logs, the artifacts, or the traces.
- **Never deleted by a recipe.** `**Reset:**` puts the *product* back to a known
  state; it never touches `reports/`. Pruning is the tooling's job and only after
  a green run, and a recipe that deletes reports destroys the record of the
  failure you were about to investigate — including the one that is still open.

## Two gates: `enabled` and the recipe

An Auto QA row needs **both** `dogfood.enabled: true` **and** a section whose
recipe carries a `Prove it:` step. One without the other means the row stays
`Manual`. That is how an unfinished recipe degrades safely instead of producing a
green gate that proves nothing — there is no third state in the config and no
lying switch.

## Who writes what

| Artifact | Owner |
|----------|-------|
| `dogfood:` block in the config | `starcrew-setup` — the only skill that writes the config |
| `docs/dogfood.md` | `starcrew-dogfood` (`mode:discover` authors and repairs it; a `mode:run` never edits it to pass) — scaffolded once by `starcrew-setup`, then the project's |
| `.sassywares/.gitignore` | `starcrew-setup`; never removes a line |
| `.sassywares/session/` contents | the project — obtained and written by its own step or hook, never by this skill |
| `reports/` | `starcrew-dogfood`; setup gitignores the default once a run can write there, pruned to `dogfood.keep` by a completed green run. A custom path is the project's to ignore |
| `Mode: Auto` QA rows | `starcrew-plan`, a section name per row |
| Row results | `starcrew-work`, from a passing report — never from an opinion |

## `--check` lint

Structural, never executed:

- `enabled` is `true|false`; `timeout` is a positive integer; `keep` is an
  integer `>= 1`; both paths are relative and stay inside the project.
- `recipe` exists when `enabled` is `true` — absent, it is "created by the first
  `starcrew-dogfood` run", a note rather than drift.
- `recipe` is accepted wherever it points; the one path flagged is the legacy
  `.sassywares/dogfood/recipe.md`, named with the command that moves it in a
  `repo` topology, or with the per-repo split in a `workspace`.
- `reports` is judged only when the key is explicit: in a `repo` topology it
  must be gitignored once `enabled` is `true` or that path exists
  (`git check-ignore`), since a run once committed would be drift nobody
  catches later. With dogfood off and no reports directory it is not yet
  required, and an omitted key is never judged — the limitation above. The same
  check covers `.sassywares/session` whenever that directory exists — a
  committed session is a credential leak, not a heavy history.
- A surface named under `**Out of scope:**` has no section; one under
  `**Uncovered:**` has a section ending `**Prove it:** none`.
- The recipe has at least one `## ` section, every section has a `**Prove it:**`
  line whose value names a step (`step 3`) or is `none`, every numbered step has an
  `**Expect**`, and the file carries no secret-shaped strings. A `Prove it:` that
  is neither is a typo, and a typo reads as a verdict.
- Every `**Capture:**` line names a surface — a page, screen, view, window, or
  output — and never names a capture tool. The lint catches every capture-product
  name (Playwright, Puppeteer, Selenium, Cypress, Appium, WebDriverIO, BrowserStack,
  XCUITest, Maestro, Detox, a `*driver`) anywhere in the value, and rejects a
  generic word (browser, driver, emulator, simulator, headless, devtools, safari,
  chrome, firefox, webkit, MCP) only when it is the whole value — `the browser`
  is drift, `the browser tab strip settings page` is a surface. `none` carries a
  reason (`none — <reason>`), and an absent line is legal, meaning
  capture-when-possible. The lint is structural, and prose carries the rest: it
  never checks whether the harness can actually see the surface.
- `dogfood.*` is a known key block; anything else in it is an unknown key.
- The reports directory is counted per bucket — `reports/` in a `repo` topology,
  `reports/<repo>/` in a workspace, where a run files one directory per repo — and
  a bucket holding more than `keep` run directories is a **note** naming the count
  and the bucket, with the check still exiting 0. A run directory is
  `YYYYMMDD-HHMMSS`, or an older one with a legacy `-<label>` suffix, which
  counts as one run, as *Reports* defines. A bucket under a repo that is
  not dogfooded (`false` or no entry in `recipes:`) is not counted: no run will
  ever prune it, so a note there would be permanent noise with nothing to act on.
  Nothing is deleted here; the prune is the one *Reports* describes, by the next
  completed green run, or by hand.
