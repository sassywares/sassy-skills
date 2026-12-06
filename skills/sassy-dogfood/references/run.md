---
suite: sassy-skills
artifact: reference
generated_by: sassy-dogfood@0.17.4
---

# Mode: run — execute the procedure, return a verdict per section

Read the shared sections in `SKILL.md` first (the recipe artifact, config, no-tooling, and the every-mode rules). This file is the run path only. The recipe format, report layout, and verdict classes are the `sassy-setup` skill's `references/dogfood.md`.

## 1. Resolve the target

Read the `dogfood:` block. If `enabled` is not `true`, stop with one line: reporting is not enabled, and enabling it is `sassy-setup mode:init`.

**Resolve the repos before anything runs.** The config is the root's, so the topology is the root's: in a `workspace`, the same command means the same thing from the workspace root and from inside a repo, and no repo's coverage depends on which directory the shell happens to be standing in — **as long as the config that resolves is the root's**. A nested repo carrying its own `.sassywares/config.yaml` makes that repo's config authoritative (nearest wins), so the topology resolves to `repo` and every other mapped repo disappears; that is a stop before any run, naming the nested file and the rule it breaks: a workspace member carries no config of its own — remove it, or run that repo's dogfooding as its own project. The default covers **every repo whose `dogfood.recipes` entry is a path**; a repo declared `false`, or absent from the map, is not run and is not a failure, and it is not a rollup line. `repo:<name>` narrows the invocation to exactly that repo.

A name that is not a key in the map stops **before any run starts**, in one line naming the repos that have a recipe — never a guess and never a fallback to all. A name that is in `repos:` but declared `false` stops the same way, stating the decision instead of reporting the repo as missing. When no repo has a recipe at all, the same refusal states the empty set. Never invent wording for any of the three:

    repo:<name> is not a repo with a recipe — fe, urs have one.
    repo:<name> is declared false — it is deliberately not dogfooded; change its recipes: entry, or run another repo.
    no repo in this workspace is dogfooded — dogfood.recipes maps none of repos: to a path.

A default invocation with nothing to run is §7's zero-repo stop, not this refusal.

A harness that can only reach one repo runs it with `repo:<name>` — the fan-out is the default, not a requirement — and a narrowed invocation is complete: its report, its verdict, and its rollup stand on their own. In a repo topology `repo:<name>` is accepted only when `<name>` is this repo's own folder name; any other name stops with the refusal above, naming this repo as the only one that has a recipe.

That target set is what "the recipe" means below: load each target repo's recipe at its mapped `docs/dogfood/<repo>.md`, then run §2–§8 once per repo, in the order `repos:` lists them — except the rollup, which §7 prints once for the invocation. Within each recipe, a section the caller names (`section:<name>`) is the target, otherwise every section. A missing recipe is a config fault, not a repo's verdict: it stops the invocation before any run starts, naming the repo and `mode:discover`. A target section with no `Prove it:` step is a `recipe` verdict for **that repo**, never a silent drop and never a stop for the invocation: §2 opens the repo's directory, the report carries one `recipe` row naming the section and the `Prove it:` it lacks, no section of that repo runs, it takes its rollup line as failed, the fan-out continues to the next repo, and the invocation's exit code is non-zero because a repo failed. The row names `mode:discover`.

**Each repo's run executes in that repo's folder, never the caller's.** A workspace keeps the recipe at the root (`docs/dogfood/fe.md`) and the app in `fe/`, so preflight, the bring-up, and every step of a repo's run use that repo's folder as the working directory — `fe/`, never the workspace root and never wherever the shell that invoked the run happened to stand, so the same command that exits 127 from the root passes from `fe/`. The session check reads the `.sassywares/session/` that governs the repo — the workspace root's in a workspace, the repo's own in a repo topology — and entry points, like every step, resolve inside that repo's folder. The summary's `recipe:` line records that repo's `HEAD`; when the repo is not a git checkout, write `no git checkout` there instead of leaving the line unfillable.

Read `dogfood.keep` once, now, with the same default the check reads (`10`). It is the retention cap for this repo, and nothing else in the run reads it.

Read the capture lines once, too: the file-level `**Capture:**` is the default, a section's own line wins for that section, and an **absent** line means capture when the harness can see the surface. `none — <reason>` is the only refusal; a section that says it is never captured, and its reason goes into the report.

## 2. Open one report directory per repo

The invocation owns exactly one directory per repo it runs, however many sections each one runs: `<reports>/<repo>/<run-id>/` in a workspace, `<reports>/<run-id>/` in a repo topology, where the reports root is the only bucket. The path is the run's identity, so which repo a run belonged to is readable before `summary.md` is opened, and two repos may carry the same clock id without meaning the same run.

1. Take the local clock **once** for the invocation as `YYYYMMDD-HHMMSS`. Per bucket, if `<bucket>/<id>/` already exists — or an older legacy directory already carries that clock id as `<id>-<label>` — move the clock forward one second and test again, until the name is **free** — the next free second is taken inside that bucket only, so a taken id never writes into a finished run, a legacy label is never reused, and one repo's busy history never renames another's. A new run never writes a label.
2. Create `<bucket>/<id>/` with `steps/` and `artifacts/`. Both are shared by every section; a file name carries its section (`<section>-<NN>`), so nothing needs a directory per section.
3. Write `summary.md` whose first line is `# Dogfood run <run-id> — <repo>` (in a repo topology the repo is this project), so a pasted report is self-identifying; then `status: running`, `class` blank, the recipe path and that repo's `HEAD` (or `no git checkout`), the start time, and one row per target section whose verdict is `pending`. When §1 found a target section with no `Prove it:`, write the finished report for that repo here instead — `status: failed`, one `recipe` row naming the section and the missing step — and skip the repo's §3–§6; §7 still gives it its rollup line, and a failed run prunes nothing.

Do **not** prune here. The directory just created is the run being written, and retention is the last step of a *completed* run (§7) — a killed run leaves its directory and prunes nothing. The whole reports tree stays gitignored: logs, images, and traces are evidence for this run, never a commit.

## 3. Preflight, then the bring-up

Preflight checks presence only: each env var the recipe **names** (never print a value), a session it refers to — only when it refers to one — actually sitting in the `.sassywares/session/` that governs the repo (§1), and the commands' entry points existing. A missing entry point, a tool not on `PATH`, or an absent env var is `class: env` — write **that repo's** report with a single `setup` row instead of the sections, report it, and carry on to the next repo. No section runs, so no section verdict is invented, and one repo's bring-up failing is that repo's `env` verdict, never a stop for the fan-out.

Then **run the recipe's *Set up once*.** It is the bring-up, not a checklist: install frozen where the project has a lockfile, and continue. That is the only installing a run does — never install something the recipe does not name, never `docker pull`, never mutate the environment to make a step pass.

## 4. Execute section by section — a red section ends only itself

Run the target sections in recipe order. Inside a section, run its numbered steps in order.

Per step: write `steps/<section>-<NN>.log`, capped head-and-tail, with the command and its output, values of every env var the recipe names masked, and the exit code. `Do` is a command *or* an instruction — satisfy it with whatever is available, and judge it only against its `Expect`. The step's own shell mechanics are part of the step: backgrounding a server, redirecting its output, creating the directory a log path lives in. Improvisation is what the recipe does **not** name.

**A broken expectation ends that section, not the run.** Record the failure as that section's verdict, keep everything already written, and move on to the **next** section. The remaining verdicts were already paid for, the sections are independent, and a red `catalog` says nothing about `auth`. Never mark a later section from an earlier one — its own `Prove it:` decides. Resume a failed section at its failed step on the next run, never from the top: the summary's `Next:` line says which.

Capture each step once it has run, pass or fail: take it with whatever the harness has connected right now and write it to `artifacts/<section>-<NN>.png` (a step needing more than one appends a label: `<section>-<NN>-<label>.png`). Never install, configure, or retry through a tool the recipe does not name. A section whose capture is `none` takes no image and carries its reason into the index. If the surface cannot be seen or the capture fails, record `capture: unavailable — <reason>` in that step's index entry and carry on: the step's `Expect` — and only it — decides.

## 5. Take each section's verdict from its prove step

Each section's own `Prove it:` step decides that section: exit 0 is `pass`, non-zero is `failed`. A failure earlier in the section is `failed` regardless. The run's `status` is `pass` only when every section passed; any red section makes the run `failed`. This skill holds no opinion about the work — a check it judged by reading instead of running is not a verdict. **Capture is evidence, never a verdict**: a missing or failed image is recorded and changes nothing, and an image that looks wrong is a human's finding, not a machine one.

**The deadline is yours to hold.** Track wall-clock from the start and stop at `dogfood.timeout`, ending the current section as `failed` with `class: env`, the section as it stands, and no further sections **of that repo**. In a workspace it is each repo's own deadline, never a shared budget across the fan-out: a repo that times out is that repo's verdict and the next repo still starts. A step that can hang states its own bound in its `Expect`; the recipe-wide deadline is the backstop, not a substitute.

## 6. Classify each failed section

| Class | When |
|---|---|
| `env` | The environment cannot produce a verdict: exit 75 or 127, a missing dependency, or **a service nobody in this run controls** being down (a third-party API, a shared backend). Report it, name the dependency, and stop that section. |
| `recipe` | The procedure itself is what failed: a step cannot be followed at all (a script renamed, a URL that no longer exists, a UI that no longer matches), or the recipe names the wrong version, script, or URL. |
| `code` | Everything else. |

The line between the last two is whose text is wrong: the named toolchain is right but absent → `env`; the recipe's own instructions cannot be followed or name the wrong thing → `recipe`. When in doubt, ask: could a person follow this step as written and still be testing the app? If not, it is `recipe`. Each failed section carries the class it earned; the run's `class` is the first failed section's, in recipe order.

## 7. Finalize, prune, report

A preflight or bring-up failure has no step id: it logs to `steps/00-setup.log`, and the single `setup` row §3 wrote carries `—` in its `Capture` cell (not applicable — no step ran).

Write the final `summary.md`: `status`, `class`, one row per section with its verdict, class, failing step and capture index, the `**Artifacts:**` line, and `Next:`. The capture index is the `Capture` column. `**Artifacts:**` lists everything the run wrote — the images plus any trace or report a step wrote, because a trace is evidence too — and none of it is ever linked from a commit, since the reports directory is disposable.

**Then prune — and only then.** Pruning is the last step of a completed run, and only of a **green** one: with `status: pass`, keep that repo's run directories down to `dogfood.keep`; with `status: failed`, leave that repo's whole set alone, because a cap is not a license to delete a red run's evidence in the same breath. A killed run never reaches this step and deletes nothing. Retention is per repo, never per workspace: the cap applies to each `reports/<repo>/` bucket by itself, so a repo never loses a run because a different repo was busy. Per bucket — `reports/` in a repo topology, `reports/<repo>/` per repo in a workspace — run exactly this, with the bucket, the cap, and the id just written. The bucket is the path the run resolved from the config's `dogfood.reports` — absolute, or relative to the config root — never a path relative to the repo folder the steps ran in:

```bash
bucket='<reports in a repo topology; reports/<repo> in a workspace>'; keep='<dogfood.keep>'; current='<run-id just written>'
case "$bucket$keep$current" in *'<'*) echo 'dogfood prune: substitute the placeholders before running this snippet' >&2; exit 1 ;; esac
ids=$(ls -1 "$bucket" | grep -E '^[0-9]{8}-[0-9]{6}(-[A-Za-z0-9][A-Za-z0-9._-]*)?$' | sort || true)
count=$(printf '%s\n' "$ids" | grep -c . || true)
excess=$(( count - keep ))
for id in $ids; do
  (( excess > 0 )) || break
  [[ "$id" == "$current" ]] && continue     # never the run being written
  rm -rf -- "$bucket/$id"
  excess=$(( excess - 1 ))
done
```

Then, **in a workspace, print the rollup** — once for the invocation, after the last repo, on stdout. It is text only: it writes no file, and the invocation creates nothing at the workspace root. One line per repo the invocation ran — including one that stopped at preflight, timed out, or got a `recipe` verdict with no section run — in `repos:` order, then one closing line. Each line quotes the run directory's name exactly as it sits on disk; a legacy labelled id is shown whole, and its 15-character prefix is what orders it:

```text
dogfood rollup — 3 of 5 repos ran: 2 passed, 1 failed
  fe    pass    20260105-120001  5/5 steps
  urs   failed  20260105-120001  3/5 steps  (code at urs-4)
  api   pass    20260105-120001  2/2 steps
dogfood: 2 passed, 1 failed, 2 skipped of 5 repos, 0 over dogfood.keep
```

A line's verdict is that repo's own; `5/5 steps` is how many of its steps passed of how many it executed, and a failed line adds its class and failing step. The denominator is every repo in `repos:`: the header says how many of them ran, the closing line adds the skipped ones, so `ran + skipped` is always the denominator and the two lines reconcile. **Skipped** counts every repo in `repos:` this invocation did not run — `false`, no entry in the map, or narrowed away by `repo:` — and a skipped repo is never a line of its own; use the singular when a count is 1 (`1 of 3 repos ran`, `of 1 repo`, `1 repo`). **`over dogfood.keep`** counts, among the buckets of the repos this invocation ran, how many are still above the cap after that repo's prune — nothing else. A repo the invocation did not run is never measured: its bucket may be over quota and unpruned, and it is `--check` that names it, never this figure. An all-green invocation therefore measures 0 for the repos it ran, and says nothing about the buckets it did not. A repo topology prints no rollup: one repo's summary already says everything the rollup would.

**Zero repos is a stop, not a pass.** In a workspace, when the resolved target set is empty — every entry `false`, none mapped, or no `recipes:` at all — print the rollup with all of `repos:` skipped and one line naming the config that produced it, then exit non-zero: an invocation that ran nothing proved nothing, and `0 passed, 0 failed` is not a clean set.

**Exit code.** `0` only when the invocation ran at least one repo and every repo it ran passed. Non-zero when any repo's run was `failed` — a red section, an `env` preflight, a timeout, or a section with no `Prove it:` that made the repo a `recipe` verdict — or when the invocation stopped before running (a bad `repo:` name, a `false` name, a missing recipe, a workspace still carrying one combined `recipe:`, an empty target set). A skipped repo never affects it. This is where the rule lives: the rollup says which repo, and the exit code says whether the set is clean — never the other way round, and never the last repo's status standing in for the set's.

Then return compactly, **one line per section** — under a `repo:` prefix in a workspace: its verdict, its class when failed, its failing step, the last ~600 characters of that step's log, and the report path — plus, once for the invocation, the run id (in a workspace, each repo's) and the one-line diff you propose for any `recipe` verdict. A section with no images says so on its line. Never paste a whole log to the caller.

## 8. On `recipe`, propose and stop

Show the diff that would make the procedure followable and ask before writing it. Never edit the recipe to turn a red run green: the cheapest way to pass a check must not be to weaken it.

## Rules for this path

| Rule | Requirement |
|------|-------------|
| One directory per run | A repo topology writes one `<reports>/<run-id>/` per invocation; a workspace writes `<reports>/<repo>/<run-id>/` per repo it runs — never a workspace-level report, a merged summary, or a shared run-id directory at the top. Sections are rows and file prefixes, never directories. A taken id takes the next free second in its own bucket; a finished run is never written into, and a legacy `<id>-<label>` directory still carries that id. |
| Fan out, fail per repo | In a workspace every repo with a recipe runs, in `repos:` order, whatever the repo before it did: a red section, an `env` preflight, or a timeout is that repo's verdict and the next repo still starts. The rollup and the exit code carry the result. |
| The rollup is text | One line per repo run and one closing count, printed to stdout. It writes no file and leaves nothing at the workspace root; the per-repo summaries are the durable record, and `sassy-ship` quotes the lines. |
| A red section ends itself | The failing section stops; the invocation continues through the rest, one verdict each. Never fail-fast the whole run, and never infer a later verdict from an earlier one. |
| Retention is a cap, and the last step | Prune only after `summary.md` says `pass`; never the run being written; a red or killed run prunes nothing; and each repo's bucket is capped by itself, never because another repo was busy. |
| The run may not edit the check | A red run never fixes itself by editing the recipe or its expectations. Propose the diff, ask, stop. |
| Env is not code | Exit 75/127, a missing dependency, or an unreachable service is `env`: report and park. Looping on a broken toolchain burns a run for nothing. |
| Resume, don't restart | Re-run a failed section from its failed step; the summary says where. Starting over hides the state that made the failure happen. |
| Capture, don't judge | Capture every step on the happy path and the failing one, into the gitignored `artifacts/`. A refusal or an unavailable surface is written down with its reason and never moves the verdict. |
| No dependency churn | A bring-up never changes a lockfile. Install frozen where the project has one; a broken lockfile is `env`, not something to repair mid-run. |
