# Starcrew configuration and permissions

Start with [Overview](skills/overview.md) if you only want to understand a project. Configuration is optional. To choose settings, ask your coding agent for `starcrew-setup` or see the [terminal guide](terminal.md). Check the target and proposed edits before approving any writes. Configuration is not permission to run a project action.

- [Project config](#project-config)
  - [Dogfooding a project](#dogfooding-a-project)
  - [The routing block](#the-routing-block)
  - [Role model guidance](#role-model-guidance)
  - [Working in parallel](#working-in-parallel)
  - [Extending the pipeline](#extending-the-pipeline)
- [Gates and controls](reference.md#gates-and-controls)
- [Branching](reference.md#branching)

## Project config

The trust runtime checks the whole permission list again after setup or first-use review. If a permission appeared during the prompt, review again. Keeping one hook declaration and revoking another preserves the kept grant; conflicting overlapping choices stop the update. Approving changed content replaces the superseded grant even when its branch pattern narrowed. Project skill actions receive the inspected entry, helpers and references together, not permission to reopen project files. These checks do not replace workflow approval.

**Offline file validation.** With Node.js 18 or newer on PATH, run the
`starcrew-setup` skill’s `scripts/detect.sh --root DIR --validate-config`.
It checks only `DIR/.sassywares/config.yaml` (default: the current directory)
and rejects files larger than 1 MiB. The YAML parser ships with the skill;
there is no project dependency install.
Success prints `{"valid":true}`; append `=pr.merge` to the flag to include
that declared value, for example `{"valid":true,"value":false}`. Missing or
invalid input exits 1; usage or an incomplete runtime exits 2. This is a
read-only syntax and schema check, not inheritance, a permission decision,
or a substitute for `--check` against the actual tree. Setup and user tools require Node.js 18+.

**Configuration trust review.** In an agent window, the host must be able to
send your selection directly to the current permission prompt and wait for
each choice, without the model relaying it. If that capability is missing,
the agent explains why and pauses only the work that needs your decision.
It doesn't open a terminal or ask you to confirm in chat.

**Optional direct CLI review.** If you start it yourself, the detector’s
`--root DIR --trust-review` (optional `--scope project|workspace`) shows
each action, its project, declaring file and any executable. Press one
displayed key at a time. Enter is optional and never selects an answer.
**D** shows details, **?** explains why, **B** goes back and **Q** cancels.
An unlisted key lets you try again. Wait for each question. Bracketed
paste and queued or batched answers stop the review. Nothing is saved
until the final confirmation screen receives **1**. A delayed, unmarked
byte from a paste looks exactly like a keypress, even at confirmation.
For direct in-window input, use a host that supports it. Setup runs no actions. Piped input cannot approve.
Interactive receipts go to the reviewing terminal, never a different
terminal on stdout. Redirected stdout remains JSON. A cancelled, pending, failed or
blocked-only review exits 1. A verified review exits 0 even if removals
requiring the original folder are blocked in a linked copy; review those
separately in the original. Any other blocked permission still exits 1.
The receipt names each permission and scope after reading the records back
for this project and source. A skipped or revoked action is not allowed.
If verification fails, some files may already have changed. Check the
working folder, scope and private storage before reviewing again. Choose
**project** for this project only or **inheritors** for this source and
all present and future projects inheriting that same permission. Deny
skips an entry; keep, change scope or revoke an existing grant at review.
Changing an inherited grant to project-only withdraws that broader grant.

The runtime checks automatic merge, branch deletion, direct push, pruning,
hooks, lifecycle scripts and ticket adapters immediately before use. Its
first-use review groups the project's permissions; later prompts concern
only the missing permission. **Once** covers just the requested action,
never another invocation. The agent handles verification and execution
for you. A separate standing review runs nothing. The runtime checks the
exact request again at use, including when an existing grant matches and
no picker is needed. A one-time choice must be made at the action itself:
a CLI subprocess can't take one from an earlier in-window review.
If interrupted, the host stops rather than retrying.
Ordinary preferences, unrelated edits and reductions need no new approval.
A child declaration, an inheritance cutoff or a different executable cannot
borrow an ancestor’s approval. Runtime trust never replaces workflow gates;
the user CLI checks lifecycle scripts and automatic group pruning at use.

Review completion and standing grants live outside the project, in private
`~/.sassywares/trust/<sha256-of-canonical-config-path>.json` records
(directory mode 700, files 600). Missing, corrupt, unsafe or concurrently
changing state grants nothing. A completed deny or once review can record
the reviewed project path but no grant. The runtime never repairs or
overwrites unsafe records. No existing configuration needs a rewrite.

**Read-only layered queries.** With the same Node prerequisite, use the
detector’s `--root DIR --get artifacts.plans,pr.babysit` to see effective
values or `--root DIR --explain pr.babysit` to see the sources and overrides.
The default `--scope project` finds the nearest project, declared workspace
member or Git root; `--scope workspace` targets its workspace. Without a
boundary, project scope uses the starting directory. JSON output identifies
both the operation root and local project. Relative paths use the active root.

Personal defaults in `~/.sassywares/config.yaml` apply even outside home and
never define a project. A parent file with `scope: defaults` shares settings
without becoming a project. Closer declarations override individual map keys;
`false` overrides, lists replace and `[]` clears. `inherit: false` excludes
all higher defaults, including personal ones. Optional `--session JSON` and
`--request JSON` mapping arguments take precedence in that order, not over
identity or membership. Invalid values block affected queries; unreadable
layers stop resolution. These queries grant no permissions. The detector’s `--branch`, `--ticket-op`,
`--project-skill` and `--worktree-script` readouts use the same resolver.
Use the actual working directory as `--root DIR` and add `--scope workspace`
for coordinated work. A workspace can share a branch policy and artifact
destinations while members keep their own PR bases and review settings.
In a managed workspace, branch reports cover the verified working and
supporting checkouts only. A member’s nested defaults still apply. Without a
proposed branch name, the supplied or current head selects its target even
when that head is itself a base. Hook selection validates the winning list
for the requested event; a broken winner never falls back to a broader rule.
A diagnostic path never authorizes executing a file.

**Connected workflow decisions.** The same detector accepts `--root DIR --context work`
to start a connected workflow. Pass the returned `runId` explicitly as
`--run-id ID` on each handoff, e.g. `--context ship --run-id ID`, including
after a pause. Keep the same scope; use `--scope workspace` for coordinated
runs. Omit the ID for independent work, even in the same chat. The response
contains the operation’s decisions, not the configuration history. Use
`--explain KEY` separately for sources. A session mapping carries forward;
a request applies to just one query. Optional `--stats` prints layer parse
and hit counts and merge reuse to stderr.

Linked checkouts and verified managed workspaces use the original parent
layers and the active checkout’s own file. Nested repositories retain their
own identity and cannot target the enclosing checkout for cleanup. Managed
workspace lifecycle scripts resolve from the primary workspace or member.
Paths, branch, HEAD, permissions and executable identities are checked again;
`--context cleanup` uses the primary checkout, never the run copy or
transient overrides. Permission
selections are **not grants**. Every action still needs its workflow gates
and a fresh authorization check. No context query executes an action.

Use `--complete-context ID` when finished. Disposable state lives in
`/tmp/sassywares/runtime/<run-id>/context.json`, not in a project. Other
workflow queries discard abandoned state after 24 hours of inactivity,
skipping busy or uncertain entries. A missing or expired ID starts fresh:
carry the new ID and reconfirm choices. A busy handoff must be retried.
Static queries don't create workflows.

**Scoped setup.** Ask `starcrew-setup` for `scope:global` (personal), `scope:defaults` (an inheritance-only folder), `scope:workspace` (shared workspace policy) or `scope:project` (repo or non-Git project). Ambiguous targets need a decision. Only an existing file at the chosen target counts as already set up. Init previews required local settings and explicit overrides, never a snapshot of inherited values, even in comments. Existing settings remain pinned until you manually remove them. Check and sync use the original working directory’s effective settings for routing anchors at the selected target. Sync preserves config bytes and can update approved project routing only. Setup never installs or updates tools or pins.

The following is a schema example, **not** a starter file. Workflows refresh the affected settings at handoff and before acting. If an inherited change alters an approved operation, review it again.

```yaml
artifacts:                       # where plans, sketches, learnings, handbooks, and the anchors live
  plans: docs/plans
  sketches: docs/sketches
  solutions: docs/solutions
  handbooks: docs/handbooks
  concepts: docs/concepts.md
  strategy: docs/strategy.md
knowledge:
  read: [docs/solutions, docs/concepts.md] # searched for prior learnings
  write: true                           # false = this project takes no learnings
git:
  repo: origin                   # a remote name | workspace (repos below, none here) | none (no git)
  base_map:                      # head branch -> the base it targets
    "*": staging                 # ordinary work branches from and targets staging
    staging: main                # staging releases to main
  # remote: owner/backup         # workspace only: the snapshot mirror
  # mirror_branch: main          # workspace only: the mirror's branch
repos:                           # workspace only: each nested repo -> the base its PRs target
  fe: dev
commit:
  branch: current
pr:
  babysit: true
  merge: false                   # true authorizes merging every babysat PR here
  delete_branch: false
hooks:
  pr:
    "*":                         # keyed by the PR's HEAD branch
      before_create: [tap2-version mode:auto]   # after the commit, before the PR opens
      after_create: []           # the moment the PR exists
      before_merge: []           # this run is about to merge
      after_merge: []            # this run observed the merge
    staging:                     # a per-point override for one head
      before_create: []
  work:                          # keyed by the branch the run resolves, under either policy
    "*":
      before_start: []           # starcrew-work: after resolving the branch, before the first cycle
  goal:                          # keyed by the goal folder's name (staged or landed), not a branch
    "*":
      before_slice: []           # starcrew-goal next: after the previous slice merges
      after_close: []            # starcrew-goal close: after the status is persisted
  push:                          # only under commit.branch: current
    "*":
      after_push: []             # right after the push succeeds
worktrees:                       # parallel checkouts: one per branch in a repo, selective workspace in a workspace
  enabled: false                 # true = a run may offer its own checkout (asks; never automatic)
  prune: false                   # remove this run's checkout after its merged PR and hooks; in a workspace asks guarded group remove only when every member is proven
  dir: ~/.sassywares/worktrees   # parent of the per-project managed folder
  create: scripts/worktrees/create  # repo: standalone wrapper (absent/missing uses built-in); workspace: root lifecycle hook, paired with remove
  remove: scripts/worktrees/remove  # repo: standalone wrapper (absent/missing uses built-in); workspace: root lifecycle hook, paired with create
  # repos:                      # workspace only: opt-in members; a missing entry disables the repo
  #   web: {}                    # Git only; declare both create and remove relative to the repo, or neither
  # groups:                      # workspace only: reusable dependency groups of repos: names
  #   core: [api, web]
dogfood:                         # agent QA: a stored procedure that proves a change runs
  enabled: false                 # true lets a plan write Mode: Auto QA rows
  recipe: docs/dogfood.md        # repo topology: the one procedure; never commands here
  # recipes:                     # workspace topology instead: one per repo, keyed by repos:
  #   fe: docs/dogfood/fe.md     # that repo's procedure at its required path
  #   api: false                 # deliberately not dogfooded; no key also skips it
  reports: .sassywares/dogfood/reports       # run output; setup ignores the default
  timeout: 900                   # whole procedure, seconds
  keep: 10                       # run directories kept per bucket: reports/ in a repo,
                                 # reports/<repo>/ in a workspace; a green run prunes its own
tickets:                         # optional ticket entry; no block = ticket-less work unchanged
  tracker: acme                # the project's tracker; a name, not an integration
  operations:                    # optional per-operation override; absent = the harness's tools
    read: skill:tap2-ticket read # skill:<name> [args…] — a project skill
    search: script:scripts/tickets/search  # script:<relative-path> — one executable file
```

`--check` reports drift, actions, and notes: drift fails the check; actions and notes do not. Actions remain visible on every run until resolved. There is no per-project suppression list — declining an action is not a failure, it just leaves the action visible the next time. A `check:` block written by an older setup is harmless: it is reported as one action naming its removal, and `--sync` leaves it byte for byte until you delete it or ask setup to remove it.

A project is one topology or the other. A repo declares one `recipe:`; a workspace declares `recipes:` keyed by `repos:`, and the two forms never coexist — `--check` names whichever form the topology does not use.

`tickets:` is off by default and names no product. With no effective tracker, no ticket handling loads and nothing is offered, and setup's `mode:check` prints one "not configured" note naming the route to set it up — never drift and never a gate. Ask `starcrew-ticket` to set it up. It discovers first: one read-only `scout` dispatch over the project's ticket configuration, plans, docs, ticket references, and local tooling, or the same bounded inspection inline when `scout` is unavailable. An already-configured tracker is named for you to confirm, not asked for again. The orchestrating run also inspects this harness's connected tools and any public documentation itself, and presents those sources separately from the scout's evidence, because a subagent may not see the parent's tools. It presents only connections the evidence supports — an existing CLI, a connected harness MCP, a project-owned script or skill, or a path you supply — never a fixed menu or an MCP-first sequence. It inspects only the tools this harness has connected: a missing MCP is explained and left for you to connect, never installed or configured by the suite. A discovered CLI becomes a project-owned adapter through the same approval and creation gate, never an arbitrary command the resolver runs. It can write project scripts in the project's own conventions, or create a project skill through `starcrew-skill` named `<project>-<what-it-does>`, both only with your consent. It asks permission before one read-only probe of discovered tooling, records the result in a repo checkout as one timestamped, gitignored, scoped observation in `.sassywares/tickets/sessions/observations.jsonl` holding no credentials or ticket contents (a workspace has no ignored checkout, so it refuses there), and never re-probes automatically. Existing repos must ignore `/tickets/sessions/` in `.sassywares/.gitignore` before recording; observations at the former `.sassywares/session/tickets/observations.jsonl` stay there and are not read or moved automatically. Conflicting evidence is shown to you and resolved with you; with no evidence it stops and offers tracker-only only on your explicit approval. An inherited tracker can be used without copying it into the local file. It shows only the proposed `.sassywares/config.yaml` addition or change and explains what each line is used for, then writes only after you approve; it never shows or rewrites the rest of the file, and a cancelled run writes nothing. It names no product of its own and never proposes or chooses one, and keeps every other key and comment. If you decline the connection it stops with ticket operations unavailable, keeping the tracker label only if you explicitly say so. A supplied ticket still starts ticket work on its own: `starcrew-ticket` reads it through the harness's connected tools, or pauses and explains the connection when it cannot. With `tickets.tracker` set, a run with no ticket makes the find/create/skip offer. `tickets.operations` overrides an individual operation with one of two first-class forms, chosen per operation: a project skill (`skill:<name> [args…]`) or one executable file (`script:<relative-path>`). Either form can serve any of the five operations, and an override that is missing, unsafe, or fails stops that operation instead of silently falling back to the connected tools. A project skill uses the same bounded resolver as hooks — inside the configured project or workspace root, never a personal or ancestor copy — and a previously out-of-bound skill belongs at `.agents/skills/<name>/SKILL.md` in that root (or the applicable nested context on the run's path). The config holds pointers, never credentials, and `detect.sh --ticket-op <op>` prints where one operation resolves without running it. The five operations, their JSON contract, the configuration mode, and their approval gates are in [`skills/starcrew-setup/references/tickets.md`](../skills/starcrew-setup/references/tickets.md) and [`skills/starcrew-ticket/references/configure.md`](../skills/starcrew-ticket/references/configure.md); `comment` is ship's one close-out update and `upload` is its separately approved artifact.

### Working in parallel

Two agents in one repo need two checkouts, and a checkout needs a name — a
directory, a namespace, a database. `worktrees:` turns that on:

```text
~/.sassywares/worktrees/shop/
├── .repo        which checkout owns this folder
└── feat-catalog-search/
```

Only Git-registered checkouts under the exact worktree home with managed identity are listed or removed. A fresh branch can inherit settings without a local config.

`enabled: true` makes a checkout **available**, never default: a run asks before it
takes one and otherwise works in the main checkout, because two runs only collide
when they are actually parallel. `starcrew-worktree create` takes one whenever you
ask for it, and a run carrying `worktree:on` has already been told yes.

Use the user CLI's `worktree create|list|remove` or `workspace create|list|resume|expand|reconcile|deliver|remove`. For Git alone no project script is necessary. Setup can scaffold approved custom lifecycle slots in new files only. Configured scripts run from freshly verified bytes after separate trust checks, not by reopening project paths. Missing or denied scripts block the action. Use the project working directory (`SASSY_ROOT`), not the temporary executable's location. The CLI supplies `SASSY_CLI` and, to standalone wrappers, the matching Git operation `"$SASSY_WORKTREE_GIT" "$@"`. Workspace hooks are not Git wrappers.
`worktrees.repos` explicitly enables members (`web: {}` for Git only); its
create/remove hook pair is relative to each repo.
Workspace lifecycle hooks are paired at each scope: the root and a repo-local
scope declare both `create` and `remove`, or neither, with a no-op script as the
counterpart when one side has no work. `--check` and new `create`/`expand`
refuse a single-sided declaration before running hooks or writing; `--sync`
leaves it unchanged rather than inventing or stripping a path. Existing managed
groups keep their pinned hook paths for retry, verified `list`/`resume` and safe
removal; leave those paths in place for retained groups, restore the exact
approved paths if changed, and plan an authorized retirement while the old paths
are still active before changing config. There is no automatic migration or
private-state edit. A required
repo that is not enabled blocks the selection rather than falling
back to its primary checkout. A selective workspace root holds linked checkouts for confirmed working repos (sharing one feature branch, each from its
own base) and detached supporting repos, leaves other/excluded repos and every
primary checkout untouched, and copies only approved root paths declared with
`# sassy-worktree-copy: <path>` in the root create script as isolated files with a baseline under `.sassywares/workspace-worktree/`;
`list`/`resume` verify identity and baselines. A partial create or expansion is
reported as `partial`, never ready; retrying with the original approved selection
verifies existing members and completes only the missing ones, preserving edits.
Expansion is a read-only preview until confirmed and applied: `expand <branch>
--promote <repo> --add-working <repo>` shows the proposed branch/base and current
edits, and only `--apply` promotes an owned supporting checkout in place or adds
an omitted repo on the shared branch. Occupied refs, foreign checkouts, changed
bases, and other selections are refused before mutation; an owned lock journal
under `.sassywares/workspace-worktree/` records progress and reclaims only dead
same-host locks by moving them aside, never deleting unknown work. Runtime is
separate: projects start and stop explicitly using the verified selection and
namespace from `list --env`; there are no runtime config keys. Create hooks
prepare only; guarded removal runs member teardown hooks then root teardown.
Lifecycle declarations are paired (`create` + `remove`, or neither) at both root
and member scope; an explicit no-op is the counterpart when only one side has
work. Legacy single-sided pins remain valid for retry, verified list/resume and safe
removal, but adding the missing path has no automatic apply path: leave the old
paths in place for a retained group, restore exact approved paths if changed, or
plan an authorized retirement while the old paths are still active before
changing config; private state is never migrated or edited. An unavailable endpoint leaves dependent QA not run, never passed.
A new managed workspace requires the user's yes; `resume` verifies an
existing workspace without changing it. Snapshot
refuses a managed root and runs from the primary workspace after reconciliation.
In a selective workspace, reconcile previews approved root copies against the baseline, primary and workspace (deterministic digest; conflict preserves both sides and writes nothing). Ship-time reconcile is part of shipping approval; standalone reconcile needs its own yes; snapshot runs only from the original primary workspace after approved reconciliation and never from the managed root or with linked repos. Each working repo ships its own PR/base/hooks and delivery outcome (`deliver`); supporting repos are never shipped. Group prune runs only after all delivered PRs are confirmed merged, hooks succeeded, unchanged members are proven clean at base, supporting repos have no unpublished commits, approved files are reconciled, no member is dirty, runtime teardown succeeds and the primary config opts in (`worktrees.prune: true`). One merged PR never removes the group; unknown/pending/failed outcomes, dirty/unpushed/unreconciled work and failed teardown retain it, local branch refs survive, and a late partial failure is reported for retry without force or sweeping. `<home>` is probed: the first existing
of `scripts/`, `bin/`, `tool/`, `tools/`, else `tool/` for a Dart/Flutter stack
and `scripts/` otherwise. For a standalone repo, the CLI runs a configured
project wrapper or performs the built-in Git operation when undeclared.
Missing, changed or unapproved scripts never fall back to Git alone. Setup
doesn't add aliases, install dependencies or edit a project manifest.

`create` derives the identity from the branch and prints it — `WT_PATH`,
`WT_BRANCH`, `WT_SLUG`, `WT_NAMESPACE` — so the project's create script derives
`.env`, a database name, or a simulator from one source instead of inventing its
own. `list --env <slug|branch>` hands the same four lines back for scripting.

A new branch starts at the active checkout's HEAD unless you pass `--from`,
even when you run `create` from a linked checkout. The primary owns the pool.
A checkout's branch is cut **untracked**, and `create` prints the upstream it
found — `none` on a fresh branch, and a plain-English warning when an existing
branch tracks something other than its own name. Cut from `origin/staging`, git's
DWIM would have made `staging` that branch's upstream, so the branch's own `git
push` would aim at the base: a run that looks healthy until it ships.

**A checkout's address and its stack are the project's own business.** The suite
derives no address and runs no app: how a checkout is looked at, and what brings
it up or tears it down, live in the project's `create` and `remove` scripts, whose
scaffold slots name where a project writes them. Two checkouts running the same
app collide on the same fixed port unless the project's script keeps them apart,
so a script that needs a per-checkout value derives it from `$WT_NAMESPACE` or
`$WT_SLUG`. Nothing here claims or tracks one, and a collision surfaces in the
project's own command.

A project's `remove` runs four steps in order: **identity** (`list --env`), **stop**
while the checkout still exists, **delete** through the toolbox, then **dispose**
after the tree is gone while `$WT_NAMESPACE` is still set.

It needs `commit.branch: new`: under `current` a run commits where it stands and
never cuts a branch, so nothing would create a checkout. `--check` says so rather
than leaving a switch that cannot fire.

A worktree gets a fresh, empty `.sassywares/session/`, and most providers register
one callback URL, so the usual answer is to copy or link the main checkout's
session in the create script's after-the-checkout slot: a cookie is host-scoped,
while a `localStorage` session is origin-scoped and has to be injected per origin.

New checkouts carry a private ownership record in Git's per-worktree directory.
Older configured checkouts remain recognizable. For a checkout without local
configuration, the pool marker alone never authorizes listing or removal.
`list` reports branch, path, dirty, upstream, and a
state of `merged`, `gone`, or `unmerged`. `remove` refuses a dirty tree, unpushed
commits, or the main checkout, deletes the checkout, and leaves the branch so the
work stays reachable. There is no bulk sweep: removing several is `list`, one
confirmation, then one `remove <slug>` per checkout, sequentially.

`worktrees.prune: true` is the one automatic removal. After `starcrew-babysit`
observes a PR `MERGED` — whether this run merged it or it was already merged —
and every `after_merge` hook has succeeded, it removes the managed checkout the
run is standing in. It runs the project's configured `remove` script with no
`--force`; a dirty tree, unpushed commits, a failed hook, or another checkout is
left in place and reported, and the branch always survives. It reads the opt-in
and the `remove` script from the main/primary checkout's config, the same copy the
worktree toolbox reads, so a stale copy on the branch cannot change what happens.
In a workspace it records that working repo's `merged` delivery proof only from
the `after_merge` caller's observed PR URL and head SHA with hooks ok, a clean
checkout at that commit and live `gh pr view` proof of the merged PR's state,
head, branch, base, repo and local ref — never from the current directory's HEAD.
It then asks guarded group `remove --auto --apply`; the group is removed only
when every working repo has that live merged proof or is proven unchanged clean
at its recorded base, every supporting repo is clean at its recorded base, all
approved copied files are reconciled, configured member and root remove hooks succeed,
no member is dirty or unpublished, and both `worktrees.enabled: true` and
`worktrees.prune: true` are set in the primary config. A broken toolbox or config
fails closed instead of reading as prune-off. One merged PR never removes the
group. `delete-branch:on` runs at merge time, before cleanup; deleting the remote
head or squash-merging never turns into a forced removal or a guessed match — if
the delivered commit/branch cannot be proven against the authoritative PR and
ref, the workspace is retained. Stop and removal progress is recorded in
primary-owned private state outside the editable workspace, so a late partial
failure reports exactly what remains and a retry verifies only missing members
without repeating teardown or undoing delivery; branch refs always survive. The
default is `false`, and there is no background pass or sweep.

With `pr.babysit: true`, close-out stays on the PR while checks or required reviews are pending. `pr.merge` decides what happens **once the PR is ready**: `false` reports readiness and leaves it open; `true` merges it and confirms the result. Goal slices still stay open for their check, and workspace PRs need individual merge approval. With `pr.babysit: false`, close-out skips the watch. An explicit `checkpoint` on `starcrew-babysit` or `starcrew-commit-push-pr` requests a single tick instead of a continuous watch.

### Extending the pipeline

A project adds its own steps by naming a skill that lives in its own `.agents/skills/`. Nothing declared means nothing runs. A hook or ticket skill resolves through one bounded project resolver: nearest `.agents/skills/<name>/SKILL.md` walking from the run's project context up through the configured project or workspace root, inclusive, and never above it or into the harness's personal or native skill search. A missing or escaping skill stops the operation and names the skill and boundary; it is never replaced by a same-named skill in `~/.agents/skills`, an ancestor, or a harness scope. To bring a previously out-of-bounds extension inside the boundary, place it at `.agents/skills/<name>/SKILL.md` in the configured root, or in a nested directory on the run's context path (for a workspace repo `fe` invoked from `fe/`, `fe/.agents/skills/<name>/SKILL.md`), keep its configured name, and commit it. Keys are the **head** branch — the one a PR comes from (for `hooks.push`, the pushed branch, and for `hooks.work`, the branch the run resolves) — and every point can be overridden per head, except `hooks.goal`, which is keyed by the goal folder's name, including its `<type>-` prefix, whether staged or landed; entries may carry args (`<skill> <args…>`).

| Hook | Runs | Typical use |
|---|---|---|
| `before_create` | after the commit, before the PR opens | release artifacts: changeset, release notes, i18n sync |
| `after_create` | the PR was just created | labels, deploy-target comment |
| `before_merge` | this run is about to merge | a final approval gate |
| `after_merge` | this run observed the merge | sync a back-merge branch, tag, notify |
| `hooks.work` `before_start` | `starcrew-work`: once per invocation, after branch resolution and plan landing, before the first cycle | verify the environment, inspect the ticket, prepare an external service |
| `hooks.push` `after_push` | `commit.branch: current` only: after ship's push | notify, trigger a follow-up step |
| `hooks.goal` `before_slice` | `starcrew-goal mode:next`: after the previous slice's merge is confirmed, before the slice is grilled | switch to the bases, pull, migrate, seed |
| `hooks.goal` `after_close` | `starcrew-goal mode:close`: after the goal's status is persisted | post the goal summary, notify, tear down per-slice environments |

Hooks run in declared order, one subagent each, and fail closed: a declared skill that is missing or returns `blocked` stops the run. Which points may write, and how, is stated once in `starcrew-setup`'s `references/config.md` (the hook contract). `hooks.work` is keyed by the resolved branch and runs under either branch policy, including a reused branch; its brief carries the branch, base, checkout, plan or brief, and any ticket identity, but no commit or PR exists yet, and it never changes the checkout. `starcrew-work` names the resolved entries, or says none is declared, before it dispatches them. `before_merge` runs only when this run will merge a ready PR; `after_merge` runs when the watch observes a merge, including a PR already merged when observed. A hook completed in the same run is not repeated for the same PR, hook entry, and head; a different PR or head is a distinct invocation. Goal hooks may do anything except touch the goal itself, as long as every base ends level with its remote; `before_slice` fires before `mode:next` checks the base, and neither is suppressed by `commit.branch: current`.

This is deliberately not a fork mechanism. A project skill that *adds* a step is a hook; one that *restates* our steps is a copy, and copies rot. Rules are not hooks either — those belong in `AGENTS.md`.

### Dogfooding a project

Agent QA is opt-in and stores a **procedure**, not a command. One command can never say "seed first, boot the simulator, wait for the health endpoint, then re-auth if the token is stale" — and that ordering is the only genuinely project-specific part. So the config holds six keys and the work lives in a file:

```text
docs/
└── dogfood.md         committed — ordered steps, one `Prove it:` step per section
                       a workspace keeps one docs/dogfood/<repo>.md per repo instead
.sassywares/
├── config.yaml
├── .gitignore         /session/, /tickets/sessions/, and /dogfood/reports/ — setup-owned (a repo; a workspace root commits nothing)
└── dogfood/
    └── reports/       run logs and artifacts — never committed
        ├── <run-id>/            a repo: one directory per invocation
        └── <repo>/<run-id>/     a workspace: one per repo the invocation runs
```

Setup adds that ignore file on every `repo` run, so turning dogfood on later does not begin with drift. `--check` requires an explicit reports line once dogfood is enabled or that path already exists; with dogfood off and no reports directory it is silent. An omitted `reports` key is not judged, even though the default still applies — a documented limitation, so the check never invents drift for a path nobody wrote. A custom reports path needs its own ignore line; setup writes only the default.

`docs/dogfood.md` is the project's (in a workspace, one `docs/dogfood/<repo>.md` per repo), written by `starcrew-dogfood mode:discover` from what actually worked, and reviewed like code: numbered steps you append to, each with a `Do` and an `Expect`, ending in a `Prove it:` step whose exit code is the verdict. It names no tool, so it outlives whichever browser driver or emulator your harness happens to have this quarter. An optional `**Capture:**` line names the surface a run should photograph — a page, screen, or output, never the tool; absent means capture when the harness can see the surface, and `none — <reason>` is the only refusal. A run captures one image per executed step into the gitignored reports directory and lists it in the summary's `Capture` column, on the happy path as well as a failure, and a capture never changes a verdict.

A run writes one directory per invocation — `reports/<run-id>/` in a repo, `reports/<repo>/<run-id>/` in a workspace, where the id is `YYYYMMDD-HHMMSS` and the path is the run's identity — holding `summary.md` (status, class, one row per section, and the capture index), one log per executed step, and the captures. An older release may have written a legacy `-<label>` suffix (`20261204-215042-messages`); its first 15 characters still order it and it counts as one run, and a new run never writes a label. `dogfood.keep` caps those run directories per bucket, default `10`: a completed green run prunes its own bucket oldest-first, a failed or killed run prunes nothing, and `--check` reports an over-quota bucket as a note, never drift and never a deletion — except a bucket under a repo that is not dogfooded (`false`, or absent from the map), which no run will ever prune and so is not counted.

In a `workspace`, the default invocation covers every repo whose `dogfood.recipes` entry is a path, files each under its own bucket, and prints one rollup line per repo it ran; a repo declared `false`, or absent from the map, is skipped and is never a rollup line. `repo:<name>` narrows the invocation to exactly that repo and is accepted from the workspace root or inside any repo that still resolves the root's config; an unknown name, a `false` name, or a workspace with nothing mapped stops before any run starts with one of three fixed refusals, and a default invocation with nothing to run is a stop too: its rollup names every repo skipped and it exits non-zero. A repo topology accepts `repo:<name>` only for its own folder name. A workspace whose flat `reports/<run-id>/` bucket is left over from the old layout is still counted and named by `--check` once it is over `keep`, because no run maintains that bucket any more; move it under `reports/<repo>/`.

**Upgrading a project that stored the recipe under `.sassywares/`.** The recipe is a project document at `docs/dogfood.md` now; `.sassywares/` holds only run state. The move depends on topology, and the two are never interchangeable.

- **Workspace:** split it — one `docs/dogfood/<repo>.md` per repo, declared as a `dogfood.recipes` map keyed by `repos:`, because an agent dogfooding one repo must never have to read every other repo's procedure. Do not run the single-file `git mv` below here: it puts one combined recipe at the path the split replaces. A workspace with no `recipe:` key but that same pre-P1 file gets the per-repo split too — the reader decides which sections belong to which repo. Here the leftover file is a stop before the map is written while `dogfood.enabled` is `true` (an exit-0 action while it is `false`, never a block), a note after it, and it is never deleted for you.
- **Repo:** stopped by `detect.sh --check` while `dogfood.enabled` is `true` (an exit-0 action while it is `false`, never a block) with the exact move: `mkdir -p docs && git mv .sassywares/dogfood/recipe.md docs/dogfood.md`, then `recipe: docs/dogfood.md`.

A workspace still carrying one combined `recipe:` is stopped too while `enabled` is `true`: split it into one `docs/dogfood/<repo>.md` per repo and declare `dogfood.recipes` keyed by `repos:`. The suite never moves or deletes the file — it is yours.

A QA row is `Auto` only when `dogfood.enabled` is `true` **and** the row names a recipe section with a `Prove it:` step. One without the other keeps the row `Manual`, which is how an unfinished recipe degrades safely instead of turning into a gate that proves nothing. Anything subjective, physical, irreversible, or unobservable stays a human's check — a false `Auto` pass is unrecoverable. The directory also makes a good fence: a run that trips on a step may not edit the recipe to pass, only propose the diff.

Precedence is always explicit token > session instruction > config > skill default. `starcrew-setup` writes only required local declarations and explicit overrides. The full schema, resolution chains, and the three topologies are in [`skills/starcrew-setup/references/config.md`](../skills/starcrew-setup/references/config.md).

Workspace snapshot state and optional exclusions live beside the workspace config:

```text
.sassywares/
├── config.yaml
└── workspace/
    ├── .gitignore    optional exclusions for the user CLI's snapshot
    └── mirror/       the side clone, excluded by the script itself
```

### The routing block

Setup also writes `AGENTS.md` — the file an agent reads before anyone tells it a suite exists — with a routing block between `<!-- sassywares:skills v7 -->` markers: what the suite is, where each anchor lives, and which gates a run keeps. With approval, setup creates a missing `AGENTS.md` from the shipped template or appends a missing block to an existing file without changing its other lines. Every path in it comes from the resolved `artifacts.*` values, so a project that moved its plans, its glossary, or its strategy is described correctly, and the strategy route is named whether or not the file has been written yet, with `starcrew-strategy` beside it. Routing instructions belong in `AGENTS.md` only: setup does not copy them into per-harness files or touch `CLAUDE.md` for routing. Routing edits preserve unrelated content, but staging and committing the whole file happens only after setup's ownership, approval and index-safety gate; mixed or uncertain files are blocked. This is separate from the approved missing-role wiring procedure.

`mode:check` reports missing or out-of-date routing as a nonblocking action. It does not change the file. If you choose not to add a block, the action will still appear on later checks. Sync leaves matching and newer blocks alone. `--no-agents` skips routing writes. Neither check nor sync rewrites the config.

An older version number does not prove that a block is safe to replace. If sync refuses a replacement, including for an unrecognized older block, `--sync --write` and approval do not override that refusal. Keep your block or compare it with the current template, reconcile the differences manually while preserving project instructions, then run check again. Repair missing, repeated or out-of-order marker pairs by hand. If setup can’t read or compare the blocks, it reports the error rather than calling the block stale and leaves `AGENTS.md` untouched.

In a `workspace` the block goes at the workspace root always, and into a nested repo only when that repo already keeps an `AGENTS.md`: setup writes both lists into the report, and never invents an `AGENTS.md` in a repo that never had one. Nothing commits it — the root isn't a repo, so the block rides the next snapshot.

### Role model guidance

The five canonical roles and upstream NOTICE ship in `assets/roles/` but delivery does not register native agents. Setup inspects the running harness's documented scopes, previews genuinely missing roles and wires them only after approval. Existing, stale, conflicting, unavailable and newly wired roles are reported separately. Check never wires; the config check (`detect.sh --check`) does not inspect roles.

**Model choices are a separate, opt-in conversation.** Once all five roles are ready, including when a previously partial setup is completed, `starcrew-setup` asks once: “Your agents are ready. Would you like to customize their models?” A partial or unavailable roster is reported honestly, without the readiness question. Check mode never prompts or wires roles, and `detect.sh --check` does not inspect roles. Accepting the question starts inspection and recommendations only; declining changes nothing. You can also ask for advice later, separately from setup, check, wiring and wiring approval.

A separate explicit request to set, change, or clear a model can use the running harness's documented native settings where the assistant can safely perform the edit. Setup previews the exact private target and change, discloses possible effects beyond Starcrew roles, asks for explicit approval, preserves unrelated fields and prompts, and verifies the saved result. Shared, managed, ambiguous or unsupported targets are not edited; unavailable choices are never substituted. Advice and wiring approval do not authorize an edit. The write route is `references/apply-role-models.md`, distinct from read-only `references/role-models.md`; no separate model store or dispatch override is introduced.

Inspection and recommendations are **read-only** and report, per bundled role (`scout`, `worker`, `reviewer`, `simplifier`, `validator`), the effective model and the documented source that supplies it — an explicit role choice, a settings layer and scope, or an inherited session or harness default — or `unknown`/`unavailable` when the running harness's own docs do not establish a fact. It identifies the running harness and version, cites the evidence source for its facts, and uses the harness's documented read-only inspection when available; a refresh or reload step is reported only when documented for that harness and version, never as an unverified reload instruction. It establishes the documented option inventory, role model field, applicable scopes, precedence, inheritance, trust gate, availability, and supported private scopes — a user-wide scope and, only where the harness documents a safe private local scope, a per-project one — without reading credentials, guessing an alias or provider, or inferring capability, cost tier, or provider equivalence from a model name. It fails closed per role: one unknown fact makes that role's unsupported parts unavailable without blocking honest reporting of the others, and an empty or unverifiable option inventory yields no speculative choice. Before naming any concrete recommendation under any recommendation choice, it verifies current-session availability through a documented read-only capability accessible now: recognized syntax, known aliases, configured pins, and file or fixture contents are not availability evidence. When availability cannot be verified, it withholds named recommendations — including tentative, example, illustrative, or conditional ones — keeps existing pins, reports the evidence gap, and never defers verification to save/apply or requests write access for it; current-state reporting and observational inheritance remain separate from proposals.

Recommendations are offered in natural language — **Recommended**, **Use my current model for everything**, or **Customize** — only when asked, and a recommendation itself writes nothing. **Recommended** suggests verified choices only for roles without an existing explicit choice, preserves every existing choice, flags an unavailable or unverifiable existing pin without proposing a replacement for it, and leaves native inheritance in place when the verified current model already covers a fresh unpinned roster. **Use my current model for everything** means follow the active session at dispatch, not save today's model as a pin; **Customize** maps requirements only to verified options. Current and proposed values are always reported separately, and advice never applies or clears a choice; a separately requested native edit has its own approval.

An optional, **provider-neutral** section plainly labeled `Role model guidance` in the project's existing docs can describe what each role needs — for example a fast scout or a careful reviewer. It is read only when you ask for recommendations, never during setup or check, and is advice only: not configuration, a permission grant, or a concrete model or provider assignment, with no dedicated config key or generated team policy. Concrete choices stay personal and outside Git. Unsupported scopes are reported honestly, never emulated by shadowing a native definition or adding a runner.
