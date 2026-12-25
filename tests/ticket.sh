#!/usr/bin/env bash
# The optional ticket config and its per-operation resolver.
#
# Ticket work is opt-in, so the failures that matter are the quiet ones: a
# project with no tracker must offer nothing, and a project that configured an
# override must never be silently sent to the generic tools instead. What is
# proven here:
#
#   * none — no config, or no tracker, resolves to `none` and never offers;
#   * generic — a tracker with no override for the operation;
#   * skill / script — the exact resolved line, args verbatim and the absolute
#     script path, with the target never executed;
#   * exit 2 — an unknown operation, naming the five;
#   * exit 3 — a configured override that cannot be used, naming the key;
#   * drift — every unusable override is drift in --check: a suite skill, a
#     missing project skill, a missing/non-executable/absolute/escaping/spaced
#     script, a symlink out of the project, operations without a tracker, a
#     scalar `tickets:`, an unknown key, and an unknown operation name;
#   * proposal and sync — the commented Tickets block is offered and shows both
#     first-class override forms, a valid block survives `--sync --write` rather
#     than being replaced, and the config reference and README name both forms
#     beside the overrides;
#   * read-only — the resolver writes nothing;
#   * usage — `--ticket-op` refuses to combine with another mode.
#
# Self-contained, offline, bash 3.2.
set -u

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
DETECT="$REPO/skills/sassy-setup/scripts/detect.sh"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/sassy-ticket.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; [[ -n "${2:-}" ]] && printf '%s\n' "$2" | sed 's/^/     /'; fails=$((fails + 1)); }

expect() { # expect <name> <expected> <actual>
  if [ "$2" = "$3" ]; then pass "$1"; else fail "$1" "$(printf -- '--- expected ---\n%s\n--- actual ---\n%s' "$2" "$3")"; fi
}
expect_rc() { # expect_rc <name> <expected> <actual>
  if [ "$2" = "$3" ]; then pass "$1"; else fail "$1" "expected exit $2, got $3"; fails=$((fails + 1)); fi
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

mkproj() { # mkproj <dir> [config body]
  mkdir -p "$1/.sassywares" "$1/.agents/skills" "$1/scripts"
  git -C "$1" init -q 2>/dev/null
  git -C "$1" remote add origin https://example.invalid/x.git 2>/dev/null
  if [ $# -ge 2 ]; then printf '%s\n' "$2" > "$1/.sassywares/config.yaml"; fi
}
basecfg() { # basecfg <tickets block>
  printf 'git:\n  repo: origin\n  base_map:\n    "*": main\ncommit:\n  branch: current\n%s\n' "$1"
}
mkskill() { # mkskill <dir> <name>
  mkdir -p "$1/.agents/skills/$2"
  printf -- '---\nname: %s\ndescription: fixture\n---\n' "$2" > "$1/.agents/skills/$2/SKILL.md"
}
mkexec() { # mkexec <path>
  printf '#!/bin/sh\nexit 0\n' > "$1"
  chmod +x "$1"
}
op() { # op <dir> <operation> ; sets OUT, ERR, RC
  OUT="$(bash "$DETECT" --root "$1" --ticket-op "$2" 2>"$TMP/err")"; RC=$?
  ERR="$(cat "$TMP/err")"
}
check() { # check <dir> ; sets COUT, CRC
  COUT="$(bash "$DETECT" --root "$1" --check 2>&1)"; CRC=$?
}

# (a) no config at all: no tracker, nothing offered.
P="$TMP/none"; mkdir -p "$P"
op "$P" read
expect "(a) no config resolves to none" "none" "$OUT"
expect_rc "(a) none exits 0" 0 "$RC"
expect "(a) none says nothing on stderr" "" "$ERR"

# (b) a tracker with no overrides: the connected tools.
P="$TMP/generic"; mkproj "$P" "$(basecfg 'tickets:
  tracker: linear')"
op "$P" read
expect "(b) tracker only resolves to generic" "generic	linear" "$OUT"
expect_rc "(b) generic exits 0" 0 "$RC"

# (c) every operation without an override is generic; the tracker is carried.
for want in search create comment upload; do
  op "$P" "$want"
  expect "(c) $want with no override is generic" "generic	linear" "$OUT"
done

# (d) a project skill, with args kept verbatim.
P="$TMP/skill"; mkproj "$P" "$(basecfg 'tickets:
  tracker: linear
  operations:
    read: skill:proj-ticket read --fast')"
mkskill "$P" proj-ticket
op "$P" read
expect "(d) a skill override prints its name and args" "skill	linear	proj-ticket	read --fast" "$OUT"
expect_rc "(d) a usable skill override exits 0" 0 "$RC"
op "$P" create
expect "(d) an operation with no override still falls through to generic" "generic	linear" "$OUT"

# (e) a script: absolute path, and the target is never executed.
P="$TMP/script"; mkproj "$P" "$(basecfg 'tickets:
  tracker: acme
  operations:
    search: script:scripts/tickets')"
mkexec "$P/scripts/tickets"
MARK="$TMP/executed"
printf '#!/bin/sh\n: > %s\n' "$MARK" > "$P/scripts/tickets"
chmod +x "$P/scripts/tickets"
op "$P" search
ROOT_REAL="$(cd "$P" && pwd -P)"
expect "(e) a script override prints its absolute path" "script	acme	$ROOT_REAL/scripts/tickets" "$OUT"
expect "(e) resolving an override never runs the target" "" "$(ls "$MARK" 2>/dev/null || true)"

# (f) unknown operation: exit 2, and the five are named.
op "$P" transition
expect_rc "(f) an unknown operation exits 2" 2 "$RC"
expect_contains "(f) the error lists all five operations" "read search create comment upload" "$ERR"
expect "(f) an unknown operation prints no result line" "" "$OUT"

# (g) a configured override that cannot be used: exit 3, key named, no fallback.
P="$TMP/badskill"; mkproj "$P" "$(basecfg 'tickets:
  tracker: linear
  operations:
    read: skill:sassy-plan read')"
op "$P" read
expect_rc "(g) a suite skill in an override exits 3" 3 "$RC"
expect_contains "(g) the stop names the key" "tickets.operations.read" "$ERR"
expect_contains "(g) the stop explains the no-fallback rule" "never falls back to generic tools" "$ERR"
expect "(g) an unusable override prints no result line" "" "$OUT"
check "$P"
expect_contains "(g) --check reports the suite skill as drift" "drift: tickets.operations.read: 'sassy-plan' is one of our skills" "$COUT"

P="$TMP/noskill"; mkproj "$P" "$(basecfg 'tickets:
  tracker: linear
  operations:
    create: skill:absent create')"
op "$P" create
expect_rc "(h) a missing project skill exits 3" 3 "$RC"
expect_contains "(h) the reason names the missing skill path" "not found at .agents/skills/absent/SKILL.md" "$ERR"

# (i) scripts that cannot be run, one case each.
P="$TMP/scripts"; mkproj "$P"
try_script() { # try_script <name> <entry> <setup>
  local name="$1" entry="$2" setup="$3" dir="$TMP/script-$1"
  mkproj "$dir" "$(basecfg "tickets:
  tracker: linear
  operations:
    read: $entry")"
  eval "$setup"
  op "$dir" read
  expect_rc "(i) $name exits 3" 3 "$RC"
  expect_contains "(i) $name is drift" "drift: tickets.operations.read:" "$(check "$dir"; printf '%s' "$COUT")"
}
try_script missing 'script:scripts/gone' ':'
try_script nonexec 'script:scripts/plain' 'printf "#!/bin/sh\n" > "$dir/scripts/plain"'
try_script absolute 'script:/bin/sh' ':'
try_script escape 'script:../outside' 'mkexec "$TMP/outside"'
try_script spaced 'script:scripts/two words' ':'
try_script outside-link 'script:scripts/link' 'mkexec "$TMP/real-ticket"; ln -s "$TMP/real-ticket" "$dir/scripts/link"'
try_script noargs 'script:scripts/tickets read' ':'

# (j) operations without a tracker would never be offered: drift, not generic.
P="$TMP/opswithout"; mkproj "$P" "$(basecfg 'tickets:
  operations:
    read: script:scripts/tickets')"
mkexec "$P/scripts/tickets"
op "$P" read
expect "(j) operations without a tracker resolve to none" "none" "$OUT"
check "$P"
expect_contains "(j) --check names the missing tracker" "tickets.operations is configured but tickets.tracker is missing" "$COUT"

# (k) shape errors: a scalar block, an unknown key, an unknown operation.
P="$TMP/scalar"; mkproj "$P" "$(basecfg 'tickets: linear')"
check "$P"
expect_contains "(k) a scalar tickets block is drift" "tickets must be a block with tracker:" "$COUT"
P="$TMP/unknown"; mkproj "$P" "$(basecfg 'tickets:
  tracker: linear
  board: 12')"
check "$P"
expect_contains "(k) an unknown tickets key is drift" "unknown key 'tickets.board'" "$COUT"
P="$TMP/opname"; mkproj "$P" "$(basecfg 'tickets:
  tracker: linear
  operations:
    transition: skill:proj-ticket go')"
mkskill "$P" proj-ticket
check "$P"
expect_contains "(k) an unknown operation name is drift" "tickets.operations.transition is not one of:" "$COUT"

# (k2) malformed operations shapes stop the resolver and are drift: a scalar
# cannot answer any operation, and a nested override must not be read as absent.
P="$TMP/opsscalar"; mkproj "$P" "$(basecfg 'tickets:
  tracker: linear
  operations: skill:proj-ticket read')"
mkskill "$P" proj-ticket
op "$P" read
expect_rc "(k2) scalar operations exits 3" 3 "$RC"
expect_contains "(k2) scalar stop names the key" "tickets.operations must be a map" "$ERR"
expect_contains "(k2) scalar stop explains the no-fallback rule" "never falls back to generic tools" "$ERR"
expect "(k2) scalar stop prints no result line" "" "$OUT"
check "$P"
expect_contains "(k2) scalar operations is drift" "drift: tickets.operations must be a map" "$COUT"
bash "$DETECT" --root "$P" --sync --write --no-agents >/dev/null 2>&1
SYNCED="$(cat "$P/.sassywares/config.yaml")"
expect_contains "(k2) sync keeps the configured tracker" "  tracker: linear" "$SYNCED"
expect_contains "(k2) sync preserves the unresolved scalar operations value" "  operations: skill:proj-ticket read" "$SYNCED"
check "$P"
expect_contains "(k2) the scalar config still reports drift after sync" "drift: tickets.operations must be a map" "$COUT"
op "$P" read
expect_rc "(k2) scalar operations still exits 3 after sync" 3 "$RC"
expect_contains "(k2) scalar stop still explains the no-fallback rule" "never falls back to generic tools" "$ERR"

# A malformed operations map is broken even when the tracker pair is incomplete:
# the resolver must not read it as "no tracker, no override" and use generic tools.
P="$TMP/opsscalarnotracker"; mkproj "$P" "$(basecfg 'tickets:
  operations: skill:proj-ticket read')"
mkskill "$P" proj-ticket
op "$P" read
expect_rc "(k2) scalar operations without a tracker still exits 3" 3 "$RC"
expect_contains "(k2) the no-tracker scalar stop names the shape" "tickets.operations must be a map" "$ERR"
expect_contains "(k2) the no-tracker scalar stop explains the no-fallback rule" "never falls back to generic tools" "$ERR"
expect "(k2) the no-tracker scalar stop prints no result line" "" "$OUT"

P="$TMP/opsnested"; mkproj "$P" "$(basecfg 'tickets:
  tracker: linear
  operations:
    read:
      skill: proj-ticket read')"
mkskill "$P" proj-ticket
op "$P" read
expect_rc "(k2) nested operations exits 3" 3 "$RC"
expect_contains "(k2) nested stop names the operation" "tickets.operations.read" "$ERR"
expect_contains "(k2) nested stop explains the no-fallback rule" "never falls back to generic tools" "$ERR"
expect "(k2) nested stop prints no result line" "" "$OUT"
check "$P"
expect_contains "(k2) nested operations is drift" "not a nested block" "$COUT"
bash "$DETECT" --root "$P" --sync --write --no-agents >/dev/null 2>&1
SYNCED="$(cat "$P/.sassywares/config.yaml")"
expect_contains "(k2) sync keeps the configured tracker" "  tracker: linear" "$SYNCED"
expect_contains "(k2) sync preserves the nested override" "      skill: proj-ticket read" "$SYNCED"
expect_contains "(k2) sync preserves the operations key" "  operations:" "$SYNCED"
check "$P"
expect_contains "(k2) the nested config still reports drift after sync" "not a nested block" "$COUT"
op "$P" read
expect_rc "(k2) nested operations still exits 3 after sync" 3 "$RC"
expect_contains "(k2) nested stop still explains no fallback" "never falls back to generic tools" "$ERR"

# (o) existing configs: a missing Tickets block is a template action, never
# drift, and a configured tracker that the sync has written is clean.
P="$TMP/existing"; mkproj "$P" "$(basecfg '')"
check "$P"
expect_rc "(o) an existing config without tickets exits 0" 0 "$CRC"
expect_contains "(o) the missing Tickets block is a template action" "action: template" "$COUT"
expect_not_contains "(o) the missing Tickets block is not drift" "drift:" "$COUT"

P="$TMP/configured"; mkproj "$P" "$(basecfg 'tickets:
  tracker: linear
  operations:
    read: skill:proj-ticket read')"
mkskill "$P" proj-ticket
bash "$DETECT" --root "$P" --sync --write >/dev/null 2>&1
check "$P"
expect_rc "(o) a configured tracker after sync exits 0" 0 "$CRC"
expect_contains "(o) a configured tracker is clean" "verdict: clean — config matches the tree" "$COUT"
expect_contains "(o) the check reads the configured tracker" "tickets.tracker: linear" "$COUT"
expect_not_contains "(o) a configured tracker raises no drift" "drift:" "$COUT"

# (l) the proposal offers the block, commented, and a valid block survives sync.
P="$TMP/proposal"; mkproj "$P"
PROP="$(bash "$DETECT" --root "$P")"
expect_contains "(l) the proposal offers a commented Tickets block" "# tickets:" "$PROP"
expect_contains "(l) it names the tracker key" "#   tracker: <the tracker this project uses>" "$PROP"
expect_contains "(l) it names both override forms as first-class" "An operation override is one of two first-class forms" "$PROP"
expect_contains "(l) it shows the skill override form" "read: skill:<project-ticket-skill> read" "$PROP"
expect_contains "(l) it shows the script override form" "script:<path/to/tickets> search" "$PROP"

P="$TMP/sync"; mkproj "$P" "$(basecfg 'tickets:
  tracker: linear
  operations:
    read: skill:proj-ticket read')"
mkskill "$P" proj-ticket
bash "$DETECT" --root "$P" --sync --write --no-agents >/dev/null 2>&1
SYNCED="$(cat "$P/.sassywares/config.yaml")"
expect_contains "(l) sync keeps a valid tracker" "  tracker: linear" "$SYNCED"
expect_contains "(l) sync keeps a valid skill override uncommented" "    read: skill:proj-ticket read" "$SYNCED"
expect_not_contains "(l) sync does not ship the commented example over a real block" "# tickets:" "$SYNCED"

# (m) the resolver is read-only.
P="$TMP/readonly"; mkproj "$P" "$(basecfg 'tickets:
  tracker: linear
  operations:
    read: script:scripts/tickets')"
mkexec "$P/scripts/tickets"
BEFORE="$(find "$P" -type f -print | sort | xargs shasum 2>/dev/null | shasum)"
op "$P" read
AFTER="$(find "$P" -type f -print | sort | xargs shasum 2>/dev/null | shasum)"
expect "(m) --ticket-op writes nothing" "$BEFORE" "$AFTER"

# (n) usage: --ticket-op owns one question and refuses another mode.
P="$TMP/usage"; mkproj "$P" "$(basecfg 'tickets:
  tracker: linear')"
OUT="$(bash "$DETECT" --root "$P" --ticket-op read --check 2>&1)"; RC=$?
expect_rc "(n) --ticket-op with --check exits 2" 2 "$RC"
expect_contains "(n) the usage error names the conflict" "--ticket-op is a mode of its own" "$OUT"

# (p) the docs a project reads name both override forms; the generated block
# is checked in (l).
CFG_TXT="$(cat "$REPO/skills/sassy-setup/references/config.md")"
README_TXT="$(cat "$REPO/README.md")"
expect_contains "(p) the config reference calls both forms first-class" "Both override forms are first-class" "$CFG_TXT"
expect_contains "(p) the config reference names the skill form" '`skill:<project-skill> [args…]`' "$CFG_TXT"
expect_contains "(p) the config reference names the script form" '`script:<relative-path>`' "$CFG_TXT"
expect_contains "(p) README calls both forms first-class" "one of two first-class forms" "$README_TXT"
expect_contains "(p) README names the skill form" '`skill:<name> [args…]`' "$README_TXT"
expect_contains "(p) README names the script form" '`script:<relative-path>`' "$README_TXT"

if (( fails )); then printf '\n%d failure(s)\n' "$fails"; exit 1; fi
printf '\nall ticket cases passed\n'
