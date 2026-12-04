---
title: A guarded source must check that the module defines something, not that it is readable
category: shell
tags: [bash, module-loading, guard, false-pass, declare, verifier, detect]
created: 2026-12-04
---

## Problem

Splitting `detect.sh` into an entry point plus `lib/*.sh` created one new failure
mode: a half-installed skill. The first `load()` guard tested `[[ -r "$f" ]]`, and
a module truncated to its opening comment is perfectly readable, so it sourced
cleanly, defined nothing, and the run continued with the functions missing.

What that looked like on a copy whose `lib/agents-md.sh` held one comment line:
`detect.sh --check` **printed `config matches the tree` and exited 0**. Every
consumer of `merged_config` was gone, but both call sites degrade quietly —
`if template="$(merged_config)"` reads the resulting 127 as "cannot merge" and
skips the template note, and `agents_md_plan` fell through its `case` to
`routing-block asset not found`. The verifier stated the one thing it exists not
to state, and the routing block went unchecked on a machine that had just been
told the setup was fine.

## Root cause

`load()` verified **reachability**, and the thing it needed to know was
**completeness**. Those diverge exactly when a file is assembled from parts at
runtime, because nothing between the read and the source checks that the bytes
arrived. Bash does not warn: sourcing a file that defines nothing is a success.

The read guard was also the only guard, so the entry point had no evidence at all
that a module reached it whole — no name to report, no exit code to distinguish
"not installed" from "installed and running".

## Solution

Guard on identity: syntax first, then the one function the caller is about to
use, each failure naming the file and exiting 2.

```bash
load() {
  local f="$SCRIPT_DIR/lib/$1" fn="$2"
  [[ -r "$f" ]] || { echo "detect.sh: missing module $f — the sassy-setup skill is incomplete; reinstall it" >&2; exit 2; }
  bash -n "$f" 2>/dev/null \
    || { echo "detect.sh: broken module $f — syntax error; the sassy-setup skill is incomplete; reinstall it" >&2; exit 2; }
  . "$f"
  declare -F "$fn" >/dev/null \
    || { echo "detect.sh: incomplete module $f — missing $fn; the sassy-setup skill is incomplete; reinstall it" >&2; exit 2; }
}

load agents-md.sh merged_config
```

`declare -F` is the cheap completeness proof because the split already made the
module boundary a unit of ownership: each `lib/*.sh` exists to define its mode,
so one named entry function per module is a fair contract, and asking for it
costs no bootstrap. `bash -n` is separate and first, so a truncated-mid-function
file reports a syntax error instead of "missing function", which sends the reader
to the wrong repair.

Never let this degrade to a warning. A detected incompleteness that does not stop
the run leaves the process alive with an unverifiable tree.

## Prevention

`tests/sassy-setup-roster.sh` cases `(ac)` and `(ad)` damage a copy of the skill
— a deleted `lib/check.sh`, a truncated-to-one-comment `lib/agents-md.sh` — and
assert exit 2 plus the offending path on stderr; `(ad)` also asserts stdout never
contains `config matches the tree`, which is the assertion that fails without
`declare -F`. The discriminator is the exit code, since without any guard the run
does not fail at the load, it exits 127 later at `merged_config: command not
found` — a crash that the surrounding `if` had been converting into a pass.
