---
title: Run the commands a stop prints, and assert the tree they leave — a grep over the wording proves nothing
category: testing
tags: [testing, fixtures, migration, shell, cp, rm, exit-status, prose]
created: 2026-12-06
---

## Problem

`detect.sh --check` stopped a `workspace` that still held one combined dogfood
recipe, and the first implementation printed the migration as commands: one
`cp <recipe> docs/dogfood/<repo>.md` per repo, then `rm <recipe>`. The test
grepped the output for the expected strings and passed.

The commands were wrong in two ways no grep could see. On a project whose
recipe already sat at the map's target (`recipe: docs/dogfood/fe.md`), the `cp`
overwrote a file the user had finished. On a project where the source and the
target were the same path, `cp` refused with "are the same file", the trailing
`&&` chain stopped — so no other repo got a file either — and the final `rm`
then deleted the one file the map pointed at. One project lost work; the rest
were silently left unmigrated.

## Root cause

The finding was treated as output text instead of as a procedure. Nothing in the
fixture executed it, so the three facts that decide whether it is safe — each
command's exit status, whether the chain survives a failure, and what exists
afterwards — were never observed. A grep answers "did we print the words?"; the
bug lived entirely in "do the words do what they say?".

## Solution

The stop no longer prints commands for a file the project owns. It names the
files to create, the `recipes:` map to write, and that the combined file stays
put until the reader has distributed every section —
`skills/sassy-setup/scripts/lib/check.sh:617`. The suite never copies, moves, or
deletes a project-owned document.

The tests now assert the opposite of a command: no `cp`, `rm`, or `git mv` in
the finding, and the combined file still on disk — cases `(ax)`, `(ax2)`, and
`(ax4)` in `tests/sassy-setup-roster.sh`, whose assertions are at `:719`, `:735`,
and `:775`. The `git mv` a *repo*
topology is told (`check.sh:658`) is safe because the source and target are
fixed and distinct, so it survives.

## Prevention

When a stop, an error, or a skill step tells the user to run something, the
fixture **runs it** against a throwaway tree and asserts the resulting tree:
which files exist, where, and which are byte-identical when they should be
untouched. Keep asserting the wording too, but as a second assertion — wording
that is present and wrong is exactly the failure here.

Two consequences worth carrying:

- **A same-path case belongs in every copy-shaped fixture.** The failure needed
  `source == target`, which the fixture had no case for. Pair it with the
  already-migrated case and the untouched case; each produces a different wrong
  tree.
- **If the stop prints nothing, assert that.** "No `cp`/`rm` in the output, and
  the file still exists" is the executable form of "the suite does not touch
  your file"; it fails the moment someone reintroduces a helpful command.

The model to copy is `tests/dogfood.sh` case `(f)`: it reads the prune snippet
out of `run.md` and executes it against a mixed bucket, so a selector that stops
counting a labelled run leaves a directory behind and fails the test.

## Applicability

Every generated instruction a user is expected to paste: a migration move, a
repair command, a scaffold step. It applies least where the command is
informational only (`docker compose logs`, a path to inspect) — there is no
resulting tree to assert — and most where the command deletes, overwrites, or
chains, because those are the shapes where a passing exit status and a correct
result diverge.
