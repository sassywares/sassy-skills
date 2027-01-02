---
suite: sassy-skills
artifact: reference
generated_by: starcrew-setup@1.0.0
---

# Project config

Each scope can own one `.sassywares/config.yaml`: global at home, defaults in an inheritance-only folder, workspace at its coordinating root, project in a repo or non-Git folder. A file is optional. Write only required local identity, confirmed membership and explicit overrides. Preserve existing values, even when equal to inherited ones, and keep examples short and commented. Never snapshot the effective config. The full example below is a schema illustration, not an init template.

## Checking one file offline

`scripts/detect.sh [--root DIR] --validate-config[=KEY]` needs Node.js 18+
and the bundled parser. Read only `DIR/.sassywares/config.yaml` (default
cwd); no parent search, probing, defaults, execution or authorization.
Expect one UTF-8 YAML 1.2 mapping (up to 1 MiB, 32 levels), string keys,
typed values and no duplicates, explicit tags, anchors, aliases or merges.
Quote wildcard keys and numeric-looking names. Both flow and block lists
work. Unknown keys fail validation. Optional `scope` (global, defaults,
workspace or project) and boolean `inherit` are source metadata.

Success: `{"valid":true}`. A dotted key of literal, dot-free segments such
as `pr.merge` adds just its declared `value`; request the enclosing map for
keys containing dots. Errors go to stderr: 1 for a missing file, invalid
declaration or absent requested key; 2 for usage or runtime prerequisites.
Do not combine with other modes. Use `--check` for project consistency:
single-file validation does not check topology, required siblings, Git refs,
path containment on disk, or extension availability.

## Effective queries (read-only, Node.js 18+)

The registered CLI presents results for people when all three standard streams share a terminal. Its interactive `help` browser is read-only; `--help` never waits. Use the detector below or capture CLI stdout for structured results. Do not parse the display, turn examples into approvals or ask the person to transcribe commands. For unattended calls keep stdin noninteractive; separate permission and workflow gates still apply.

Use `scripts/detect.sh [--root DIR] [--scope project|workspace]` with
`--get KEY[,KEY...]` or `--explain KEY`. Use them for specific fields not in an operation projection. They return JSON with `scope`, `root`,
`projectRoot`, `workspaceRoot` and `member`, then `values` keyed by the
requested names or one `key`, `value`, source `layers` and per-leaf history.
Use the containing map for literal keys with dots or commas. An absent
optional scalar reads as null. Exit 1 for resolution errors (no partial
answer), 2 for usage or runtime prerequisites. Diagnostics go to stderr.

- Project scope (default): walk from DIR or cwd to the nearest configured
  project, direct member named by a workspace’s own `repos` map, or Git root;
  otherwise use DIR. An ordinary config is a project boundary. A folder
  with `scope: defaults` supplies settings without creating one. Only the
  home file can use `scope: global`; home is always personal, never a project
  because of that file. Use real directories and regular config files, not links.
- Workspace scope requires an applicable `scope: workspace` or legacy
  `git.repo: workspace` boundary. The workspace owns shared decisions such as
  `commit.branch`; incompatible explicit member requirements block the
  affected query. Check the current member, or all declared present members
  from the workspace root. Repository-owned values such as `pr.merge` and
  `git.base_map` use the selected member’s layers, with `repos.<member>`
  supplying its wildcard base before its own overrides. A project run uses
  its own effective policy. Topology, membership and source directives never
  inherit. The active root owns project-relative paths; member paths use the
  member root. Existing symlinks must not lead outside that boundary.
- From lowest to highest: suite defaults, personal `~/.sassywares/config.yaml`
  (including for projects outside home), ancestors from far to near, local
  declarations, then optional `--session JSON` and `--request JSON` mappings
  of explicit settings. Omit unspecified keys. Maps merge by key; lists
  replace, including `[]`; `false` is explicit. `inherit: false` cuts off
  higher layers, including personal, not descendants. A new query reads
  current files. Invalid declarations are reported; only dependent reads
  fail. Unreadable layers and ambiguous discovery stop resolution.
- These are values and sources, **not approvals**. A request token is not
  standing configuration (notably for direct pushes below). No command runs
  an extension, grants permission, registers a project or saves a choice.

## Discovery

Use the shared runtime for setup and the standalone CLI. Select a scope independently of the file supplying preferences. Only local declarations belong to an edit; an inherited source is never a fallback write target. Legacy readouts use the same runtime. `<CLI>` denotes the registered user command, never a project path. For a missing user installation point at README Installation; never install tools during project setup.

## Precedence

```
explicit token in the request  >  instruction in this session
>  applicable config layers (nearest override first)  >  skill default
```

**A token is explicit only when the caller supplied it.** Three sources qualify:

1. the user typed it in the request;
2. an approval gate earlier in the same run authorized that side effect;
3. the run's own orchestration decision, already recorded in its gate summary —
   for example `starcrew-ship` passing `babysit:off` because its step 6 owns the
   babysit, or `starcrew-work` forwarding `branch:current` because its step 2 cut
   the branch and the gate showed it.

What never qualifies is **this skill's own default**. Once a default sits in the
slot, nothing downstream can tell it apart from the user's choice, so it
silently outranks the project's config. A skill defers to config by **omitting**
the token, never by passing a value it invented. That is how `commit.branch`
became unreachable while every skill still read as if it explained the rule.

## Workflow contract

At direct entry use this user skill’s `scripts/detect.sh --root DIR --scope project|workspace --context OP`. Use project for independent work. For coordination select workspace explicitly, check shared policy at the root and refresh each member from its own checkout with that scope before fan-out. A conflict or a blocked dependency stops its action. Never merge sources in a brief or infer the scope from where a preference came from.

- Keep the returned `runId` across connected skill handoffs and pauses. Refresh at each handoff, on resume and after checkout moves: e.g. `--context work` → `--context ship --run-id <runId>` → `--context pr --run-id <runId>` → `--context babysit --run-id <runId>`. Pass the same start and scope options, updated for the active checkout. Recheck live Git, targets and user decisions before effects. A changed proposal returns to its gate.
- Give leaf agents only the task’s resolved paths, decisions and explicit choices. Query extra fields only when needed (`--get knowledge.write`, `--get artifacts.plans`, `--get dogfood.enabled`, `--get tickets.tracker`). Preserve explicit request/session inputs on auxiliary queries. Request overrides last one query. Never forward a default as authorization. Ticket re-reads, approval, upload and dedupe checks are always live.
- The outer caller finishes with `--complete-context <runId>` on completion, not while paused or between skills. Independent runs and distinct projects/scopes need new IDs. Never guess an ID or retry corrupt/busy state as fresh. After expiry resolve afresh and repeat gates.

### Configured effects

This applies equally to direct and delegated runs. A true setting requests an effect. Neither it, an inspection path, nor a selection ID is approval. Use the trusted host API in this user skill’s `scripts/runtime/actions.mjs`:

1. Preview `selectActions({start, scope}, event)` for the **current** event, with any applicable session/request inputs. Use `{kind:'hook',group,point,subject}` (subject = actual head, or full goal folder for goal), `{kind:'ticket',point:operation}`, or `{kind:'push'|'merge'|'delete'}`. One selection per occurrence in declared order. An absent hook skips; never substitute for a configured but unavailable action. Keep merge and deletion separate; a fan-out, slice restriction, or user veto still wins. A live explicit user choice independent of settings retains its own gate, never manufactured from a default or used to bypass a denial.
   When a workflow pauses for a separate **standing** review, call `reviewAction(options, selection, ask, payload)` with the same inputs and the trusted in-window picker (see `harness.md`). The caller waits for verified setup readback and automatic re-selection. It receives `ready` only for the matching allowed request, otherwise `withheld` with a reason. Neither status runs anything. Report any returned `review` separately; never retry on interruption or change. On `ready` refresh workflow gates, then use the same selection below without a second prompt. Use the normal first-use route below for a one-time choice.
2. After separate workflow approval and fresh head, target and scope checks, call `useAction(options, selection, invoke, ask, payload)` once per selected action. It uses `withPermission` for fresh inspection and any required source review. Only a trusted synchronous human UI may supply `ask` (see “Permission review” in `harness.md`); omit unattended. A matching standing grant needs no picker. Withhold on denial, required input unavailable, change or any result other than `used`. Stop dependent steps; report unrelated work separately. Never retry an uncertain effect automatically.
3. Perform the exact approved operation **inside** the callback. For skills, dispatch only the verified entry `bytes`, verbatim `args` and bounded brief; bind every reference, helper and other skill read to `files.paths` and `files.read(name)`. Never reopen the target, search by name or issue a path to a worker. For ticket scripts the runtime itself executes a private copy of the inspected bytes with the approved payload. If the host cannot bind reads or execute inline, stop as unavailable. Lifecycle and automatic cleanup use the registered CLI’s own runtime checks, not this host callback. Follow “Permission review” in `harness.md` before invoking them, including its agent-command prompt suppression.

## Schema

```yaml
artifacts:
  plans: docs/plans
  sketches: docs/sketches
  solutions: docs/solutions
  handbooks: docs/handbooks
  concepts: docs/concepts.md
  strategy: docs/strategy.md
knowledge:
  read: [docs/solutions, docs/concepts.md]
  write: true
git:
  repo: origin              # <remote name> | workspace | none
  base_map:                 # head branch -> the base it targets
    "*": staging            # ordinary work branches from and targets staging
    staging: main           # staging releases to main
  remote: owner/backup      # workspace only: the snapshot mirror
  mirror_branch: main       # workspace only: the mirror's branch
repos:                      # workspace only: sibling dir -> PR base
  fe: dev
commit:
  branch: new               # current | new
pr:
  babysit: true
  merge: false
  delete_branch: false
hooks:
  pr:
    "*":
      before_create: [tap2-version mode:auto]
    staging:
      before_create: []
  work:
    "*":
      before_start: []        # starcrew-work: after resolving the branch
  goal:
    "*":                       # keyed by the goal folder's name (staged or landed)
      before_slice: []         # starcrew-goal mode:next: after the previous slice merges, before the grill
      after_close: []          # starcrew-goal mode:close: after the status is persisted
    # migration-v2:            # one goal folder, by full name
    #   before_slice: [db-migrate mode:auto]
  push:
    "*":
      after_push: []          # commit.branch: current only
worktrees:
  enabled: false              # true = a run may offer its own checkout
  prune: false                # true = remove this run's checkout after a merged PR and its hooks
  dir: ~/.sassywares/worktrees     # parent of the per-repo folder; ~ is allowed here
  create: scripts/worktrees/create  # this project's prepare step; absent = built-in
  remove: scripts/worktrees/remove  # this project's teardown; absent = built-in
  # repos:                   # workspace only: members enabled for checkouts
  #   api: {}                 # Git only; declare both create and remove, or neither
  #   web: {}
  # groups:                  # workspace only: reusable groups of enabled members
  #   core: [api, web]
dogfood:
  enabled: false              # true = starcrew-plan writes Mode: Auto QA rows
  recipe: docs/dogfood.md     # the procedure — a project document, reviewed like code
  # recipes:                  # workspace only: one recipe per repo, keyed by repos:
  #   <repo>: docs/dogfood/<repo>.md    # a path, or false — deliberately not dogfooded
  reports: .sassywares/dogfood/reports       # run output, never committed
  timeout: 900                # whole procedure, seconds
  keep: 10                    # runs kept per repo; a green run prunes the oldest
tickets:                     # optional ticket entry; no block = ticket-less work unchanged
  tracker: acme             # the tracker this project uses; a label, not an integration
  operations:                 # optional per-operation override: read, search, create, comment, upload
    read: skill:acme-ticket read      # skill:<project-skill> [args…]
    search: script:scripts/tickets/search   # script:<relative-path>
```

| Key | Default | Meaning |
|-----|---------|---------|
| `artifacts.plans` | `docs/plans` | Where `starcrew-work` lands staged plans and goal folders after branch selection (`<type>-<slug>/goal.md` plus slice plans) |
| `artifacts.sketches` | `docs/sketches` | Where `starcrew-sketch` keeps an explicitly requested standalone sketch board. Plan-linked boards ignore this key and save beside their plan under `<plan-directory>/sketches/`. Optional; either folder is created only when a board is kept, never by setup, check, or preview |
| `artifacts.solutions` | `docs/solutions` | Where `starcrew-compound` writes learnings |
| `artifacts.handbooks` | `docs/handbooks` | Where `starcrew-docs` writes handbooks, and one of the document sets its review walks |
| `artifacts.concepts` | `docs/concepts.md` | The glossary file compound maintains. When the config is silent and a root `CONCEPTS.md` exists, that root file is the glossary |
| `artifacts.strategy` | `docs/strategy.md` | The strategy file `starcrew-strategy` writes and revises — where direction is decided. Absent is not drift: the file appears on the first write |
| `knowledge.read` | `[docs/solutions, docs/concepts.md]` | Paths scouted for prior learnings |
| `knowledge.write` | `true` | `false` = this project takes no learnings |
| `git.repo` | `origin` | Remote name, or a reserved value (below) |
| `git.base_map` | probed `"*"` | Head branch → the base it targets. `"*"` is required |
| `git.remote` | mirror of `git.repo` | Workspace only: mirror remote (URL or `owner/name`) |
| `git.mirror_branch` | `main` | Workspace only: the branch the mirror pushes to |
| `repos` | `{}` | Workspace only: repo dir name → the base its PRs target |
| `commit.branch` | `new` | Resolved once per run, before the first change. `new` never commits on a base branch: `starcrew-work` and `starcrew-debug` cut a branch first. `current` commits where you stand, base branch included, and the close-out pushes it to its upstream with no PR |
| `pr.babysit` | `true` | Whether close-out keeps watching the PR it opened until readiness, a real blocker, a terminal PR state, or the watch budget. Pending CI does not end the watch. |
| `pr.merge` | `false` | What to do at readiness: with `true`, merge a single authorized PR; with `false`, report it ready and leave it open. Does not control whether to keep watching. |
| `pr.delete_branch` | `false` | Delete the head branch once merged |
| `hooks.pr.<pattern>.<point>` | `[]` | Project steps, keyed by the PR's head branch |
| `hooks.goal.<goal-folder>.before_slice` | `[]` | Project steps as `starcrew-goal mode:next` picks a slice, keyed by the goal folder's full name, `<type>-<slug>`, staged or landed (see Goal hooks) |
| `hooks.goal.<goal-folder>.after_close` | `[]` | Project steps as `starcrew-goal mode:close` persists the status, keyed by the same full folder name |
| `hooks.work.<pattern>.before_start` | `[]` | Project steps after branch resolution and before work starts, keyed by the resolved branch (see Hooks) |
| `hooks.push.<pattern>.after_push` | `[]` | Project steps after a push, keyed by the pushed branch (see Hooks) |
| `dogfood.enabled` | `false` | `true` lets a plan write automated QA rows. Absent means `false` — manual QA, today's behavior |
| `dogfood.recipe` | `docs/dogfood.md` | A `repo` topology's one procedure, which `starcrew-dogfood` executes — the project's own document, next to its plans and concepts. Its `Prove it:` step is the verdict. Point it at an existing runbook only if that runbook is already in this format. In a `workspace` it is drift: the map below replaces it |
| `dogfood.recipes` | `{}` | `workspace` only: repo folder → that repo's procedure, `docs/dogfood/<repo>.md`, or `false` for a repo that is deliberately not dogfooded. Keyed by `repos:`, so a key naming no repo is drift; a repo left out is one note and exits 0 |
| `dogfood.reports` | `.sassywares/dogfood/reports` | Where a run writes its summary, step logs, and artifacts. `--check` judges an explicit key in a `repo` topology once `enabled` is `true` or that path exists; an omitted key is not judged, and a custom path needs its own ignore line |
| `dogfood.timeout` | `900` | Wall-clock for one run. A timeout is a failure, never a hang |
| `dogfood.keep` | `10` | How many run directories one repo keeps. An integer `>= 1`, counted in invocations, not sections. A legacy `<id>-<label>` directory counts as one run. The next completed green run prunes oldest-first; an over-quota set is a `--check` note, never drift |
| `tickets.tracker` | absent | The project's tracker, as a name or short label. Its presence means a run may offer existing/create/skip when no ticket was supplied; without it, only a supplied ticket starts ticket work. It selects no provider and stores no credential |
| `tickets.operations.<op>` | absent | One override for `read`, `search`, `create`, `comment`, or `upload`. `skill:<project-skill> [args…]` loads a project skill; `script:<relative-path>` executes one project file. A configured override is authoritative: if it is missing or unusable that operation stops, and a run never falls back to the connected tools. `tickets.tracker` is required when any operation is declared. [`tickets.md`](tickets.md) owns the operation contract |
| `worktrees.enabled` | `false` | `true` lets a run *offer* its own checkout; it asks, or takes one on a `worktree:on` token, and works in this checkout on `worktree:off`. Needs `commit.branch: new` |
| `worktrees.prune` | `false` | `true` lets `starcrew-babysit` remove the managed checkout the run is standing in after it observes the PR merged — including one already merged — but only after every `after_merge` hook succeeded. In a workspace it records that working repo's delivery proof and asks guarded group `remove --auto`, which removes the group only when every working/supporting member is proven clean and delivered, copies are reconciled, and project teardown succeeds; one merge never removes the group. It never forces, never sweeps, and leaves checkouts/workspace and branch refs in place on a refusal or failure. It is not the retired toolbox `prune` and not `git worktree prune`: nothing is classified or swept, only the one checkout this run took. Needs `worktrees.enabled: true` to have a checkout at all |
| `worktrees.dir` | `~/.sassywares/worktrees` | Parent of the per-repo worktree folder. The one path here that may be absolute or `~/` |
| `worktrees.create`, `worktrees.remove` | absent | In a repo, the project wrappers (absent uses Git alone; an unusable declaration blocks). In a workspace, the root hook pair inside the toolbox, relative to the primary workspace: declare both paths or neither, with an explicit no-op counterpart when one side has no work. A single-sided declaration is drift and refuses new create/expand. Invalid workspace hooks are drift and prevent lifecycle work. |
| `worktrees.repos.<repo>` | absent | Workspace only. A repo in this map is enabled for working or supporting checkouts. Use `{}` for Git-only or declare both `create` and `remove` relative to that repo's primary checkout, or neither. A missing entry disables the repo. |
| `worktrees.groups.<name>` | absent | Workspace only. Inline list of enabled worktree members (e.g. `core: [api, web]`). Groups don't select themselves. |

Relative paths resolve from the primary workspace or member, never the caller's cwd. `worktrees.dir` can be absolute or start with `~/`. See [workspace lifecycle](#lifecycle--worktreescreate-and-worktreesremove).

## `tickets` — optional ticket entry

Ticket work is opt-in and tracker-agnostic. `tickets.tracker` names the project's
tracker; `tickets.operations` points individual operations at a project skill or
script. With neither, nothing changes: no ticket handling loads and no tracker
product is offered.

One entry per operation, and an operation without an entry uses whatever tracker
tools the harness has connected. Both override forms are first-class, and either
can serve any of the five operations — they are not interchangeable in syntax:
`skill:<project-skill> [args…]` loads a project skill, and
`script:<relative-path>` executes one executable file inside the project. There
is no shell evaluation of the value, no credential belongs here, and an
unusable override is drift — never a silent fallback. A project skill resolves
through the same bounded resolver as hooks: from the run's project context up
through the configured project or workspace root, inclusive, nearest
`.agents/skills/<name>/SKILL.md` first; never search above that root or the
harness's personal or native skill scopes. A missing, invalid, or escaping
skill stops the operation and names the skill and boundary. Use the configured-effects contract above, never a path or harness name search. To bring an out-of-bounds
extension inside the boundary, place it at `.agents/skills/<name>/SKILL.md` in
the configured root or in a nested directory on the context path (see Hooks →
Contract).

[`tickets.md`](tickets.md) owns the five operations, the JSON request/result
contract, the approval gates, and the fail-closed rules. Setting the block up
for a tracker the user has already chosen is `starcrew-ticket mode:config`: it
discovers first — one read-only `scout` dispatch, or the same bounded inspection
inline when `scout` is unavailable — confirms a tracker the project already
records, presents only connections the evidence supports, asks permission
before one read-only probe and stores the result in the local session history,
previews only the proposed addition or change with what it is used for, keeps
every other key, and writes only after approval. In a repo topology, setup's
init ensures `/tickets/sessions/` is ignored; a workspace or non-repo root has no ignored
store, so the observation writer refuses there rather than writing. It never
proposes or selects a tracker, and a project that leaves the block out keeps
ticket-less work unchanged.

## `check.accept` — removed

The key is gone. A finding is reported on every run as a nonblocking action,
and no config value suppresses one: declining a finding is not a failure, and
there is no way to record the decline.

An older config may still carry the block. That is compatible, never drift: the
check reports one action labelled `check.accept` naming the deletion, and
`--sync --write` leaves the block byte for byte, in whatever shape it was
written — inline list, block list, or a header with a trailing comment. Deleting
the `check:` block is the whole cleanup. Setup deletes it only when the user asks,
never as part of a sync or template merge, and no check block is ever generated;
there is no replacement key and no migration to run.

```yaml
# check.accept is gone — delete this block if it is still in the file
check:
  accept: [agents-md]
```

## `git.repo` — the three topologies

| Value | Meaning |
|-------|---------|
| a remote name (`origin`) | This folder is the repo. Git commits, PRs, and babysit are normal |
| `workspace` | Not a repo at this root. Repos live below; this folder's glue is versioned by the snapshot mirror |
| `none` | Deliberate off-switch. No git anywhere here |

`workspace` and `none` are reserved words; a remote cannot be named either.

`base_map` is repo-only. `remote` and `mirror_branch` are workspace-only and
describe the snapshot mirror — in a repo config the remote is simply
the value of `git.repo`.
In a workspace config, both describe **the snapshot mirror**: where it pushes,
and its branch.

### Workspace layout

Fixed, so nothing has to be guessed:

```text
.sassywares/
├── config.yaml
└── workspace/
    ├── .gitignore    optional exclude patterns, one per line
    └── mirror/       the side clone, untracked
```

This is the only ignore file. There is no `.gitignore` at the project root, and
setup does not touch one that exists. The mirror is excluded by the script
itself, so no pattern is needed for it.

`.sassywares/workspace/.gitignore` is a pattern list for the sync, and it is
itself synced into the mirror, where git honors it for paths under
`.sassywares/workspace/`. Two safeguards keep a broad pattern from silently
dropping required metadata: the sync includes `config.yaml` and
`workspace/.gitignore` ahead of every user pattern,
and the mirror stages with `git add -A -f`. Anchor patterns with a leading `/`
when you mean the workspace root.

The user CLI supplies `workspace snapshot`. Never install the script in a project or run it during setup.

### What each topology does

| Step | remote | `workspace` | `none` |
|------|--------|-------------|--------|
| plan, cycle, work, review, validate | normal | normal | normal |
| compound, docs | normal | normal, at the root | normal |
| commit | `git commit` | no `git commit`; run the snapshot | refused, one line |
| PR, ship's PR step, babysit | normal | per affected repo (below) | refused, one line |
| snapshot | not used | the commit mechanism | not used |

In `workspace` and `none`, changes still land on disk. Nothing is silently
dropped; the refusal names why and what to run instead.

## `commit.branch` — decide once, before code

Resolved once per run, by the entry skill (`starcrew-work`, `starcrew-debug`),
**before the first change**, through `starcrew-setup/references/branching.md`. Not at commit time: committing first and
re-branching later leaves the commits on a base branch, and cutting the new
branch from `origin/<base>` then leaves them behind entirely.

| Value | Meaning |
|-------|---------|
| `current` | Commit where you stand, even on a base branch, then push the branch to its upstream (never forced) with no PR. An explicit statement that this repo's work in progress is acceptable |
| `new` (default) | Never commit on a base branch. Cut one first, then stay on it for the rest of the run |

A branch that is already checked out and is **not** a base is reused, whatever
the config says. That is what makes a second phase, a resumed run, or a later
`starcrew-work` converge on the branch the first one cut instead of cutting
another.

A base is **any `base_map` value**, plus the remote default — not the remote
default alone. In the config above `staging` is a base because `"*"` targets it,
even though `origin/HEAD` is `main`. Comparing only against `origin/HEAD` is how
phase work once got committed straight onto `staging`.

Under `current` the close-out skips the PR pipeline: `pr.*` and `hooks.pr.*`
are ignored (`before_create`, `after_create`, `before_merge`, `after_merge` never
run), and there is no babysit or merge. `hooks.push.after_push` runs (see Hooks),
and so does `hooks.goal`, which is not PR-keyed. A non-fast-forward push stops
the run.
Only this config value triggers it. A typed `branch:current` token, or the one
skills forward to `starcrew-commit`, does not suppress the PR.

The `branch:infer|current|new` token on those skills overrides this key for one
run, for branching only; a `worktree:on|off` token answers the checkout question
`branching.md` asks at step 6 and leaves that branch policy alone. The no-PR
close-out follows the config `commit.branch: current` regardless of the token;
`infer` means this key decides. In a workspace the key is resolved from the
workspace config for the whole run, one branch name in every repo; a nested
repo whose own `commit.branch` disagrees is drift, because one run cannot follow
two policies.

## Resolution chains

**Effective repo.** Inside a git work tree, the nearest toplevel is the repo —
even when the resolved config says `workspace`. Ran from `fe/`, work commits in
`fe/`. Ran from the workspace root (no repo), the workspace rules above apply.

**Base branch of a head.** `base_map` answers one question — *given this head,
what does a PR target?* — so there is no free-floating "default branch":

```
feature/x  --base_map["*"]-->     staging  --base_map[staging]-->  main
```

1. `base_map[<head>]` — the exact rung
2. the longest matching family key (`release/*`) — a nested rung
3. `base_map["*"]` — ordinary work
4. stop and ask; never guess

A rung is a release edge: standing on `staging`, a PR targets `main` without
anyone passing `base:main`. Add a rung for any branch that releases elsewhere; a
three-rung ladder is just one more line. The map must be acyclic, and `"*"` must
exist — that is the rung everything falls back to.

The probed remote default is only useful as a hint for `"*"`: it tells you where
the repository considers work to land, not what every branch targets. Confirm it
before writing.

`--head <branch>` prints the resolution for one head: the base (repo topology)
and the PR, push, and worktree hook points; it is read under `--check`, or under
`--branch`, where it names the branch to classify. `--goal <goal-folder>` prints the two
goal points the same way, under `--check`; it takes the goal folder's full name,
`<type>-<slug>`, because that is the `hooks.goal` key — a bare slug does not match. Use them instead of merging maps by
hand.

A workspace has no branch of its own. Use the selected member’s effective base map: the inventory supplies a wildcard before local overrides, not a substitute for the repository’s effective map. Confirm a probed remote default; stop on an unknown base.

**Branch name**, one per run. Derived once from the plan slug or topic when the
run starts, then used in every repo. The branch is cut at the start of the run,
not at commit time, so every repo sits on it before any change exists; each
repo cuts from its own upstream base and reuses the name in the others.

Cut from the base, then verify:

```
git fetch <remote> <base>
git checkout -b <name> <remote>/<base>
git merge-base HEAD <remote>/<base>   # must be <remote>/<base>
```

An ancestry check that fails means the branch was cut from the wrong base —
recreate it. Never leave a PR aimed at the wrong base.

**Mirror remote**, in order: `SASSY_WORKSPACE_REMOTE` → the mirror's own
`origin` → `git.remote` → stop and say setup is incomplete. The value may be an
`owner/name` shorthand, a URL, an scp-style remote, or a local path; the
shorthand expands to `https://github.com/owner/name.git`, everything else is
used verbatim.

**Mirror branch**: `SASSY_WORKSPACE_BRANCH` → the mirror's own
`refs/remotes/origin/HEAD` → `git.mirror_branch` → `main`.

**Knowledge read.** Every path in `knowledge.read` that exists is searched for
prior learnings; a path that does not exist is skipped with one line. Absence of
matches is a fact worth stating, never evidence that no similar problem exists.

## Hooks

A project injects its own steps into the work and PR lifecycles. They run by the skill that
owns the moment, so they fire whichever pipeline the user started. Nothing
declared means nothing runs.

**Keys are the head branch** — the branch the PR comes from, never the one it
targets. `hooks.pr.staging` means *PRs whose source is staging*. The exception is
`hooks.goal`, keyed by the goal folder's full name, `<type>-<slug>`, staged or
landed (see Goal hooks below).

| Key form | Matches |
|----------|---------|
| `staging` | that exact head |
| `release/*` | a family; only one trailing `*` is allowed |
| `"*"` | every other head |

| Point | Owner | Fires |
|-------|-------|-------|
| `before_create` | `starcrew-commit-push-pr` | after the commit, before the push and the PR create |
| `after_create` | `starcrew-commit-push-pr` | the PR was just created — not on an update |
| `before_merge` | `starcrew-babysit` | the PR looks ready **and** this run will merge it |
| `after_merge` | `starcrew-babysit` | this run observed the PR merged |
| `hooks.work.before_start` | `starcrew-work` | once per invocation, after branch resolution and plan landing, before the first cycle |
| `hooks.push.after_push` | `starcrew-ship` | right after a successful push under `commit.branch: current` |
| `hooks.goal.before_slice` | `starcrew-goal` | mode:next, once the slice is picked and the previous one's merge is confirmed, before the base check |
| `hooks.goal.after_close` | `starcrew-goal` | mode:close, once the goal status is persisted |

**The worktree points are gone.** `hooks.worktree` is a named error in `--check`: what a checkout prepares and disposes now lives in `worktrees.create`/`worktrees.remove` (see Lifecycle), so a shell script no longer dispatches a skill and there is no handshake to solve. Move an `after_create` step into the create script's after-the-checkout slot and a `before_remove` step into the remove script's stop slot.

`hooks.work` has the same shape and branch-pattern resolution as `hooks.pr`, and runs under either branch policy, including reused branches. It runs once per `starcrew-work` invocation, including brief and resumed runs, not once per phase. In a workspace it runs once at the workspace root. `starcrew-work` resolves the entries and names them in order, with their args, before it dispatches any — or says none is declared — so the run's steps are visible before they execute. Its brief carries the resolved branch, base, checkout path, and plan path or brief, plus the five ticket fields when present; absent values are explicit. It has no changed files, commit hash, or PR URL, because none exists yet — they are absent rather than empty, and a brief run supplies the brief where a plan run supplies the plan path. A hook decides what to do with that context, including when no ticket exists. Entries must be idempotent. The final report names the entries that ran, none, or the point where it stopped.

`hooks.push` has the same shape and resolution as `hooks.pr`, but its key is the
pushed head branch and its only point is `after_push`. It runs only under
`commit.branch: current`, in a single `remote` repo, never after a rejected push
or in a workspace.

### Resolution

Per point, independently:

1. the exact head
2. the longest matching family, if the head starts with its prefix
3. `"*"`

The first rule that declares a value for that point wins and the rest are not
merged, so a `staging` entry that sets only `before_create` still inherits
`after_merge` from `"*"`. When two families match one head, the longer prefix
wins — `release/v2/*` beats `release/*`.

### Entries carry arguments

An entry is `<skill>` or `<skill> <args…>`, split on the first whitespace. Args
are passed to the hook verbatim — they are that skill's vocabulary, not ours. A
hook skill documents the args it accepts and must not silently ignore one.

A hook may interpret `mode:auto` as skipping its own prompt. The entry and
arguments still require runtime trust and the calling workflow’s gates.

### Contract

Place a project extension inside the boundary at `.agents/skills/<name>/SKILL.md` in the configured project or workspace root, or in a nested directory on the run's project-context path (for a workspace repo `fe` invoked from `fe/`, `fe/.agents/skills/<name>/SKILL.md`). A skill in `~/.agents/skills`, a harness personal scope, or an ancestor above the configured root is out of bounds and never substitutes; move or place the out-of-bounds extension inside the root or the applicable nested directory and keep the configured name. Commit it so every clone resolves it.

- **Resolution**: `.agents/skills/<name>/SKILL.md`, walked from the run's project context (`--root`, default cwd) up through the configured project or workspace root, inclusive, nearest first. Never search above that root or the harness's personal or native skill scopes. A present but malformed, unsearchable, looping, escaping, or invalid directory component or candidate stops the walk instead of falling through to an ancestor.
- **One resolver**: `detect.sh --root <context> --project-skill <name>` prints a diagnostic path, never an execution instruction, and `--check`, `--ticket-op`, and `ticket-config` validate through the same resolver with the same context and root. A missing or unsafe skill is reported by name and boundary and stops the run — no substitute, no fallback.
- **Execution**: use the configured-effects contract above for every hook. Never load a same-named personal, native, or out-of-bound skill.
- **Names**: one safe single path component — letters, numbers, dots, hyphens, and underscores, not `.` or `..`, with no slash. Safe non-roster names that start with `sassy-` (for example `sassy-project-tool`) and names such as `tap2_verify` are allowed. A current or historical suite name is never a hook or ticket override. Check exact names in `assets/roster` and `scripts/runtime/identity.mjs`; a missing roster stops resolution. Neither prefix alone establishes ownership. Ticket overrides keep their narrower lowercase letters, numbers, and hyphens skill-name grammar.
- **Order**: declared order, one worker each, sequential.
- **Brief**: plan path, changed files, artifact paths, base, branch, commit hash,
  and the PR URL where one exists. `after_push` has no PR and also gets the
  pushed hash and the upstream.
- **Result**: `done`, `blocked`, or `needs-decision`; a decision comes back to the
  orchestrator, which holds the gate.
- **Fail closed**: a missing or unsafe skill, or a `blocked` result, stops the pipeline; a post-merge hook that fails also prevents `worktrees.prune` cleanup.
- **Writes**: `before_start` is non-mutating by design — it may inspect and report, but never creates, switches, moves, or removes a checkout, stashes, stages, or commits, and it leaves existing uncommitted work unchanged. External effects are the project hook's responsibility. `before_create` may also commit, because it runs after the
  pipeline's commit. `after_push` may commit and push the checked-out head and
  push tags, never forcing, opening or merging a PR, or touching another branch.
  `after_merge` may act **in a checkout of the base** — fast-forward it to
  `<remote>/<base>` and run steps there — because a release
  belongs on the base and cannot be done from the run's checkout, which is on the
  PR head (a linked worktree, under `worktrees.enabled`). The run's own checkout
  is never switched, moved, or dirtied. Every other point leaves the tree clean.
- **Never**: push (bar `after_push` and the base checkout an `after_merge` step
  fast-forwards, above), open a PR, change `mode`, `branch`, or `merge`.
- **Idempotent**: `after_merge` can be reached by a later run observing an
  already merged PR, `before_create` can run again on a re-ship, and `after_push`
  runs after an up-to-date push (nothing new) too.
- **Per PR**: in a workspace fan-out the hooks run once per PR.

### Goal hooks

`hooks.goal` keys on the **goal folder's name**, the `<type>-<slug>` folder, staged or landed, prefix included (`hooks.goal.feat-powersync`; the slug alone is the part after the `<type>-`), and resolves exactly like `hooks.pr`: exact folder name, the longest matching family, then `"*"`. Its two points are in the table above; `starcrew-goal` owns both. The `before_slice` brief supplies the current goal path (which may be staged) and the future staged slice-plan path, not an `artifacts.plans` write path.

A goal folder renamed to the `<type>-<slug>/` shape takes its `hooks.goal` keys with it: existing folders keep working under their old key until renamed.

- **Early stop**: neither fires when that mode stops early — an unmerged PR,
  nothing eligible, or a failed persist. A stale base does not stop
  `before_slice`: it fires before `mode:next` checks the base, so a hook can be
  what brings the base up to date.
- **Writes**: the goal is off-limits — never an edit to `goal.md` or the slice
  plan, and never a change to the goal's status, `mode`, or `branch`. Anything
  else is the project's call: switch to the bases, fetch, pull, rebase, commit,
  push, migrate a dev database, seed, notify. One invariant: every base the hook
  touches ends **level with its remote**, because `mode:next` verifies exactly
  that next and the slice branch is cut from `<remote>/<base>`. A commit left
  unpushed on a base is a stop, not a slice's starting point. Entries must be
  idempotent: a resumed `mode:next` re-fires `before_slice`, and a close-out
  can be re-run.
- **Both outcomes**: `after_close` fires for `status: done` and for a goal
  left `active` because a gap went to a new slice. The brief carries
  `goal_status` so the hook can tell them apart.
- **Not PR-keyed**: `commit.branch: current` does not suppress these, so the
  `pr.*`, babysit, and merge rules that ignore `hooks.pr` under `current` do not
  apply. They fire in `remote`, `workspace` (once, at the workspace root), and
  `none`.
- **Visibility**: `starcrew-goal` has no approval gate, so the mode's final report
  names the entries that ran, that none are declared, or where it stopped.
- **Brief**: artifact paths, base, and branch, plus the goal path and slug.
  `before_slice` also gets the slice ID and title, the plan path about to be
  written, and the previous slice's PR URL — there are no changed files and no
  slice PR yet. `after_close` also gets `goal_status`, every slice's ID, status,
  and PR link, and the commit hash the persist step wrote, where it wrote one.

### When they do not fire

`before_merge` fires only when this run will merge a ready PR. `after_merge`
fires when this run observes the PR merged, including one already merged when
observed; it does not require this run to perform the merge. Do not repeat a
hook already completed in the same run for the same PR, hook entry, and head
identity. A changed head or another PR is a distinct invocation; in workspace
fan-out track each applicable repo and PR separately, never suppressing a hook
globally. `pr.merge` defaults to `false`, so
`before_merge` is inert without merge authorization; the run reports that rather
than skipping silently. That is the
usual shape of an `after_merge` step: `commit.branch: new` never reaches a bare
push, so a project whose close-out must release from the base hangs it here
rather than on `hooks.push`, and the step resolves its own checkout of the base. `hooks.goal`
never needs this run to merge anything — it fires on an observation, not on an
action — but `before_slice` still waits until every earlier slice's PR is
confirmed merged, because `mode:next` stops before it otherwise.

## Multi-repo runs

A run that touches N repos produces N commits, N PRs (no PRs under `current`), and one snapshot:

| Artifact | Where |
|----------|-------|
| code | one branch per repo, same name, N commits |
| cross-cutting docs (`artifacts.*`) | the workspace root, one snapshot |
| PRs | one per affected repo, `--base` from `repos` |

Report the result as a table — `repo | base | branch | commit | PR` — and list
partial failures explicitly. Never collapse it into one status.

`pr.babysit` and `pr.merge` apply to **single-PR runs only**. Babysitting a
fan-out means one `starcrew-babysit` run per PR; merging a fan-out needs an explicit
per-PR say-so, because one switch would merge N PRs nobody re-read.

## Lifecycle — `worktrees.create` and `worktrees.remove`

The project owns preparation and teardown beyond Git. In a workspace:

```yaml
worktrees:
  enabled: true
  create: scripts/workspace-worktrees/create
  remove: scripts/workspace-worktrees/remove
  repos:
    api:
      create: scripts/worktrees/prepare-workspace
      remove: scripts/worktrees/dispose-workspace
    web: {}
  groups:
    core: [api, web]
```

Workspace scripts are hooks, not Git wrappers. The toolbox runs them with no
arguments from the primary root or member, with `WW_PATH` (managed target),
`WW_ROOT`, `WW_PRIMARY`, `WW_BRANCH`, `WW_SLUG`, `WW_NAMESPACE`, `WW_REPO`
(`@root` for root), `WW_ROLE`, `WW_WORKING`, and `WW_SUPPORTING`. They must
not invoke the toolbox's create/remove commands or change primary checkouts.
Workspace lifecycle hooks are a pair per scope (root and each repo-local opt-in):
declare both `create` and `remove`, or neither. When only one side has work, the
other is an explicit no-op script. A single-sided declaration is drift on
`--check` and refuses new `create` or `expand` before running hooks or writing;
`--sync` preserves it as written and never invents or strips a counterpart.
Existing managed groups pin their hook paths in primary-owned lifecycle state;
an unchanged legacy single-sided pin still permits verified `list`/`resume`,
retrying an existing `create`, and safe removal without provisioning a new
unpaired scope. There is no automatic migration and the toolbox never edits
private state: leave pinned paths in place for retained groups, restore the exact
approved paths if changed, and plan an authorized retirement while the old paths
are still active before changing config to a paired scope. A changed path blocks
lifecycle work until restored, never silently adopted or used to loosen a pin.
Invalid declared scripts (including symlinks) block.
Approve copies by placing literal `# sassy-worktree-copy: <path>` directives
in root `create`, not through a config key. Runtime commands are project-owned
and separate; the toolbox only runs configured teardown before deleting any
checkout. For ordering and retries see [workspace](workspace.md).

The remaining wrapper rules apply to standalone repos:

**One path, no arguments.** A value is relative to the project root — the folder
holding `.sassywares/` — must name an executable file, and is run bare: anything
it needs comes from its own arguments (`<branch> [--from <ref>]` for create,
`<slug|branch> [--force]` for remove) or from the checkout itself. A command line in the key would define a
second place the lifecycle lives, so `--check` fails a value with whitespace, an
absolute path, a path that walks outside the project, a list, or a block — one
path is the whole shape.

**Absent means Git alone.** A missing, invalid, denied or changed project script blocks execution. After workflow approval, the CLI separately checks the selected source, scope, path and executable content through the trust runtime. Never call a declared path directly. A successful create without the identity lines remains unprepared. See [worktree.md](worktree.md) for the wrapper environment and [scaffold-header.md](scaffold-header.md) for provenance.

**Order is the script's.** Identity → stop → delete → dispose, and the slot that
holds each step, are in [`worktree.md`](worktree.md).

**Legacy keys.** [`check.md`](check.md) reports them, and [`init.md`](init.md)
migrates them only when the user asks — including a leftover `check:` block,
which is removed on an explicit request and shown before it is written.

## Worktrees

Parallel work in one repo: a checkout per branch, each with its own derived
namespace, so two runs never fight over a working tree.

```yaml
worktrees:
  enabled: true
  prune: false
  dir: ~/.sassywares/worktrees
  create: scripts/worktrees/create
  remove: scripts/worktrees/remove
```

The user CLI owns Git mechanics and invokes the approved project lifecycle around them.

**Only trusted prune can authorize automatic removal.** With a verified grant and `true`,
`starcrew-babysit` removes the run's own managed checkout after it observes the PR
merged and every `after_merge` hook has succeeded. It resolves the checkout by
the PR head, requires the run to be standing in it, runs the project's configured
`remove` script without `--force`, and reports a refusal or failure while leaving
the checkout and its branch in place. A hook that fails or blocks means no
removal. The opt-in and `worktrees.remove` are read from the main checkout's copy
of this file — the same copy the toolbox reads — so a worktree's own copy is
never a second source. `delete-branch:on` runs at merge time, before the cleanup:
deleting the remote head does not change the local branch identity, and if the
local branch is gone the cleanup leaves the checkout rather than forcing a
removal. There is no background sweep and no bulk path; the default `false`
leaves every checkout for the user, and removing several is still `list`, one
confirmation, then one `remove` per checkout.

**`enabled: true` is permission, not a default.** It makes a checkout available;
`branching.md` still asks before a run takes one, unless the caller forwarded
`worktree:`, and the run works in the main checkout until the answer is yes.
Two runs only collide when they are actually parallel, and an unasked checkout
relocates the work, leaves the uncommitted tree behind, and pays the setup step
for a checkout nobody needed.

**Putting a stack in a checkout is the project's business.** The suite carries no
addresses, no ports, and no stack commands: how a checkout comes up, what it
installs, and what it disposes live in `create`/`remove`, and the scaffolding
slots are where a project writes them. `dir` is the one path in this file that may
be absolute or start with `~/` — it names machine-local state, not something a
teammate clones.

**Two conditions.**

- `enabled: true` needs `commit.branch: new`. Under `current` a run commits where
  it stands and never cuts a branch, so nothing would ever offer a worktree;
  `--check` says so rather than leaving a switch that does nothing.
- It needs `repo` or `workspace`. A standalone repo owns its own checkout;
  a workspace coordinates checkouts from explicitly enabled members. A `none`
  folder has no Git checkouts to manage.

The namespace, the four toolbox scripts, and every refusal are in
[`worktree.md`](worktree.md). The scaffold header both scripts carry is
[`scaffold-header.md`](scaffold-header.md).

## Dogfood

Agent QA: a stored procedure that proves a change works in the running product,
not just in the diff. The block is a **pointer and a switch**, deliberately —
six keys, no commands.

```yaml
dogfood:
  enabled: true
  recipe: docs/dogfood.md          # repo topology: the one procedure
  # recipes:                       # workspace topology: one per repo, keyed by repos:
  #   web: docs/dogfood/web.md
  #   infra: false                 # deliberately not dogfooded
  reports: .sassywares/dogfood/reports
  timeout: 900
  keep: 10
```

Commands live in the recipe, not here. A copied command duplicates
`package.json` or a `Makefile` and drifts from it silently, and a single command
cannot express what makes dogfooding project-specific anyway: which order, which
prerequisites, and what counts as success between the steps. The recipe holds
the order, an `Expect` per step, and one `Prove it:` step whose exit code is the
verdict.

**The recipe is a project document.** It sits in `docs/` with the plans and the
glossary because the project edits it, and `.sassywares/` is suite-owned: only
our skills write there, and only run state (`reports/`, `session/`) lives there.
A recipe still at the old path `.sassywares/dogfood/recipe.md` is reported with
the exact command that moves it —
`mkdir -p docs && git mv .sassywares/dogfood/recipe.md docs/dogfood.md`, then the
key above. With `enabled: true` that is **drift**, a hard stop: a run would keep
appending to a file the rule no longer calls the recipe. With `enabled: false` it
is an **action** and the check still exits 0 — nothing reads the file, and a
project that never dogfoods must not fail a close-out over it; the action prints
the move and the `recipe:` line. The suite never moves the file itself; it names
the command. In a `workspace` that command is never
printed: the finding names the per-repo split, and a leftover file beside a
written `recipes:` map is a note, not a stop — see
[`workspace.md`](workspace.md).

**A workspace holds one map, at its root:** `recipes:` keyed by `repos:`, each
value `docs/dogfood/<repo>.md` or `false`, never a single `recipe:`. See
[`workspace.md`](workspace.md).

**Two gates.** An `Auto` QA row needs `enabled: true` **and** a recipe section
with a `Prove it:` step. One without the other keeps the row `Manual`, which is
how an unfinished recipe degrades safely instead of producing a green gate that
proves nothing.

An omitted `enabled` inherits; the suite default is false. The format, the
report layout, the verdict classes, and the lint are in
[`dogfood.md`](dogfood.md).

**Retention is a number, not a sentence.** The cap, the green-only prune, and the
over-quota note are [`dogfood.md`](dogfood.md)'s *Reports* section.

## Fail closed vs soft

- **Fail closed** (stop, say why): an unusable `artifacts.*` or `git.*` value.
  A typo must not silently write docs into the wrong place.
- **Soft** (fall back, say so): an unusable `commit.*`, `pr.*`, or `dogfood.*`
  value, and any `knowledge.read` path that is missing. A `dogfood` failure
  never fails a run: it only means QA rows stay manual.

## Validation rules

- `artifacts.*` values are repo-relative directories (or one file for
  `concepts` and `strategy`), must resolve inside the project, and must not be
  the root itself. `artifacts.sketches` is optional — absent means
  `docs/sketches`, and nothing creates it until a board is explicitly kept —
  and it also refuses a destination that passes through a symlink or names an
  existing non-directory; other artifact keys keep their existing check
  behavior for legacy destinations.
- `git.repo` is `workspace`, `none`, or one existing remote name.
- `git.remote` is required when `git.repo: workspace`; forbidden otherwise.
  `git.mirror_branch` and `repos` are workspace-only too.
- `hooks` is allowed only with the four points under `hooks.pr`, `after_push`
  under `hooks.push`, and `before_slice`/`after_close` under `hooks.goal`, each
  a list of skill names that resolve to `.agents/skills/<name>/SKILL.md` inside the bounded project root, from the run's context through the configured project or workspace root inclusive; escaping, unreadable, or out-of-bound entries are drift.
  `hooks.worktree` is gone and is reported as an error, never ignored.
- `worktrees.create` and `worktrees.remove` are one path each, relative to the
  project root and naming an executable file. In a workspace both are declared
  together or both absent at each root/repo-local scope; a single-sided key is
  drift (see [`check.md`](check.md)). The drift, action, and note outcomes are in
  [`check.md`](check.md).
- `up`, `down`, and `hooks.worktree` are gone. `--check` reports each with the
  exact line to delete, and the lifecycle now lives in the two script keys.
- A `check:` block from an older setup is gone too, with no replacement. It is
  a nonblocking cleanup action, never drift, and `--sync` keeps it as written;
  setup deletes it only when the user asks.
- `worktrees.enabled` and `worktrees.prune` are `true` or `false`. A checkout must resolve outside the
  working tree and must not hold a branch `base_map` names as a base. Use the user installation only; diagnose legacy project copies without changing them.
- `commit.branch` is `current` or `new`; `pr.*` are `true` or `false`. Write
  booleans as `true`/`false`, never `on`/`off` — bare `on`/`off` are YAML 1.1
  booleans and parse inconsistently.
- `knowledge.read` accepts inline and block lists.
- `dogfood.*` is `enabled`, `recipe`, `reports`, `timeout`, `keep`, plus
  `recipes` in a workspace; `enabled` is `true` or `false`, `timeout`
  is a positive integer, `keep` is an integer `>= 1` (`0` would delete the report
  a run just wrote), and every path is repo-relative and inside the
  project. `recipe` defaults to `docs/dogfood.md`, and the old
  `.sassywares/dogfood/recipe.md` is drift while `enabled` is `true`, an action
  while it is `false`, and a note once a workspace's `recipes:` map is written. A `repo`
  topology gets the exact `git mv`; a `workspace` gets the per-repo split — see
  [`dogfood.md`](dogfood.md) and [`workspace.md`](workspace.md). `reports`
  defaults to `.sassywares/dogfood/reports` when the key is omitted, and an
  explicit key must be gitignored in a `repo` topology once `enabled` is `true`
  or that path exists; with dogfood off and no reports directory the check is
  silent. An omitted key is never judged — a documented limitation, so the
  check does not invent drift for a path nobody configured — and a custom path
  is the project's to ignore, since setup writes only the default line. The
  recipe is structurally linted — a section without a `Prove it:` line, a step
  without an `Expect`, or a secret-shaped string is drift. See
  [`dogfood.md`](dogfood.md).
- `dogfood.recipes` is a map, keyed by the repo folder `repos:` lists, and only
  in a `workspace`: a key outside `repos:` is drift (it names no repo), a value
  must be that repo's own `docs/dogfood/<repo>.md` or the literal `false`, and a
  repo absent from the map is a note with exit 0 — most repos in a workspace are
  never dogfooded. A `recipes:` key in a `repo` topology is drift, and so is a
  stray `recipe:` in a `workspace`: the two forms never coexist. See
  [`workspace.md`](workspace.md).
- An unknown key is an error, not a fallback: a typo parses, is ignored, and the
  run uses a default this project never chose.

Scoped `scripts/detect.sh --check` reports structural errors as drift. Legacy project suite folders and lock entries are transition evidence, not a supported installation. `--sync` keeps config byte-identical; only a separately approved project/workspace routing block can change via `--write`. `--no-agents` excludes that change, `--agents` scopes to routing alone. No project suite installation, lock, or shared tool is written.
