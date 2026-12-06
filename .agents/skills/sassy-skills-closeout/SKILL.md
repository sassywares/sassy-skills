---
name: sassy-skills-closeout
description: Run this repo's post-merge steps — release, config selfcheck, consumer sync — from a checkout of the base branch, then dispose it. Runs as the sassy-skills after_merge hook of a merged PR. Internal Sassywares tooling.
metadata:
  internal: true
---

# sassy-skills-closeout

One merged PR, three steps, and a checkout that is not the one the run is in.

The merge is observed from the run's checkout, and under `commit.branch: new`
that checkout is on the PR head — a linked worktree, under `worktrees.enabled`.
The base is not there, and every step needs it: `bin/release` tags only on
`main`, the config sync commits on the base, the consumer sync reads and writes
the base's `.sassywares/`. So the close-out finds (or makes) a checkout of the
base, fast-forwards it to `origin/<base>`, runs release → selfcheck → sync
there, and disposes a checkout it created.

## Hard rules

- **The run's checkout is never touched.** No checkout, no switch, no pull, no
  cleanup in the worktree the run used. Everything happens in the base checkout
  this skill resolved.
- **Only a base at `origin/<base>`.** A checkout behind the merge is
  fast-forwarded; one that has *diverged* is a stop, never a reset, rebase, or
  merge commit.
- **Fail closed, one step at a time.** Release, then selfcheck, then sync, in
  that order. A step that fails stops the close-out and is reported with its own
  lines; a later step never runs over it.
- **Never force, never rewrite history.** The pushes are the scripts' own and
  they refuse a non-fast-forward. Retrying with `--force` is not a fix.
- **Never a hand-made release.** `bin/release` decides the bump and the tag. No
  hand-edited version, no hand-pushed tag, no `npm publish`.
- **A checkout this run created is removed; one it found is left alone.** The
  main checkout belongs to the user.

## Workflow

1. Run the entry point from the repo root:

   ```bash
   .agents/skills/sassy-skills-closeout/scripts/closeout
   ```

   Add `--head <branch>` when the merged PR's head is not the branch checked out
   (a resumed run, or a manual close-out after a merge you made yourself), and
   `--base <branch>` to override the base. `--dry-run` resolves the base and the
   checkout and writes nothing.

2. Relay its output: the base and the checkout it used or created, then one line
   per step. On success the last line names the base commit.
3. A non-zero exit is a **failed close-out**: report the step and the lines that
   stopped it, and do not re-run the earlier steps by hand. Load the reference
   for the step that stopped and follow it — that is where the recovery rules
   live, so nothing is improvised here.

| The run stopped at | Load |
|---|---|
| `release` — a dirty tree, a diverged base, a version below the highest tag, a rejected push | `references/release.md` |
| `selfcheck` — `drift:`, a `template` action that survived, a stray change, a rejected push | `references/selfcheck.md` |
| `sync` — a blocked consumer, a malformed registry, a kept checkout | `references/sync.md` |
| Usage or a repo that is not wired (`exit 2`) | nothing to recover: fix the argument or run it in the repo root |

## Doing it by hand

The three steps are ordinary commands; the skill exists because *where* they run
is the subtle part. To close out manually:

```bash
git fetch origin main
git worktree add /tmp/closeout main && cd /tmp/closeout
git merge --ff-only origin/main
./bin/release
bash skills/sassy-setup/scripts/detect.sh --root . --check
.agents/skills/sassy-skills-closeout/scripts/sync --write
cd - && git worktree remove /tmp/closeout
```

`--check` reporting `drift:` is never fixed by hand here — it is a real
disagreement between the config and the tree, and it is reported.

## What this replaced

It absorbed three hooks that ran one after another after a push
(`sassy-skills-release`, `sassy-skills-selfcheck`, `sassy-skills-sync`). They
were three names because the push happened on the base and each was a step of
its own; after a merge the shared problem is one — *get to the base* — so it is
one skill with the three steps inside it, and the old bodies live on as
references rather than as separate skills that each had to solve the checkout
again.
