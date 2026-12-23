#!/usr/bin/env bash
# Durable checks for the bundled canonical role assets: exact roster and shipped
# contents, harness-neutral prompts, shared grounding contract and shipped guard
# snippet in a disposable Git fixture, npm archive inclusion, and optional Skills
# CLI delivery in isolated project and user homes.
set -uo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
ROLES_DIR="$REPO/skills/sassy-setup/assets/roles"
ROSTER="$REPO/skills/sassy-setup/assets/roster"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/sassy-role-assets.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

pass=0
fails=0
pass() { echo "ok $((++pass)) - $1"; }
fail() { echo "FAIL $((++fails)) - $1${2:+: $2}"; }

ROLES=(scout worker reviewer simplifier validator)
EXPECTED_FILES=(NOTICE $(printf '%s.md\n' "${ROLES[@]}" | sort))

# Exact role roster: five definitions plus the upstream notice, nothing else.
expected="$(printf '%s\n' "${EXPECTED_FILES[@]}")"
actual="$(find "$ROLES_DIR" -maxdepth 1 -type f -exec basename {} \; | sort)"
if [ "$actual" = "$expected" ]; then
  pass "roles directory holds exactly the five canonical definitions and NOTICE"
else
  fail "roles directory holds exactly the five canonical definitions and NOTICE" "expected:
$expected
actual:
$actual"
fi

# No accidental standalone skill or roster entry for a role.
accidental=''
for role in "${ROLES[@]}"; do
  [ -e "$REPO/skills/$role" ] && accidental="$accidental top-level skills/$role"
  grep -Fqx "$role" "$ROSTER" && accidental="$accidental roster:$role"
done
if [ -z "$accidental" ]; then
  pass "no role is a standalone skill or a roster entry"
else
  fail "no role is a standalone skill or a roster entry" "$accidental"
fi

# Each role has a portable prompt: only name/description frontmatter, no
# provider/model/tool mapping, no harness env detection, and only the shared
# grounding path. Check the named output contracts stay present.
output_contracts_ok=1
for role in "${ROLES[@]}"; do
  f="$ROLES_DIR/$role.md"
  [ -s "$f" ] || { fails=$((fails+1)); echo "FAIL missing role asset $role.md"; output_contracts_ok=0; continue; }

  fm="$(awk 'NR==1 && $0=="---"{in_fm=1; next} in_fm && $0=="---"{exit} in_fm{print}' "$f")"
  keys="$(printf '%s\n' "$fm" | sed -n 's/^\([A-Za-z0-9_-]*\):.*/\1/p' | tr '\n' ' ' | sed 's/ $//')"
  if [ "$(printf '%s\n' "$fm" | head -1)" = "name: $role" ] \
     && printf '%s\n' "$fm" | grep -q '^description: ' \
     && [ "$keys" = "name description" ]; then
    pass "$role frontmatter carries only name and description"
  else
    fail "$role frontmatter carries only name and description" "$fm"
    output_contracts_ok=0
  fi

  if grep -Eq '^(tools|profiles|model|thinking|permission|permissions):' "$f" \
     || grep -Eq 'SASSY_HARNESS|CLAUDECODE|PI_CODING_AGENT|HARNESS=|\$SW/\$HARNESS|deepseek|anthropic|claude-|Bash is for|tools: read' "$f" \
     || grep -Eq '/tmp/sassywares/[^g]' "$f"; then
    fail "$role has no harness/provider/tool mapping or legacy grounding path"
    output_contracts_ok=0
  else
    pass "$role has no harness/provider/tool mapping or legacy grounding path"
  fi

  paths="$(grep -o '/tmp/sassywares/[A-Za-z0-9_$<>-]*' "$f" | sort -u | tr '\n' ' ' | sed 's/ $//')"
  if [ "$paths" = "/tmp/sassywares/grounding" ]; then
    pass "$role uses only the shared /tmp/sassywares/grounding/ path"
  else
    fail "$role uses only the shared /tmp/sassywares/grounding/ path" "$paths"
    output_contracts_ok=0
  fi

  if grep -q 'sha256' "$f" && grep -q 'worktree' "$f" \
     && grep -q 'repo' "$f" && grep -q 'head' "$f" \
     && grep -q 'dirty' "$f" && grep -q 'scope' "$f"; then
    pass "$role names worktree identity and repo/head/dirty/scope freshness"
  else
    fail "$role names worktree identity and repo/head/dirty/scope freshness"
    output_contracts_ok=0
  fi

  if [ "$role" = scout ]; then
    if grep -q 'grounding: unsafe' "$f" && grep -q 'grounding: missing' "$f" \
       && grep -q 'grounding: stale' "$f"; then
      pass "scout reports unsafe, missing, and stale evidence honestly"
    else
      fail "scout reports unsafe, missing, and stale evidence honestly"
      output_contracts_ok=0
    fi
    for marker in '## Where the brief goes' '## The brief format' '## Return' 'written:' '## Prior Learnings'; do
      grep -Fq "$marker" "$f" || { fail "scout keeps contract marker $marker"; output_contracts_ok=0; }
    done
  else
    for status in 'grounding: unsafe' 'grounding: missing' 'grounding: stale'; do
      grep -Fq "$status" "$f" || { fail "$role reports $status"; output_contracts_ok=0; }
    done
  fi
done
[ "$output_contracts_ok" -eq 1 ] && pass "all role prompts carry portable scope and output markers"

for role in "${ROLES[@]}"; do
  f="$ROLES_DIR/$role.md"
  case "$role" in
    scout) markers='## Return' ;;
    worker) markers='## Completed|## Files Changed|## Notes' ;;
    reviewer) markers='## Files Reviewed|## Rules & Design System Checked|## Critical (must fix)|## Warnings (should fix)|## Suggestions (consider)|## Summary' ;;
    simplifier) markers='## Files Reviewed|## Findings|## Notes|## Summary' ;;
    validator) markers='## Grade|## Plan Expectations|## Evidence|## Gaps|## Notes' ;;
  esac
  missing_markers=''
  IFS='|' read -r -a marker_list <<< "$markers"
  for marker in "${marker_list[@]}"; do
    grep -Fq "$marker" "$f" || missing_markers="$missing_markers $marker"
  done
  if [ -z "$missing_markers" ]; then
    pass "$role keeps its result contract headings"
  else
    fail "$role keeps its result contract headings" "$missing_markers"
  fi
done

if grep -q 'sassywares/sassy-agents' "$ROLES_DIR/NOTICE" \
   && grep -q 'Mario Zechner' "$ROLES_DIR/NOTICE" \
   && grep -q 'MIT License' "$ROLES_DIR/NOTICE"; then
  pass "NOTICE preserves upstream sassy-agents/pi attribution and MIT license"
else
  fail "NOTICE preserves upstream sassy-agents/pi attribution and MIT license"
fi

# The shared grounding contract, including the non-Git written rule, is identical
# in every role and the harness reference; sassy-scout points to it instead of
# duplicating the guards, format, and freshness prose.
contract='Outside Git, `head` and `dirty` are `none`, and `written` is recorded metadata that does not prove freshness: a non-Git brief cannot be verified as fresh and is treated as stale.'
contract_ok=1
for f in "$ROLES_DIR"/*.md "$REPO/skills/sassy-setup/references/harness.md"; do
  grep -Fq "$contract" "$f" || { fail "$(basename "$f") states the shared non-Git written freshness rule"; contract_ok=0; }
done
if [ "$contract_ok" -eq 1 ]; then
  pass "all roles and the harness reference agree on the shared non-Git written freshness rule"
fi
scout_skill="$REPO/skills/sassy-scout/SKILL.md"
if grep -Fq '/tmp/sassywares/grounding/' "$scout_skill" \
   && grep -Fq 'references/harness.md' "$scout_skill" \
   && grep -Fq 'canonical `scout` role asset' "$scout_skill" \
   && grep -Fq 'harness-scoped or legacy' "$scout_skill" \
   && grep -Fq 'missing, unsafe, or stale' "$scout_skill" \
   && ! grep -Fq 'SW=/tmp/sassywares' "$scout_skill" \
   && ! grep -Fq 'freshness rests on' "$scout_skill"; then
  pass "sassy-scout points to the shared grounding contract without duplicating the guards"
else
  fail "sassy-scout points to the shared grounding contract without duplicating the guards"
fi

# Run the shipped scout grounding snippet (with only its /tmp/sassywares prefix
# redirected) in a disposable two-worktree Git fixture and unsafe symlink fixtures.
snippet="$(awk '
  /^## Where the brief goes/ { section=1; next }
  section && /^```bash/ { code=1; next }
  code && /^```/ { exit }
  code { print }
' "$ROLES_DIR/scout.md")"
dirty_code="$(awk '
  /^```bash/ { n++; if (n == 2) { code=1; next } }
  code && /^```/ { exit }
  code { print }
' "$ROLES_DIR/scout.md")"
if [ -n "$snippet" ] && grep -Fq 'grounding: unsafe' <<<"$snippet" \
   && grep -Fq '[ -O "$SW" ]' <<<"$snippet" \
   && grep -Fq '[ -O "$ROOT" ]' <<<"$snippet" \
   && [ -n "$dirty_code" ]; then
  pass "shipped scout grounding snippet and Git dirty snippet were extracted"
else
  fail "shipped scout grounding snippet and Git dirty snippet were extracted"
fi

FIX="$TMP/git-fixture"
git init -q "$FIX/main"
git -C "$FIX/main" config user.email test@example.invalid
git -C "$FIX/main" config user.name Test
printf 'one\n' > "$FIX/main/file.txt"
git -C "$FIX/main" add file.txt
git -C "$FIX/main" commit -q -m init
git -C "$FIX/main" worktree add -q -b second "$FIX/worktree2"

make_snippet() {
  local target="$1" out="$2"
  printf '%s\n' "$snippet" | sed "s#/tmp/sassywares#$target#g" > "$out"
}

SNIP="$TMP/grounding-snippet.sh"
make_snippet "$TMP/sassy" "$SNIP"
path1="$(cd "$FIX/main" && bash "$SNIP" 2>"$TMP/snip1.err")" || path1=''
path2="$(cd "$FIX/worktree2" && bash "$SNIP" 2>"$TMP/snip2.err")" || path2=''
# The snippet only prepares the directory and prints the path; check the path shape.
if ! grep -Fq '/tmp/sassywares' "$SNIP" \
   && [ -n "$path1" ] && [ -n "$path2" ] && [ "$path1" != "$path2" ] \
   && [ "$(dirname "$path1")" = "$TMP/sassy/grounding" ] \
   && [ "$(dirname "$path2")" = "$TMP/sassy/grounding" ] \
   && [ -d "$TMP/sassy/grounding" ]; then
  pass "shipped grounding snippet gives two worktrees distinct shared brief paths"
else
  fail "shipped grounding snippet gives two worktrees distinct shared brief paths" "$path1 / $path2"
fi

git_state() {
  (cd "$1" && bash -c "$dirty_code"$'\nprintf "%s\n%s\n" "$HEAD" "$DIRTY"')
}

write_brief() {
  local wt="$1" brief="$2" state head dirty repo
  state="$(git_state "$wt")"
  head="$(printf '%s\n' "$state" | sed -n '1p')"
  dirty="$(printf '%s\n' "$state" | sed -n '2p')"
  repo="$(cd "$wt" && pwd -P)"
  cat > "$brief" <<EOF
---
repo: $repo
head: $head
dirty: $dirty
scope: fixture task
written: 2026-01-01T00:00:00Z
---

fixture body
EOF
}

brief_is_fresh() {
  local wt="$1" brief="$2" state head dirty repo got_repo got_head got_dirty got_scope
  [ -f "$brief" ] || return 1
  state="$(git_state "$wt")"
  head="$(printf '%s\n' "$state" | sed -n '1p')"
  dirty="$(printf '%s\n' "$state" | sed -n '2p')"
  repo="$(cd "$wt" && pwd -P)"
  got_repo="$(sed -n 's/^repo: //p' "$brief")"
  got_head="$(sed -n 's/^head: //p' "$brief")"
  got_dirty="$(sed -n 's/^dirty: //p' "$brief")"
  got_scope="$(sed -n 's/^scope: //p' "$brief")"
  [ "$got_repo" = "$repo" ] && [ "$got_head" = "$head" ] \
    && [ "$got_dirty" = "$dirty" ] && [ "$got_scope" = "fixture task" ]
}

write_brief "$FIX/main" "$path1"
write_brief "$FIX/worktree2" "$path2"
if brief_is_fresh "$FIX/main" "$path1" && brief_is_fresh "$FIX/worktree2" "$path2"; then
  pass "matching Git briefs in both worktrees are fresh and reusable"
else
  fail "matching Git briefs in both worktrees are fresh and reusable"
fi
printf 'two\n' >> "$FIX/main/file.txt"
if brief_is_fresh "$FIX/main" "$path1" || ! brief_is_fresh "$FIX/worktree2" "$path2"; then
  fail "an uncommitted edit makes the edited worktree brief stale while the other worktree stays fresh"
else
  pass "an uncommitted edit makes the edited worktree brief stale while the other worktree stays fresh"
fi
git -C "$FIX/main" add file.txt
git -C "$FIX/main" commit -q -m change
# After the commit the dirty digest is clean again, so this also proves HEAD changed.
if brief_is_fresh "$FIX/main" "$path1"; then
  fresh_main=1
else
  fresh_main=0
fi
if brief_is_fresh "$FIX/worktree2" "$path2" && [ "$fresh_main" -eq 0 ]; then
  pass "a commit makes the edited worktree brief stale while the other worktree stays fresh"
else
  fail "a commit makes the edited worktree brief stale while the other worktree stays fresh" "fresh_main=$fresh_main"
fi

# Unsafe symlink at SW must be refused before creating anything in its target.
UNSAFE="$TMP/unsafe-sw"
mkdir -p "$UNSAFE/target"
printf 'sentinel\n' > "$UNSAFE/target/keep"
unsafe_before="$(find "$UNSAFE/target" -mindepth 1 -print | sort)"
ln -s ../target "$UNSAFE/sassy"
make_snippet "$UNSAFE/sassy" "$TMP/snippet-unsafe-sw.sh"
if (cd "$FIX/main" && bash "$TMP/snippet-unsafe-sw.sh" >"$TMP/unsafe-sw.out" 2>"$TMP/unsafe-sw.err"); then
  fail "shipped grounding snippet refuses a symlinked SW before touching its target"
elif grep -Fq 'grounding: unsafe' "$TMP/unsafe-sw.err" \
     && grep -Fq 'symlink' "$TMP/unsafe-sw.err" \
     && [ "$(find "$UNSAFE/target" -mindepth 1 -print | sort)" = "$unsafe_before" ] \
     && [ "$(cat "$UNSAFE/target/keep")" = "sentinel" ] \
     && [ ! -e "$UNSAFE/target/grounding" ]; then
  pass "shipped grounding snippet refuses a symlinked SW before touching its target"
else
  fail "shipped grounding snippet refuses a symlinked SW before touching its target" "$(cat "$TMP/unsafe-sw.err" 2>/dev/null)"
fi

# Unsafe symlink at ROOT must likewise be refused before creating anything.
UNSAFE2="$TMP/unsafe-root"
mkdir -p "$UNSAFE2/target" "$UNSAFE2/sassy"
printf 'sentinel\n' > "$UNSAFE2/target/keep"
unsafe_before="$(find "$UNSAFE2/target" -mindepth 1 -print | sort)"
ln -s ../target "$UNSAFE2/sassy/grounding"
make_snippet "$UNSAFE2/sassy" "$TMP/snippet-unsafe-root.sh"
if (cd "$FIX/main" && bash "$TMP/snippet-unsafe-root.sh" >"$TMP/unsafe-root.out" 2>"$TMP/unsafe-root.err"); then
  fail "shipped grounding snippet refuses a symlinked ROOT before touching its target"
elif grep -Fq 'grounding: unsafe' "$TMP/unsafe-root.err" \
     && grep -Fq 'symlink' "$TMP/unsafe-root.err" \
     && [ "$(find "$UNSAFE2/target" -mindepth 1 -print | sort)" = "$unsafe_before" ] \
     && [ "$(cat "$UNSAFE2/target/keep")" = "sentinel" ] \
     && [ ! -e "$UNSAFE2/target/grounding" ]; then
  pass "shipped grounding snippet refuses a symlinked ROOT before touching its target"
else
  fail "shipped grounding snippet refuses a symlinked ROOT before touching its target" "$(cat "$TMP/unsafe-root.err" 2>/dev/null)"
fi

# npm archive carries every role and NOTICE at the bundled path, byte-identical.
if command -v npm >/dev/null 2>&1 && command -v tar >/dev/null 2>&1; then
  if tarball="$(cd "$REPO" && npm pack --silent --pack-destination "$TMP" 2>"$TMP/npm.err")" \
     && [ -s "$TMP/$tarball" ]; then
    tar -tzf "$TMP/$tarball" > "$TMP/tar.list"
    pack_ok=1
    for file in "${EXPECTED_FILES[@]}"; do
      grep -Fqx "package/skills/sassy-setup/assets/roles/$file" "$TMP/tar.list" \
        || { fail "npm archive includes roles/$file"; pack_ok=0; }
    done
    if grep -Eq '^package/skills/(scout|worker|reviewer|simplifier|validator)(/|$)' "$TMP/tar.list"; then
      fail "npm archive has no accidental standalone role skill"
      pack_ok=0
    fi
    mkdir -p "$TMP/pack"
    tar -xzf "$TMP/$tarball" -C "$TMP/pack" package/skills/sassy-setup/assets/roles
    if diff -r "$ROLES_DIR" "$TMP/pack/package/skills/sassy-setup/assets/roles" >/dev/null 2>&1; then
      pass "npm archive carries byte-identical role assets and NOTICE"
    else
      fail "npm archive carries byte-identical role assets and NOTICE"
      pack_ok=0
    fi
    [ "$pack_ok" -eq 1 ] && pass "npm archive includes all six shipped role files and no standalone skill"
  else
    fail "npm pack produced an archive" "$(cat "$TMP/npm.err" 2>/dev/null)"
  fi
else
  fail "npm and tar are available for the package-inclusion assertion"
fi

# Optional actual Skills CLI delivery: candidate local source, isolated HOME and
# project, project and user scopes. Never installs into the real HOME or agents.
find_cli() {
  if [ -n "${SKILLS_CLI:-}" ] && [ -f "$SKILLS_CLI" ]; then
    printf '%s\n' "$SKILLS_CLI"
    return 0
  fi
  local home="${HOME:-}"
  [ -n "$home" ] || return 1
  local candidates=()
  shopt -s nullglob
  for c in "$home"/.npm/_npx/*/node_modules/skills/bin/cli.mjs; do
    [ -f "$c" ] && candidates+=("$c")
  done
  shopt -u nullglob
  [ "${#candidates[@]}" -gt 0 ] || return 1
  local best='' bestver='' ver
  for c in "${candidates[@]}"; do
    pkg="$(dirname "$(dirname "$c")")/package.json"
    [ -f "$pkg" ] || continue
    ver="$(node -p "require('$pkg').version" 2>/dev/null || echo 0)"
    if [ -z "$best" ] || [ "$(printf '%s\n%s\n' "$bestver" "$ver" | sort -V | tail -1)" = "$ver" ]; then
      best="$c"; bestver="$ver"
    fi
  done
  [ -n "$best" ] || return 1
  printf '%s\n' "$best"
}

run_limited() {
  limit="$1"; shift
  if command -v timeout >/dev/null 2>&1; then
    timeout "$limit" "$@"
  else
    "$@"
  fi
}

cli="$(find_cli || true)"
if [ -n "$cli" ] && command -v node >/dev/null 2>&1; then
  run_cli_scope() {
    local label="$1" home="$2" project="$3" roles_path="$4" empty_project="$5"
    shift 5
    mkdir -p "$home" "$project"
    if ! (cd "$project" && run_limited 90 env -u PI_CODING_AGENT -u CLAUDECODE -u SASSY_HARNESS \
         HOME="$home" CI=1 NO_COLOR=1 DISABLE_TELEMETRY=1 \
         node "$cli" add "$REPO" --skill sassy-setup -a claude-code "$@" -y --copy \
         >"$TMP/cli-$label.out" 2>"$TMP/cli-$label.err"); then
      fail "Skills CLI $label install succeeds in isolated HOME" "$(cat "$TMP/cli-$label.err" 2>/dev/null)"
      return
    fi
    local ok=1 file agents_ok=1
    for file in "${EXPECTED_FILES[@]}"; do
      cmp -s "$ROLES_DIR/$file" "$roles_path/$file" \
        || { fail "Skills CLI $label install copies $file byte-identically"; ok=0; }
    done
    if [ "$ok" -eq 1 ]; then
      pass "Skills CLI $label install delivers byte-identical role assets and NOTICE"
    fi
    if [ -e "$home/.claude/agents" ] || [ -e "$home/.pi/agents" ] \
       || [ -e "$project/.claude/agents" ] || [ -e "$project/.pi/agents" ] \
       || [ -e "$project/.agents/agents" ]; then
      agents_ok=0
    fi
    if [ "$empty_project" -eq 1 ] \
       && [ -n "$(find "$project" -mindepth 1 -maxdepth 1 -print -quit)" ]; then
      agents_ok=0
    fi
    if [ "$agents_ok" -eq 1 ]; then
      if [ "$empty_project" -eq 1 ]; then
        pass "Skills CLI $label install writes no project files and no native agents"
      else
        pass "Skills CLI $label install does not register native agents"
      fi
    elif [ "$empty_project" -eq 1 ]; then
      fail "Skills CLI $label install writes no project files and no native agents"
    else
      fail "Skills CLI $label install does not register native agents"
    fi
  }

  run_cli_scope project "$TMP/cli-home" "$TMP/proj" \
    "$TMP/proj/.claude/skills/sassy-setup/assets/roles" 0
  run_cli_scope user "$TMP/global-home" "$TMP/global-project" \
    "$TMP/global-home/.claude/skills/sassy-setup/assets/roles" 1 -g
else
  echo "skip Skills CLI delivery: no cached Skills CLI (set SKILLS_CLI to run it)"
fi

(( fails == 0 )) && echo "all passed" || { echo "$fails failed"; exit 1; }
