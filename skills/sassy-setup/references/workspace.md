---
suite: sassy-skills
artifact: reference
generated_by: sassy-setup@0.19.14
---

# Workspace install

Read this only when the topology is `workspace`. Everything setup installs
lives under one directory:

```text
.sassywares/
├── config.yaml
└── workspace/
    ├── snapshot        sync + commit + push the glue (tracked)
    ├── branches        current branch per repo (tracked)
    ├── pull            fetch + fast-forward per repo (tracked)
    ├── checkout-bases  put each repo on its base (tracked)
    ├── _lib.sh         shared helpers; reads `repos:` (tracked)
    ├── worktree/       optional selective-workspace toolbox (tracked)
    │   ├── _lib.sh     identity, manifest, verification, lock/journal helpers
    │   ├── create      create or verified-resume one selective workspace
    │   ├── list        read-only list and --env identity
    │   ├── resume      verify identity and print WW_*/WT_* values
    │   ├── expand      preview/apply in-place promotion or added working repos
    │   ├── reconcile   baseline preview/apply for approved copied root files
    │   ├── deliver     record a working repo's verified delivery outcome
    │   ├── remove      guarded group preflight/removal and final auto-prune
    │   ├── start       fail-closed built-in; defers to project-owned runtime
    │   └── stop        fail-closed built-in; defers to project-owned runtime
    ├── .gitignore      exclude patterns for the sync (tracked)
    └── mirror/         the side clone (untracked, self-excluded)
```

## Install

- **Snapshot.** Copy `assets/snapshot` to `.sassywares/workspace/snapshot` and
  make it executable. **If a `snapshot` file is already there, say so and ask** —
  it may carry hand edits. Report the version you installed
  (`snapshot --version`) so a later `--check` can catch a stale copy.
- **Git helpers.** Copy every file in `assets/workspace/` flat into
  `.sassywares/workspace/` and make the three scripts executable. Report
  `_lib.sh`'s `workspace-git-version` (or `branches --version`) the same way.
  **Ask before overwriting any of them when they already exist** — from the first
  install on they are the project's files, and extending them is expected.
- **Aliases.** Optional, and only into a command file the project already has.
  The scripts work by path without them. See below.
- **Excludes.** Write `.sassywares/workspace/.gitignore` for excluded paths
  (vendored trees, generated dirs, `.run/`). One pattern per line, `.gitignore`
  style. Skip it when there is nothing to exclude; the sync works without it. The
  mirror needs no line — the script excludes it itself.
- Do **not** add a `.gitignore` at the project root, and do not modify one that
  exists. A workspace's only ignore file is the one in `workspace/`.
- **Snapshot refuses a managed root.** The snapshot carries `# snapshot-version: 3`
  and exits non-zero when `.sassywares/workspace-worktree/identity` exists in its
  root, saying to snapshot from the primary workspace after reconciliation. Its
  mirror walker checks `.git` with `-e`/`-L`, so a linked checkout's `.git` file
  is never copied as a file. `--check` reports an older snapshot as drift.
- Do **not** run the snapshot during setup. It clones and pushes; that is the
  user's call. Offer `--dry-run` and run it only if they ask.
- **Selective worktree setup is opt-in.** Preview the suite-owned toolbox install
  at `.sassywares/workspace/worktree/`, optional root create/remove scaffolds
  under `<home>/workspace-worktrees/`, enabled repos and repo-local hook paths,
  dependency groups, and any root copy declarations. Ask before writing; never
  overwrite project scripts or assume a repo's standalone wrapper is a hook.
  Root and repo-local lifecycle hooks are paired: declare both `create` and
  `remove`, or neither, using an explicit no-op counterpart when only one side
  has work. `--check` validates configuration, including pairing, without
  executing hooks, and hashes only the suite toolbox. Setup itself creates no
  checkouts and starts no services.

## Selective workspace checkouts

`worktrees.enabled: true` lets a run offer one isolated workspace for a shared
feature branch. It is permission, not an action: the user confirms the working
repos, supporting repos, and exclusions every time, and a decline leaves the
primary workspace and managed homes untouched.

- **One root, no primary movement.** The toolbox places the selective root under
  `worktrees.dir/<primary-basename>/<branch-slug>/`, outside the primary
  workspace. Each selected repo is a linked checkout at `<root>/<repo>`, so the
  original repo's current branch, index, and files stay exactly as they were.
  Working repos share the feature branch, each cut from its own resolved base
  (nested `git.base_map` or the root `repos:` entry). Supporting repos are
  detached at their own base. Omitted and excluded repos have no checkout.
- **Dependency groups.** `worktrees.groups.<name>: [repo, ...]` names reusable
  repo sets (confirmed in setup, then selected by `--group`). A missing or
  unknown group or a dependency not enabled in `worktrees.repos` fails closed,
  as does a branch equal to any configured base.
- **Approved root files.** Literal `# sassy-worktree-copy: AGENTS.md` lines in
  the trusted root create script (one per path) declare approved
  relative paths from the primary workspace copied at creation into the managed
  root with a copy under `.sassywares/workspace-worktree/baseline/` and a
  checksum row in `manifest.tsv`. Repositories, `.sassywares`, secrets, runtime
  state, generated paths, symlinks, and disallowed components are refused.
  Copies are isolated files, never shared writable links. Reconciliation uses
  the baseline to preview `apply`, `adopt`, `converged`, and `conflict` rows with
  a plan digest; `--apply --plan <digest>` revalidates identity, baseline, both
  sides and the approved surfaces under the workspace lock before writing.
  Conflicts preserve both sides and write nothing. Approved changes are applied
  to the configured copy surface only — never linked repos, secrets, runtime
  state, or metadata.
- **Durable identity.** The managed root holds `.sassywares/workspace-worktree/`
  with `identity` (the primary root) and `manifest.tsv` (kind, primary, branch,
  slug, status, role rows, exclusions, copied-file baselines). The managed copy
  also carries a copy of the root `.sassywares/config.yaml` so skills run
  there resolve the same workspace. Lifecycle hooks and prune policy are
  resolved from the primary, not the managed copy. `list` and `resume` work from the primary
  workspace or any managed copy, verify every member registration and baseline,
  and print the same `WT_*` identity plus `WW_*` selection lines. `resume`
  re-prompts for nothing. An existing branch held elsewhere is refused, never
  adopted or reset.
- **Snapshot is primary-only.** `.sassywares/workspace/snapshot` refuses to run
  inside a managed root (`.sassywares/workspace-worktree/identity`) and never
  treats a linked checkout's `.git` file as a workspace file. Snapshot from the
  primary workspace after reconciliation, never from a selective copy.
- **Expansion and retry.** `expand` previews promoting an owned supporting
  checkout in place to working (preserving edits and requiring its HEAD to
  descend from its recorded base) or adding an omitted repo on the shared branch;
  its preview is read-only and includes current edits. Only `--apply` mutates,
  under an owned lock, recording pending state and journal rows under
  `.sassywares/workspace-worktree/`. Occupied refs, foreign checkouts, changed
  bases, and a different pending selection refuse before mutation. An interrupted
  expansion remains `partial`; retrying with the original selection verifies
  existing members and completes only missing work. A dead same-host owned lock
  is moved aside, never silently deleted; unknown state is not erased.
- **Reconcile and snapshot.** `reconcile <slug-or-branch>` is a read-only preview
  (or `--check`); `--apply --plan <digest>` revalidates both sides and writes only
  approved copied surfaces. `apply` carries a workspace change back, `adopt` takes
  a primary change into the workspace, `converged` updates the baseline, and
  `conflict` writes nothing and leaves both versions. Ship-time reconcile is part
  of the shipping approval; standalone reconcile needs its own confirmation. A
  conflict blocks snapshot. Snapshot only the original primary workspace after
  approved reconciliation; the managed root always refuses snapshot.
- **Delivery proof and group prune.** `deliver <slug-or-branch> --repo <repo>
  --outcome merged|unchanged|pending|failed|unknown` records per-working-repo
  delivery; `merged` requires `--from after_merge`, `--hooks ok`, a concrete
  `--pr <url>`, `--checkout <managed checkout>`, and the observed 40-hex
  `--commit/--head` from the caller. It refuses cwd-derived HEAD, requires a
  clean checkout at that commit, and proves live PR state, head SHA, branch,
  base, repo and local ref through `gh pr view --repo …` before recording;
  `unchanged` requires a clean tree still at the recorded base. Supporting repos
  are never delivered. `remove <slug-or-branch>` previews; `--apply --auto`
  (or the cleanup after a merged PR and successful hooks) revalidates identity
  and manifest under the lock and removes only when every working repo has
  merged/unchanged proof, all members are clean and unpublished work is absent,
  approved files are reconciled, no unapproved root paths exist, and project
  member and root `remove` hooks succeed. `--auto` requires both
  `worktrees.enabled: true` and `worktrees.prune: true`; a broken toolbox or
  config fails closed rather than reading as prune-off. Callers may pass
  observed `--repo --pr --head` evidence, which must match the delivery record.
  Stop/removal progress is recorded in primary-owned private state outside the
  editable workspace, so an interrupted removal retries only verified-missing
  members and never skips reconcile or teardown from editable status alone.
  Unknown/pending/failed outcomes, dirty members, conflicts, stale proof,
  cross-repo identity and unresolved teardown keep the group. It never forces,
  retains branch refs, and reports a late partial failure so retry removes only
  what remains.
- **Lifecycle.** The toolbox owns Git. After creating and verifying the
  selected checkouts and baselined copies it calls the root `create` hook, then
  the member `create` hooks. Expansion prepares only newly added members;
  promotion does not rerun prep. Before Git removal, the toolbox preflights the
  group, runs member `remove` hooks in reverse checkout order and then the root
  `remove` hook. Each root or repo-local scope declares both `create` and
  `remove`, or neither; when only one side has work the other is an explicit
  no-op script. A single-sided declaration is drift and refuses new `create` and
  `expand` before hooks or writes; `--sync` preserves it rather than inventing or
  stripping a path. Configured paths are pinned in private state outside the
  managed root, and successful hooks are skipped on retry. Existing managed
  groups keep their verified legacy pins for `list`/`resume` and safe removal;
  leave pinned paths in place for retained groups, restore the exact approved
  paths if changed, and plan an authorized retirement while the old paths are
  still active before changing config. There is no automatic migration or
  private-state edit; a changed path blocks lifecycle work until restored and is
  never silently adopted or used to loosen a pin. Hook
  failures leave checkouts in place; hooks must tolerate a retry after interruption.
- **Runtime stays with the project.** No start/stop config keys. The project
  can use verified `list --env` identity for explicit runtime commands.
  Create hooks never start services. Remove hooks tear down only resources
  they can prove belong to the workspace. Unavailable runtime checks stay
  not run/Pending or Blocked; they never become a pass.

## The routing block

A workspace has one config, so it has one set of `artifacts.*` paths and one routing
block, and both belong to the root that holds `.sassywares/`. Render it from the
shipped `assets/agents-md.md` exactly as `references/init.md` step 5 says — resolved
paths, anchors named with the absent note, idempotent, a difference shown as a diff
and asked about. Where it goes is the one place a workspace differs:

- **The workspace root, always.** The root's `AGENTS.md` gets the block — the whole
  template when there is none, the marked block appended when there is.
- **A nested repo, only when that repo already keeps an `AGENTS.md`.** The agent
  working inside a repo reads that repo's file, not the root's, so a repo that has
  one gets the same block appended. **Never invent an `AGENTS.md` in a repo that
  never kept one**: a file created only to hold a block is a second document the
  project maintains and the next reader has to explain, and a repo with none was
  never an agent's entry point here.
- **The report names both lists** — the files written or appended, and the nested
  repos skipped because they have no `AGENTS.md`. A skipped repo is not a gap.
- **Nothing is committed.** The root is not a repo, so the root block rides the next
  `snapshot` with the rest of the glue. A nested repo's `AGENTS.md` is that repo's
  own file: setup leaves it uncommitted, says so in the report, and never sweeps it
  into a sync.

## Dogfood: one recipe per repo

The dogfood block is a workspace's, like every other key: it lives in the one
`.sassywares/config.yaml` at the root. What changes is the recipe, because a
procedure is written against a product and a workspace holds several.

```yaml
dogfood:
  enabled: true
  recipes:
    web: docs/dogfood/web.md        # the browser flow
    api: docs/dogfood/api.md        # the request flow
    infra: false                    # deliberately not dogfooded
```

- **One file per repo, at the root's `docs/dogfood/<repo>.md`.** Not inside the
  repo: the root is where the config, the plans, and the glossary already are,
  and a recipe per repo inside each repo is a second document set with its own
  review story. The name is the repo folder, so `<repo>` is the key in `repos:`
  and the map needs no second inventory.
- **Keyed by `repos:`.** `web` above is the folder, so a key naming no repo is a
  hard error: it points at a procedure nothing can run. A repo with no entry is
  one `--check` note naming it and the check still exits 0 — most repos in a
  workspace are never dogfooded, and demanding a file per repo would make every
  repo a chore.
- **`false` records the decision.** A repo that is deliberately off says so,
  which is why it is not the same as an omission: deleting the entry erases the
  only record that the question was asked. `false` prints
  `dogfood.recipes.<repo>: false (deliberately not dogfooded)` and is never drift.
- **Never a `recipe:` alongside it.** One combined recipe is the shape this
  replaces, and an agent dogfooding one repo must not read every other repo's
  prerequisites. `--check` reports a workspace `recipe:` as drift while
  `dogfood.enabled: true` — a note, exit 0, while it is `false` — naming each
  repo's `docs/dogfood/<repo>.md`, the `recipes:` map to write, and the `recipe:`
  line to replace. It prints no command: the suite never moves, copies, or
  deletes the project's file, and the combined file stays until the reader says
  every section is distributed.
- **A pre-P1 file gets the split too.** A workspace still holding
  `.sassywares/dogfood/recipe.md` with no `recipe:` key is stopped the same way —
  drift while `enabled` is `true`, an action while it is `false` — naming that file,
  each repo's `docs/dogfood/<repo>.md`, and the `recipes:` map. The single-file
  move a repo topology is told is wrong here: it would restore one combined
  recipe. Once the `recipes:` map is written the leftover file is a **note, not a
  stop**, whatever `enabled` says: the split is under way, so keep it until every
  section is distributed and delete it yourself. The reader decides which
  sections belong to which repo, and no command copies or deletes the old file.
- **Never a per-repo config.** A nested repo does not get its own
  `.sassywares/config.yaml`; the root's map is the only place the dogfood keys
  live, and the run passes the repo it is proving.

**What a run writes.** One directory per repo it ran, at
`reports/<repo>/<run-id>/` under `dogfood.reports` — never a workspace-level
report and never a merged summary, so which repo a run belonged to is readable
from the path. `dogfood.keep` caps each `reports/<repo>/` bucket by itself;
`--check` reports an over-quota bucket per repo and never a repo that is not
dogfooded. What a run covers, and the rollup it prints, are `sassy-dogfood`'s
`references/run.md` §1 and §7.

`--sync --write` keeps the map as written: every entry the check accepts is
carried through byte for byte, including `false`, so a valid map is never
replaced by the commented example the template carries.

## Script aliases (optional)

The scripts are executable and tracked, so the whole contract is the path itself:

```bash
.sassywares/workspace/branches          # branch + dirty marker per repo
.sassywares/workspace/pull              # fetch, then ff-only per repo
.sassywares/workspace/checkout-bases    # put each repo on its base
.sassywares/workspace/snapshot          # commit + push the glue
```

That works in every shell, hook, and delegation brief, and it is what the setup
README tells the user. Aliases are an offer, not a step: if the project **already**
has a file at the **workspace root only** — never inside a repo — that carries
named commands, setup may add one entry per installed script so they are also
reachable from the project's own runner.

| Already at the root | Add the aliases to |
| --- | --- |
| `package.json` | its `scripts` |
| `deno.json` / `deno.jsonc` | its `tasks` |
| `composer.json` | its `scripts` |
| `Makefile` / `justfile` | a `workspace:<script>` target, if the user wants one at all |
| `go.mod`, `pyproject.toml`, `Cargo.toml`, `Gemfile`, `pubspec.yaml`, `pom.xml`, … | **nowhere** — these name dependencies, not commands. Run the scripts by path |

**Never create a file to hold an alias.** Not a `package.json` in a Go, Python, or
Dart project, not a `Makefile` to dodge one. A manifest that exists only so five
aliases have a home is a file the project has to maintain and the next reader has
to explain, and the scripts already work without it. Skipping the aliases is a
complete install: say in the report that the scripts are run by path, and why.

When there is a file to wire, and the user says yes:

- **Name and value are fixed**: `workspace:<script>` → `.sassywares/workspace/<script>`.
  No `./`, no absolute paths, no `bin/`.
- **Merge, never rewrite**: existing scripts and every other field stay as they
  are; new keys go at the end of the scripts block; keep the file's indentation.
  Never touch dependencies, `postinstall`, or `skills:*`.
- **Idempotent**: a matching alias is left alone, a stale value is corrected, and
  an alias the project added itself is never removed.
- **Prove the file still parses** with that file's own tool, and keep `git diff`
  to added lines. An alias pointing at a script that is not installed is not
  added at all.

## What the git helpers are for

`branches`, `pull`, and `checkout-bases` do across the workspace's repos what the
same commands do in one repo, and they are a **human/CI convenience**. They read
the repo inventory and the PR bases from `repos:` in `config.yaml` — no second
base map, no probing, no inference: a repo missing from the map is reported as
unmapped, never guessed at.

- `branches` — current branch and dirty marker per repo, `(base: …)` when off base.
- `pull` — `fetch --prune`, then `pull --ff-only` when there is an upstream.
  Dirty trees are kept, divergent branches are reported, nothing is reset.
- `checkout-bases` — switch to each repo's base, creating it from the remote when
  it is missing locally. Refuses to clobber uncommitted work.

They are **not** part of the skill pipeline: skills resolve bases from the config
themselves and run their own git (`sassy-commit` cuts the branch, `sassy-babysit`
checks out the PR head). Never point a hook at these scripts. If a project wants
more — a status summary, a rebase flow — it extends its own copy; setup never
rewrites them without asking.

## The mirror

The mirror remote comes from `git.remote`. The script falls back to the mirror's
own `origin` once it exists. Never create the GitHub repository without the
explicit approval described in the skill.
