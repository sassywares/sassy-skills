---
suite: sassy-skills
artifact: reference
generated_by: sassy-setup@0.18.1
---

# Mode: init — detect, ask, write, wire

Read the shared sections in `SKILL.md` first (config-first, never-a-repo, harness, the modes, and steps 7–9). This file is steps 1–6. When step 6 is done, return to `SKILL.md` for steps 7–9: verify, commit, report.

## 1. Resolve the start

The path argument, else the working directory. `init` is the default mode; the mode rules live in `SKILL.md`.

## 2. Detect

Run `scripts/detect.sh --root <path>`. It prints a proposed config: topology (`repo`, `workspace`, `none`), the remote name, a probed base branch, and nested repos with their bases.

**A config that already exists is the proposal.** When `.sassywares/config.yaml` is found — an explicit `init` on a project that is already wired — the detector's output is only the starting point: take every value it **probes** (`git.repo`, `base_map`'s `"*"`, `repos`), and take every value it **emits as a default** from the existing file instead — the other `base_map` rungs, `hooks.*`, `worktrees.*`, `dogfood.*`, `pr.*`, `commit.branch`, `knowledge.*`, `artifacts.*`, and `tickets.*`. A default is not an answer: writing the blank slate here would retarget `"*"` away from the integration branch the project actually uses, delete its hooks, and drop a configured tracker and its per-operation overrides. Present the result as a **diff against the file, key by key**, and ask before writing.

## 3. Ask only what detection cannot answer

Never re-ask what the tree already said.

- **`workspace`** — one folder of related repos treated as one project. Ask whether that is what this folder is, and whether to create a **private** GitHub repo for the shared setup or connect an existing one. Creating it needs an explicit yes and a named slug first.
- **`none`** — confirm the intent: this folder is deliberately outside git, so commits, PRs, and PR watching refuse here.
- **Artifacts** — offer the paths found for the glossary (`artifacts.concepts`), the strategy (`artifacts.strategy`), plans, solutions, and handbooks; take overrides.
- **Strategy** — offer to write it in this same run. Say what the file is for: the one document that says what the product is for, who it is for, and what it refuses, read wherever direction is decided and written only by `sassy-strategy`. Yes means run `sassy-strategy` now, in its own run; no means hand over `/sassy-strategy` and say the project is wired either way. **Never author a word of the interview yourself** — the model, the questions, the six sections, and the `draft`→`active` read-back are `sassy-strategy`'s alone. See the `sassy-setup` skill's [`anchors.md`](anchors.md) for where the file lives and why an absent one is not a failure.
- **Knowledge** — `knowledge.read` defaults to the solutions folder plus the glossary. Ask whether there are extra folders agents should read (hand-written notes, `docs/adr/`).
- **Base map** — detection proposes `"*"` from the remote's default branch. Ask where ordinary work branches from, and whether the default branch itself releases to another branch (a `staging: main` rung). Never write `main` as a guess. In `workspace` mode, show the `repos` map and get a yes on every row — a probed base is only the remote's default.
- **`commit.branch`** — ask: every change lands on its own branch with a PR, or does it commit straight to the branch ordinary work branches from — `base_map`'s `"*"`, the probed remote default, which is exactly what `current` would push to? `new` (the default) cuts a branch before the first change and never commits on a base branch. `current` commits where you are and pushes there, with no PR: `pr.*` and `hooks.pr` are then ignored and `hooks.push` runs, and a later automatic `sassy-ship` run will push to that base with no approval step.
- **`pr.*`** — ask what should happen to a PR once it is open: watch it and fix failures until it is green (`babysit: true`), merge it automatically when it is (`merge: false` by default — say plainly that `true` lets every green PR merge itself), and delete its branch afterwards (`delete_branch: false`).
- **Hooks** — offer, do not impose. Ask whether the project wants a step of its own at any of these moments: before a checkout is created, after one is created, before a PR merges, or after a merge — the four points `hooks.pr.<branch>.<point>` (`before_create`, `after_create`, `before_merge`, `after_merge`) — or after a push (`hooks.push.<branch>.after_push`, only when changes are committed where they are). Each of those is keyed by the branch its own step watches — a PR's head branch, never the one it targets — so ask which branch applies and write `"*"` for all — under `hooks:`, `pr: { "*": { before_create: [] } }`. Entries may carry arguments (`<skill> <args…>`), and a hook skill's arguments are its own vocabulary. Also offer goal hooks — `hooks.goal.<goal-folder>.before_slice` before each slice and `hooks.goal.<goal-folder>.after_close` once a goal closes, keyed by the goal folder's full name, `<type>-<slug>`, staged or landed — as base refreshes, environment preparation, and boundary announcements that never touch the goal itself and leave every base level with its remote. Leave them `[]` when there is nothing to add. **Never write a hook skill yourself** — hooks are project skills, and copying one of ours into that role is the fork this mechanism exists to prevent.
- **Worktrees** — ask whether the project wants parallel work in this repo: a checkout per branch, each with its own derived namespace, so two runs never fight over one working tree. Say plainly what it costs and what it needs. `false` — the run works here, which is today's behaviour. `true` — a run may *offer* a checkout and takes one only on your yes, or outright when the run carries a `worktree:on` token, and `sassy-worktree` gains `create`, `list`, and `remove`. It needs `commit.branch: new`: under `current` nothing ever cuts a branch, so the switch would do nothing — say so and leave it `false` rather than writing a setting that cannot fire. In `workspace` or `none` topology, say it is not available and write `false`. Read `references/worktree.md`. **Ask what a checkout will need for this project** and carry each confirmed need into step 6's interview, which owns the pattern menu and writes it as a labelled comment in the project's own scripts. Never a hook skill, and never a body setup writes.
- **Dogfood** — ask whether a run should be able to prove a change works in the running product with a stored procedure, so a plan can mark a check automatic instead of leaving it to a person. Say plainly what each answer means. `false` — every check stays a human's, which is today's behavior. `true` — a plan may mark a check automatic, but only for a part of the procedure that carries a proven `Prove it:` step, so the switch alone never proves anything. Write the answer explicitly either way; never leave it to inference. On yes, scaffold per step 4 — **in a workspace, ask which repos come first**: a workspace dogfoods some repos, never all of them, so `dogfood.recipes` gets an entry per repo the user picks, pointing at that repo's `docs/dogfood/<repo>.md`, and no entry for the rest. Then offer to have `sassy-dogfood` write the first procedure before this run ends: yes means load `sassy-dogfood` now and ask it to write the procedure (it is the only step that knows how to bring this app up), no means say the file stays a skeleton until someone asks `sassy-dogfood` to write it. Read `references/dogfood.md` and **never** write a command into the block or author the procedure yourself: the recipe is the project's, and its first real content comes from a run where `sassy-dogfood` writes it.
## 4. Write the config

Build the file from the proposal plus the answers. It is written **fully commented**: every key keeps a description and its allowed values, exactly as the detector emits them. Never strip those comments to save lines — for a teammate opening the file, the comments are the documentation. If a config already exists, show what changes and ask before writing — never silently overwrite. Keep every key; an unset key falls back to its documented default, so a short file is legal when nothing deviates.

**`.sassywares/.gitignore` is ensured in `repo` topology on every setup run, whatever the agent-QA answer.** It carries three lines — `/session/`, `/tickets/sessions/`, and `/dogfood/reports/` — because these are fixed suite-owned paths, and a project that turns dogfood on later should already have the ignore line instead of starting with drift. The check only requires an explicit reports line once a run could write there — `dogfood.enabled: true`, or that path exists — and an omitted reports key is not judged, so a project that answered no is still clean without it; setup adds the line anyway because it owns the file and the line must be there before the first run can create output. **Adding is idempotent:** add only a line that is absent, and leave a file that already carries all three byte-for-byte, so a second setup run changes nothing. **An existing `.sassywares/.gitignore` is shown with the lines that would be added and asked about before writing** — never silently extended, and a no leaves it exactly as it was. Only the default `/dogfood/reports/` is written: a custom `dogfood.reports` path is the project's to ignore, and setup neither guesses it nor rewrites its own line to match. `workspace` and `none` topology get no such file, and in a `workspace` the project's root `.gitignore` is never touched. Step 8 commits the file when this step created it or, after the yes, added a line; a pre-existing file left untouched is never staged, and because a commit stages the whole file, the ask names it.

**The dogfood scaffold, only when the answer was yes.** Write `docs/dogfood.md` — the project's recipe — from `assets/dogfood-recipe.md`: the asset verbatim, with the header's `<version>` and `<YYYY-MM-DD>` replaced as [`scaffold-header.md`](scaffold-header.md) says, creating `docs/` when it does not exist. **No recipe file ever lands under `.sassywares/`**: the recipe is the project's document and that folder is suite-owned, so `.sassywares/dogfood/` holds `reports/` only, written by the first run (and `session/` once something needs one), never a file setup wrote. **In a `workspace` the same skeleton goes to `docs/dogfood/<repo>.md`, one per repo the user picked in step 3.** Write the `recipes:` map for exactly those repos, one entry each, pointing at the file just written; a repo the user declined is simply left out, and `false` is written only when they say the repo is deliberately off. A repo that already has its file is not overwritten either: say it is there and leave it, and keep its entry.

Never overwrite an existing `docs/dogfood.md`, and never a recipe already sitting at `.sassywares/dogfood/recipe.md` — show it and ask, naming `docs/dogfood.md` as where it belongs now. The skeleton is deliberately incomplete: it carries the shape and the rules and fills in nothing, because `sassy-dogfood mode:discover` writes the procedure from what actually worked. Say so in the report — `enabled: true` is a permission, not a promise that a check exists.

**The worktree keys and scripts are written in step 6**, once the pair exists. Nothing here writes them.

## 5. Wire the skills and the agents

Both install the same way: report the scope if the pieces are present, otherwise ask once where to install, recommending user scope.

- **Skills.** The suite comes from upstream with the open `skills` CLI. Never copy skill files in by hand, never add the suite as a dependency.

  **Installed** means the `sassy-*` skills exist in the project scope (`.agents/skills/sassy-*`, pinned in `skills-lock.json`) or the user scope (`~/.agents/skills/`, plus `~/.claude/skills/` for Claude Code).

  - **User scope** — every project on this machine, nothing committed, updated with `npx skills update -g`. Run `npx -y skills add sassywares/sassy-skills -g -y`, which writes `~/.agents/skills/sassy-*`, the `~/.claude/skills/sassy-*` links, and `~/.agents/.skill-lock.json`.
  - **Project scope** — only this project, pinned with it. Run `npx -y skills add sassywares/sassy-skills -y`, which writes `.agents/skills/sassy-*` (real files), per-agent links such as `.claude/skills/sassy-*`, and `skills-lock.json`. The vendored folders and the lock are the pin and join step 8's commit list, so a clone needs no network. Ignore `.claude/skills` only — it is a link created at install time. Create `.gitignore` only when there is none, and in `workspace` topology never touch the project's root `.gitignore` at all.

  A project that wants its own pin on a machine that already has the user-scope suite can install in project scope too — say that Claude Code prefers the user-scope copy, so the project's pin does not decide what Claude Code runs there.

  **Do not wire updates.** How and when the suite is refreshed is the user's or the project's decision, not setup's: no `skills:*` scripts, no `postinstall` edit. Mention the update command for the chosen scope and stop there. Note for yourself that `npx skills check` is an alias of `update` — it is not a validator, and running it here would silently move the pin.

- **Write `.sassywares/README.md`** from `assets/sassywares-readme.md` when absent. Never overwrite it — it may carry project notes.
- **Write the routing block into `AGENTS.md`.** It is the shipped `assets/agents-md.md`, written through `detect.sh --sync --write`, which renders the block's five `{{artifacts.*}}` placeholders — `strategy`, `concepts`, `plans`, `solutions`, `handbooks` — from the config step 4 wrote, never from the defaults the asset happens to carry. The file's own state picks the shape: no `AGENTS.md` means the whole template, and an `AGENTS.md` that already exists means the marked block alone — `<!-- sassywares:skills v1 -->` … — appended after its last line. The anchors are named whether or not they exist yet: the strategy route always appears, with `sassy-strategy` named as the command that writes one, because a route to a file that is not there yet is better than an agent that never learns the file exists. It is idempotent: an identical block is left alone and reported as already current. **Any difference is a diff and a question** — an older marker version, a hand-edited row, a block that no longer matches the config — run the sync without `--write` to see the action, show the diff, and write only on a yes; a no leaves every byte as it was, and any config fix then goes through `detect.sh --sync --write --no-agents`, which leaves the block untouched until the user asks for it. Only the bytes between the markers are ever written: the file's own lines are never rewritten, and `CLAUDE.md` and any per-harness agent file are never touched. In `workspace` topology the block goes to the root always and to a nested repo only where one already exists — read `references/workspace.md`; in `none` it lands at the root and is committed by nothing, by design.
- **Agents.** The skills dispatch five subagents by name — `scout`, `worker`, `reviewer`, `simplifier`, `validator` — from [`sassy-agents`](https://github.com/sassywares/sassy-agents), which keeps one folder per harness. Use the row for the harness you are running in:

  | Harness | sassy-agents folder | User scope | Project scope |
  |---|---|---|---|
  | pi | `pi/` | `~/.pi/agent/agents/` | `.pi/agents/` |
  | Claude Code | `claude/` | `~/.claude/agents/` | `.claude/agents/` |
  | Hermes Agent | `hermes/` | `~/.hermes/agents/` | — (user scope only) |

  A harness with no row has no folder in sassy-agents: say so, skip the agents, and name it in the report. Never translate another harness's folder by hand. Hermes Agent has no project-scope agent directory, so its row has none: install user scope, or set `HERMES_AGENTS_DIR` when the roster lives somewhere else.

  **Installed** means all five `<name>.md` files exist in the user scope or the project scope — user scope alone where the harness has no project scope.

  - **User scope** — every project on this machine, updated by `git pull`. Reuse the user's sassy-agents checkout if they have one; otherwise ask where to clone it (`git clone https://github.com/sassywares/sassy-agents.git <dir>`). Then run `<dir>/scripts/install.sh <folder>`, which symlinks the folder into the user scope and never overwrites a differing file.
  - **Project scope** — only this project, pinned with it. Shallow-clone into its own `mktemp -d` under `/tmp/sassywares/scratch/` (two runs share that folder now, per `references/harness.md`), copy `<folder>/*.md` into the project scope directory, delete the clone. Never overwrite an existing agent file that differs: show it and ask. The copies join step 8's commit list. A harness with no project scope (Hermes Agent) gets no project install: user scope or nothing, said plainly in the report.

- **Tell the user the harness's reload step** — `/reload` in pi, a new session in Claude Code and Hermes Agent. A harness that has not rescanned does not see new or changed skills and agents.

## 6. Install the git tooling

Two independent sets, each only when its answer was yes.

- **Worktrees, `repo` topology and `worktrees.enabled: true`.** Three jobs in order: the toolbox, the project's pair, and the keys that point at the pair.

  **Probe `<home>`.** Take the first existing of `scripts/`, `bin/`, `tool/`, `tools/`; with none, use `tool/` for a dart/flutter stack and `scripts/` otherwise (`sassy-overview`'s `stack` breaks that tie — it is a tiebreak, not a new question). Show the choice and ask the user to confirm it: first match wins, and a wrong default is one edit.

  **Install the toolbox.** Copy every file in `assets/worktree/` flat into `.sassywares/worktree/` and make the three scripts executable. **That is the install.** They are run by path, so do not require a command runner and do not create or extend one to hold aliases: a `package.json` written into a Go, Python, or Dart project so three aliases have a home is a file the project did not ask for. When a file that already carries named commands exists (`package.json` `scripts`, `deno.json` `tasks`, `composer.json` `scripts`, a make/just target), **offer** the `worktree:<script>` aliases per `references/workspace.md`'s merge rules — append-only, proven to parse with that file's own tool, `git diff` added-lines only, restored from `HEAD` if not. Declining is a complete install. Name the scripts' path in the report either way — no version header: `--check` hashes the installed files against the copy this skill ships, not a version line. **Overwrite them without asking** when they already exist — the set is suite-owned and read-only, so a differing byte is drift for a re-run to replace, not a project edit to preserve. Read `references/worktree.md`.

  **Scaffold the project's pair — new files only.** Copy `assets/templates/worktrees-create` and `assets/templates/worktrees-remove` to `<home>/worktrees/create` and `<home>/worktrees/remove`, make both executable, and replace the header's `<version>` and `<YYYY-MM-DD>` with the write-time release and today's date, resolved as [`scaffold-header.md`](scaffold-header.md) says. An existing file is **never** overwritten, and a file the project deleted stays deleted: setting the keys again is the user's call, not a re-run's. The templates take exactly the toolbox's arguments and, untouched, behave exactly like calling the toolbox directly.

  **Interview, then write inert stubs.** Ask what this project needs per worktree, and offer the patterns the overview/identify facts make plausible: a preview deployment, a per-worktree database, a compose namespace, a device or simulator, a derived `.env`. For each confirmed need, write one labelled comment in the right slot of the pair — pre-cut preparation in `create`'s before-the-checkout slot, post-cut preparation in its after-the-checkout slot, stopping in `remove`'s stop slot, disposal in its dispose slot. **A comment, never working code**: setup cannot verify a command it invents, so the body stays the suite call. Name the need specifically enough to act on ("drop the postgres database `$WT_NAMESPACE` created in create"), and change nothing else.

  **Write the keys.** Set `worktrees.create: <home>/worktrees/create` and `worktrees.remove: <home>/worktrees/remove`, single paths relative to the project root — the folder holding `.sassywares/` — with no arguments.

  Do not create a worktree, do not run either script, and do not start or stop anything: installing and scaffolding are the whole job, and the first `create` belongs to the user — a run asks, or takes one on `worktree:on`.

  **Legacy keys, on request only.** `up:`, `down:`, and `hooks.worktree` were removed with the old lifecycle, and `--check` hard-errors on each with the exact edit. A `check:` block from the old `check.accept` key is removed too but is only a nonblocking action, never an error. Never migrate on your own: a `mode:init` run the user asks for performs it — show the exact deletion and get an explicit yes, then delete those keys and the `check:` block, write the two new paths, and scaffold the pair as above.
- **Workspace, `workspace` topology only.** The snapshot plus the `branches` / `pull` / `checkout-bases` git helpers, run by path. Aliases are an offer into a command file the root already has — never a `package.json` created for them. Read `references/workspace.md` and follow it.

Then return to `SKILL.md` for steps 7–9.

## Rules for this path

| Rule | Requirement |
|------|-------------|
| Detect, don't guess | An unknown base branch stays unknown and gets asked about. A probed value is reported as probed. |
| A re-apply is a diff | On a project that already has a config, every key the detector only *defaults* keeps its value from that file. Changing one needs the user to say so — never a detector default, and never a silent deletion. |
| Approval to create a remote | Creating the mirror repo needs an explicit yes and a named slug first. |
| Comments are part of the file | Every key keeps its description and allowed values. A stripped config is an incomplete config. |
| Hooks are named, not written | Setup records hook skill names. Creating those skills is the project's work. |
| The block is never a rewrite | `AGENTS.md` gets the marked block and nothing else. An existing file's own lines are never touched, a differing block is shown as a diff and asked about, and `CLAUDE.md` is never written. |
| Dogfood is a pointer | The block names a recipe, a reports path, a timeout, how many runs to keep, and whether Auto rows are allowed — never a command and never a tool: a copied command duplicates the manifest and cannot express step order. A `workspace` names one recipe per repo instead, keyed by `repos:`, in the root's one config. |
| The strategy is offered, never authored | Setup names `sassy-strategy` and offers the interview. Every question, section, and status flip belongs to that skill's own run: a setup run that drafts a line has written an anchor nobody grilled. |
| The recipe is the project's | Setup scaffolds the skeleton and stops. Authoring or "fixing" a procedure is `sassy-dogfood mode:discover`'s job, and a run may never edit the recipe to make its own failure pass. |
| Worktrees need `new` | `worktrees.enabled: true` with `commit.branch: current` is refused, not written: nothing cuts a branch there, so the switch could never fire. |
| Stubs are inert | The interview writes labelled comments in the scaffolding slots, never executable code: an untouched pair behaves exactly like the git-only baseline. |
