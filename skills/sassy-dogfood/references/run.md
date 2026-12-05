---
suite: sassy-skills
artifact: reference
generated_by: sassy-dogfood@0.17.0
---

# Mode: run — execute the procedure, return a verdict per section

Read the shared sections in `SKILL.md` first (the recipe artifact, config, no-tooling, and the every-mode rules). This file is the run path only. The recipe format, report layout, and verdict classes are the `sassy-setup` skill's `references/dogfood.md`.

## 1. Resolve the target

Read the `dogfood:` block. If `enabled` is not `true`, stop with one line: reporting is not enabled, and enabling it is `sassy-setup mode:init`. Load the recipe; a section the caller names (`section:<name>`) is the target, otherwise every section. A missing recipe, or one whose target section has no `Prove it:` step, stops the run and names `mode:discover`. A section whose `**Prove it:**` says `none` is refused with one line and left out of the run — it has no machine verdict by design, so its QA rows are `Manual`, and running it would only manufacture an opinion — while every other target section still runs. Never guess a verdict from a procedure that has none.

Read `dogfood.keep` once, now, with the same default the check reads (`10`). It is the retention cap for this repo, and nothing else in the run reads it.

Read the capture lines once, too: the file-level `**Capture:**` is the default, a section's own line wins for that section, and an **absent** line means capture when the harness can see the surface. `none — <reason>` is the only refusal; a section that says it is never captured, and its reason goes into the report.

## 2. Open the one report directory

The invocation owns exactly one directory, however many sections it runs.

1. Take the local clock as `YYYYMMDD-HHMMSS`. If `<reports>/<id>/` already exists, move the clock forward one second and test again, until the name is **free** — a taken id means the next free second, never writing into a finished run.
2. Create `<reports>/<id>/` with `steps/` and `artifacts/`. Both are shared by every section; a file name carries its section (`<section>-<NN>`), so nothing needs a directory per section.
3. Write `summary.md` with `status: running`, `class` blank, the recipe path with the current commit, the start time, and one row per target section whose verdict is `pending`.

Do **not** prune here. The directory just created is the run being written, and retention is the last step of a *completed* run (§7) — a killed run leaves its directory and prunes nothing. The whole reports directory stays gitignored: logs, images, and traces are evidence for this run, never a commit.

## 3. Preflight, then the bring-up

Preflight checks presence only: each env var the recipe **names** (never print a value), a session it refers to — only when it refers to one — actually sitting in `.sassywares/session/`, and the commands' entry points existing. A missing entry point, a tool not on `PATH`, or an absent env var is `class: env` — write the report with a single `setup` row instead of the sections, report it, and stop. No section runs, so no section verdict is invented.

Then **run the recipe's *Set up once*.** It is the bring-up, not a checklist: install frozen where the project has a lockfile, and continue. That is the only installing a run does — never install something the recipe does not name, never `docker pull`, never mutate the environment to make a step pass.

## 4. Execute section by section — a red section ends only itself

Run the target sections in recipe order. Inside a section, run its numbered steps in order.

Per step: write `steps/<section>-<NN>.log`, capped head-and-tail, with the command and its output, values of every env var the recipe names masked, and the exit code. `Do` is a command *or* an instruction — satisfy it with whatever is available, and judge it only against its `Expect`. The step's own shell mechanics are part of the step: backgrounding a server, redirecting its output, creating the directory a log path lives in. Improvisation is what the recipe does **not** name.

**A broken expectation ends that section, not the run.** Record the failure as that section's verdict, keep everything already written, and move on to the **next** section. The remaining verdicts were already paid for, the sections are independent, and a red `catalog` says nothing about `auth`. Never mark a later section from an earlier one — its own `Prove it:` decides. Resume a failed section at its failed step on the next run, never from the top: the summary's `Next:` line says which.

Capture each step once it has run, pass or fail: take it with whatever the harness has connected right now and write it to `artifacts/<section>-<NN>.png` (a step needing more than one appends a label: `<section>-<NN>-<label>.png`). Never install, configure, or retry through a tool the recipe does not name. A section whose capture is `none` takes no image and carries its reason into the index. If the surface cannot be seen or the capture fails, record `capture: unavailable — <reason>` in that step's index entry and carry on: the step's `Expect` — and only it — decides.

## 5. Take each section's verdict from its prove step

Each section's own `Prove it:` step decides that section: exit 0 is `pass`, non-zero is `failed`. A failure earlier in the section is `failed` regardless. The run's `status` is `pass` only when every section passed; any red section makes the run `failed`. This skill holds no opinion about the work — a check it judged by reading instead of running is not a verdict. **Capture is evidence, never a verdict**: a missing or failed image is recorded and changes nothing, and an image that looks wrong is a human's finding, not a machine one.

**The deadline is yours to hold.** Track wall-clock from the start and stop at `dogfood.timeout`, ending the current section as `failed` with `class: env`, the section as it stands, and no further sections. A step that can hang states its own bound in its `Expect`; the recipe-wide deadline is the backstop, not a substitute.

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

**Then prune — and only then.** Pruning is the last step of a completed run, and only of a **green** one: with `status: pass`, keep this repo's run directories down to `dogfood.keep`; with `status: failed`, leave the whole set alone, because a cap is not a license to delete a red run's evidence in the same breath. A killed run never reaches this step and deletes nothing. Per bucket — `reports/` today, `reports/<repo>/` once a workspace run files per repo — run exactly this, with the bucket, the cap, and the id just written:

```bash
bucket=.sassywares/dogfood/reports; keep='<dogfood.keep>'; current='<run-id just written>'
ids=$(ls -1 "$bucket" | grep -E '^[0-9]{8}-[0-9]{6}$' | sort || true)
count=$(printf '%s\n' "$ids" | grep -c . || true)
excess=$(( count - keep ))
for id in $ids; do
  (( excess > 0 )) || break
  [[ "$id" == "$current" ]] && continue     # never the run being written
  rm -rf -- "$bucket/$id"
  excess=$(( excess - 1 ))
done
```

Then return compactly, **one line per section**: its verdict, its class when failed, its failing step, the last ~600 characters of that step's log, and the report path — plus, once for the invocation, the run id and the one-line diff you propose for any `recipe` verdict. A section with no images says so on its line. Never paste a whole log to the caller.

## 8. On `recipe`, propose and stop

Show the diff that would make the procedure followable and ask before writing it. Never edit the recipe to turn a red run green: the cheapest way to pass a check must not be to weaken it.

## Rules for this path

| Rule | Requirement |
|------|-------------|
| One directory per invocation | One run writes one `<reports>/<run-id>/` holding every section's logs and captures. Sections are rows and file prefixes, never directories. A taken id takes the next free second; a finished run is never written into. |
| A red section ends itself | The failing section stops; the invocation continues through the rest, one verdict each. Never fail-fast the whole run, and never infer a later verdict from an earlier one. |
| Retention is a cap, and the last step | Prune only after `summary.md` says `pass`; never the run being written; a red or killed run prunes nothing. |
| The run may not edit the check | A red run never fixes itself by editing the recipe or its expectations. Propose the diff, ask, stop. |
| Env is not code | Exit 75/127, a missing dependency, or an unreachable service is `env`: report and park. Looping on a broken toolchain burns a run for nothing. |
| Resume, don't restart | Re-run a failed section from its failed step; the summary says where. Starting over hides the state that made the failure happen. |
| Capture, don't judge | Capture every step on the happy path and the failing one, into the gitignored `artifacts/`. A refusal or an unavailable surface is written down with its reason and never moves the verdict. |
| No dependency churn | A bring-up never changes a lockfile. Install frozen where the project has one; a broken lockfile is `env`, not something to repair mid-run. |
