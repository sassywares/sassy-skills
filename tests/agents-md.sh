#!/usr/bin/env bash
# The AGENTS.md routing block sassy-setup ships and maintains.
#
# An agent that never loads a skill reads AGENTS.md, so the block has to be
# there, rendered, and current — and it must never cost the project a line of
# its own file. What is proven here:
#
#   * create — a project with no AGENTS.md gets the whole block from the asset,
#     with every `{{...}}` placeholder rendered to the configured path (not the
#     default);
#   * append — a project that already has one keeps every byte it had, and the
#     block lands after them;
#   * no-op — a second run changes nothing and says the block is already current;
#   * stale — an older-versioned block is replaced in place, and every line
#     outside the markers survives byte for byte;
#   * newer — a block ahead of the shipped version is reported and left alone;
#   * unterminated — an opening marker with no closing marker is a note, and
#     nothing is written;
#   * literal characters — an artifact path containing `&` or `\` renders
#     exactly as configured, with no placeholder left behind (the regression
#     that a regex `gsub` replacement could not render);
#   * scoping — `--no-agents` writes only the config and `--agents` only the
#     block, so a run can honour one diff while fixing the other;
#   * `--check` reports a missing and a stale block without failing the run;
#   * comparison — model a sandbox that denies /dev/fd; current and edited
#     blocks stay distinct, and a failed extraction or render is not a mismatch.
#
# Self-contained, offline, bash 3.2.
set -u

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
DETECT="$REPO/skills/sassy-setup/scripts/detect.sh"
ASSET="$REPO/skills/sassy-setup/assets/agents-md.md"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/sassy-agents-md.XXXXXX")" || exit 1
trap 'rm -rf "$TMP"' EXIT
# The detector resolves the checkout physically; use that same path in shims.
TMP="$(cd "$TMP" && pwd -P)" || exit 1
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; [[ -n "${2:-}" ]] && printf '%s\n' "$2" | sed 's/^/     /'; fails=$((fails + 1)); }

expect() { # expect <name> <expected> <actual>
  if [ "$2" = "$3" ]; then pass "$1"; else fail "$1" "$(printf -- '--- expected ---\n%s\n--- actual ---\n%s' "$2" "$3")"; fi
}
expect_rc() { # expect_rc <name> <expected> <actual>
  if [ "$2" = "$3" ]; then pass "$1"; else fail "$1" "expected exit $2, got $3"; fi
}
expect_contains() { # expect_contains <name> <needle> [haystack]
  case "${3:-}" in
    *"$2"*) pass "$1" ;;
    *) fail "$1" "missing: $2"$'\n'"${3:-}" ;;
  esac
}
expect_not_contains() { # expect_not_contains <name> <needle> [haystack]
  case "${3:-}" in
    *"$2"*) fail "$1" "unexpected: $2"$'\n'"${3:-}" ;;
    *) pass "$1" ;;
  esac
}
expect_same_file() { # expect_same_file <name> <file-a> <file-b>
  if cmp -s "$2" "$3"; then pass "$1"; else fail "$1" "$(diff -u "$2" "$3" 2>/dev/null)"; fi
}

# A project wired with non-default anchors, so a rendered default path is a
# visible failure rather than a coincidence.
mkproj() { # mkproj <dir>
  mkdir -p "$1/.sassywares"
  git -C "$1" init -q 2>/dev/null
  git -C "$1" remote add origin https://example.invalid/x.git 2>/dev/null
  cat > "$1/.sassywares/config.yaml" <<'EOF'
git:
  repo: origin
  base_map:
    "*": main
commit:
  branch: current
artifacts:
  plans: docs/roadmap
  sketches: docs/boards
  solutions: docs/learnings
  handbooks: docs/guides
  concepts: GLOSSARY.md
  strategy: DIRECTION.md
EOF
  # The merged template turns dogfood on; its reports folder must be ignored or
  # the check reports drift unrelated to this test.
  printf '.sassywares/dogfood/reports/\n' > "$1/.gitignore"
}

sync_with() { # sync_with <dir> [flags...] — writes; stderr lands in $TMP/err
  local dir="$1"; shift
  bash "$DETECT" --root "$dir" --sync --write "$@" >/dev/null 2>"$TMP/err"
}
sync() { sync_with "$1"; }

check() { # check <dir>
  bash "$DETECT" --root "$1" --check 2>&1
}

# The lines before the opening marker, and after the closing marker. These are
# the regions a run must never touch.
outside_before() { awk '/^<!-- sassywares:skills v[0-9][0-9]* -->$/ { exit } { print }' "$1"; }
outside_after()  { awk 'f { print } /^<!-- \/sassywares:skills v[0-9][0-9]* -->$/ { f = 1 }' "$1"; }

# --- (a) create: no AGENTS.md, so the whole file is the rendered block -------
A="$TMP/create"; mkproj "$A"
out="$(check "$A")"; rc=$?
expect_rc "(a) --check passes with no AGENTS.md" 0 "$rc"
expect_contains "(a) --check reports the missing block as an action" "action: agents-md — AGENTS.md is missing" "$out"
expect_not_contains "(a) a missing block is never drift" "drift:" "$out"

sync "$A"; rc=$?
expect_rc "(a) --sync --write creates it" 0 "$rc"
if [[ -f "$A/AGENTS.md" ]]; then pass "(a) AGENTS.md exists"; else fail "(a) AGENTS.md exists"; fi
expect "  (a) the file opens with the shipped marker" "<!-- sassywares:skills v6 -->" "$(head -n 1 "$A/AGENTS.md")"
expect_not_contains "(a) no placeholder is left unrendered" "{{" "$(cat "$A/AGENTS.md")"
for needle in 'DIRECTION.md' 'GLOSSARY.md' 'docs/roadmap' 'docs/boards' 'docs/learnings' 'docs/guides' 'Sassy Skills'; do
  expect_contains "(a) names $needle" "$needle" "$(cat "$A/AGENTS.md")"
done
expect_contains "(a) the strategy names its writer" "sassy-strategy" "$(cat "$A/AGENTS.md")"
expect_not_contains "(a) the default strategy path is not hardcoded" "docs/strategy.md" "$(cat "$A/AGENTS.md")"
expect_not_contains "(a) the default sketches path is not hardcoded" "docs/sketches" "$(cat "$A/AGENTS.md")"
expect_contains "(a) --check reports the current block" "agents-md: routing block v6" "$(check "$A")"

# --- (b) append: an existing file keeps every byte it had -------------------
B="$TMP/append"; mkproj "$B"
printf '# Existing rules\n\nKeep these lines exactly.\n' > "$B/AGENTS.md"
cp "$B/AGENTS.md" "$TMP/b-original"
sync "$B"; rc=$?
expect_rc "(b) --sync --write appends" 0 "$rc"
expect_contains "(b) the append says what it did" "routing block v6 appended" "$(cat "$TMP/err")"
# The original file is a prefix of the result: nothing was edited to make room.
bytes="$(wc -c < "$TMP/b-original" | tr -d ' ')"
head -c "$bytes" "$B/AGENTS.md" > "$TMP/b-prefix"
expect_same_file "(b) the original bytes are untouched" "$TMP/b-original" "$TMP/b-prefix"
expect_contains "(b) the block is present" "<!-- sassywares:skills v6 -->" "$(cat "$B/AGENTS.md")"
expect_contains "(b) the block is rendered" "DIRECTION.md" "$(cat "$B/AGENTS.md")"
expect_not_contains "(b) no placeholder survives the append" "{{" "$(cat "$B/AGENTS.md")"

# --- (c) no-op: a second run changes nothing and says so --------------------
sum_before="$(shasum "$B/AGENTS.md")"
sync "$B"; rc=$?
sum_after="$(shasum "$B/AGENTS.md")"
expect_rc "(c) a second --sync exits 0" 0 "$rc"
expect "(c) a second --sync changes no byte" "$sum_before" "$sum_after"
expect_contains "(c) the second run says it is already current" "AGENTS.md is already current" "$(cat "$TMP/err")"

# --- (d) stale: an older block is replaced in place -------------------------
D="$TMP/stale"; mkproj "$D"
cat > "$D/AGENTS.md" <<'EOF'
# Project rules

KEEP-BEFORE-1
KEEP-BEFORE-2

<!-- sassywares:skills v0 -->
# Stale suite block
OLD-BLOCK-BODY
<!-- /sassywares:skills v0 -->

KEEP-AFTER-1
KEEP-AFTER-2
EOF
outside_before "$D/AGENTS.md" > "$TMP/d-before"
outside_after "$D/AGENTS.md" > "$TMP/d-after"

out="$(check "$D")"; rc=$?
expect_rc "(d) --check passes on a stale block" 0 "$rc"
expect_contains "(d) --check names the stale version" "routing block is v0, this skill ships v6" "$out"
expect_not_contains "(d) a stale block is never drift" "drift:" "$out"

sync "$D"; rc=$?
expect_rc "(d) --sync --write replaces the stale block" 0 "$rc"
expect_contains "(d) the replacement is the shipped version" "<!-- sassywares:skills v6 -->" "$(cat "$D/AGENTS.md")"
expect_not_contains "(d) the old block body is gone" "OLD-BLOCK-BODY" "$(cat "$D/AGENTS.md")"
expect_not_contains "(d) no old marker survives" "v0" "$(cat "$D/AGENTS.md")"
expect_contains "(d) the replacement is rendered" "GLOSSARY.md" "$(cat "$D/AGENTS.md")"
expect_not_contains "(d) no placeholder survives the replacement" "{{" "$(cat "$D/AGENTS.md")"
outside_before "$D/AGENTS.md" > "$TMP/d-before-after"
outside_after "$D/AGENTS.md" > "$TMP/d-after-after"
expect_same_file "(d) every line before the block is untouched" "$TMP/d-before" "$TMP/d-before-after"
expect_same_file "(d) every line after the block is untouched" "$TMP/d-after" "$TMP/d-after-after"

# A second run over the replaced block is the no-op again.
sum_before="$(shasum "$D/AGENTS.md")"
sync "$D"
sum_after="$(shasum "$D/AGENTS.md")"
expect "(d) replacing once is idempotent" "$sum_before" "$sum_after"

# --- (e) the asset itself keeps one block and a stated version --------------
expect_contains "(e) the asset documents its two uses" "One file, two uses" "$(cat "$ASSET")"
opens="$(grep -c -E '^<!-- sassywares:skills v[0-9]+ -->$' "$ASSET")"
closes="$(grep -c -E '^<!-- /sassywares:skills v[0-9]+ -->$' "$ASSET")"
expect "(e) the asset has exactly one opening marker" 1 "$opens"
expect "(e) the asset has exactly one closing marker" 1 "$closes"

# --- (f) newer: a block ahead of the shipped version is left alone ----------
F="$TMP/newer"; mkproj "$F"
shipped="$(sed -n 's/^<!-- sassywares:skills v\([0-9][0-9]*\) -->$/\1/p' "$ASSET" | head -n 1)"
newer=$((10#$shipped + 1))
cat > "$F/AGENTS.md" <<EOF
# Project rules

<!-- sassywares:skills v${newer} -->
# Future suite block
NEWER-BODY
<!-- /sassywares:skills v${newer} -->
EOF
out="$(check "$F")"; rc=$?
expect_rc "(f) --check passes on a newer block" 0 "$rc"
expect_contains "(f) --check names the newer block" "routing block is v${newer}, newer than this skill ships (v${shipped})" "$out"
expect_not_contains "(f) a newer block is never drift" "drift:" "$out"
sum_before="$(shasum "$F/AGENTS.md")"
sync "$F"; rc=$?
sum_after="$(shasum "$F/AGENTS.md")"
expect_rc "(f) --sync --write exits 0 on a newer block" 0 "$rc"
expect "(f) --sync --write leaves a newer block byte-identical" "$sum_before" "$sum_after"
expect_contains "(f) the write says it left the newer block alone" "newer than this skill ships" "$(cat "$TMP/err")"

# --- (g) unterminated: an opening marker with no closing marker -------------
G="$TMP/unterminated"; mkproj "$G"
cat > "$G/AGENTS.md" <<'EOF'
# Project rules

<!-- sassywares:skills v1 -->
# Opening marker with no closing marker
EOF
out="$(check "$G")"; rc=$?
expect_rc "(g) --check passes on an unterminated block" 0 "$rc"
expect_contains "(g) --check notes the unterminated block" "opening sassywares:skills marker with no matching closing marker" "$out"
expect_not_contains "(g) an unterminated block is never drift" "drift:" "$out"
sum_before="$(shasum "$G/AGENTS.md")"
sync "$G"; rc=$?
sum_after="$(shasum "$G/AGENTS.md")"
expect_rc "(g) --sync --write exits 0 on an unterminated block" 0 "$rc"
expect "(g) --sync --write leaves an unterminated block byte-identical" "$sum_before" "$sum_after"
expect_contains "(g) the write says nothing was written" "nothing written" "$(cat "$TMP/err")"

# --- (h) literal characters: & and \ in a configured path ------------------
H="$TMP/literal"; mkproj "$H"
# Both are legal in a path, and neither is a substring of a rendered default,
# so a damaged splice shows up in the block.
sed -e 's|^  plans: .*|  plans: docs/r\&d|' \
    -e 's|^  solutions: .*|  solutions: docs/back\\slash|' \
    "$H/.sassywares/config.yaml" > "$TMP/h-config"
mv "$TMP/h-config" "$H/.sassywares/config.yaml"
sync "$H"; rc=$?
expect_rc "(h) --sync --write renders a literal path" 0 "$rc"
expect_contains "(h) an ampersand survives" 'docs/r&d' "$(cat "$H/AGENTS.md")"
expect_contains "(h) a backslash survives" 'docs/back\slash' "$(cat "$H/AGENTS.md")"
expect_not_contains "(h) no placeholder is left after a literal path" "{{" "$(cat "$H/AGENTS.md")"

# --- (i) --agents/--no-agents scope the two halves of --sync ----------------
I="$TMP/scope"; mkproj "$I"
cat > "$I/AGENTS.md" <<'EOF'
# Project rules

<!-- sassywares:skills v0 -->
# Stale suite block
OLD-BLOCK-BODY
<!-- /sassywares:skills v0 -->
EOF
# mkproj's config lacks template blocks and the block is stale, so the fixture
# needs both halves of --sync.
cp "$I/.sassywares/config.yaml" "$TMP/i-config-before"
cp "$I/AGENTS.md" "$TMP/i-agents-before"

# A dry run with either flag writes neither file.
bash "$DETECT" --root "$I" --sync --no-agents >/dev/null 2>"$TMP/i-err-no-dry"
expect_contains "(i) a dry --no-agents says AGENTS.md is untouched" "AGENTS.md untouched (--no-agents)" "$(cat "$TMP/i-err-no-dry")"
expect_same_file "(i) a dry --no-agents writes no AGENTS.md" "$TMP/i-agents-before" "$I/AGENTS.md"
expect_same_file "(i) a dry --no-agents writes no config" "$TMP/i-config-before" "$I/.sassywares/config.yaml"
bash "$DETECT" --root "$I" --sync --agents >/dev/null 2>"$TMP/i-err-ag-dry"
expect_contains "(i) a dry --agents says nothing was written" "nothing written" "$(cat "$TMP/i-err-ag-dry")"
expect_same_file "(i) a dry --agents writes no AGENTS.md" "$TMP/i-agents-before" "$I/AGENTS.md"
expect_same_file "(i) a dry --agents writes no config" "$TMP/i-config-before" "$I/.sassywares/config.yaml"

sync_with "$I" --no-agents; rc=$?
expect_rc "(i) --sync --write --no-agents exits 0" 0 "$rc"
expect_same_file "(i) --no-agents leaves AGENTS.md byte-identical" "$TMP/i-agents-before" "$I/AGENTS.md"
if cmp -s "$TMP/i-config-before" "$I/.sassywares/config.yaml"; then
  fail "(i) --no-agents fixes the config" "the config did not change"
else pass "(i) --no-agents fixes the config"; fi
expect_contains "(i) --no-agents says AGENTS.md is untouched" "AGENTS.md untouched (--no-agents)" "$(cat "$TMP/err")"

cp "$I/.sassywares/config.yaml" "$TMP/i-config-mid"
sync_with "$I" --agents; rc=$?
expect_rc "(i) --sync --write --agents exits 0" 0 "$rc"
expect_same_file "(i) --agents leaves the config byte-identical" "$TMP/i-config-mid" "$I/.sassywares/config.yaml"
expect_contains "(i) --agents fixes the stale block" "<!-- sassywares:skills v6 -->" "$(cat "$I/AGENTS.md")"
expect_not_contains "(i) --agents removes the stale body" "OLD-BLOCK-BODY" "$(cat "$I/AGENTS.md")"

bash "$DETECT" --root "$I" --sync --agents --no-agents >/dev/null 2>&1; rc=$?
expect_rc "(i) --agents with --no-agents fails closed" 2 "$rc"
bash "$DETECT" --root "$I" --agents >/dev/null 2>&1; rc=$?
expect_rc "(i) --agents without --sync fails closed" 2 "$rc"

# --- (j) Same-version comparison without process substitution -------------
# Model the sandbox's diff failure without requiring a macOS sandbox in CI.
mkdir "$TMP/no-dev-fd"
REAL_DIFF="$(command -v diff)"; export REAL_DIFF
cat > "$TMP/no-dev-fd/diff" <<'EOF'
#!/bin/sh
for arg do
  case "$arg" in /dev/fd/*|/proc/self/fd/*) exit 2 ;; esac
done
exec "$REAL_DIFF" "$@"
EOF
chmod +x "$TMP/no-dev-fd/diff"
J="$TMP/comparison"; mkproj "$J"
cp "$B/AGENTS.md" "$J/AGENTS.md"
cp "$J/AGENTS.md" "$TMP/j-current"
out="$(PATH="$TMP/no-dev-fd:$PATH" check "$J")"; rc=$?
expect_rc "(j) --check succeeds without /dev/fd" 0 "$rc"
expect_contains "(j) an identical block is current without /dev/fd" "agents-md: routing block v6" "$out"
expect_not_contains "(j) an identical block never gets a replacement offer" "action: agents-md" "$out"
PATH="$TMP/no-dev-fd:$PATH" sync_with "$J" --agents; rc=$?
expect_rc "(j) --sync --write succeeds without /dev/fd" 0 "$rc"
expect_contains "(j) --sync does not replace the identical block" "AGENTS.md is already current" "$(cat "$TMP/err")"
expect_same_file "(j) an identical block leaves AGENTS.md unchanged" "$TMP/j-current" "$J/AGENTS.md"
sed 's/DIRECTION\.md/EDITED.md/g' "$TMP/j-current" > "$J/AGENTS.md"
out="$(PATH="$TMP/no-dev-fd:$PATH" check "$J")"
expect_contains "(j) a real same-version edit still offers replacement" "routing block v6 differs from this skill's copy" "$out"
PATH="$TMP/no-dev-fd:$PATH" sync_with "$J" --agents; rc=$?
expect_rc "(j) an approved real replacement succeeds" 0 "$rc"
expect_same_file "(j) replacement restores the block and preserves project text" "$TMP/j-current" "$J/AGENTS.md"

# --- (k) Read or render error: neither current nor replace ----------------
# Fail after producing output too: comparing a failed command's output is unsafe.
mkdir "$TMP/fail-awk"
REAL_AWK="$(command -v awk)"; export REAL_AWK
cat > "$TMP/fail-awk/awk" <<'EOF'
#!/bin/sh
for last do :; done
case "${1:-}:${2:-}:$last" in
  -v:openre=*:"$FAIL_BLOCK_PATH") "$REAL_AWK" "$@"; exit 2 ;;
esac
exec "$REAL_AWK" "$@"
EOF
chmod +x "$TMP/fail-awk/awk"
for failed_path in "$J/AGENTS.md" "$ASSET"; do
  out="$(PATH="$TMP/fail-awk:$PATH" FAIL_BLOCK_PATH="$failed_path" check "$J")"; rc=$?
  expect_rc "(k) comparison error is a nonblocking check action (${failed_path##*/})" 0 "$rc"
  expect_contains "(k) --check names the comparison error (${failed_path##*/})" "action: agents-md — could not compare the AGENTS.md routing block" "$out"
  expect_not_contains "(k) --check does not claim a mismatch (${failed_path##*/})" "differs from this skill's copy" "$out"
  expect_not_contains "(k) --check does not claim the block is current (${failed_path##*/})" "agents-md: routing block v6" "$out"
  expect_not_contains "(k) --check does not give a clean verdict (${failed_path##*/})" "verdict: clean" "$out"
  PATH="$TMP/fail-awk:$PATH" FAIL_BLOCK_PATH="$failed_path" sync_with "$J" --agents; rc=$?
  expect_rc "(k) --sync --write --agents fails on comparison error (${failed_path##*/})" 1 "$rc"
  expect_contains "(k) sync names the error and leaves the file alone (${failed_path##*/})" "could not compare the AGENTS.md routing block — AGENTS.md untouched" "$(cat "$TMP/err")"
  expect_same_file "(k) a comparison error never overwrites AGENTS.md (${failed_path##*/})" "$TMP/j-current" "$J/AGENTS.md"
done
K="$TMP/render-error"; mkproj "$K"
PATH="$TMP/fail-awk:$PATH" FAIL_BLOCK_PATH="$ASSET" sync_with "$K" --agents; rc=$?
expect_rc "(k) a failed render refuses to create AGENTS.md" 1 "$rc"
expect_contains "(k) the refused create names the render failure" "could not render the routing block" "$(cat "$TMP/err")"
if [[ -e "$K/AGENTS.md" ]]; then
  fail "(k) a failed render writes no file" "AGENTS.md unexpectedly exists"
else pass "(k) a failed render writes no file"; fi

printf '\n'
if (( fails )); then printf '%d failed\n' "$fails"; exit 1; fi
printf 'all passed\n'
