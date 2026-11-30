---
title: A grep over a whole asset file passes on text that never ships — scope the haystack to the region that does
category: testing
tags: [testing, fixtures, grep, assets, mutation, roster, agents-md]
created: 2026-11-30
---

## Problem

`tests/sassy-setup-roster.sh` case `(f2)` guards a real requirement: every name
in `skills/sassy-setup/assets/roster` must have a row in the AGENTS.md routing
block, so an agent that reads `AGENTS.md` instead of loading a skill still sees
the whole suite. The case read the roster, then grepped each name in
`skills/sassy-setup/assets/agents-md.md`.

Deleting a skill's row from the shipped block did not fail it. The case was
green while the thing it existed to protect was broken.

## Root cause

The asset is not only the block. It opens with an HTML comment describing the
file — "the routing block `sassy-setup` writes into a project's `AGENTS.md`", the
placeholder contract, the version markers — and that prose names a suite skill.
So the haystack contained a name that ships nowhere: the header comment is
stripped by the renderer (`agents_md_render` reads only from the `<!--
sassywares:skills vN -->` marker to its close), but `grep name "$ASSET_MD"` sees
it.

The assertion was therefore about *the file*, while the requirement is about
*the block inside the file*. "Does this string appear anywhere in this
artifact?" is the easy test to write and the wrong question: any file with a
comment, a licence header, an example, a changelog section, or a second
template in it will answer yes for text that never reaches a user.

## Solution

Extract the shipped region first, then assert over that alone:

```bash
block="$(awk '/^<!-- sassywares:skills v[0-9][0-9]* -->$/ { f = 1 }
              f { print }
              f && /^<!-- \/sassywares:skills v[0-9][0-9]* -->$/ { exit }' "$ASSET_MD")"
[[ -n "$block" ]] || fail "(f2) …" "no shipped block found in $ASSET_MD"
# … then grep "$block" for each roster name
```

The empty-block guard matters as much as the extraction: an extractor that
matches nothing would otherwise make an "expect absent" assertion pass for the
wrong reason.

The name match also needed boundaries — `grep -Eq "(^|[^a-z0-9-])${name}([^a-z0-9-]|$)"`
— because `sassy-commit` is a substring of `sassy-commit-push-pr`, so a plain
substring grep can be satisfied by a *different* row.

## Prevention

The confirmation is mutation, and it has to be run against the fixed case: delete
one row from the block, run `bash tests/sassy-setup-roster.sh`, confirm `(f2)`
fails by name, restore, confirm the file is unchanged. The pre-fix case cannot
pass that check — which is exactly the evidence that the extraction is
load-bearing rather than decoration. A comment above the case now records why the
haystack is the block, so a later "simplification" back to `grep "$ASSET_MD"`
has to argue with it.
