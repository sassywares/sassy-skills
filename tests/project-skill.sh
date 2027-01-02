#!/usr/bin/env bash
# The bounded project-extension resolver (S2 P2, D6/D10).
#
# All fixtures are disposable repos/workspaces under $TMPDIR. What is proven:
#
#   * nested precedence — the nearest `.agents/skills/<name>/SKILL.md` from the
#     project context wins, and the configured root itself is included;
#   * a same-named skill above the root or in a personal `~/.agents/skills`
#     scope is never a substitute, nor is a sibling repo in a workspace;
#   * missing, invalid, traversal, escaping-symlink, non-regular, and looping
#     candidates stop lookup with the name and boundary named;
#   * `--check`, `--ticket-op`, `ticket-config`, and `--project-skill` agree on
#     the same context/root and fail closed without generic fallback;
#   * sync preserves every existing hooks/tickets entry verbatim — including
#     unresolved entries and nested-context entries invisible from the root —
#     so drift and resolution remain intact; script overrides stay distinct;
#   * the docs name the boundary, the execution lookup, and how to place a
#     previously out-of-bound extension inside it.
#
# Offline, bash 3.2.
set -u

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
DETECT="$REPO/skills/starcrew-setup/scripts/detect.sh"
TICKET_CONFIG="$REPO/skills/starcrew-ticket/scripts/ticket-config"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/sassy-project-skill.XXXXXX")"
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

mkroot() { # mkroot <dir>
  mkdir -p "$1/.sassywares" "$1/.agents/skills" "$1/scripts"
  git -C "$1" init -q 2>/dev/null
  git -C "$1" remote add origin https://example.invalid/x.git 2>/dev/null
}
mkskill() { # mkskill <dir> <name> [marker]
  mkdir -p "$1/.agents/skills/$2"
  printf -- '---\nname: %s\ndescription: %s\n---\n' "$2" "${3:-fixture}" > "$1/.agents/skills/$2/SKILL.md"
}
lookup() { # lookup <context-dir> <name> ; sets LOUT LERR LRC
  LOUT="$(bash "$DETECT" --root "$1" --scope "${3:-project}" --project-skill "$2" 2>"$TMP/lerr")"; LRC=$?
  LERR="$(cat "$TMP/lerr")"
}
ticketop() { # ticketop <context-dir> <op> ; sets TOUT TERR TRC
  TOUT="$(bash "$DETECT" --root "$1" --ticket-op "$2" 2>"$TMP/terr")"; TRC=$?
  TERR="$(cat "$TMP/terr")"
}
checkdir() { # checkdir <dir> ; sets COUT CRC
  COUT="$(bash "$DETECT" --root "$1" --check 2>&1)"; CRC=$?
}

# --- nested precedence, root inclusion, workspace boundary -------------------
R="$TMP/tree"; mkroot "$R"
P="$TMP/tree-parent"; mkdir -p "$P/.agents/skills"
mkskill "$P" ext parent; mkskill "$P" above-only parent
mkskill "$R" ext root; mkskill "$R" root-only root
mkskill "$R/nested" ext nested; mkskill "$R/nested" nested-only nested
REAL_R="$(cd "$R" && pwd -P)"
REAL_N="$(cd "$R/nested" && pwd -P)"

lookup "$R/nested" ext
expect_rc "(a) nested lookup exits 0" 0 "$LRC"
expect "(a) nested same-name skill wins over root and parent" "$REAL_N/.agents/skills/ext/SKILL.md" "$LOUT"
lookup "$R" ext
expect "(a) root context resolves the root copy" "$REAL_R/.agents/skills/ext/SKILL.md" "$LOUT"
lookup "$R/nested" root-only
expect_rc "(a) root inclusion: nested context walks up to the root" 0 "$LRC"
expect "(a) root-only resolves to the root copy" "$REAL_R/.agents/skills/root-only/SKILL.md" "$LOUT"
lookup "$R" nested-only
expect_rc "(a) a nested-only skill is not visible from the root context" 3 "$LRC"
expect_contains "(a) the root-only miss names the root boundary" "not found at .agents/skills/nested-only/SKILL.md within project root $REAL_R" "$LERR"
lookup "$R/nested" above-only
expect_rc "(a) an above-root skill exits 3 even from nested context" 3 "$LRC"
expect_contains "(a) the above-root miss names the root boundary" "within project root $REAL_R" "$LERR"
expect_not_contains "(a) the above-root miss never follows the parent" "$(cd "$P" && pwd -P)" "$LERR"

# Personal scope is not part of the project lookup.
mkdir -p "$TMP/home/.agents/skills/personal-only"
printf -- '---\nname: personal-only\ndescription: personal\n---\n' > "$TMP/home/.agents/skills/personal-only/SKILL.md"
HOME="$TMP/home" bash "$DETECT" --root "$R" --project-skill personal-only >"$TMP/home.out" 2>"$TMP/home.err"; rc=$?
expect_rc "(a) a personal-only skill exits 3" 3 "$rc"
expect_contains "(a) a personal-only skill is reported missing in the project root" "not found at .agents/skills/personal-only/SKILL.md within project root $REAL_R" "$(cat "$TMP/home.err")"
expect "(a) a personal-only skill is never returned" "" "$(cat "$TMP/home.out")"

# Workspace: nested repo context resolves its own skill first, then root, never
# a sibling repo; escaping links stay inside the workspace root.
W="$TMP/workspace"; mkdir -p "$W/.sassywares" "$W/other/.agents/skills"
git init -q "$W/fe"
printf 'scope: workspace\nrepos: {fe: main, other: main}\n' > "$W/.sassywares/config.yaml"
mkskill "$W" ws-ext root; mkskill "$W/fe" ws-ext fe; mkskill "$W/other" sibling-only sibling
REAL_W="$(cd "$W" && pwd -P)"
REAL_FE="$(cd "$W/fe" && pwd -P)"
lookup "$W/fe" ws-ext workspace
expect_rc "(a) workspace nested lookup exits 0" 0 "$LRC"
expect "(a) workspace nested skill wins over workspace root" "$REAL_FE/.agents/skills/ws-ext/SKILL.md" "$LOUT"
rm -rf "$W/fe/.agents"
lookup "$W/fe" ws-ext
expect_rc "(a) independent member does not borrow workspace extensions" 3 "$LRC"
lookup "$W/fe" ws-ext workspace
expect "(a) workspace root skill is included when the nested repo has none" "$REAL_W/.agents/skills/ws-ext/SKILL.md" "$LOUT"
lookup "$W/fe" sibling-only workspace
expect_rc "(a) a sibling workspace repo is not a fallback" 3 "$LRC"
mkdir -p "$TMP/outside"
printf -- '---\nname: ws-escape\ndescription: out\n---\n' > "$TMP/outside/SKILL.md"
mkdir -p "$W/fe/.agents/skills"; ln -s "$TMP/outside" "$W/fe/.agents/skills/ws-escape"
lookup "$W/fe" ws-escape workspace
expect_rc "(a) a workspace escaping link exits 3" 3 "$LRC"
expect_contains "(a) the workspace escape names the workspace root" "within project root $REAL_W" "$LERR"

# --- validation, ticket, writer, and execution lookup parity ----------------
V="$TMP/validation"; mkroot "$V"
mkdir -p "$TMP/v-outside"; printf -- '---\nname: escape-hook\ndescription: out\n---\n' > "$TMP/v-outside/SKILL.md"
rm -rf "$V/.agents/skills/escape-hook"; ln -s "$TMP/v-outside" "$V/.agents/skills/escape-hook"
mkdir -p "$V/.agents/skills/escape-ticket"; ln -s "$TMP/v-outside/SKILL.md" "$V/.agents/skills/escape-ticket/SKILL.md"
cat > "$V/.sassywares/config.yaml" <<'Y'
git:
  repo: origin
  base_map:
    "*": main
commit:
  branch: current
hooks:
  work:
    "*":
      before_start: [missing-hook, ../outside, escape-hook, tap2_verify]
tickets:
  tracker: linear
  operations:
    read: skill:missing-ticket read
    search: skill:escape-ticket search
    upload: skill:tap2_verify upload
Y
mkskill "$V" tap2_verify verified
REAL_V="$(cd "$V" && pwd -P)"
checkdir "$V"
expect_contains "(b) check drift rejects traversal in a hook name" "hooks.work.*.before_start: expected steps" "$COUT"
expect_contains "(b) ticket override names keep their narrower grammar" "tickets.operations.upload: expected adapter" "$COUT"
# Exercise target checks separately from invalid declaration shapes.
cp "$V/.sassywares/config.yaml" "$TMP/invalid"
sed -e 's/, \.\.\/outside//' -e '/upload: skill:tap2_verify/d' "$TMP/invalid" > "$V/.sassywares/config.yaml"
checkdir "$V"
expect_contains "(b) check drift names the missing hook and boundary" \
  "drift: hooks.work.*.before_start: 'missing-hook' not found at .agents/skills/missing-hook/SKILL.md within project root $REAL_V" "$COUT"
expect_contains "(b) check drift names the escaping hook and boundary" \
  "hooks.work.*.before_start: 'escape-hook' within project root $REAL_V" "$COUT"
expect_contains "(b) check drift names the missing ticket skill and boundary" \
  "drift: tickets.operations.read: project skill 'missing-ticket' not found at .agents/skills/missing-ticket/SKILL.md within project root $REAL_V" "$COUT"
expect_contains "(b) check drift names the escaping ticket skill and boundary" \
  "drift: tickets.operations.search: 'skill:escape-ticket search' within project root $REAL_V" "$COUT"
expect_not_contains "(b) a safe underscore hook name is accepted" "hooks.work.*.before_start: 'tap2_verify'" "$COUT"
cp "$TMP/invalid" "$V/.sassywares/config.yaml"
lookup "$V" tap2_verify
expect_rc "(b) a safe underscore hook name resolves" 0 "$LRC"
expect "(b) underscore hook lookup returns its project path" "$REAL_V/.agents/skills/tap2_verify/SKILL.md" "$LOUT"
ticketop "$V" upload
expect_rc "(b) a ticket override with an underscore still exits 3" 3 "$TRC"
expect_contains "(b) ticket override underscore stop keeps the ticket grammar" \
  "tickets.operations.upload: expected adapter" "$TERR"

ticketop "$V" read
expect_rc "(b) a missing ticket skill exits 3" 3 "$TRC"
expect_contains "(b) the ticket stop names the key, skill, and boundary" \
  "tickets.operations.read: project skill 'missing-ticket' not found at .agents/skills/missing-ticket/SKILL.md within project root $REAL_V" "$TERR"
expect "(b) a missing ticket skill prints no result line" "" "$TOUT"
ticketop "$V" search
expect_rc "(b) an escaping ticket skill exits 3" 3 "$TRC"
expect_contains "(b) the ticket stop names the escaping boundary" "within project root $REAL_V" "$TERR"
expect "(b) the escaping ticket stop prints no generic result line" "" "$TOUT"

lookup "$V" missing-hook
expect_rc "(b) --project-skill missing exits 3" 3 "$LRC"
expect_contains "(b) --project-skill names the missing skill and boundary" \
  "project skill: 'missing-hook' not found at .agents/skills/missing-hook/SKILL.md within project root $REAL_V" "$LERR"
expect "(b) --project-skill missing prints no path" "" "$LOUT"
lookup "$V" ../outside
expect_rc "(b) --project-skill rejects traversal" 3 "$LRC"
expect_contains "(b) traversal is refused by name" "skill name '../outside' is not a safe single path component" "$LERR"
lookup "$V" escape-hook
expect_rc "(b) --project-skill rejects an escaping link" 3 "$LRC"
expect_contains "(b) --project-skill names the escaping boundary" "within project root $REAL_V" "$LERR"

# A symlink loop and a directory named SKILL.md are unsafe, not missing.
mkdir -p "$V/.agents/skills/loop-skill"
ln -s SKILL.md "$V/.agents/skills/loop-skill/SKILL.md"
lookup "$V" loop-skill
expect_rc "(b) a symlink loop exits 3" 3 "$LRC"
expect_contains "(b) the loop reason names the boundary" "within project root $REAL_V" "$LERR"
mkdir -p "$V/.agents/skills/dir-skill/SKILL.md"
lookup "$V" dir-skill
expect_rc "(b) a directory in place of SKILL.md exits 3" 3 "$LRC"
expect_contains "(b) the non-file reason names the boundary" "within project root $REAL_V" "$LERR"

# Config writer has the same refusal and leaves the config byte-identical.
BEFORE="$(shasum "$V/.sassywares/config.yaml")"
bash "$TICKET_CONFIG" --root "$V" --op 'read=skill:missing-ticket read' >"$TMP/tc.out" 2>"$TMP/tc.err"; rc=$?
expect_rc "(b) ticket-config refuses a missing project skill" 3 "$rc"
expect_contains "(b) ticket-config names the missing skill and boundary" \
  "tickets.operations.read: project skill 'missing-ticket' not found at .agents/skills/missing-ticket/SKILL.md within project root $REAL_V" "$(cat "$TMP/tc.err")"
bash "$TICKET_CONFIG" --root "$V" --op 'read=skill:escape-hook read' >"$TMP/tc2.out" 2>"$TMP/tc2.err"; rc=$?
expect_rc "(b) ticket-config refuses an escaping project skill" 3 "$rc"
expect_contains "(b) ticket-config names the escaping boundary" "within project root $REAL_V" "$(cat "$TMP/tc2.err")"
bash "$TICKET_CONFIG" --root "$V" --op 'upload=skill:tap2_verify upload' >"$TMP/tc3.out" 2>"$TMP/tc3.err"; rc=$?
expect_rc "(b) ticket-config keeps the narrower ticket skill grammar" 3 "$rc"
expect_contains "(b) ticket-config refuses an underscore ticket override" \
  "skill name 'tap2_verify' is not lowercase letters, numbers, and hyphens" "$(cat "$TMP/tc3.err")"
expect "(b) refused ticket-config writes nothing" "$BEFORE" "$(shasum "$V/.sassywares/config.yaml")"

# In-bound hook/ticket entries resolve consistently from nested context.
N="$TMP/nested-valid"; mkroot "$N"
mkdir -p "$N/nested"
mkskill "$N" root-ext root
cat > "$N/.sassywares/config.yaml" <<'Y'
git:
  repo: origin
  base_map:
    "*": main
commit:
  branch: current
hooks:
  work:
    "*":
      before_start: [root-ext]
tickets:
  tracker: linear
  operations:
    read: skill:root-ext read --fast
Y
REAL_NV="$(cd "$N" && pwd -P)"
checkdir "$N/nested"
expect_not_contains "(b) in-bound hook resolves without drift from nested context" "drift: hooks.work" "$COUT"
expect_not_contains "(b) in-bound ticket skill resolves without drift from nested context" "drift: tickets.operations" "$COUT"
ticketop "$N/nested" read
expect_rc "(b) in-bound ticket skill exits 0 from nested context" 0 "$TRC"
expect "(b) in-bound ticket skill keeps its name and args" "skill	linear	root-ext	read --fast" "$TOUT"
lookup "$N/nested" root-ext
expect "(b) execution lookup from the same nested context returns the root path" "$REAL_NV/.agents/skills/root-ext/SKILL.md" "$LOUT"

# Nested context vs nearest config root: ticket-config previews and writes the
# root config, resolves nested skills from the same context, and keeps script
# overrides rooted at the config root.
NC="$TMP/nested-context"; mkroot "$NC"
mkdir -p "$NC/apps/fe" "$NC/scripts/tickets"
mkskill "$NC" root-ticket root
mkskill "$NC/apps/fe" nested-ticket nested
printf '#!/bin/sh\nexit 0\n' > "$NC/scripts/tickets/search"; chmod +x "$NC/scripts/tickets/search"
cat > "$NC/.sassywares/config.yaml" <<'Y'
git:
  repo: origin
  base_map:
    "*": main
commit:
  branch: current
hooks:
  push:
    "*":
      after_push: [nested-ticket]
tickets:
  tracker: linear
  operations:
    read: skill:nested-ticket read --fast
Y
mkdir -p "$NC/apps/fe"
NC_REAL="$(cd "$NC" && pwd -P)"
NC_BEFORE="$(shasum "$NC/.sassywares/config.yaml")"
bash "$TICKET_CONFIG" --root "$NC/apps/fe" --op 'search=script:scripts/tickets/search' >"$TMP/nc-preview.out" 2>"$TMP/nc-preview.err"; rc=$?
expect_rc "(n) nested preview exits 0" 0 "$rc"
expect_contains "(n) nested preview shows the root relative script override" "search: script:scripts/tickets/search" "$(cat "$TMP/nc-preview.out")"
expect "(n) nested preview writes nothing" "$NC_BEFORE" "$(shasum "$NC/.sassywares/config.yaml")"
if [ -e "$NC/apps/fe/.sassywares" ]; then fail "(n) nested preview creates no nested config" "$NC/apps/fe/.sassywares"; else pass "(n) nested preview creates no nested config"; fi
bash "$TICKET_CONFIG" --root "$NC/apps/fe" --op 'search=script:scripts/tickets/search' --write >"$TMP/nc-write.out" 2>"$TMP/nc-write.err"; rc=$?
expect_rc "(n) nested write exits 0" 0 "$rc"
expect_contains "(n) nested write updates the root config" "    search: script:scripts/tickets/search" "$(cat "$NC/.sassywares/config.yaml")"
if [ -e "$NC/apps/fe/.sassywares" ]; then fail "(n) nested write creates no nested config" "$NC/apps/fe/.sassywares"; else pass "(n) nested write creates no nested config"; fi
checkdir "$NC/apps/fe"
expect_not_contains "(n) nested check sees hook resolved from nested context" "drift: hooks.push" "$COUT"
expect_not_contains "(n) nested check sees ticket overrides resolved" "drift: tickets.operations" "$COUT"
lookup "$NC/apps/fe" nested-ticket
expect "(n) nested lookup returns nested skill path" "$NC_REAL/apps/fe/.agents/skills/nested-ticket/SKILL.md" "$LOUT"
ticketop "$NC/apps/fe" read
expect "(n) nested read resolves skill args" "skill	linear	nested-ticket	read --fast" "$TOUT"
ticketop "$NC/apps/fe" search
expect "(n) nested script override stays rooted at config root" "script	linear	$NC_REAL/scripts/tickets/search" "$TOUT"
checkdir "$NC"
expect_contains "(n) root check still reports nested hook drift" "drift: hooks.push.*.after_push" "$COUT"
expect_contains "(n) root check still reports nested ticket drift" "drift: tickets.operations.read" "$COUT"

# --- malformed/escaping/unsearchable directory components stop the walk -----
# A malformed component inside the root must not silently fall through to a
# valid ancestor skill. Each fixture has a valid root skill "ext", then breaks
# one component on the nested path.
D="$TMP/dir-components"; mkroot "$D"
mkskill "$D" ext root
mkdir -p "$D/a/b"
printf 'not a directory\n' > "$D/a/.agents"
REAL_D="$(cd "$D" && pwd -P)"
lookup "$D/a/b" ext
expect_rc "(d) regular-file .agents component exits 3" 3 "$LRC"
expect_contains "(d) regular-file .agents names the component and boundary" "within project root $REAL_D" "$LERR"
expect "(d) regular-file .agents never falls through to the root skill" "" "$LOUT"
lookup "$D" ext
expect_rc "(d) root context still resolves its own skill" 0 "$LRC"

D2="$TMP/dir-escape"; mkroot "$D2"
mkskill "$D2" ext root; mkdir -p "$D2/a/b"
mkdir -p "$TMP/dir-outside"; ln -s "$TMP/dir-outside" "$D2/a/.agents"
REAL_D2="$(cd "$D2" && pwd -P)"
lookup "$D2/a/b" ext
expect_rc "(d) escaping .agents symlink exits 3" 3 "$LRC"
expect_contains "(d) escaping .agents names the component and boundary" "within project root $REAL_D2" "$LERR"
expect "(d) escaping .agents never falls through to the root skill" "" "$LOUT"

# A directory where skills should be, and a file where the skill directory
# should be, are each existing malformed components.
D4="$TMP/dir-file-skill"; mkroot "$D4"
mkskill "$D4" ext root; mkdir -p "$D4/a/b/.agents/skills"; printf 'x\n' > "$D4/a/b/.agents/skills/ext"
REAL_D4="$(cd "$D4" && pwd -P)"
lookup "$D4/a/b" ext
expect_rc "(d) regular-file skill directory exits 3" 3 "$LRC"
expect_contains "(d) regular-file skill directory names the component and boundary" "within project root $REAL_D4" "$LERR"
expect "(d) regular-file skill directory never falls through to the root skill" "" "$LOUT"

D5="$TMP/dir-loop"; mkroot "$D5"
mkskill "$D5" ext root; mkdir -p "$D5/a/b"
ln -s .agents "$D5/a/.agents"
lookup "$D5/a/b" ext
expect_rc "(d) looping .agents symlink exits 3" 3 "$LRC"
expect_contains "(d) looping .agents names the loop and boundary" "linked extension path" "$LERR"

# Genuinely unsearchable component. As a non-root owner chmod 000 removes
# search permission; if the operating user can still traverse it (for example
# root), report the coverage limit rather than claiming the case ran.
U="$TMP/unsearchable"; mkroot "$U"
mkskill "$U" ext root; mkdir -p "$U/a/b" "$U/a/.agents/skills/ext"
chmod 000 "$U/a/.agents"
if [ -x "$U/a/.agents" ]; then
  printf 'skip (d) unsearchable .agents fixture (operating user bypasses directory permissions)\n'
else
  REAL_U="$(cd "$U" && pwd -P)"
  lookup "$U/a/b" ext
  expect_rc "(d) unsearchable .agents exits 3" 3 "$LRC"
  expect_contains "(d) unsearchable .agents names the component and boundary" "within project root $REAL_U" "$LERR"
  expect "(d) unsearchable .agents never falls through to the root skill" "" "$LOUT"
fi
chmod 700 "$U/a/.agents" 2>/dev/null || true

# --- roster-aware suite exclusion across entry points -----------------------
# A legal non-roster project skill may carry the sassy- prefix; a roster
# member is refused everywhere an override or hook is judged.
RS="$TMP/roster"; mkroot "$RS"
mkskill "$RS" sassy-project-tool project
cat > "$RS/.sassywares/config.yaml" <<'Y'
git:
  repo: origin
  base_map:
    "*": main
commit:
  branch: current
hooks:
  work:
    "*":
      before_start: [sassy-project-tool]
tickets:
  tracker: linear
  operations:
    read: skill:sassy-project-tool read --fast
Y
REAL_RS="$(cd "$RS" && pwd -P)"
checkdir "$RS"
expect_not_contains "(r) non-roster sassy- hook is accepted" "drift: hooks.work.*.before_start" "$COUT"
expect_not_contains "(r) non-roster sassy- ticket override is accepted" "drift: tickets.operations.read" "$COUT"
lookup "$RS" sassy-project-tool
expect_rc "(r) non-roster sassy- project skill resolves" 0 "$LRC"
expect "(r) non-roster sassy- lookup returns its project path" "$REAL_RS/.agents/skills/sassy-project-tool/SKILL.md" "$LOUT"
ticketop "$RS" read
expect "(r) non-roster sassy- ticket override resolves" "skill	linear	sassy-project-tool	read --fast" "$TOUT"
bash "$TICKET_CONFIG" --root "$RS" --op 'read=skill:sassy-project-tool read --fast --write' >"$TMP/rs.out" 2>"$TMP/rs.err"; rc=$?
expect_rc "(r) ticket-config accepts a non-roster sassy- project skill" 0 "$rc"
# The previous roster remains reserved without treating either prefix as ownership.
mkskill "$RS" sassy-ship vendored
lookup "$RS" sassy-ship
expect_rc "(r) a historical suite name is not an executable project alias" 3 "$LRC"
expect_contains "(r) refusal names the historical suite member" "'sassy-ship' is one of our skills" "$LERR"
mkskill "$RS" starcrew-project-tool project
lookup "$RS" starcrew-project-tool
expect_rc "(r) a non-roster starcrew- project skill resolves" 0 "$LRC"
expect "(r) custom project skill retains its own identity" "$REAL_RS/.agents/skills/starcrew-project-tool/SKILL.md" "$LOUT"
# A roster member is excluded even when a project owns a same-named skill.
mkskill "$RS" starcrew-ship vendored
cat > "$RS/.sassywares/config.yaml" <<'Y'
git:
  repo: origin
  base_map:
    "*": main
commit:
  branch: current
hooks:
  work:
    "*":
      before_start: [starcrew-ship]
tickets:
  tracker: linear
  operations:
    read: skill:starcrew-ship read
Y
checkdir "$RS"
expect_contains "(r) roster hook is drift with shared reason" "hooks.work.*.before_start: 'starcrew-ship' is one of our skills" "$COUT"
expect_contains "(r) roster ticket is drift with shared reason" "tickets.operations.read: 'starcrew-ship' is one of our skills" "$COUT"
lookup "$RS" starcrew-ship
expect_rc "(r) --project-skill excludes a roster member" 3 "$LRC"
expect_contains "(r) --project-skill roster refusal names suite membership" "'starcrew-ship' is one of our skills" "$LERR"
ticketop "$RS" read
expect_rc "(r) --ticket-op excludes a roster member" 3 "$TRC"
expect_contains "(r) --ticket-op roster refusal names suite membership" "'starcrew-ship' is one of our skills" "$TERR"
BEFORE="$(shasum "$RS/.sassywares/config.yaml")"
bash "$TICKET_CONFIG" --root "$RS" --op 'read=skill:starcrew-ship read' >"$TMP/rs2.out" 2>"$TMP/rs2.err"; rc=$?
expect_rc "(r) ticket-config excludes a roster member" 3 "$rc"
expect_contains "(r) ticket-config roster refusal uses shared reason" "'starcrew-ship' is one of our skills" "$(cat "$TMP/rs2.err")"
expect "(r) roster refusal writes nothing" "$BEFORE" "$(shasum "$RS/.sassywares/config.yaml")"
# Missing roster: no extension may be used.
FB="$TMP/fallback-suite"; mkdir -p "$FB/skills"
cp -R "$REPO/skills/starcrew-setup" "$FB/skills/starcrew-setup"
cp -R "$REPO/skills/starcrew-ticket" "$FB/skills/starcrew-ticket"
rm -f "$FB/skills/starcrew-setup/assets/roster"
FB_ROOT="$TMP/fallback-root"; mkroot "$FB_ROOT"
mkskill "$FB_ROOT" sassy-project-tool project
cat > "$FB_ROOT/.sassywares/config.yaml" <<'Y'
git:
  repo: origin
  base_map:
    "*": main
commit:
  branch: current
tickets:
  tracker: linear
  operations:
    read: skill:sassy-project-tool read
Y
bash "$FB/skills/starcrew-setup/scripts/detect.sh" --root "$FB_ROOT" --ticket-op read >"$TMP/fb1.out" 2>"$TMP/fb1.err"; rc=$?
expect_rc "(r) missing roster blocks --ticket-op" 3 "$rc"
expect_contains "(r) missing roster reason names roster" "missing suite roster" "$(cat "$TMP/fb1.err")"
bash "$FB/skills/starcrew-ticket/scripts/ticket-config" --root "$FB_ROOT" --op 'read=skill:sassy-project-tool read' >"$TMP/fb2.out" 2>"$TMP/fb2.err"; rc=$?
expect_rc "(r) missing roster blocks ticket-config" 3 "$rc"
expect_contains "(r) missing roster writer refuses the extension" "missing suite roster" "$(cat "$TMP/fb2.err")"

# --- sync keep-predicate and script overrides --------------------------------
S="$TMP/sync"; mkroot "$S"
mkskill "$S" good good
mkdir -p "$S/.agents/skills"; ln -s "$TMP/v-outside" "$S/.agents/skills/bad"
cat > "$S/.sassywares/config.yaml" <<'Y'
git:
  repo: origin
  base_map:
    "*": main
commit:
  branch: current
hooks:
  work:
    "*":
      before_start: [good]
  push:
    "*":
      after_push: [bad]
tickets:
  tracker: linear
  operations:
    read: skill:good read
    search: skill:bad search
    create: skill:missing create
Y
bash "$DETECT" --root "$S" --sync --write --no-agents >/dev/null 2>&1
SYNCED="$(cat "$S/.sassywares/config.yaml")"
expect_contains "(c) sync keeps the in-bound hook" "before_start: [good]" "$SYNCED"
expect_contains "(c) sync preserves the escaping hook" "after_push: [bad]" "$SYNCED"
expect_contains "(c) sync keeps the in-bound ticket skill" "read: skill:good read" "$SYNCED"
expect_contains "(c) sync preserves the escaping ticket skill" "search: skill:bad search" "$SYNCED"
expect_contains "(c) sync preserves the missing ticket skill" "create: skill:missing create" "$SYNCED"
checkdir "$S"
expect_contains "(c) preserved unresolved hook stays drift" "drift: hooks.push.*.after_push" "$COUT"
expect_contains "(c) preserved unresolved ticket entry stays drift" "drift: tickets.operations.search" "$COUT"
expect_contains "(c) preserved missing ticket entry stays drift" "drift: tickets.operations.create" "$COUT"
# Root-context sync must not lose entries approved in a nested context.
N="$TMP/nested-sync"; mkroot "$N"
mkskill "$N" root-ext root
mkdir -p "$N/apps/fe"
mkskill "$N/apps/fe" nested-ext nested
cat > "$N/.sassywares/config.yaml" <<'Y'
git:
  repo: origin
  base_map:
    "*": main
commit:
  branch: current
artifacts:
  plans: custom/plans   # unrelated key stays byte for byte
hooks:
  push:
    "*":
      after_push: [nested-ext]   # nested approval
tickets:
  tracker: linear
  operations:
    read: skill:nested-ext read --fast
Y
bash "$DETECT" --root "$N" --sync --write --no-agents >/dev/null 2>&1
NESTED_AFTER="$(cat "$N/.sassywares/config.yaml")"
expect_contains "(c) root sync preserves nested hook entry" "after_push: [nested-ext]   # nested approval" "$NESTED_AFTER"
expect_contains "(c) root sync preserves nested ticket override" "read: skill:nested-ext read --fast" "$NESTED_AFTER"
expect_contains "(c) root sync preserves unrelated key and comment" "  plans: custom/plans   # unrelated key stays byte for byte" "$NESTED_AFTER"
expect_not_contains "(c) root sync never rewrites unrelated config to generic" "read: generic" "$NESTED_AFTER"
checkdir "$N/apps/fe"
expect_not_contains "(c) nested hook still resolves without drift" "drift: hooks.push" "$COUT"
expect_not_contains "(c) nested ticket still resolves without drift" "drift: tickets.operations" "$COUT"
lookup "$N/apps/fe" nested-ext
expect_rc "(c) nested hook resolution still works after root sync" 0 "$LRC"
ticketop "$N/apps/fe" read
expect_rc "(c) nested ticket resolution still works after root sync" 0 "$TRC"
expect_contains "(c) nested ticket resolves to the skill and args" "skill	linear	nested-ext	read --fast" "$TOUT"
checkdir "$N"
expect_contains "(c) root check still sees nested hook drift" "drift: hooks.push.*.after_push" "$COUT"
expect_contains "(c) root check still sees nested ticket drift" "drift: tickets.operations.read" "$COUT"

# Script overrides are a separate path and never require a project skill.
P2="$TMP/script"; mkroot "$P2"
mkdir -p "$P2/scripts/tickets"; printf '#!/bin/sh\nexit 0\n' > "$P2/scripts/tickets/run"; chmod +x "$P2/scripts/tickets/run"
cat > "$P2/.sassywares/config.yaml" <<'Y'
git:
  repo: origin
  base_map:
    "*": main
commit:
  branch: current
tickets:
  tracker: acme
  operations:
    read: script:scripts/tickets/run
Y
ticketop "$P2" read
expect_rc "(c) a script override resolves without a project skill" 0 "$TRC"
expect "(c) a script override prints its absolute path" "script	acme	$(cd "$P2" && pwd -P)/scripts/tickets/run" "$TOUT"
checkdir "$P2"
expect_not_contains "(c) a script override is not judged by the skill resolver" "drift: tickets.operations.read" "$COUT"

# --- docs contract -----------------------------------------------------------
CFG_TXT="$(cat "$REPO/skills/starcrew-setup/references/config.md")"
TICKETS_TXT="$(cat "$REPO/skills/starcrew-setup/references/tickets.md")"
GUIDE_TXT="$(cat "$REPO/docs/configuration.md")"
expect_contains "(d) config reference names the bounded walk" "walked from the run's project context" "$CFG_TXT"
expect_contains "(d) config reference includes the root boundary" "through the configured project or workspace root, inclusive" "$CFG_TXT"
expect_contains "(d) config reference names the execution lookup" "--project-skill <name>" "$CFG_TXT"
expect_contains "(d) config reference explains placing an out-of-bound extension" "out-of-bounds" "$CFG_TXT"
expect_contains "(d) tickets reference names the bounded walk" "never above it or into the harness's personal or native skill scopes" "$TICKETS_TXT"
expect_contains "(d) tickets reference names the execution lookup" "--root <same project context> --project-skill <name>" "$TICKETS_TXT"
expect_contains "(d) configuration guide names the bounded project resolver" "bounded project resolver" "$GUIDE_TXT"
expect_contains "(d) configuration guide explains placing an out-of-bound extension" "previously out-of-bounds extension" "$GUIDE_TXT"
for f in \
  skills/starcrew-commit-push-pr/SKILL.md \
  skills/starcrew-ship/SKILL.md \
  skills/starcrew-work/SKILL.md \
  skills/starcrew-babysit/SKILL.md \
  skills/starcrew-goal/references/next.md \
  skills/starcrew-goal/references/close.md; do
  expect_contains "(d) $f uses the shared execution guard" "useAction" "$(cat "$REPO/$f")"
done

if (( fails )); then printf '\n%d failure(s)\n' "$fails"; exit 1; fi
printf '\nall project-skill cases passed\n'
