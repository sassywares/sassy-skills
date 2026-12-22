---
suite: sassy-skills
artifact: skill
generated_by: sassy-setup@0.19.0
name: sassy-setup
description: >-
  Detect a project's topology and wire it for the Sassy Skills suite: write
  .sassywares/config.yaml, write the AGENTS.md routing block, check for the
  suite's skills and the sassy-agents subagents and install whichever is missing
  in user or project scope, and install the snapshot tooling in a multi-repo
  workspace.
  Use when asked to set up or configure a project, or to check an existing
  setup (`mode:check`).
argument-hint: "[path] [mode:init|check]"
---

# Sassy Setup

**Outcome:** `.sassywares/config.yaml` at the project root matching the tree it describes, the dogfood scaffold when agent QA was asked for, the skills installed in user or project scope and visible to the harness, the five canonical role assets delivered inside `assets/roles/`, the sassy-agents roster installed for the running harness, the routing block in the project's `AGENTS.md`, the snapshot tooling installed in `workspace` mode, and every file setup wrote committed — so the project is wired and the user is good to go in one run. A `check` run produces the same knowledge as a report, and changes nothing except committing setup-owned files that were already dirty.

**Read `references/config.md` first.** It is the schema and the resolution rules; this skill only decides and writes.

**Never a repo by force.** Setup records topology, it does not change it. No `git init`, ever.

**Harness.** Loading another skill, dispatching an agent, and any command you hand the user follow `references/harness.md`; the agent wiring in step 5 of the init path uses its tables.

**The rest of the suite's shared references.** `references/branching.md` is how a run picks a branch and a base — setup records it here, every run reads it there. `references/anchors.md` is the strategy anchor — where it lives, what counts as a conflict, the three outs, the override record, and the `draft` rule; every run that offers an out reads it there. `references/plan-resolution.md` is how a plan path resolves — a directory holding `plan.md`, or a legacy flat file — and every skill that reads or writes a plan resolves it there rather than reimplementing the test. `references/plan-staging.md` owns where new plans and goals are written and when work lands them. `references/tickets.md` is the optional ticket contract — the `tickets` config, the five per-operation overrides, their resolution, and their approval and failure rules; `sassy-ticket` reads it before any ticket operation. On the init path, `references/init.md` points at `references/worktree.md`, `references/dogfood.md`, and `references/workspace.md` when an answer or a topology needs them; a check run needs none of the three.

## Modes

| Mode | Load | It ends with |
|---|---|---|
| `init` (default) | `references/init.md` — steps 1–6, then the shared steps below | a wired, verified, committed project |
| `check` | `references/check.md` — step 7 onward, its own way | a report of drift and scope; no config and no tree written |

The argument names the mode: `mode:init`, `mode:check` (or `--check`, the older spelling). A run with no mode that finds a `.sassywares/config.yaml` walking up is a **check** run — a folder that is already wired is verified, never rebuilt from detection. Read the one reference for that mode **and only that one**; steps 7–9 below are shared and run in both.

A check run never edits the config and never rewrites the tree. Its only possible write is step 8 committing setup-owned files that were already dirty. A fix is an `init` run, where each change is shown and approved first.

## Steps 7–9 — shared by both modes

7. **Verify.** Run `scripts/detect.sh --root <path> --check`. It validates the config against the tree — topology and remotes, `base_map` shape and cycles, `repos` against each nested repo, hooks, artifacts paths, `knowledge`, `pr.*` booleans, `commit.branch`, the `worktrees` block, the removed legacy keys `up`, `down`, and `hooks.worktree` (a named error each), the `dogfood` block, any unknown key, and in `workspace` mode the installed snapshot's version — plus, for a project-scope install, the pin: every suite-skill folder in `.agents/skills` (a name in the suite's roster, `assets/roster` in sassy-setup, not any `sassy-` prefix) hashed against `skills-lock.json`, the lock's coverage both ways, and whether git carries the lock. A user-scope install has no pin here; the check notes the scope it found.

   Every finding carries one of three classes, and they are your own checklist for step 9 — nothing here is relayed: `drift:` (exit 1, blocks step 8) is what that report calls **Broken**, `action:` (exit 0, never blocks — a finding one setup change closes and a wired project is expected to satisfy) is its **Needs your call**, and a note (exit 0, no closing attached, printed as a plain indented line with no prefix) is its **Just so you know**. Step 9 owns the wording a person reads; a class prefix, a flag, and a script path are yours, never theirs. A run with no drift ends on exactly one `verdict:` line, and it is the last line: `verdict: clean — config matches the tree`, or `verdict: N actions, not drift — config matches the tree: <labels>`. Drift prints no verdict line. Every finding is reported on every run; there is no per-project suppression, and a project that declines an action is not failing — the action simply stays visible. A `check:` block left by an older setup is not drift: it is reported as one action naming the deletion and kept byte for byte until its owner removes it. `references/check.md` owns the labels and the class rules.

A passing check can still print an `action: template — …` line: the config matches the tree but is behind the shipped template — blocks, comment layers, or examples it lacks. It is an action, never drift, and it never blocks. Closing it is one setup change that merges the template onto the file, keeping every value the check accepts, comment and all; step 9's offer is plain — "your config is behind the shipped template — want me to bring it up to date?" Drift blocks step 8.

   A missing or stale routing block in `AGENTS.md` is an action of the same kind: the
   suite's block is absent, or its marker version is behind the shipped one, and it
   is reported as an action naming the file — never drift, never a gate, and never a
   reason not to commit. Closing it replaces only the bytes between the markers and
   leaves every byte outside them identical; the two malformed-marker outcomes name
   the hand edit and leave that decision to the person.

   The `worktrees` half checks what a run would read: the switch, that the tooling is installed with the shipped bytes, that no checkout sits inside the working tree, and that none holds a branch `base_map` names as a base.

   The `dogfood` half is structural and never runs the product: `enabled`, `timeout`, and `keep` are in range, the two paths are relative and stay inside the project, an explicit `reports` key is gitignored in a `repo` topology once `enabled` is true or that path exists, `.sassywares/session` is gitignored once it exists, and the recipe has a `**Prove it:**` line per section with an `**Expect**` per step and no secret-shaped string. An omitted `reports` key is not judged even when dogfood is enabled or the default directory exists — a documented limitation, because the check must not invent drift for a path nobody configured; setup adds the default's ignore line instead, and a custom path is the project's to ignore. A recipe that does not exist yet is a note, not drift — unless `enabled` is `true`, which is the one combination that would let a planner write Auto rows against a check nobody has. The recipe lives at `docs/dogfood.md`; one still at `.sassywares/dogfood/recipe.md` is drift while `enabled` is `true` and an action while it is `false`, since the suite never moves a project-owned file itself. In a `repo` topology the finding carries the exact `git mv` that moves it; in a `workspace` it names the per-repo split instead, and a leftover file beside an already-written `recipes:` map is a note, never a stop — `references/dogfood.md` and `references/workspace.md` have the detail. In `workspace` topology the recipe is a map instead — `dogfood.recipes`, keyed by the repo folder `repos:` lists, one `docs/dogfood/<repo>.md` each or `false` for a repo deliberately not dogfooded; a single `recipe:` there is drift naming the split, a key outside `repos:` is drift, and a repo with no entry is one note with exit 0. The map lives in the root's one config, never per repo.

   Then check the skills and the agents exactly as step 5's **Installed** rules say, and note the scope each was found in or what is missing. Step 7 never installs anything: a missing suite or roster is a finding a fresh setup run closes, and it does not block step 8.

8. **Commit what setup owns.** `repo` topology only, and only when step 7 is clean. The file list is exactly what setup wrote or found unwritten:

   `.sassywares/config.yaml`, `.sassywares/README.md`, `docs/dogfood.md` when step 4 created it, `.sassywares/.gitignore` when step 4 created it or, after showing the change and getting a yes, added a missing line to an existing one (never a pre-existing file setup left untouched — a commit stages the whole file, so the ask names it), `AGENTS.md` when step 5 created it or wrote a block into it, the two project scripts step 6 scaffolded at `<home>/worktrees/create` and `<home>/worktrees/remove` (only those two named files — never their directory), `.sassywares/worktree/*` when step 6 installed the tooling, the runner file when the user accepted aliases in it, `.agents/skills/sassy-*` and `skills-lock.json` when the suite is in project scope, the project-scope agent files when step 5 copied them, and a root `.gitignore` when step 5 created one. Named files only — never `git add -A`, never `git add .`. Staging `AGENTS.md` stages the file, never a claim on its other lines: a line already there is not setup's work, and a declined block diff leaves nothing to stage. The reports directory is never in this list: it is gitignored, and nothing setup writes lives there.

   Dispatch `sassy-commit` with that list and `branch:current`. The token is explicit, not this skill's default: wiring is a one-time bootstrap commit, and cutting a branch would leave the project configured but uncommitted until someone ships it. Name the branch it landed on, base branch included.

   **Nothing else** unless the user asks: a plan, a doc, a source file, or anything already dirty in the tree stays uncommitted, because setup's commit is not a place to launder work in progress. A user who says "commit my plan too" widens the list with the file they named — never with a sweep for it. On a `check` run this fires only when something setup owns is dirty: an uncommitted pin, a config edited since the last commit, a scaffold nobody committed. Nothing dirty, nothing to commit.

   - **`workspace`** — nothing to commit: the root is not a repo, and `references/workspace.md` forbids running the snapshot here. Say the root config and the record of which skills it uses travel with the workspace's next snapshot, not with a commit here.
   - **`none`** — nothing to commit, deliberately.

9. **Report.** Say first what was checked: the project path, whether it is one git repo or a folder of repos, and where its glossary, strategy, plans, solutions and handbooks live, naming each path and the config key that sets it. In a workspace, say which nested repos got the routing block in their `AGENTS.md` and which were left alone for not having one. Then give the findings in these three fixed sections, in this order, one bullet per finding:

   **Broken** — what does not work or contradicts the project's own configuration and has to be fixed first. Each bullet says what is wrong, in their files and in their words, and where; it ends with an offer to fix it ("your configured remote `origin` does not exist — want me to correct it?").

   **Needs your call** — what is not broken but needs a decision, one bullet per finding, in their words and about their project: a glossary still at the abandoned `CONCEPTS.md` ("your glossary is still at `CONCEPTS.md`, the old path — want me to move it?"); a strategy still in `draft`, or one with no status at all; an `AGENTS.md` with no routing block, or a block behind the shipped version; a config behind the shipped template ("your config is behind the shipped template — want me to bring it up to date?"); a lock file git does not carry; a hook that can never fire; a configured worktree script that is gone; a dogfood recipe still at `.sassywares/dogfood/recipe.md` ("your dogfood recipe is still at `.sassywares/dogfood/recipe.md`, the old path — want me to move it to `docs/dogfood.md`?"); and a leftover `check:` block from an older setup ("an old `check:` block is still in your config — it no longer does anything, want me to delete it?"). Each bullet ends with an offer to close it, except one that records a decision already made — a repo that keeps no routing block, a file or block its owner means to keep: name it as their choice and do not re-offer it. The check itself writes nothing, ever: when they accept an offer, open a setup run that shows exactly that one change, writes only it, and reports what changed. Never hand them a flag, an option, a mode, or a script path to type.

   **Just so you know** — their own choices and harmless context, one short line each, with no offer and no suggestion: what became of the routing block in `AGENTS.md` — created, appended, refreshed, already current, or left alone after a declined diff — and in a workspace which nested repos were skipped for having no `AGENTS.md` (an `init` run's line; on a check run a missing or stale block is the offer above); where the skills and agents were found (scope and harness); whether agent QA is off, so every check stays a human's, or on, and whether the recipe file the config points at exists yet; whether ticket/issue tracking is configured, and when it is not, that `sassy-ticket` sets it up for the tracker the project already uses — a route, never an offer or a finding, and never a mode or flag for them to type; the two worktree script paths or that none are configured; the commit's branch and hash, or that nothing needed committing; and in a workspace the snapshot and `workspace-git` versions and whether any shortcut commands were added.

   Close with one plain sentence saying what you found and what you left alone. It reconciles against the check's findings only: notes are never counted by the verdict line, so a clean run that printed them does not mean you found nothing, and you must not claim it did — they are the context you name. Where the run printed a verdict line, make the count and names match it exactly — a mismatch means the report is wrong, not the check — and never show that line itself, nor repeat a class word from it. A drift run prints no verdict line: reconcile the **Broken** bullets against the `drift:` lines it did print. Then say what is left over — at most dirt setup deliberately did not commit — and remind the harness's reload step (`/reload` in pi; a new session elsewhere). Nothing else: a clean setup leaves the user good to go.

## Hard rules — every mode

| Rule | Requirement |
|------|-------------|
| No `git init` | Setup never turns a folder into a repo, and never does remote or ref surgery. The step 8 commit is its only git write. |
| Verify before commit | A config that fails `--check` is reported, never committed. |
| Commit only what setup owns | The config, the setup README, `AGENTS.md` when setup created it or wrote its block into it, the two project scripts step 6 scaffolded, the vendored `sassy-*` folders and `skills-lock.json` (project scope), the project-scope agent files, `.sassywares/.gitignore` when setup created it or added a line to it after showing the change, and a root `.gitignore` setup created or extended. Never a file the user wrote or the repo already had, unless they name it; a pre-existing file setup left untouched is never staged. |
| No silent overwrite | An existing config, `docs/dogfood.md` (or a workspace's `docs/dogfood/<repo>.md`), an existing `.sassywares/.gitignore` whose missing line would be added, or an existing `.sassywares/workspace/snapshot` is shown and asked about, never replaced blind. A differing `AGENTS.md` routing block is a diff and a question, never a clobber. |
| Never a rewrite of `AGENTS.md` | Only the bytes between the `<!-- sassywares:skills vN -->` markers are written, replaced, or staged; every other line of the file stays exactly as it was. Include the block only in the file setup created or appended to it, and never touch `CLAUDE.md` or a per-harness agent file. |
| Write boundary | Only `.sassywares/` (the config, the setup README, and the worktree tooling), `docs/dogfood.md` for the dogfood scaffold or `docs/dogfood/<repo>.md` per repo in a workspace (plus the `docs/` folder it needs), the two project scripts step 6 scaffolded at `<home>/worktrees/create` and `<home>/worktrees/remove` (new files only — never the whole `worktrees/` folder), the skills and agent files step 5 installed in the scope the user chose, `skills-lock.json` (project scope), `AGENTS.md` (the file step 5 created, or its marked block appended — every other line of it untouched), `.sassywares/.gitignore` with its three lines (adding only lines that are absent; an existing file is shown and approved first), and at most one root `.gitignore` line that step 5 created. Never `package.json` outside step 6's `worktree:*` and `workspace:*` aliases, never a root `.gitignore` in a workspace. Workspace git helpers land in `.sassywares/workspace/`, never in a project's `bin/`. |
| Install the tooling, never use it | Setup copies `.sassywares/worktree/` and offers the aliases. It never creates a checkout, never runs a script, and never starts or stops the project's stack — that is the project's own `create`/`remove` script's job. |
| Skills come from upstream | Install with `npx skills add`, `-g` for user scope; never hand-copy skill files or maintain the links yourself. |
| Agents come from sassy-agents for now | The canonical role prompts ship inside `assets/roles/` with the skill, but they do not register themselves as native agents. Until setup's native wiring uses the bundle, install only the running harness's sassy-agents folder, as-is: linked by `install.sh` (user scope) or copied verbatim (project scope). Never edit, merge, or overwrite a differing agent file without asking. |
| Never edit the manifest | No dependencies, no `postinstall`, no `skills:*` scripts. Step 6's `worktree:*` and `workspace:*` aliases may be added, and only into a file that already carries named commands: appended or corrected, never removed, nothing else in the file touched, and **never a manifest created to hold them**. A project with no such file gets no aliases and loses nothing — the scripts are run by path. Setup installs the suite; the user or project decides how it updates. |
| Run output and sessions never ship | `.sassywares/.gitignore` holds `/session/`, `/tickets/sessions/`, and `/dogfood/reports/`. Never remove a line, never add anything from those paths to the commit, and never write a credential anywhere else. |
| No secrets in setup's writes | Env var names only, in the config and in the skeleton. A credential never lands in a file setup commits. |
| Version is reported | Setup names the snapshot and `workspace-git` versions it installed; `--check` flags an installed copy older than the skill's. |
| Repair is a setup run | `check` reports drift and never rewrites; closing it is a fresh setup run, where every change is shown and approved first. Template lag and the `AGENTS.md` routing block are no exception: accepting that offer opens a setup run that shows that one change, writes only it, and reports it. |

## What setup is not

Not a migration tool. A project already using another convention keeps its files; setup records where they already are. There is no rename step, and no fallback to `docs/` behind a configured path.

Not an updater. `check` reports a project pin that is stale or edited; it never moves it. Updating the suite is `npx skills update` (`-g` for user scope), which is the user's or project's decision and not setup's.
