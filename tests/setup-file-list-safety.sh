#!/usr/bin/env bash
# Git mechanics proof only: this does not execute setup or agent staging.
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
source "$ROOT/tests/runtime-user-fixture.sh" --fixture-only setup-file-list-safety || exit 1
mkdir "$TMP/repo"
git -C "$TMP/repo" init -q
git -C "$TMP/repo" config user.name Fixture
git -C "$TMP/repo" config user.email fixture@example.invalid
printf 'suite=old\nforeign=old\n' > "$TMP/repo/skills-lock.json"
git -C "$TMP/repo" add skills-lock.json
git -C "$TMP/repo" -c core.hooksPath=/dev/null commit -qm base
printf 'suite=new\nforeign=old\n' > "$TMP/repo/skills-lock.json"
git -C "$TMP/repo" add skills-lock.json
printf 'suite=new\nforeign=unapproved\n' > "$TMP/repo/skills-lock.json"
git -C "$TMP/repo" -c core.hooksPath=/dev/null commit -qm pathspec -- skills-lock.json
git -C "$TMP/repo" show HEAD:skills-lock.json | grep -q '^foreign=unapproved$'
printf 'suite=new\nforeign=unapproved\n' > "$TMP/repo/untracked-lock.json"
git -C "$TMP/repo" add untracked-lock.json
git -C "$TMP/repo" -c core.hooksPath=/dev/null commit -qm untracked -- untracked-lock.json
git -C "$TMP/repo" show HEAD:untracked-lock.json | grep -q '^foreign=unapproved$'
python3 - "$ROOT/skills/starcrew-setup/SKILL.md" <<'PY'
import pathlib, sys
text = pathlib.Path(sys.argv[1]).read_text().split('8. **Commit what setup owns.**', 1)[1].split('\n9. **Report.**', 1)[0]
for term in ('mixed tracked or untracked file', 'conflicting pre-staged version', 'Never rely on partial staging', 'Immediately before delegation revalidate', 'entire content is attributable', 'index state is safe'):
    assert term in text, term
setup = pathlib.Path(sys.argv[1]).read_text()
rule = next(line for line in setup.splitlines() if line.startswith('| Never a rewrite of `AGENTS.md` |'))
for term in ('shipped template', 'append or replace', 'without touching unrelated content', "step 8's whole-file gate", 'never marker-only staging', 'block mixed or uncertain changes', 'approved missing-only native role creation'):
    assert term in rule, term
assert 'replaced, or staged' not in rule
boundary = next(line for line in setup.splitlines() if line.startswith('| Write boundary |'))
for term in ('marked block appended or replaced with approval', 'every other line of it untouched', 'never silently overwrite'):
    assert term in boundary, term
PY
printf '%s\n' 'PASS: pathspec and untracked file-list hazards; setup structural block (not agent execution)'
