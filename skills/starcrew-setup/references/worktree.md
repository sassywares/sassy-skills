---
suite: sassy-skills
artifact: reference
generated_by: starcrew-setup@1.0.0
---

# Worktrees

Parallel work in one repo: each run gets its own checkout and its own branch,
without a second clone and without fighting the checkout somebody else is using.

**Repo topology has one checkout per branch; workspace topology has one selective
workspace across repos.** Use the registered user CLI. `worktree create` cuts a
single checkout; `workspace create` creates one isolated root containing linked
checkouts for the confirmed working repos (sharing one feature branch, each from
its own base), detached supporting repos, and omitted/excluded repos with no
checkout — the primary repos are never switched. A `none` folder has no git at
all; do not enable worktrees, and `--check` reports `enabled:
true` as drift.

Read this when the project has `worktrees.enabled: true`, when a run is about to
cut a branch, or when the user asks to run two agents in one project.

**`enabled: true` is permission, not a default.** A run asks before it takes a
checkout — or takes one on a `worktree:on` token — and stays in the main one
otherwise: two runs only collide when they are actually parallel, and one taken
unasked moves the work to another directory, leaves the uncommitted tree behind,
and spends the setup step on a checkout nobody needed. `branching.md` owns that
ask. `starcrew-worktree` runs after the answer is yes, or when a human asks for a
checkout outright; an existing managed checkout for the branch is reused rather
than a second one cut.

## User Git tooling and project lifecycle

Use the single registered CLI from the user installation, with the intended checkout as cwd or `--root DIR` before the group. Never search a project for suite scripts. `worktree` handles standalone Git; `workspace` owns selective groups, reconciliation, delivery and snapshot. Runtime start and stop remain project-owned.

Use Git alone unless a project needs custom steps such as preparation or disposal. With explicit approval, scaffold only new project files from `assets/templates/`. The CLI executes a private copy of the approved executable bytes after a fresh trust check. Use `SASSY_ROOT` (also the working directory), not the temporary script location, for project paths. `SASSY_SCRIPT` identifies the original file; never reopen it. The user CLI is supplied as `SASSY_CLI`. In standalone wrappers only, `"$SASSY_WORKTREE_GIT" "$@"` calls this operation's Git mechanics without re-entering the wrapper. Workspace hooks never invoke Git mechanics.

The pair carries the scaffold header — write-time provenance and the statement
that the file belongs to the project — described once in
[`scaffold-header.md`](scaffold-header.md). Setup installs them new-files-only and
never rewrites them; an untouched pair behaves exactly like calling the toolbox
directly.

## Standalone commands

For agent runs, follow `harness.md`’s permission review before lifecycle work. Put `STARCREW_NO_TERMINAL_REVIEW=1` and `</dev/null` on the outer command for every create, expand, remove and cleanup invocation, including retries and `--auto`. Keep both protections through all descendants. If either is unavailable, pause the affected operation; never change the user’s shell or independently started CLI.

Invoke the following under `worktree`. Setup does not create runner aliases, forwarding scripts, toolboxes or pins.

| Script | Does | Ends with |
|---|---|---|
| `create <branch> [--from <ref>]` | cuts the branch untracked (or shows an existing checkout) | the four `WT_*` lines on stdout |
| `list [--path <slug>] [--env <slug\|branch>]` | the table: branch, path, dirty, upstream, state | what it prints; a flag prints one value for scripting |
| `remove <slug\|branch> [--force]` | the refusals below, then deletes the checkout | a surviving branch |
| `_lib.sh` | shared helpers: config, slug, namespace, identity, upstream state | sourced, never run |

**Streams are a contract.** `create` puts only the four `WT_*` identity lines on
stdout, once, at the end of a successful run; every human line (progress, the
upstream it found, a warning) goes to stderr. `list --env` prints the same four
lines and nothing else. `remove` writes every human line to stderr and nothing to
stdout — nothing consumes its stdout. A caller can `eval` stdout while a person
still reads the narration, and `create` and `list --env` are interchangeable for
that.

**Exit codes.** `0` success, `1` a refusal with the reason, `2` bad usage with the
usage on stderr — a usage error touches nothing — and `3` for `list --env`'s
no-match: no worktree resolves to the name, which a caller can tell apart from a
failed lookup. A removal either happened or was refused before touching anything.

Nothing else lives there. No state, no registry, no pid file. Every script takes
`--version` (prints `WT_VERSION`) and `--help` (its own usage).

A missing declaration selects Git only. An unusable declared lifecycle fails closed. Never execute a path returned by configuration, a project-local toolbox, or a stale wrapper that refers to one. Obtain explicit approval to adapt custom code in place, preserving retained group paths. Use a separate user installation repair for missing shared tools.
## Selective workspace checkouts

In `workspace` topology, `worktrees.enabled: true` lets a run offer one managed
workspace for a shared feature branch. Setup previews it; the user approves or
declines. Confirming the selection names `--working` repos, `--supporting` repos,
optional `--group` dependency groups from `worktrees.groups`, and `--exclude`
repos that must stay out. Only repos listed in `worktrees.repos` may be selected.
The toolbox refuses unknown/excluded/duplicate repos,
invalid branches, a feature branch equal to a configured base, an unavailable
base, or a branch already held outside the managed root. Working repos get the
shared feature branch (untracked, cut from each repo's own base); supporting
repos are detached at their base. Nothing in the primary checkout moves.

```bash
STARCREW_NO_TERMINAL_REVIEW=1 "$SASSY_CLI" workspace create feat/catalog \
  --working api,web --supporting infra --exclude docs </dev/null
"$SASSY_CLI" workspace list
"$SASSY_CLI" workspace resume feat/catalog
```

`create`, `list`, and `resume` print only the identity block on stdout
(`WT_PATH`, `WT_BRANCH`, `WT_SLUG`, `WT_NAMESPACE`, plus `WW_ROOT`, `WW_PATH`,
`WW_BRANCH`, `WW_SLUG`, `WW_NAMESPACE`, `WW_WORKSPACE`, `WW_WORKING`,
`WW_SUPPORTING`), narrate on stderr, and take `--version` / `--help`.
`list --env <slug|branch>` and `resume <slug|branch>` verify the manifest,
identity, member registrations, and copied-file baselines before printing; a
partial or drifted workspace fails rather than being reported ready. Exit codes:
`0` success, `1` refusal/drift, `2` usage, `3` no matching workspace.

Approved root paths declared with `# sassy-worktree-copy:` in root `create` are copied into the managed root, never
linked, with a baseline copy and checksum record under
`.sassywares/workspace-worktree/`. Directories are refused if they contain a
symlink, repository, secret, runtime, or generated component. `reconcile`
previews baseline/primary/workspace hashes and applies only an approved plan
digest after revalidation; conflicts preserve both sides and write nothing.
`deliver` records each working repo's verified outcome: `merged` requires the
`after_merge` caller's observed PR URL and head SHA, `--hooks ok`, a clean
checkout at that HEAD, and live `gh pr view` proof of the merged PR against the
primary repo, its base and feature ref — never cwd HEAD. `unchanged` requires a
clean tree still at its recorded base. `remove` previews (marking deletions in
its reconciliation rows) or applies guarded group removal only when every
working/supporting member, live PR/hook proof, reconciliation, and project-owned
member and root `remove` hooks have succeeded; `--auto` also requires both
`worktrees.enabled: true` and `worktrees.prune: true`, a broken toolbox fails
closed instead of reading as prune-off, and progress lives in primary-owned
private state so partial removal retries safely. It never forces and retains
branch refs.

The repo `WT_*` contract below still applies to `worktree`; the
workspace toolbox adds the `WW_*` lines and uses the managed identity in
`.sassywares/workspace-worktree/`.

## Where things live

```text
~/.sassywares/worktrees/
└── <repo>/          <- the worktree home; .repo records which checkout owns it
    ├── .repo        absolute path of the main checkout
    └── <slug>/      a checkout
```

`worktrees.dir` sets the parent (default `~/.sassywares/worktrees`). It is the
one path in the config that may be absolute or start with `~/` — it names
machine-local state, not something a teammate clones.

The folder is named after the repo. When another **live** clone of the same name
already owns it, this one takes `<repo>-<hash>` instead. Never overwrite another checkout's ownership marker.

**Never put checkouts inside `.git` or inside the working tree.** Inside `.git`
is undocumented and breaks where `.git` is a file (linked worktrees, submodules,
`--separate-git-dir`). Inside the working tree is destroyed by `git clean -xdf`
and crawled by every scanner that does not read `.gitignore` (`tsc`, Docker).

**Never `rm -rf` the worktree home.** It is full of checkouts with uncommitted
work; `remove` is the only safe exit.

## The branch

`create` cuts a new branch **untracked** and prints the upstream it found:

- **A fresh checkout's branch follows nothing.** Cut from `origin/staging`, git's
  DWIM would make `staging` that branch's upstream, so the branch's own
  `git push` aims at the base — a run that reads as healthy right up until it
  ships. A checkout is a branch of its own, never a follower.
- **An existing branch keeps whatever it tracks**, and `create` says so on its
  `upstream` line; one that is not the branch's own name is called out with what
  a plain push would hit. That is the state a branch cut by hand arrives in.
- **`create` never resolves a base.** The base is `references/branching.md`'s
  decision, and a push names its remote. A caller that has already resolved the
  base passes `--from`; the script never guesses.

## The namespace

`create` derives and prints the identity a caller inherits:

| Variable | Example | Use |
|---|---|---|
| `WT_PATH` | `~/.sassywares/worktrees/shop/feat-catalog` | where the checkout is |
| `WT_BRANCH` | `feat/catalog` | the branch, as git names it |
| `WT_SLUG` | `feat-catalog` | the directory name; the handle `list` and `remove` take |
| `WT_NAMESPACE` | `shop-feat-catalog` | database schema, compose project, simulator name |

The same names are what a project's `create` and `remove` slots expand. Derived,
never invented downstream: a script that needs a database name uses
`$WT_NAMESPACE` rather than building its own, so two worktrees cannot collide by
accident. `create` mints an identity; `remove` receives one.

**Finding a checkout.** `list` prints paths with `$HOME` shortened to `~`, which
reads well and does **not** paste into anything:

```bash
cd "$("$SASSY_CLI" worktree list --path feat-catalog)"   # the real absolute path
```

`list --env <slug|branch>` prints the four assignments. A slug that matches two
branches (`feat/x` and `feat-x`) is an error naming every match, never a first
pick.

```bash
eval "$("$SASSY_CLI" worktree list --env feat/catalog)"
```

## The state column, and removing several checkouts

`list` adds a state per managed checkout, from the branch's upstream:

| State | Means |
|---|---|
| `merged` | HEAD is an ancestor of the tracked upstream — the work is on a remote |
| `gone` | the branch tracks nothing, so "merged" is unknowable |
| `unmerged` | there are commits the upstream does not have |

`remove <slug>` refuses a dirty tree, unpushed commits, or the main checkout, and
removes one checkout. There is no bulk `prune`: a user who says "remove the merged
ones" gets the list, a confirmation, and a sequential walk over each `merged` row —
one `remove <slug>` at a time, reporting each refusal and continuing, so one
blocked checkout does not hide the rest. Slower by design, and every row is
visible before it goes.

`remove` deletes the checkout and nothing else. **The branch survives** — git keeps
it, so the work is still reachable after the worktree is gone. Deleting it is the
user's call, or `pr.delete_branch`'s after a merge. `--force` skips the dirty and
unpushed checks and nothing else; it is never implied. When git removes the
registration but not the folder, the script says so and exits `1` rather than
claiming success.

## Removing this run's checkout after a merge

`worktrees.prune: false` is the default. With `true`,
`starcrew-babysit` removes the managed checkout the run is standing in once it
observes its PR `MERGED` — whether this run merged it or it was already merged —
and **only after every `after_merge` hook has succeeded**. A hook that fails or
blocks means no removal. The cleanup is the run's last filesystem action, because
the checkout it removes is the one it was working in; report from the main
checkout afterwards.

The key name reuses the toolbox's retired `prune`, but this is neither that
command nor `git worktree prune`: nothing is classified, listed, or swept, and
the only checkout removed is the one this run took. A merged checkout the run
never stood in stays where it is.

The skill runs `STARCREW_NO_TERMINAL_REVIEW=1 <starcrew-babysit skill>/scripts/cleanup-worktree <head> --pr <url> --head <observed-pr-head-sha> --hooks ok </dev/null`, which is
the identity and refusal boundary:

| Rule | What it does |
|---|---|
| Permission and trust | Off, absent or unapproved removes nothing. An invalid value leaves the checkout and reports, never guesses |
| One branch, one checkout | `list --env <head>` names the managed checkout; its `3` is the no-match no-op, while an ambiguous or broken lookup fails with its diagnostic |
| One config source | The opt-in and `worktrees.remove` use the primary’s effective settings without request/session overrides. A run checkout's own copy is never used, so a stale branch cannot enable, disable, or redirect the removal |
| The run must be standing in it | The checkout's physical path must equal the checkout the run is in. A checkout the run did not take — even one holding the same repo — is left in place |
| The guarded entry removes it | Check prune permission on the primary and run the user CLI's remove route from there. Any project teardown needs its own authorization. |
| Never force | The slug is passed with no `--force`. A dirty tree, unpushed commits, or a failed project step leaves the checkout; the branch survives either way |
| No sweep | One checkout per run. There is no background pass, no list walk, and no bulk path; removing several remains the confirmed sequential walk above |

**With `delete-branch:on`.** Branch deletion happens at merge time, before this
cleanup. `gh pr merge --delete-branch` deletes the remote head; from the current
linked worktree gh skips deleting the local branch and prints the manual command
instead, so `list --env` still resolves the checkout. If the local branch is gone
anyway, the lookup no longer resolves it and cleanup leaves the checkout rather
than rebuilding an identity. A pruned upstream can make `remove`'s unpushed guard
refuse; that is a safe stop, and deletion is never a reason to pass `--force`.

On success, say the checkout went, the branch survived, and where to continue.
On a refusal or failure, say what remains and what to run; never retry with
force. The project's `remove` owns stop → delete → dispose, and its failure after
the tree is gone still means the checkout is gone: report what is left rather
than recreating it.

## A project's `remove` runs four steps in order

The scaffold's slots exist because the order is the point:

```text
identity  ->  stop  ->  delete  ->  dispose
list --env    project   toolbox    project
              (files    (git)      ($WT_NAMESPACE
               exist)               still set)
```

1. **Identity** — `list --env` gives `WT_PATH`, `WT_BRANCH`, `WT_SLUG`,
   `WT_NAMESPACE`. Asking the toolbox means the names are the ones `create`
   minted; `remove` never rebuilds a slug.
2. **Stop, while the checkout still exists** — the project stops whatever it
   started for this checkout. A process holding the tree is what makes a removal
   half-fail.
3. **Delete** — the toolbox's `remove` runs its guards and deletes the tree.
4. **Dispose, after the tree is gone** — `$WT_NAMESPACE` is still set, so the
   project drops what it derived: a database, a preview deployment, a simulator.

`list --env`'s no-match is the only `3`. There is no hook handshake and no
`--hook-ok`: a shell script cannot dispatch a skill, so anything needing one is
the agent's job before it calls the script. The scaffold's slots are labelled comments — a comment is where a project
writes a step, and setup writes none of them as code.

## The suite carries no stack, no port, and no registry

Two checkouts running the same app collide only if the project's own scripts let
them. The suite carries no address and no port range and never derives one; a
port belongs in the project's `create`, derived from `$WT_SLUG` (a hash, because
nothing here tracks claims, so a collision is possible and the script is where it
surfaces).

`list` reports branches, paths, dirty state, upstreams, and the state column, and
nothing else: the suite keeps no registry, no pid file, and nothing to go stale.

## Refusals

| Condition | Why |
|---|---|
| It is the main checkout | the repo itself |
| A dirty tree | uncommitted work |
| Commits on no remote | nothing to recover from |
| Outside the exact worktree home or missing managed identity | Do not claim another tool’s checkout. |
| A branch already checked out elsewhere | git's own refusal; `create` reports it as such |

`--force` skips the dirty and unpushed checks only.

## Concurrency rules

- **One worktree per run.** `references/branching.md` decides; a run already on
  a non-base branch reuses it, so a second `starcrew-work` in the same checkout does
  not nest another worktree.
- **Enabled is permission, not a default.** A run offers a checkout and takes one
  only on the user's yes; the main checkout is where work happens until then.
- **A `worktree:on` token is that yes.** A human asking outright is not asked
  again, and a managed checkout that already exists for the branch is reused
  instead of cutting a branch in place.
- **Never operate on another worktree.** A delegation brief carries the absolute
  path of the checkout it may touch; `MAIN` is for reading config and listing.
- **Never `git stash`.** It is repository-global: a stash taken in one worktree
  appears in all of them. A worktree already gives you what stash was for.
- **Never `git checkout` a branch in two places.** Git refuses it — that refusal
  is a feature, and `create` reports it as such.
- **Do not copy `node_modules`.** Hardlink copies share inodes, so a rewrite
  through one checkout corrupts the other. Let the package manager's store do the
  deduplicating.
- **`worktrees.enabled` needs `commit.branch: new`.** Under `current` a run
  commits where it stands and never cuts a branch, so no run would ever offer a
  worktree; `--check` notes the combination.
