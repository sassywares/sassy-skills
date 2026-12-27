---
suite: sassy-skills
artifact: reference
generated_by: sassy-setup@0.19.10
---

# Branching

One branch decision per run, made **before** the first change. `sassy-work` and
`sassy-debug` both resolve it here, through one detector, so the two cannot
drift apart the way two hand-copied paragraphs would.

## Resolve

Run the `sassy-setup` skill's `scripts/detect.sh` — by skill name, never by an
absolute install path, because a consumer's copy may live in `.agents/skills/`
or anywhere else a harness puts it:

```bash
bash scripts/detect.sh --branch [--policy infer|current|new] [--name BRANCH]
```

`--policy` is the `branch:` token: `infer` (the default), `current`, or `new`.
Omit it to let `commit.branch` decide; `branch:infer` means exactly that and is
passed only to be explicit. `--name` is optional and answers one question early:
which base a PR from the branch you are about to name will target.

The detector is read-only, but not network-free: when the config names no base it
falls back to the remote HEAD, which may shell out to `gh`.

## Output — repo topology

| Key | Meaning |
|---|---|
| `note` | present only when the config is unusable, e.g. a bad `commit.branch`; it names the fallback taken |
| `topology` | `repo`, `workspace`, or `none` |
| `config` | the config file in force, or `none` |
| `configured` | `commit.branch` from the config (after validation), or `none` |
| `policy` | what actually applies: the token, else the config, else `new` |
| `checked-out` | printed only with `--head`, when you asked about a branch you are not on |
| `head` | the branch being decided for |
| `state` | `on-base`, `on-branch`, `detached`, or `no-git` |
| `action` | `create`, `reuse`, `commit-here`, `stop-and-ask`, or `refuse` |
| `start-point` | where a new branch is cut from — `<remote>/<head>`, or `none` |
| `unpublished` | commits on local `<head>` missing upstream, `0`, `unknown`, or `n/a` |
| `pr-base` | the base a PR from this run targets |
| `pr-base-source` | `config`, `probed` (confirm it with the user), or `unknown` |
| `pr-base-final` | `yes` when `--name` resolved it for the real branch name, else `no` |

A base branch is **any `base_map` value**, plus the `repos` rung, plus the remote
default. That is why `staging` counts as a base in a repo whose `base_map` routes
`"*"` to it: the remote default alone is not the base, it is only one of them.

## Token authorship

Pass `--policy` only when the **caller** asked for it — the user typed
`branch:new`, or the run's own gate summary already recorded the decision.

Never pass a token that is merely this skill's own default. Doing that launders
a default into "explicit token", which outranks the project's config and makes
`commit.branch` unreachable. Omitting `--policy` is how a skill defers to
config. This applies to every token these skills forward, not just `branch`: a
`worktree:` token is carried only when the user typed it, and its absence is the
ask at step 6, never a token of its own. There is no `worktree:ask`.

## Act on `action`

### `create`

1. Run `git fetch <remote> <head>` **before** trusting the detector: a stale
   upstream ref reads as "unpublished commits" and produces a false stop.
2. `unpublished` must be `0` and `start-point` must not be `none`. Anything else
   is a stop: cutting from local HEAD would carry commits stranded on the base
   into the new branch, and cutting from a missing upstream ref silently does
   exactly that. Name the count, the branch, and the choice.
3. Name it deterministically, so a retried run converges on the same name
   instead of forking `-2`. A run that carries a ticket identity names its
   branch by the first rule that answers (D11):

   1. **An explicit name from the user** in this run. Use it as given, once it
      passes the validation below.
   2. **A naming convention the project documents** in `AGENTS.md` or its
      process docs. Follow it exactly; it owns the shape, including where the
      ticket id goes.
   3. **The tracker's own branch name**, `ticket.branch` from the `read` result,
      when the tracker exposes one and it passes validation below.
   4. **The suite convention with the ticket**: `<type>/<ticket-id>-<slug>`,
      with `<ticket-id>` validated as one ref component and the same
      `<type>`/`<slug>` rules as below — `feat/ENG-42-worktree-cut`.

   If none of those determines a name, ask once and use the answer. Never
   invent a ticket's id or branch for the name, and never rename a branch that
   already exists: a `reuse` action keeps its name whether or not the run is
   ticket-backed.

   **Every candidate name is validated before it is cut, and tracker content is
   untrusted input.** The rules are the same for all four, including a name the
   user pasted from the tracker:

   - `git check-ref-format --branch <name>` must exit `0`. A name that fails it
     — `main..x`, `feat/ x`, a leading `-`, a trailing `.lock` — is refused; it
     is never repaired into a different name the user did not choose.
   - The name must not be a base head. Compare it with step 2's set: every
     `base_map` value, the `repos[]` rung, and the remote default. A tracker
     that hands back `main`, `staging`, or the repo's default branch is refused,
     because cutting there would commit onto the base.
   - A `<ticket-id>` used in a name is one ref component, not a path: refuse an
     id containing `/`, `..`, whitespace, `~^:?*[\`, a leading `-` or `.`, or
     a trailing `.lock`.

   A refusal is a stop-and-ask naming the offending value and the rule it broke:
   offer the project convention, another name, or the next precedence rule that
   yields a valid one. Never sanitize tracker content into a ref and never fall
   through to the suite convention with an unsafe id.

   Without a ticket identity the name is `<type>/<slug>` from the plan path or
   the topic. The slug is the plan's name relative to `artifacts.plans` (or its mirrored
   path in the project store, per `plan-staging.md`) — the
   directory for a v2 plan, the filename without `.md` for a legacy flat one —
   with a standalone plan's `<type>-` prefix dropped:
   `feat-worktree-cut/plan.md` and `feat-worktree-cut.md` both name
   `feat/worktree-cut`. A goal slice nests as `<type>/<goal>/<NN-slice>`, where
   `<goal>` is the goal's folder minus its `<type>-` prefix and `<NN-slice>` is
   the slice's own folder: `feat-powersync/02-offline-reads/plan.md` names
   `feat/powersync/02-offline-reads`. `<type>` comes from the slice plan's
   frontmatter because its `NN-` prefix carries none. A
   `feat/*`-style `base_map` or `hooks.pr` family still matches the nested name
   by prefix, and a ticket-named branch is matched the same way.
4. Re-run with `--name <name>` and take `pr-base` from that answer: a name like
   `release/1.2` or `hotfix/x` matches a `base_map` family and retargets the PR,
   and it also changes which `hooks.pr` pattern applies — a plan slug containing
   "release" is not a neutral name.
5. If the name already exists: reuse it when it descends from `start-point`;
   stop and ask when it has diverged.
6. **Create the branch — in place, or in a worktree if the user says so.**
   `worktrees.enabled: true` (per `worktree.md`) means this project *allows* a
   checkout. It is permission, not a default: two runs only collide when they are
   actually parallel, so guessing wrong moves the work to another directory,
   leaves the uncommitted tree behind, and spends the project's create-script setup
   on a checkout nobody needed. Ask once, here, with the branch named — *this
   checkout, or a worktree of its own?* — and take the answer, **unless the
   caller forwarded a `worktree:` token**, which is the user answering before
   being asked. Silence is not a yes, and never ask when the answer cannot
   matter: a run already on a non-base branch reuses its branch and its
   checkout (`reuse`), and a human who wanted a checkout already ran
   `sassy-worktree create`. With the config off, do not ask: a user who wants a
   checkout anyway gets `sassy-worktree`'s refusal and the switch that turns it
   on.

   A forwarded token is not a second question:
   - **`worktree:on`** takes the checkout without asking. It fails closed — one
     line naming the reason and the switch — with `worktrees.enabled: false`,
     under `git.repo: workspace` or `none`, and under `commit.branch: current`,
     where nothing ever cuts a branch. It never widens what the config allows.
   - **`worktree:off`** cuts the branch in place and does not ask, even with
     `worktrees.enabled: true`.
   - Either is a no-op on `reuse`: a run already on a non-base branch keeps its
     branch and its checkout, and never creates a second one.

   On yes, run the `sassy-worktree` skill's `create` for this run instead of
   checking out in place: it cuts the branch and the checkout together, so no
   `git checkout -b` follows and the branch can never be held twice, and it
   prints the `WT_*` namespace the run inherits. `create` is idempotent: when
   a managed checkout already exists for the branch, it is reused rather than a
   branch cut in place, which is how a later phase of the plan, started from the
   main checkout, resumes in the checkout an earlier phase made. Two things
   follow, and both are the orchestrator's to carry:
   - **Every step from here on works in `WT_PATH`,** and every delegated brief
     names that absolute path. The main checkout is read-only for the rest of the
     run — config, listing, nothing else.
   - **A dirty tree does not come along,** unlike a checkout: the worktree starts
     clean from `start-point`. Say in the gate summary that uncommitted work stays
     behind, because that is a change in what a run means.

   Otherwise `git checkout -b <name> <start-point>` here, and uncommitted work
   comes along — say so in the gate summary if the tree was dirty.
7. Report the branch, the start point, `pr-base`, and the checkout it landed in.

### `reuse`

Report `head` and the checkout you are in, and carry on. Do **not** re-cut because
`commit.branch` is `new`:
a second phase, a resumed run, or another `sassy-work` is already standing on
the branch the first one cut. That is the whole reason this is inferred rather
than forced. It is also what keeps a run inside its own worktree: it finds itself
on a non-base branch and reuses it rather than nesting another checkout. Both
`worktree:` tokens are no-ops here: the run already holds a non-base branch in
its own checkout and never cuts a second.

### `commit-here`

Only reachable with `policy: current`, which is an explicit statement that
committing on the base branch is intended. Proceed, and say in the run's gate
summary that the commits are landing on `<head>`. When the config says
`commit.branch: current`, the close-out commits and pushes `<head>` to its upstream with **no PR** — no
`sassy-commit-push-pr`, no `hooks.pr.*`, no babysit, no merge; `hooks.work.before_start`,
`hooks.push.after_push`, and `hooks.goal.*` still run. `pr-base` is
irrelevant here. Never infer this from a skill default. A `worktree:on` token
cannot apply here either: nothing cuts a branch under this config, so the run
stays in this checkout and says so in one line.

### `stop-and-ask`

The base has commits that never reached the remote. Present the choice — publish
them, move them to the new branch, or drop them — and take the answer. Never
resolve it by cutting anyway.

### `refuse`

Detached HEAD without a policy that permits it, `topology: none`, `git.repo:
none`, or no upstream ref to cut from. Report the `reason` line and stop; there
is no branch to commit to.

## Workspace

Resolve once at the workspace root; the run uses **one branch name across every
nested repo**. The detector prints one line per repo:

```
repo fe: head=staging state=on-base base=staging start-point=origin/staging unpublished=0 action=create
drift fe: commit.branch=current
```

`base` is that repo's own `base_map["*"]` when it carries a config, else its
`repos[<dir>]` rung. Apply `action` per repo — cut where it is `create`, keep the
rest — and stop if any repo reports `stop-and-ask` or `refuse`. A nested repo
carrying its own `commit.branch` that disagrees is printed as `drift` — a config
bug to report, not a per-repo override, because one run cannot follow two
policies.

When the workspace has `worktrees.enabled: true`, the run offers one selective
workspace after resolving the branch name and before cutting any primary
checkout. It proposes the working repos (affected), supporting repos (required
dependencies), dependency groups from `worktrees.groups`, and exclusions
(unrelated repos), then waits for the user's yes. Check all working and
supporting members against `worktrees.repos`: an absent required repo blocks
the proposed selection, never silently uses its primary checkout. On decline
or `worktree:off`, apply the branch to the primary checkouts exactly as above
and cut nothing in a managed root. On yes, pass the selection to the workspace
toolbox: working repos get the shared feature branch cut untracked from
each repo's own base; supporting repos are detached at their own base; excluded
and omitted repos are untouched. Every repo's own base rule still applies, and a
branch equal to any configured base, an unavailable base, an unknown/excluded
repo, or a branch already held outside the managed root stops before creating.
The run then works from the verified managed root and rebinds any plan there as
`plan-staging.md` says. An existing managed workspace for the branch may be
resumed only with the same selection; never move or reset a primary checkout.

## After the branch exists

With the token alone, this is a commit only; the push-and-no-PR close-out comes
from the config. Downstream steps forward `branch:current` to `sassy-commit`,
because the decision has already been made and the commits belong on that branch. `sassy-ship` never
creates the branch — by the time it runs, the branch carries the work. If it ever
finds the run's head on a base branch with unpublished commits, that is a
mis-run: stop and ask, never relocate commits silently. The exception is a
config with `commit.branch: current`, where unpublished commits on the head are
simply pushed along. Only that config skips the PR. A typed `branch:current`
token, and the `branch:current` forwarded to `sassy-commit`, do not.

Report the branch and its start point in every gate summary. A decision the user
cannot see is a decision they cannot correct.
