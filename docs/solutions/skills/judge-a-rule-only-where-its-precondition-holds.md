---
title: A check judges a rule only in the state that makes it applicable — and judges shape unconditionally
category: skills
tags: [detect, check, config, dogfood, precondition, drift, false-positive]
created: 2026-12-07
---

## Problem

`sassy-setup`'s `detect.sh --check` reported the `dogfood.reports` gitignore line
as missing for projects that had never dogfooded: `dogfood.enabled: false` (or the
key omitted) and no reports directory on disk. The finding was an action the
project could not close without doing setup work for a feature it does not use,
and the ignored-path line is only ever owed once something can write there. A
fresh project started life with a finding that described a state it was not in.

## Root cause

The rule — *a run's reports directory must be gitignored, or a run commits its
logs and screenshots* — was evaluated as soon as the key existed, without the
precondition that gives it meaning: a run could write reports. The rule protects
a written directory; with nothing written and nothing enabled, the hazard does
not exist yet, so the finding is manufactured rather than observed.

The reason to be strict was real, though, and it pulled in the opposite
direction: setup itself adds that ignore file on every `repo` run so that turning
dogfood on later does not *begin* with drift, and a regression that stopped
writing it must not pass silently. Both facts are true, and only one of them is
about a state the project is currently in.

## Solution

Judge the rule only in a state where it applies, and leave the shape checks
unconditional — one line each, in `skills/sassy-setup/scripts/lib/check.sh`:

```bash
# judge only once a run could create reports
if [[ "$TOPOLOGY" == "repo" && -n "$dg_reports" ]] \
   && { [[ "$dg_enabled" == "true" ]] || [[ -e "$ROOT/$dg_reports" ]]; }; then
```

The split that makes this safe rather than a shrug is stated at the neighbouring
shape check: *"Shape first, and independently of `enabled`: an absolute path, a
list, or an empty value is malformed whether dogfood runs or not. Only a missing
file is a state a disabled block may leave for the first run."*

- **Shape** — a malformed value, a wrong topology form, an unparsable key — is
  judged always. It is a fact about the config as written, not about the state.
- **State** — a missing file, a missing ignore line, a stale artifact — is judged
  only once the feature that needs it can run: `enabled: true`, or the path
  already exists.
- **An omitted key is not judged at all**, even where a default applies. The
  default is not assumed in a check, because setup may not have run and `--check`
  must not invent a finding for a path nobody configured. That asymmetry (setup
  writes the default, the check only reads explicit keys) is a stated limitation
  in `references/dogfood.md`, not an oversight.

The ignore finding kept its original class — it is drift under both `enabled:
true` and an existing directory, because a run really could commit now — so
narrowing when it fires changed no line's class and silenced no real hazard.

## Prevention

`tests/check-findings.sh` pins all four states, and the two that matter most are
the ones no class-based test would have caught: `(w)` an explicit key with dogfood
off and no directory is silent, and `(z)` a key dropped entirely stays
nonblocking *even with `enabled: true` and the default directory present* — the
documented limitation, asserted so it cannot drift into an implicit claim that
the default is safe. `(x)` and `(y)` are the controls: an existing directory and
enabled dogfood each raise the drift, and adding the correct ignore line clears
it. A fixture writes that ignore file in the documented shape; it does not claim
setup wrote it.

**The generalisation worth keeping.** Before adding a check, name the state that
makes its rule applicable. If the rule can fire in a state where its remedy is
impossible or pointless, it is not a finding — either gate it on the precondition,
or make it a note. And when a check gains a precondition, keep every format and
topology validation outside that gate: narrowing *when* a rule fires must never
narrow *what is malformed*.
