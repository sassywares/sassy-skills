---
title: Splice a template with index/substr, never gsub — and pass values through ENVIRON, not awk -v
category: shell
tags: [awk, bsd-awk, gsub, template, ampersand, environ, agents-md]
created: 2026-11-30
---

## Problem

`sassy-setup` renders the AGENTS.md routing block by substituting
`{{artifacts.*}}` placeholders with paths from the project's config. A project
configured with an artifact path containing `&` (legal in a path, and one the
suite must not corrupt) got a literal `{{artifacts.plans}}` left in its
`AGENTS.md` instead of the path: the placeholder was replaced with the matched
**text** rather than the value. Every later `--check` then saw a block that did
not render, and the file the user keeps reading carried a hole.

## Root cause

The renderer escaped the value before substituting it:

```awk
function esc(s) { gsub(/&/, "\\&", s); return s }
...
gsub(ph, esc(value))
```

Two defects compounded, and both are in the *interface* of the tools, not in the
logic the author was looking at (`skills/sassy-setup/scripts/detect.sh`):

1. **`gsub` treats `&` in the replacement as "the matched text".** That is the
   documented behaviour, so escaping is the right instinct. But the escape
   itself is a `gsub` whose replacement is `"\\&"`, and on the awk actually
   installed (`awk version 20200816`, BSD) the declared helper was not applied
   as intended — the `&` in the value still reached `gsub`'s replacement
   position unescaped. A value containing `&` therefore re-emitted the
   placeholder. An escape written in awk's own replacement syntax, verified only
   by reading it, is an escape nobody verified.
2. **`awk -v` interprets escape sequences in the assigned value.** A configured
   path with a backslash lost it on the way in, so even a correct splice would
   have emitted a different path than the config named.

Both are invisible with the defaults (`docs/plans`, `docs/solutions`, …): no
`&`, no backslash, so the renderer looks correct on every fixture built from a
default config.

## Solution

Stop using a substitution function at all. Splice literally, and carry the
values in the environment:

```awk
# Splice a value literally: no regex replacement, so an & or a backslash in
# a configured path survives. Scanning resumes past the inserted value, so a
# value that itself contains the placeholder cannot loop.
function put(line, ph, val,  i, from) {
  from = 1
  while ((i = index(substr(line, from), ph)) > 0) {
    i = from + i - 1
    line = substr(line, 1, i-1) val substr(line, i+length(ph))
    from = i + length(val)
  }
  return line
}
BEGIN {
  plans = ENVIRON["SASSY_AGENTS_PLANS"]
  # …
}
```

- `index`/`substr` has no metacharacter: the value is concatenated, so `&`,
  `\`, and `~` are plain characters.
- `from = i + length(val)` resumes the scan **after** the inserted value. Resuming
  at `i` would re-find a placeholder that the value itself contains and loop
  forever; resuming at `i + length(val)` is the whole reason the helper is a loop
  rather than one `index`.
- `ENVIRON` passes the value byte for byte; `-v` does not.

## Prevention

`tests/agents-md.sh` case `(h)` configures two paths that are not substrings of
any rendered default — `docs/r&d` and `docs/back\slash` — runs `--sync --write`,
and asserts both appear literally plus `expect_not_contains "{{"`. It fails on
the old renderer and on a correct-splice-but-`-v` version, so it pins both
halves of the interface rather than only the symptom.
