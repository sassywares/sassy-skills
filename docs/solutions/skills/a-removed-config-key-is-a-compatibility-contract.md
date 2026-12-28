---
title: A removed config key is a compatibility contract — carry its line into the proposal, report it as an action, and keep it out of the unknown-key catch-all
category: skills
tags: [config, sync, schema, migration, compatibility, shell, tests]
created: 2026-12-07
---

## Context

`check.accept` was a per-project suppression list in `.sassywares/config.yaml`,
and `sassy-setup` generated a `# --- Check ---` block for it. Both were removed:
every finding is now reported on every run without suppression. The removed-key
cleanup is a nonblocking action; separate drift remains blocking and notes remain
notes. The template writes no check block at all.

Existing projects still carry the block. So the removal was not a schema
deletion plus a doc edit — it had to leave that block harmless, preserved, and
deletable on request. The naive removal (delete the key from the schema, let the
existing catch-alls speak) produced three different wrong outcomes, each found by
reverting one line on a throwaway fixture.

## Guidance

**The generated template is the output's shape; the value predicate is only a
filter.** `--sync` prints the merged file by walking the generated proposal and
substituting accepted leaves from the project's file
(`skills/sassy-setup/scripts/lib/agents-md.sh:490-501`). A block the proposal
does not carry has no slot, so its leaves are dropped no matter what the
predicate says. Reverting the `legacy_check_block` carry-over makes a sync
delete the whole `check:` block, print `sync: no slot for checkaccept` on
stderr, and still exit 0 — a silent data loss that reads as success. Preserving
a removed key therefore means putting the block back into the proposal
(verbatim, from the file, never one of the template's own); the `leaf_ok` row
that treats the removed key as valid is what keeps the schema's judgement and
the check's judgement naming the same key set, not what saves the bytes.

**"Removed" is not "unknown".** With its own row deleted from the check's key
whitelist (`skills/sassy-setup/scripts/lib/check.sh:204`), the same config stops
being compatible and starts reporting
`drift: unknown key 'check.accept' — it is ignored, so the run uses the default`:
a hard stop, introduced for exactly the users the removal was meant to treat
gently. A removed key needs three explicit verdicts, and they must agree — the
check reports one nonblocking action naming the deletion, the sync keeps the
line, and the whitelist names the key so the catch-all never sees it. Delete any
one of them and the removal becomes a regression someone else has to diagnose.

**Never detect a removed key with the predicate that used to validate it.** The
old schema called a block list drift, so a block list in the wild is precisely a
shape the removed key never accepted — and it must now be preserved and
reported, not re-flagged. The detector has to match every shape the key was
documented or written in: an inline list, a block sequence, a scalar the old
check rejected, and a block header carrying its explanation as a trailing
comment (a `/^check:/`-style regex misses that last one). `legacy_check_block`
(`skills/sassy-setup/scripts/lib/common.sh:34-46`) does it structurally —
buffer the block, then look for `accept:` inside it — instead of parsing the
value.

**Deleting a key from the template silently invalidates fixtures that used it as
a tail marker.** Two tests fabricated "config lags the template" by truncating
from the key (`sed '/^check:/,$d'`). Once the template stops shipping `check:`,
that sed deletes nothing or the wrong region, and the fixture quietly stops
lagging — it can still pass for an unrelated reason. Both moved to the last
block the template does ship (`sed '/^# --- Dogfood/,$d'`,
`tests/consumer-sync.sh:420`; `sed '/^worktrees:/,$d'`,
`tests/check-findings.sh:514`). Removing a block from the template is a signal to
audit every fixture that anchored on it.

**"Compatible" is a claim about the end state, so prove both ends.** The durable
fixtures assert the block survives `--sync --write` byte for byte with its
inline comments and its block-list value, and that deleting it leaves a clean
verdict with no follow-up action — otherwise the proof only shows the detector
fires, not that the user's config comes out whole
(`tests/check-findings.sh` cases (b), (c), (c1), (h), (v)).

## Applicability

Any schema-driven tool that merges a user's file onto a generated template and
reports on what that file contains — a removed key, a renamed block, a
deprecated section, a deprecated list of suppressions. It applies from the
moment a released version wrote the key, so users' files can carry it; not to a
key that never shipped, and not to one whose removal is a hard break the tool
deliberately refuses to run past.
