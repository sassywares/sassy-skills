---
title: A step that deletes the run's own checkout must run last, prove its target, and read the primary checkout's config — the cwd is a claim, not evidence
category: skills
tags: [worktree, teardown, identity, config-precedence, merge-hook, fail-closed, sassy-babysit]
created: 2026-12-09
---

## Context

`sassy-babysit` used to leave its managed checkout behind after the merge it had
just observed, so every run accumulated one more worktree. The fix is an opt-in
(`worktrees.prune`, default `false`) that lets the run remove **exactly the
checkout it is standing in**, through the project's configured `remove`, after
the merge and its `after_merge` hooks.

That is a destructively different act from `git worktree remove`: the process
doing it has its own `pwd` inside the thing being deleted, the decision inputs
live in a config file that exists twice (once on the PR branch the run is on,
once on the base), and the merge hooks that must still work run *before* the
same checkout is taken away. Every one of those is a place where the obvious
implementation — "if the key is on, remove `$(pwd)` with `--force`" — is wrong.

## Guidance

Four rules, all facets of one invariant: **a self-teardown may not learn anything
from the environment it is about to destroy.**

**1. Order it after everything that still needs the checkout, and report from
what survives.** A merge hook may legitimately need the run's tree, so the
cleanup fires only once a PR is `MERGED` *and every* `after_merge` hook has
succeeded (`skills/sassy-babysit/SKILL.md`). It is then the run's last
filesystem action, because it removes the run's own cwd — every line of report
after it has to come from the primary checkout. A hook that fails or blocks
means no cleanup: the ordering is the correctness, not a nicety.

**2. The project's config is the primary checkout's copy, never the run's.**
A linked worktree checks out its own branch, so `.sassywares/config.yaml` inside
it is *branch state* that may be stale, while the toolbox (`_lib.sh`, `list`,
`remove`) has always read the primary checkout's copy. Reading the local file
would let one branch's stale `prune: false` disable a cleanup the project
enabled, or a stale `prune: true` enable one it did not — the opt-in and the
`remove` script could even come from different branches. So the cleanup derives
the primary checkout from git, not from `pwd`:

```bash
common="$(git -C "$project" rev-parse --path-format=absolute --git-common-dir)"
main="$(cd "$common/.." && pwd -P)"
CONFIG="$main/.sassywares/config.yaml"   # the copy the toolbox reads
```

(`skills/sassy-babysit/scripts/cleanup-worktree:55-68`.) The general rule: when
one checkout *decides* and another checkout *is the source*, the decision reads
the source. Whatever reads a config value must read the same file the code
acting on it reads, or a branch becomes a permission switch.

**3. Prove the target by two independently derived paths.** "The run is standing
in its managed checkout" is the claim that makes deletion safe, and `pwd` alone
asserts it rather than proving it. The cleanup asks the toolbox which checkout a
branch owns (`list --env <head>`, whose identity block is quoted at the producer)
and then compares resolved paths:

```bash
current_real="$(cd "$current" && pwd -P)"
wt_real="$(cd "$WT_PATH" 2>/dev/null && pwd -P || true)"
[ "$wt_real" = "$current_real" ] || leave_it
```

(`cleanup-worktree:104-117`.) One side comes from git's own registration of the
branch, the other from the filesystem; agreement between two derivations is
evidence, and agreement with itself is not. `pwd -P` on both sides is part of the
proof: a symlinked path that resolves elsewhere would otherwise pass as equal.
When the check fails — a second checkout, a checkout that is not on disk — the
answer is to leave it, never to reconcile the identity by hand.

**4. "Nothing to remove" must be a distinct signal from "could not tell".**
`list --env` exits `3` for no match and `1` for an ambiguous or broken lookup
(`skills/sassy-setup/assets/worktree/list:27-28`), and the cleanup maps only `3`
to the successful no-op it is, propagating every other code with its diagnostic
(`cleanup-worktree:83-102`). A cleanup that folded both into "nothing to do"
would turn a broken toolbox or an ambiguous branch into silent success — the
failure mode a destructive command can least afford, because the next run sees
the leftover checkout and reads it as normal.

The output end of the same invariant: removal goes through the project's
configured `remove` script with the slug and **no `--force`**, run from the
primary checkout so the deleted path is never the process's own cwd. A dirty
tree, an unpushed commit, or a failing project step leaves the checkout in place
and is reported; the branch always survives, so nothing is lost either way.

## Applicability

Applies to any automatic step that disposes of the resource it is running in —
a worktree, a container, a scratch environment, a sandbox directory — and
especially when the decision to do it is read from configuration that also exists
in a stale copy. The rules bite hardest in three situations: the run's own cwd is
the target, a prior step (a hook, a teardown handler) still needs the target
alive, and failure can be silent.

It does not apply where the resource is *not* the run's own environment (removing
another checkout, a bulk sweep): there the identity proof is a confirmation the
user gives, which is why the suite kept `list` → confirm → `remove <slug>`
sequential and gave this path no bulk or background form.

Nor should the config-source rule be read as "always prefer the primary
checkout": what it says is that the reader and the actor must share one file.
Where the acting code reads the local file (a check run inside the checkout), the
local file is correct — and that is exactly why a *second* reader may not pick a
different copy on its own.
