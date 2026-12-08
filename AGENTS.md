# Sassy Skills — Agent Guide

## What this is

This repo is the source of truth for the Sassy Skills suite under `skills/`.

- Local: `~/Documents/Workspace/Sassywares/sassy-skills`
- Remote: `sassywares/sassy-skills`

Consumers install it with `npx skills add sassywares/sassy-skills`, which reads this repo directly — per project (vendored into `.agents/skills/`, pinned in `skills-lock.json`) or globally with `-g` (into `~/.agents/skills/`). README.md's Installation section is the consumer-facing guide; keep it the only place those steps are spelled out.

While editing, this repo's `.pi/settings.json` loads `./skills`, and the maintainer's global symlinks (below) expose the working copy to every project on this machine.

The repo is wired with `sassy-setup`: `.sassywares/config.yaml` sets `commit.branch: new`, `pr.merge: true`, and `worktrees.enabled: true` — every change is cut on its own branch, pushed, opened as a PR, and merged once it is green — and `hooks.pr."*".after_merge: [sassy-skills-closeout]`. One run is observed from the PR head, so a merge cannot be closed out from where the run stands: `sassy-skills-closeout` resolves a checkout of `main`, fast-forwards it, runs the release, this repo's config sync, and the consumer sync there, and disposes a checkout it made. See [Close-out](#close-out).

## Layout

```text
sassy-skills/
├── skills/
│   ├── <skill-name>/
│   │   ├── SKILL.md
│   │   └── references/        # only when conditionally needed
│   └── sassy-setup/
│       ├── assets/          # partial: also workspace/, snapshot, dogfood-recipe.md, sassywares-readme.md
│       │   ├── agents-md.md   # AGENTS.md template and its versioned routing block
│       │   ├── roster         # suite skill names, one per line
│       │   ├── worktree/      # _lib.sh, create, list, remove (suite-owned git)
│       │   └── templates/     # worktrees-create, worktrees-remove (project scaffolds)
│       └── scripts/         # detect.sh: entry point; lib/<mode>.sh: one module per mode
├── .pi/
│   └── settings.json          # dev only: loads ./skills while working here
├── .sassywares/
│   ├── config.yaml            # sassy-setup config (commit.branch: new, hooks.pr after_merge)
│   ├── consumers              # projects that vendor the suite: <path> <branch>
│   ├── last-synced-head       # gitignored: the commit the last consumer sync covered
│   └── README.md              # what the folder is
├── bin/
│   ├── release                # vendored release script (sassywares/sassy-release)
│   └── release-ignore         # paths that never reach consumers
├── .agents/
│   └── skills/
│       └── sassy-skills-closeout/ # the `after_merge` step: release → config → consumers
│           ├── scripts/          # closeout (finds the base checkout), sync (the engine), lock.mjs (lock repin)
│           └── references/       # release, selfcheck, sync — one per step
├── .github/
│   └── workflows/
│       └── publish.yml        # publishes on v* tags
├── AGENTS.md
├── LICENSE
├── docs/
│   ├── concepts.md            # the glossary (artifacts.concepts)
│   ├── plans/
│   └── solutions/
└── package.json               # npm/pi package manifest
```

The npm package is `@sassywares/skills`. `package.json` lists `skills/` under `pi.skills`, and `files` ships `skills/`, `README.md`, and `LICENSE` — nothing else. Never add `.sassywares/` or `.agents/` to `files`.

Keep `.github/workflows/publish.yml` in sync with the one in `sassy-pi-extensions`; it is intentionally near-identical.

## How to run

There is nothing to build or start. Consumers install with `npx skills add sassywares/sassy-skills` (per project) or `npx skills add sassywares/sassy-skills -g` (globally); the full steps live in README.md. On the maintainer machine the working copy is linked into the harness skill folders instead — see [Global symlinks](#global-symlinks-maintainer-machine). Reload your harness after a change (`/reload` in pi, a new session in Claude Code).

## Adding a skill

1. Create `skills/<name>/SKILL.md` through the `sassy-skill` skill (`mode:create`) — it owns the shape, the frontmatter, and the checklist; do not hand-roll one from memory.
2. Use valid frontmatter: `name`, `description`, and optional `argument-hint`.
3. Keep the body lean: outcome → hard rules → workflow → dispatch to one reference per outcome path.
4. Link it globally — see [Global symlinks](#global-symlinks-maintainer-machine).
5. Add its name to `skills/sassy-setup/assets/roster` (one per line, sorted) and a row to the routing block in `skills/sassy-setup/assets/agents-md.md` in the same commit; `tests/sassy-setup-roster.sh` and `publish.yml` fail when the roster differs from `ls skills/`, and the roster test also fails when a roster name has no row in the block.
6. Update README.md (skill list) and `docs/concepts.md` as [Docs upkeep](#docs-upkeep) says, then ship — see [Releasing](#releasing).
7. Reload your harness (`/reload` in pi, a new session in Claude Code).

## Editing or removing

- Edit the files under `skills/`; the global links pick the change up with no reinstall.
- To remove a skill, delete its directory under `skills/` and both of its global links, and remove its line from `skills/sassy-setup/assets/roster` and its row from `skills/sassy-setup/assets/agents-md.md` in the same commit.
- Adding, renaming, or removing a skill updates `skills/sassy-setup/assets/roster` and the block in `skills/sassy-setup/assets/agents-md.md` in the same commit.
- Ship — see [Releasing](#releasing).

## Global symlinks (maintainer machine)

Each `skills/<name>` is symlinked into `~/.agents/skills/<name>` (pi and `.agents`-convention harnesses) and `~/.claude/skills/<name>` (Claude Code), so edits here are live everywhere without a reinstall.

- The loop below is idempotent: rerun it after adding a skill. A removed skill's links dangle until you delete them.
- Do not also run `npx skills add sassywares/sassy-skills -g` on this machine: it installs the published copies into the same paths the links occupy.
- Leave `~/.claude/skills/synced/` alone; Claude Code manages it.
- Claude Code resolves same-name skills as personal > project, so these global links override a project's vendored copy of the same skill. Other harnesses apply their own collision rules.

```bash
R=~/Documents/Workspace/Sassywares/sassy-skills/skills
for d in ~/.agents/skills ~/.claude/skills; do
  mkdir -p "$d"
  for s in "$R"/*/; do n=$(basename "$s"); [ -e "$d/$n" ] || ln -s "$R/$n" "$d/$n"; done
done
```

## Testing

Fifteen scripts, all offline and self-contained; skills are otherwise validated structurally. A change that alters a runnable surface is proven this way before it ships — see [Proving a skill change](#proving-a-skill-change).

- **Roster and pin.** `bash tests/sassy-setup-roster.sh` checks that `skills/sassy-setup/assets/roster` equals `ls skills/` and runs `detect.sh --check` in project scope, user scope (three real Sassywares repos), and with the roster missing; and it damages a copy's `lib/` (a deleted `check.sh`, a truncated `agents-md.sh`) to prove `detect.sh` exits 2 naming the bad module — the discriminator is the exit code, since without the guards `mode_check` would crash on `merged_config` and exit 127 — and only the truncated case also asserts that nothing printed `config matches the tree`. It also builds its locks from `skills/sassy-setup/scripts/hash-skill.mjs` (never a private copy of the hash) and holds golden vectors for both lock eras: a change in the CLI's folder hash must break that test, not silently report every skill as drift. Its dogfood cases own recipe lint, the workspace `recipes:` value shapes, the workspace legacy recipe path in all three states — no map, a map declared with the file left over mid-migration, and dogfood disabled, the mid-migration case also proving the leftover is the one file not linted even when its content would drift — retention in a repo topology, and a labelled run directory being counted.
- **Tickets.** `bash tests/ticket.sh` proves the optional ticket config and its resolver on throwaway projects: no config and a tracker-less config both resolve to `none`; a tracker alone resolves to `generic` for every operation; a project skill prints its name and args verbatim and a script prints its absolute path, with the target never executed; an unknown operation exits `2`, and each unusable override exits `3` naming the key and the no-fallback rule — a suite skill, a missing project skill, and a missing, non-executable, absolute, escaping, spaced, argument-carrying, or symlinked-out script. The same failures are `drift:` in `--check`, as are operations without a tracker, a scalar `tickets:`, an unknown key, and an unknown operation name. It also proves the commented proposal block names both override forms as first-class, that the config reference and README name both forms beside the overrides, that `--sync --write` keeps a valid block instead of replacing it, that the resolver writes nothing, and that `--ticket-op` refuses to combine with `--check`.
- **Ticket configuration.** `bash tests/ticket-config.sh` proves the discoverability route and its writer on a disposable fixture: with no `tickets.tracker`, setup's check prints the `sassy-ticket` setup-route note — no mode or flag shown to the person — exits 0, and still prints it beside a real drift finding, while a configured tracker prints the tracker note and no setup route. The real bundled `ticket-config` script previews without writing, writes only on `--write`, preserves every other key and comment, keeps unnamed operations, replaces one named operation, and removes an unset one; the preview is asserted against the actual write case by case — the same additions, replacements, preserved indentation and inline comments, a no-op reported as no change, and an emptied `operations:` map removed rather than left empty — with every other byte identical. The result passes `detect.sh --check` and resolves through `--ticket-op` to the project skill, the project script, and `generic` for an unoverridden operation. It refuses a suite skill, a missing project skill, an absolute, escaping, spaced, missing, or non-executable script, a comment marker, tab, or line break in an entry, an unknown operation, a malformed `tickets:` block, and operations without a tracker, all before a write. An approved write into an existing block keeps the file's mode, leaves no temporary file, and replays idempotently, and the cases the check also judges are asserted as drift in parallel so the writer and the check cannot disagree. The prose contract is checked as text: the mode is dispatched from the skill body; the reference discovers before asking through one read-only `scout` dispatch or the same bounded inspection inline, names an already-configured tracker for confirmation, inspects the harness and public docs separately, presents only evidence-backed connections, asks permission before one read-only probe and stores the result locally without credentials or ticket contents, never re-probes automatically, resolves conflicting or missing evidence with the user, turns a discovered CLI into a project-owned adapter while never installing an MCP, bounds the scout's inline fallback exception to the calling skill, and retains the addition-only preview and approval; the check, config, and ticket references, README, glossary, and offer keep the route truthful, and the config reference is asserted to name discovery rather than the dropped connection-first question. `--scaffold <dir>` builds a fresh fixture with a `HARNESS.md` for the representative run: the check note, a configured tracker named for confirmation, a scout run and a no-scout inline fallback over the same evidence, the separate harness/public-doc inspection, permission-gated probe cases with an inspection of the appended observation, conflicting and missing evidence with tracker-only approval, an evidenced connection, the addition-only preview and declined write, the approved write and re-check, the CLI-adapter and `sassy-skill` creation exercises, and no tracker offer in an ordinary run; QA points at the scaffold and never at an existing mock repo, and the offline tests do not claim to prove the creation paths.
- **Ticket observation.** `bash tests/ticket-observe.sh` proves the observation store on a disposable git fixture: a missing argument, a non-checkout root, a workspace-shaped root with no checkout, a nested non-root path, a path git does not ignore, a non-plain tracker or harness, an unknown result, a credential-like or ticket-like detail, a quote, a line break, and an unknown command flag are each refused before a write; with `/session/` ignored the real `ticket-observe` appends exactly one timestamped JSON line at `.sassywares/session/tickets/observations.jsonl`, scoped to tracker, harness, and optional account/workspace/tool/detail, leaves `git status` clean, creates the file and session folder mode 600/700, keeps the first line byte for byte on a second append, records canonical spaced harness labels (`Claude Code`, `Hermes Agent`) verbatim, and `--show` prints the history without writing; a symlinked observation file, a dangling symlinked store, or a dangling file is refused with its target untouched; setup's check reports the session store as ignored and the ticket route as a nonblocking note; and the mode reference, ticket contract, README, and this file keep the store local, gitignored, append-only, nonsecret, and never automatically re-probed, with setup's ignore-line claim bounded to a repo topology and a workspace failing closed instead of storing beside it. It never runs a probe or reaches a tracker.
- **Ticket delivery.** `bash tests/ticket-delivery.sh` runs what is runnable in the delivery half on a disposable fixture: the real `detect.sh --ticket-op` resolver selects the project's fake tracker; a `read` returns the id, URL, and optional tracker branch and writes nothing; an unapproved `create` is refused with no invented id; a changed id, a stale scope (diffed against the plan's `**Agreed scope:**` line), and an unreadable ticket each come back as the data a re-read must act on; and branch naming is checked where git and config are the oracle — the fixture's convention yields `feat/ENG-42-sign-in`, `git check-ref-format --branch` accepts it, `detect.sh --branch`'s `pr-base` proves it is not the base, and unsafe names and a `main` tracker branch are shown refused. The plan keys' single writer and named readers, the handoff order, the four-rule precedence, and the PR linking rules (a template's own related section included) are checked as the text they are, not executed, and the script does not claim otherwise. `--scaffold <dir>` builds the fixture with a `HARNESS.md` for the representative harness run: unchanged, changed-scope, changed-id and unreadable re-reads, branch naming, unsafe/base refusal, `reuse`, and the PR's plain ticket link.
- **Ticket closeout.** `bash tests/ticket-closeout.sh` runs the close-out half on a disposable fixture whose origin is its own bare repo: the real `closeout-comment` renders a delivery-scoped dedupe key, marker, and body deterministically, and refuses a missing change line, a non-http link, a non-hex commit, a repo name with a space, a newline, and a change line or link that tries to inject a second closeout marker; a workspace's sorted repo@commit key and multi-repo body render identically in either repo order, and a partial triple, a missing link, or the same delivery twice is refused. The direct-push fixture adds `commit.branch: current`, links the pushed commit's web URL with no PR line, and refuses a bare hash as a blocker. The real `detect.sh --ticket-op` resolver selects the fixture's fake tracker for every operation and stops a missing `comment` override with exit `3` and no fallback. The fake tracker proves the write contract: a repeat of the same delivery is `deduplicated` with the same comment and one log line, a new commit is a new update, a lost result (the write landed, the exit code did not) retries to the existing comment without double-posting, an uncertainty that wrote nothing posts once on retry, and an unconfirmable tracker returns `needs-user-decision` and writes nothing. An unreadable ticket posts nothing and leaves `HEAD` and the pushed branch untouched, then a readable retry posts once. A failed comment leaves `HEAD` and `origin/feat/ENG-42-sign-in` byte-identical and the prepared body still links the PR, so delivery is never undone; an unapproved upload and an unapproved follow-up draft are refused with no invented identity while approved ones return their URLs, a declined follow-up sends no create request and leaves the primary update alone, and an approved one creates its ticket with one create. The ship body's step order, the closeout reference's rules (one update, workspace coverage or honest incomplete, direct-push URL or blocker, no merge claim, no status move, dedupe, uncertain distinct from a known error, prepared retry, follow-up draft), the contract's `dedupe`/`deduplicated`/marker language, and the README and glossary keeping the closeout truthful are checked as the prose they are. `--scaffold <dir>` builds the fixture with a `HARNESS.md` for the representative harness run: one comment linking the delivery with no merge claim, an existing match on re-run, an uncertain write and its dedupe-guarded retry, a failed post with the prepared update, upload approval, a declined and an approved follow-up, an unreadable ticket, direct push, a workspace's single update, and a ticket-less run with no closeout step.
- **Check findings.** `bash tests/check-findings.sh` proves the classification contract on a fixture with its own bare `origin` and the suite vendored and pinned: a clean run ends on one verbatim `verdict:` line and exits 0; the three-finding fixture (a root `CONCEPTS.md`, a `draft` strategy, no routing block) prints exactly three actions and names all three in the verdict, and fixing one clears only its own; a fixture per action label proves each action and its closing — template lag, the untracked lock, a hook that cannot fire, two gone worktree scripts counted as two actions on one label, the legacy dogfood recipe with `enabled: false` in the repo form, the strategy's status reading, and the routing block's `create`, `unterminated`, and `mismatch` outcomes (`append` and `replace` are `tests/agents-md.sh`'s) — while the note fence it does carry (`.claude/skills` unignored, dogfood off, a missing `knowledge.read` path, over-quota reports, the built-in worktree fallback, a root `STRATEGY.md` that is not the configured path) stays notes; a removed `check.accept` block is a nonblocking cleanup action that never drifts, survives `--sync --write` byte for byte in every documented shape — an inline list, a block list, and a header with a trailing comment — with no Check section generated, and leaves no action once deleted, while the same fixture without the key prints no `check.accept` action. The dogfood reports ignore is judged only at an explicit key: dogfood off with no reports directory is silent, an existing directory or `enabled: true` raises the configured path as drift, the ignore line clears it, and an omitted key stays nonblocking even with dogfood enabled and the default directory present (the documented limitation, not a proven setup write). The note-fence cases for a repo deliberately not dogfooded, unwired aliases, and a mid-migration `docs/dogfood.md` stay in `tests/dogfood.sh` and `tests/sassy-setup-roster.sh`.
- **Dogfood.** `bash tests/dogfood.sh` proves the workspace target set and report shape: a map with a path, a `false`, and an unmapped repo is clean, with `false` and the missing entry as notes; the three `repo:` refusals are matched whole in `run.md`, and a stop leaves no report directory; retention is per bucket, so exactly at quota is silent, an over-quota mapped bucket is named, and a `false` or unmapped bucket is neither counted nor pruned; a scalar `recipes:` is drift naming the map shape; a legacy flat `reports/<run-id>/` is still named in a workspace; and the prune snippet read from `run.md` is executed against a mixed bucket, so a labelled legacy run is counted as one and deleted oldest-first. The recipe lint, map-value, workspace legacy-recipe, and repo-topology retention cases stay in the roster test, where they were first built.
- **Identify.** `bash tests/sassy-overview-identify.sh` builds one throwaway fixture per manifest row in `sassy-overview`'s identify table (plus the lockfile, `packageManager`, `requirements.txt`, plain-pubspec, make-vs-just, assignment-line, `wired` walk-up and `.env` precedence cases) and asserts the exact `key<TAB>value<TAB>source` output, the documented exit codes (`0`, `3`, `2`), and that identify writes no file. Each fixture owns exactly one manifest, so deleting a row from the script's table fails the test instead of silently returning `unknown`.
- **Worktree checkout.** `bash tests/worktree-create.sh` builds a throwaway repo with a real `origin` and proves the toolbox contract: `create` puts only the four `WT_*` lines on stdout with narration on stderr, a reused branch stays untracked, `list --env` hands back byte-identical identity and refuses an ambiguous match, `list` classifies `merged`/`unmerged`/`gone`, `remove` guards dirty and unpushed work and leaves the branch, a missing configured script degrades to the built-in with a named warning, legacy lifecycle keys fail `--check` by name, usage errors exit `2`, and a hand-written project pair runs create → stop → delete → dispose in order. A mutation check proves `--no-track` is load-bearing: delete it and the branch inherits its base.
- **Worktree check.** `bash tests/worktree-check.sh` proves a stale worktree set is drift, not a note — the blind spot that let a v8 `.sassywares/worktree/` sit under v13 wrappers while every `--check` said the config matched the tree. A fixture with a lowered `# worktree-version:` header plus two retired files must report the `stale` verdict *and* name the differing files in the same run, which is the assertion that fails if the old exit-before-hashing short-circuit comes back; a set ahead of the shipped one is drift but never borrows the stale wording; an identical set reports the hash match and no drift; and end to end, `detect.sh --check` exits non-zero on a stale set and never prints `config matches the tree`. Stale fixtures are built by editing a copy's header down, never by rolling a project back.
- **Consumer sync.** `bash tests/consumer-sync.sh` builds a throwaway source repo plus consumers with real `git init --bare` origins and proves the sync contract (the engine at `.agents/skills/sassy-skills-closeout/scripts/sync`): a malformed registry line fails by name; a stale roster skill is replaced and a missing one added while a non-roster skill stays byte for byte; only our roster entries are repinned (hashes from `hash-skill.mjs`) and a foreign lock entry keeps its fields; the commit lands on the consumer's `origin/<branch>`; no checkout or scratch branch is left; a stale remote-tracking ref is fetched and the sync lands on the newer head; a push rejected once is retried and succeeds; a push rejected twice keeps one checkout and fails the run; a replay against an unchanged consumer commits nothing and reports `already current`; a dry run writes nothing; a consumer whose `--check` raises an action reads `out of date — action: <label>`, never `clean`; an unreachable consumer is skipped while another syncs; a dry run writes nothing; and a range that did not touch `skills/` touches no consumer.
- **Close-out.** `bash tests/closeout.sh` builds a throwaway copy of this working tree with a bare `origin`, merges a PR on the remote the way `gh pr merge` does, and proves the dispatcher's contract: with `main` checked out nowhere it creates a checkout, tags the first release as it stands, stamps provenance, disposes the checkout, and leaves the run's own checkout on the PR head and at its pre-merge commit; with `main` held by a linked worktree it reuses that checkout and leaves it in place; a dirty holder is a stop that names the checkout and leaves the user's file alone; `--dry-run` names the checkout and the order and moves nothing; a second PR touching `skills/` with a registered consumer bumps the patch version, tags it, and pushes `chore: sync sassy skills to v<version>` to the consumer's origin without touching the consumer's own checkout; and a diverged base is a stop that still disposes the checkout it created. The fixture empties `.sassywares/consumers` before its first commit, so no run can reach a real consumer.
- **Agents block.** `bash tests/agents-md.sh` proves the routing block's contract against the shipped `skills/sassy-setup/assets/agents-md.md`: a project with no `AGENTS.md` gets the full template with no `{{…}}` left and the resolved anchor paths; a project that has one is byte-identical outside the appended block; a second run changes nothing; a stale `<!-- sassywares:skills vN -->` version is replaced between the markers only; and a hand-edited block is surfaced rather than clobbered. The roster test additionally asserts every name in `assets/roster` appears in the block.

- **Plan and revision log.** `bash tests/plan-format.sh` holds the plan's shape to its contract on this repo's real plans and on fixtures that break exactly one rule each: a revision-free plan without `revisions/`, an indexed revision with no log, a numbering gap, an `open` revision carrying a commit, an index that disagrees with the folder, a `supersedes` naming an item no revision defines, a `Withdrawn — R<nn>` with no file, and a `format:` integer. A flat v1 plan must pass untouched — both shapes are a permanent reader contract — and a name that exists as both a file and a directory fails. Its rules are textual on purpose: the artifacts are the contract, not a script.
- **Frontmatter.** Every `skills/*/SKILL.md` starts with `---` frontmatter holding `name` and `description` (`argument-hint` optional). `publish.yml` enforces `name` and `description` and fails the publish without them, so check locally first.
- **Config tooling.** After changing `sassy-setup` or the config schema, run `bash skills/sassy-setup/scripts/detect.sh --root . --check` (config and vendored pin versus reality) and `bash skills/sassy-setup/scripts/detect.sh --root .` (proposed config) and confirm the output matches `references/config.md`.
- **Publish workflow.** `.github/workflows/publish.yml` runs on `v*` tags only: it checks the tag matches `package.json`, validates every `skills/*/SKILL.md`, publishes to npm, and polls the registry packument for the new version.
- Run a changed skill once in a harness to confirm it loads and its gates behave.

## Proving a skill change

Every change to a runnable surface — a script, a skill's workflow or gates, config semantics — is proven before it ships, on a repo built for the purpose and then thrown away. Reading the diff is not proof, and neither is a test that never ran the thing.

- **A fixture, not this repo.** Build a throwaway under `$TMPDIR` that reproduces the *real shape* of the situation — its own bare `origin`, a checkout on a branch that is not the base, a linked worktree holding the base, a consumer that vendors the suite — then run the change against it and assert the outcome rather than the narration. `tests/*.sh` are exactly these fixtures, kept because they are cheap and repeatable; a change that earns a durable assertion adds one.
- **Assume it can reach the network and real data, because it can.** A fixture's `origin` is its own `git init --bare`, its consumers are its own repos, and every `worktrees.dir` points inside it. Empty `.sassywares/consumers` **before the fixture's first commit** — otherwise the first sync can push to a real consumer. Never run a destructive suite script against this repo or against a project that vendors the suite.
- **Throw it away, and check that you did.** `trap 'rm -rf "$TMP"' EXIT`, then confirm nothing survived: `git worktree list` in every real repo the run touched, `ls ~/.sassywares/worktrees`, and the temp dir. A leftover checkout or scratch branch is what makes the *next* run see stale state.
- **Say what ran.** The report names the fixture, the cases, and the result. "It should work" and "the tests pass" with no run behind them are the same non-answer.

## Releasing

Publishing is tag-driven. `publish.yml` validates every `skills/*/SKILL.md`, checks that the tag matches `package.json`, and publishes to npm. Never publish by hand. A release installs nothing on consumers' machines: `npx skills add` reads this repo directly.

Releases go through `sassy-ship` (`commit.branch: new`): the change lands on its own branch, the PR is opened, and once the checks are green `pr.merge: true` merges it. The merge is what runs the close-out from a checkout of `main` ([Close-out](#close-out)): the vendored `bin/release`, then this repo's config sync, then the projects that vendor the suite. Nothing is released from a branch, and `bin/release` refuses: off `main` it pushes the branch and stops, saying the release happens on `main`.

- Patch bumps are automatic: when consumer-facing files changed since the highest `v*` tag on origin, the script bumps the patch version in `package.json`, commits `chore: release v<version>`, pushes `main`, and tags and pushes `v<version>`.
- Provenance is stamped by the script, not by hand: before the push it writes `generated_by: <skill>@<version>` into the skill files it ships — YAML frontmatter in Markdown, a `#` comment (a `//` for JS) in scripts, after any shebang — in its own commit `chore: stamp skill provenance v<version>`, so the tag carries it. A patch bump restamps only the skills that changed since the highest tag; a hand-written version restamps every skill, since that is a deliberate suite-wide release. `skills/<skill>/assets/` is never stamped: those files are rendered into a consumer's project. A skill therefore keeps the version of the release that last changed it. Never edit a stamp by hand, and never treat a missing or `@unknown` one as a failure — legacy, not a refusal.
- A version already above the highest tag (a hand-written minor or major bump, an interrupted run, the first release) is tagged as-is. Bump minor for a new skill or a new required config key: edit `package.json` by hand. A hand-written version must be >= the highest tag on origin, or the script stops.
- A prerelease (`X.Y.Z-beta.1`) is tagged as-is and never auto-bumped: once tagged, later consumer-facing changes make the script stop until the next version is hand-set.
- What counts as consumer-facing is every changed path not listed in `bin/release-ignore`: only `skills/`, `README.md`, `LICENSE`, and `package.json` count. The file replaces the script's defaults, so it repeats them (including `bin/release` and `bin/release-ignore`) and adds `.pi/` and `.gitignore`. `bin/` is not shipped: `package.json` `files` does not list it, and only those two files in it are ignored. `package.json` counts whole: it holds the version, the skill manifest, and the shipped file list. Publishing therefore needs a file change: with none, a hand-written version bump in `package.json` is the only way to release.
- Releases only happen on `main`. A tag pushed from another branch would publish unmerged content to npm.
- Tag only after the version bump is on `main`; the workflow fails when the tag and `package.json` disagree.
- The first publish of a new package may need a manual `npm publish` bootstrap before the workflow can use trusted publishing.
- Recovery (a run that failed between the commit and the tag, or a push that failed): run `bin/release` from a clean `main`. It is idempotent and tags what is already bumped instead of bumping twice.
- If any step fails, report the failure; never continue silently.
- Vendored consumers: `.sassywares/consumers` lists them as `<path> <branch>`. After a merge, `sassy-skills-closeout/scripts/sync` runs only when a commit since `.sassywares/last-synced-head` touched `skills/`; per consumer it fetches `origin/<branch>` first, cuts a checkout with this repo's worktree toolbox from the refreshed ref, mirrors exactly the roster (a roster skill that left the suite is deleted, everything else is untouched), repins those skills in `skills-lock.json`, commits `chore: sync sassy skills to v<version> (<head>)`, pushes without force, and removes the checkout. A rejected push is retried once from a freshly fetched ref before it is reported as blocked and fails the close-out; a second rejection keeps the checkout. A consumer's setup is alert-only: the run reports `detect.sh --check`'s drift or action and never writes into the consumer's `.sassywares/`.
- Never release with a README that describes old behavior — see [Docs upkeep](#docs-upkeep).

## Close-out

`.agents/skills/sassy-skills-closeout` is the single `hooks.pr."*".after_merge` entry, and it exists only because of *where* those three steps have to run. A run observes its merge from the PR head — `sassy-babysit` checks it out, and under `worktrees.enabled` it is a linked worktree where nothing holds `main` at all. Every step after a merge is about the base: `bin/release` tags only on `main` and refuses a detached HEAD, the config sync commits on the base, and the consumer sync reads the base's `.sassywares/`. So the skill is a dispatcher, `scripts/closeout`:

1. **Resolve the base.** `detect.sh --check --head <head>` when the repo carries it (so a `base_map` rung is read as the PR pipeline reads it), then `origin/HEAD`, then `main`. `--base` overrides.
2. **Find one checkout holding it.** A registered worktree on the base, or the primary checkout if it is on the base; otherwise `git worktree add` a temp one under `$TMPDIR`. A holder with a dirty tree is a stop that names the path — never a stash, never a checkout. Then `fetch origin <base>` and `merge --ff-only origin/<base>`: divergence stops the run rather than publishing an unreviewed merge.
3. **Run the three steps there, in order, fail closed.** Release → config sync → consumer sync. Order is the pipeline: the sync's commit subject carries the release's version.
4. **Dispose only what it created.** A checkout it found is left exactly where it was, at the head it fast-forwarded to. A created one is removed on any exit, including a failed step.

What each step does:

- **Release** — `bin/release`, vendored from [sassywares/sassy-release](https://github.com/sassywares/sassy-release); refresh the copy by comparing its `# sassy-release vN` header with the source's `main` (the stamp landed in `v2`).
- **Selfcheck** — `detect.sh --check`, and on the `template` action `--sync --write --no-agents`, committing and pushing only the config it changed. The flag keeps the sync to `.sassywares/config.yaml`, because this repo's `AGENTS.md` deliberately carries no routing block: the check reports that one `action: agents-md` on every run, and it is a nonblocking observation, not a failure; the step only fails on a `drift:` line or a `template` action that survives the merge. `--sync` keeps every valid value the check reports and only adds what the template has and the file lacks. A `drift:` line is a failure, never something the merge papers over.
- **Consumer sync** — `scripts/sync --write`, described under [Releasing](#releasing).

## Docs upkeep

Any change to user-visible behavior, install steps, commands or keys, configuration, environment variables, requirements, or outputs updates `README.md` in the **same commit**. A stale README is a review finding, and a release never goes out with the README describing old behavior.

| Change | README section |
|---|---|
| New, removed, or renamed skill | Skills (the tables), "Why this suite" if modes change, Workflows |
| Changed mode tokens or gates | Why this suite, Gates and controls |
| New or changed config key, default, or hook point | Project config, Extending the pipeline |
| Changed branching or `commit.branch` behaviour | Branching |
| Changed workflow between skills | Workflows (the diagram and its prose) |
| Changed install, update, or removal steps | Installation (and Quick start if the first steps change) |
| Release or maintenance flow | Repository maintenance |

- Update `docs/concepts.md` when a user-facing term is added or renamed.
- Update this file when a rule or an architecture fact changes.
- **Version pins.** The README carries no literal version pins, and the release script never edits the README, so a pin would go stale on every release.

## Conventions

- **Skill shape follows `sassy-skill`.** Every skill written, edited, restructured, or reviewed here goes through that skill's rules, not by eye: outcome paths that end differently get their own `references/<path>.md` with a body dispatch table naming exactly one per run, shared surfaces stay in the body, gate-only modes stay in the body too, and suite-wide facts stay in `sassy-setup`'s references. Run its self-check checklist before shipping; `sassy-skill mode:verify` is the gate for an existing skill.
- **Lean first.** Skills are indexes and workflows, not documentation dumps. Move only conditionally read detail into `references/`.
- **Model invocation.** No suite skill sets `disable-model-invocation`; the model may invoke any of them. Skills that write, commit, push, or open anything keep their own gates (e.g. `sassy-ship`'s `mode:manual`).
- **Config is permission.** A switch such as `worktrees.enabled` says a run *may* do something; it never makes it automatic. The skill asks, and the safe default stands until the user says yes.
- **Lifecycle is the project's.** The suite ships git mechanics only. Preparing and disposing a checkout lives in the project's `worktrees.create`/`worktrees.remove` scripts, scaffolded once and never rewritten; no suite config key names a stack command.
- **Handing off is the user's.** No skill in the plan → work → ship pipeline writes or suggests a handoff; `sassy-work` ends at its report, and `sassy-handoff` runs only when the user asks. `sassy-debug` may offer it at the fix gate, where picking it is the user's choice.
- **The ledger is a directory.** `sassy-plan` and `sassy-goal mode:write` open the plan or `goal.md` at its final path as `status: draft` before the second settled branch, and append each section as its branch closes — never batch to the end, never rewrite the file. The draft is what survives a compaction; the confirmed read-back is the only thing that flips it to `active`, and an executor refuses a `draft` outright. `sassy-ship` is the only writer of a plan's `done`. `sassy-docs mode:review` is the end-of-run check, never the writer.
- **Feedback is a revision, never an edit.** Every turn after the read-back opens one `revisions/R<nn>-<slug>.md` with the user's words verbatim. `plan.md` is what the plan says now; the revision is what it used to say. A body line changes only through a revision that quotes the text it replaces, and a sealed revision is never reopened — a later change to the thing is a new file with `supersedes:`. Nothing is ever deleted, and no phase is dropped without staying readable as `Withdrawn — R<nn>`.
- **Source of truth.** Do not store skill content outside this repo.
- **Frontmatter ownership.** Every plan or goal key needs a named writer and a named reader (never restating in a key what a table column already owns), and because a filename is identity — `<type>-<slug>` for a plan or goal, `NN-<slug>` for a slice — dates live in `created`/`updated`, not in the name.
- **No secrets.** Never put credentials, tokens, or private keys in a skill.
- **`detect.sh` is an entry point, one module per mode.** `skills/sassy-setup/scripts/detect.sh` holds only the help header, the argument parse, the guards, the bootstrap, the `load` list, and the dispatch; each mode lives in `skills/sassy-setup/scripts/lib/<mode>.sh` (`check`, `branch`, `sync`, `worktree`, `ticket`), and what those modes share lives in `common`, `yaml`, `agents-md`, and `proposal` — `emit_proposal` is also the fall-through default mode when no flag is given. Never set or unset a shell option in a lib — `detect.sh` is the only file that sets `set -euo pipefail` — and guard every `source`, so a half-copied skill exits 2 naming the missing module instead of failing with `command not found`.
- **Distribution.** The repo is the distribution: `npx skills add` reads it, so a push to `main` is installable immediately, per project or globally. The npm package is a secondary channel that mirrors it for package-installing harnesses and still needs a version bump.
- **Reference skills by name, never by path.** A consumer's copy may live in a project `.agents/skills/`, the global `~/.agents/skills/`, `node_modules/`, or wherever a harness installs packages.
- **The suite stays project-agnostic.** Nothing Sassywares-specific (release tooling, the `sassy-skills-closeout` skill) goes into `skills/`; it lives in `bin/`, `.sassywares/` and `.agents/` here, and none ships.

## Knowledge store

- Vocabulary and naming: [`docs/concepts.md`](docs/concepts.md).
- Consumer-facing guide: [`README.md`](README.md).
- Durable learnings: `docs/solutions/`, created on the first write (`knowledge.read` also searches `docs/concepts.md` and `README.md`).
