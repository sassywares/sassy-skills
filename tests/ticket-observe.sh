#!/usr/bin/env bash
# Ticket probe observations: one local, gitignored, append-only line.
#
# RUN — `starcrew-ticket`'s bundled `ticket-observe` on a disposable git fixture:
# an observation is refused before a write when the session path is not
# gitignored, when the root is not a checkout (a workspace or other non-repo
# root, or a nested directory), or when a value is not a plain scoped label or
# result; with `/tickets/sessions/` ignored it appends exactly one JSON line under
# `.sassywares/tickets/sessions/observations.jsonl`, leaves the tree clean,
# creates the store mode 600 inside a mode 700 folder, records canonical spaced
# harness labels verbatim, and a second append keeps the first byte for byte.
# `--show` prints the history and writes nothing.
#
# REFUSED — credentials and ticket-like free text are refused in the one-line
# description, quotes, backslashes and line breaks cannot break the JSON, a
# symlinked observation file — dangling or not — is refused with its target
# untouched, and an unknown flag (there is no probe command) exits 2. The script
# never runs the probe and never talks to a tracker.
#
# TEXT — the `mode:config` reference and the ticket contract keep the store
# local, gitignored, timestamped, scoped, nonsecret, append-only, and never
# re-probed automatically.
#
# Nothing here reaches a tracker, a consumer, or the network.
set -u

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
TOOL="$REPO/skills/starcrew-ticket/scripts/ticket-observe"
DETECT="$REPO/skills/starcrew-setup/scripts/detect.sh"
CONFIGURE="$(cat "$REPO/skills/starcrew-ticket/references/configure.md")"
TICKETS_REF="$(cat "$REPO/skills/starcrew-setup/references/tickets.md")"
GUIDE="$(cat "$REPO/docs/configuration.md")"
AGENTS="$(cat "$REPO/AGENTS.md")"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/sassy-ticket-observe.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/     /'; fails=$((fails + 1)); }
expect_rc() { if [ "$2" = "$3" ]; then pass "$1"; else fail "$1" "expected exit $2, got $3"; fi; }
contains() { case "$3" in *"$2"*) pass "$1" ;; *) fail "$1" "missing: $2"$'\n'"$3" ;; esac; }
not_contains() { case "$3" in *"$2"*) fail "$1" "unexpected: $2"$'\n'"$3" ;; *) pass "$1" ;; esac; }
mode_of() { stat -f %Lp "$1" 2>/dev/null || stat -c %a "$1"; }

run_obs() { # run_obs <args…> ; sets OUT, ERR, RC
  OUT="$(bash "$TOOL" "$@" 2>"$TMP/err")"; RC=$?
  ERR="$(cat "$TMP/err")"
}
mkrepo() { # mkrepo <dir> [ignore-lines]
  mkdir -p "$1/.sassywares"
  git -C "$1" init -q 2>/dev/null
  git -C "$1" remote add origin https://example.invalid/x.git 2>/dev/null
  printf 'git:\n  repo: origin\n  base_map:\n    "*": main\ncommit:\n  branch: current\ncheck:\n  accept: [template, agents-md]\n' > "$1/.sassywares/config.yaml"
  if [ $# -ge 2 ]; then printf '%s\n' "$2" > "$1/.sassywares/.gitignore"; fi
  git -C "$1" config user.email fixture@example.test
  git -C "$1" config user.name fixture
  git -C "$1" add .sassywares
  git -C "$1" commit -qm fixture 2>/dev/null
}
rel() { printf '.sassywares/tickets/sessions/observations.jsonl'; }
show_hist() { # show_hist <dir> ; sets HOUT, HRC
  HOUT="$(bash "$TOOL" --root "$1" --show 2>"$TMP/herr")"; HRC=$?
}

# --- argument and root safety ----------------------------------------------
run_obs
expect_rc "(a) no arguments is a usage error" 2 "$RC"
run_obs --root "$TMP/nope" --tracker acme --harness pi --result ok
expect_rc "(a) a missing root is refused" 3 "$RC"
mkdir -p "$TMP/plain"
run_obs --root "$TMP/plain" --tracker acme --harness pi --result ok
expect_rc "(a) a non-git directory is refused" 3 "$RC"
contains "(a) the refusal names the checkout requirement" 'no git checkout' "$ERR"
[ ! -e "$TMP/plain/.sassywares" ] && pass "(a) a refused root writes nothing" || fail "(a) a refused root wrote state"

# A workspace-shaped root has a config but no checkout to ignore the store.
W="$TMP/workspace"
mkdir -p "$W/.sassywares"
printf 'repos:\n  api: .\n' > "$W/.sassywares/config.yaml"
run_obs --root "$W" --tracker acme --harness pi --result ok
expect_rc "(a) a workspace/non-repo root is refused" 3 "$RC"
contains "(a) the workspace refusal says there is no ignored store" 'workspace or other non-repo root has no ignore rules' "$ERR"
contains "(a) it offers a truthful next step" 'record from a repository checkout' "$ERR"
[ ! -e "$W/.sassywares/tickets" ] && pass "(a) a workspace root is never given an unignored store" || fail "(a) a workspace root was written"

# A nested directory is not the checkout whose ignore rules apply.
N="$TMP/nested"
mkrepo "$N" $'/session/\n/tickets/sessions/'
mkdir -p "$N/sub/dir"
run_obs --root "$N/sub/dir" --tracker acme --harness pi --result ok
expect_rc "(a) a nested non-root path is refused" 3 "$RC"
contains "(a) the nested refusal names the checkout root" 'not the checkout root' "$ERR"
[ ! -e "$N/sub/dir/.sassywares" ] && pass "(a) a nested refusal writes nothing" || fail "(a) a nested root wrote state"

# --- the store must already be ignored -------------------------------------
G="$TMP/app"
mkrepo "$G" '/session/'
run_obs --root "$G" --tracker acme --harness pi --result ok
expect_rc "(b) the old /session/ ignore alone does not cover the new path" 3 "$RC"
contains "(b) the refusal says it would be committed" 'not gitignored' "$ERR"
[ ! -e "$G/$(rel)" ] && pass "(b) an unignored path writes nothing" || fail "(b) an unignored path was written"

mkrepo "$TMP/ignored" "/tickets/sessions/
/session/
/dogfood/reports/"
run_obs --root "$TMP/ignored" --tracker acme --harness pi --result ok
expect_rc "(b) setup's /tickets/sessions/ line makes the store writable" 0 "$RC"
[ -f "$TMP/ignored/$(rel)" ] && pass "(b) the observation file exists under tickets/sessions" || fail "(b) no observation file"
contains "(b) the write names the project-relative path" '.sassywares/tickets/sessions/observations.jsonl' "$OUT"
[ -z "$(git -C "$TMP/ignored" status --porcelain)" ] && pass "(b) the ignored observation leaves the tree clean" || fail "(b) the observation dirtied git status"
[ "$(mode_of "$TMP/ignored/$(rel)")" = "600" ] && pass "(b) the observation file is private (mode 600)" || fail "(b) the observation file mode is $(mode_of "$TMP/ignored/$(rel)"), not 600"
[ "$(mode_of "$TMP/ignored/.sassywares/tickets/sessions")" = "700" ] && pass "(b) the session folder is private (mode 700)" || fail "(b) the session folder mode is $(mode_of "$TMP/ignored/.sassywares/tickets/sessions"), not 700"

# --- one line, scoped, nonsecret, append-only ------------------------------
G="$TMP/ignored"
FIRST="$(cat "$G/$(rel)")"
python3 - "$G/$(rel)" <<'PY' && pass "(c) the first line is one JSON object with the scoped fields" || fail "(c) the first line is not the expected JSON"
import json, re, sys
lines = [l for l in open(sys.argv[1], encoding='utf-8').read().splitlines() if l]
assert len(lines) == 1, lines
o = json.loads(lines[0])
assert re.fullmatch(r'\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z', o['timestamp']), o
assert o['tracker'] == 'acme' and o['harness'] == 'pi' and o['result'] == 'ok', o
assert 'account' not in o and 'workspace' not in o and 'detail' not in o, o
PY

run_obs --root "$G" --tracker acme --harness pi --account dev@example.test \
  --workspace team-one --tool acme-cli --result failed --detail 'read-only check failed: command not found'
expect_rc "(d) a scoped second observation is recorded" 0 "$RC"
LINES="$(wc -l < "$G/$(rel)" | tr -d ' ')"
[ "$LINES" = "2" ] && pass "(d) the history holds two appended lines" || fail "(d) expected 2 lines, got $LINES"
[ "$(head -n 1 "$G/$(rel)")" = "$FIRST" ] && pass "(d) the first observation is unchanged" || fail "(d) the first observation was rewritten"
python3 - "$G/$(rel)" <<'PY' && pass "(d) the second line carries account, workspace, tool, result, and detail" || fail "(d) the second line is malformed"
import json, sys
o = json.loads(open(sys.argv[1], encoding='utf-8').read().splitlines()[1])
assert o['account'] == 'dev@example.test', o
assert o['workspace'] == 'team-one' and o['tool'] == 'acme-cli', o
assert o['result'] == 'failed' and 'command not found' in o['detail'], o
PY

BEFORE="$(shasum "$G/$(rel)" | cut -d' ' -f1)"
show_hist "$G"
expect_rc "(e) --show exits 0" 0 "$HRC"
contains "(e) --show prints the first line" "$FIRST" "$HOUT"
[ "$(shasum "$G/$(rel)" | cut -d' ' -f1)" = "$BEFORE" ] && pass "(e) --show writes nothing" || fail "(e) --show changed the history"
[ -z "$(git -C "$G" status --porcelain)" ] && pass "(e) the history stays out of git" || fail "(e) the history is visible to git"

# --- canonical harness labels may be spaced ---------------------------------
H="$TMP/harness-label"
mkrepo "$H" $'/session/\n/tickets/sessions/'
run_obs --root "$H" --tracker acme --harness 'Claude Code' --result ok
expect_rc "(d2) a canonical spaced harness label is accepted" 0 "$RC"
run_obs --root "$H" --tracker acme --harness 'Hermes Agent' --result ok
expect_rc "(d2) a second canonical spaced label is accepted" 0 "$RC"
python3 - "$H/$(rel)" <<'PY' && pass "(d2) both spaced labels are recorded verbatim" || fail "(d2) a spaced harness label was altered or refused"
import json, sys
rows = [json.loads(l) for l in open(sys.argv[1], encoding='utf-8').read().splitlines()]
assert [r['harness'] for r in rows] == ['Claude Code', 'Hermes Agent'], rows
PY
run_obs --root "$H" --tracker acme --harness 'pi; rm -rf' --result ok
expect_rc "(d2) a non-plain harness label is still refused" 3 "$RC"
[ "$(wc -l < "$H/$(rel)" | tr -d ' ')" = "2" ] && pass "(d2) the refused label wrote nothing" || fail "(d2) a refused harness label wrote a line"

# --- values that must never reach the store --------------------------------
run_obs --root "$G" --harness pi --result ok
expect_rc "(f) a missing tracker is a usage error" 2 "$RC"
run_obs --root "$G" --tracker acme --result ok
expect_rc "(f) a missing harness is a usage error" 2 "$RC"
run_obs --root "$G" --tracker acme --harness pi
expect_rc "(f) a missing result is a usage error" 2 "$RC"
run_obs --root "$G" --tracker acme --harness pi --result maybe
expect_rc "(f) an unknown result is refused" 3 "$RC"
run_obs --root "$G" --tracker 'acme:prod' --harness pi --result ok
expect_rc "(f) a tracker that is not a plain label is refused" 3 "$RC"
run_obs --root "$G" --tracker acme --harness pi --result ok --detail 'token=abc123'
expect_rc "(f) a credential-like detail is refused" 3 "$RC"
contains "(f) the credential refusal says no secrets" 'no credentials' "$ERR"
run_obs --root "$G" --tracker acme --harness pi --result ok --detail 'ticket ENG-42 body'
expect_rc "(f) ticket content in a detail is refused" 3 "$RC"
run_obs --root "$G" --tracker acme --harness pi --result ok --detail 'quote " breaks json'
expect_rc "(f) a quote in the detail is refused" 3 "$RC"
run_obs --root "$G" --tracker acme --harness pi --result ok --detail $'line\nbreak'
expect_rc "(f) a line break in the detail is a usage error" 2 "$RC"
run_obs --root "$G" --tracker acme --harness pi --result ok --command 'curl example.invalid'
expect_rc "(f) there is no probe command to execute" 2 "$RC"
[ "$(wc -l < "$G/$(rel)" | tr -d ' ')" = "2" ] && pass "(f) every refusal left the history at two lines" || fail "(f) a refusal wrote a line"

# --- a symlinked store stays inside the project ----------------------------
S="$TMP/symlink"
mkrepo "$S" $'/session/\n/tickets/sessions/'
mkdir -p "$S/.sassywares/tickets/sessions" "$TMP/outside"
printf 'keep\n' > "$TMP/outside/observations.jsonl"
ln -s "$TMP/outside/observations.jsonl" "$S/$(rel)"
run_obs --root "$S" --tracker acme --harness pi --result ok
expect_rc "(g) a symlinked observation file is refused" 3 "$RC"
[ "$(cat "$TMP/outside/observations.jsonl")" = "keep" ] && pass "(g) the symlink target is untouched" || fail "(g) the symlink target was written"
run_obs --root "$S" --show
expect_rc "(g) a symlinked history is refused on read too" 3 "$RC"
contains "(g) the read refusal names the symlink" 'is a symlink' "$ERR"

# A dangling symlink is still a symlink: -e alone would miss it and mkdir or the
# append could follow it outside the project.
D="$TMP/dangling-dir"
mkrepo "$D" $'/session/\n/tickets/sessions/'
mkdir -p "$D/.sassywares/tickets"; ln -s "$TMP/nowhere/session" "$D/.sassywares/tickets/sessions"
run_obs --root "$D" --tracker acme --harness pi --result ok
expect_rc "(g) a dangling session symlink is refused" 3 "$RC"
contains "(g) the dangling refusal names the symlink" 'is a symlink' "$ERR"
[ ! -e "$TMP/nowhere" ] && pass "(g) a dangling session symlink created no target" || fail "(g) a dangling session symlink was followed"

F="$TMP/dangling-file"
mkrepo "$F" $'/session/\n/tickets/sessions/'
mkdir -p "$F/.sassywares/tickets/sessions"
ln -s "$TMP/nowhere-file.jsonl" "$F/$(rel)"
run_obs --root "$F" --tracker acme --harness pi --result ok
expect_rc "(g) a dangling observation-file symlink is refused" 3 "$RC"
[ ! -e "$TMP/nowhere-file.jsonl" ] && pass "(g) a dangling file symlink created no target" || fail "(g) a dangling file symlink was followed"
run_obs --root "$F" --show
expect_rc "(g) a dangling history is refused on read too" 3 "$RC"

# --- setup's check judges the already-ignored store ------------------------
COUT="$(bash "$DETECT" --root "$G" --check 2>&1)"; CRC=$?
expect_rc "(h) a project with observations has no check drift" 0 "$CRC"
contains "(h) the check reports the session store is ignored" '.sassywares/tickets/sessions is gitignored' "$COUT"
# Existing stores that lose their ignore rule are drift.
mkdir -p "$G/.sassywares/tickets/sessions"
printf '/session/\n/dogfood/reports/\n' > "$G/.sassywares/.gitignore"
COUT="$(bash "$DETECT" --root "$G" --check 2>&1)"; CRC=$?
expect_rc "(h) an existing unignored ticket store is drift" 1 "$CRC"
contains "(h) drift names the ticket store" '.sassywares/tickets/sessions is not gitignored' "$COUT"
contains "(h) the ticket route stays a note" 'ticket/issue tracking: not configured' "$COUT"

# --- the prose keeps the store's contract -----------------------------------
contains "(i) the mode asks permission before the probe" 'permission first' "$CONFIGURE"
contains "(i) the mode runs exactly one probe" 'run exactly **one** read-only probe' "$CONFIGURE"
contains "(i) no second probe without a new approval" 'No second probe' "$CONFIGURE"
contains "(i) no automatic re-probe" 'never re-probes automatically' "$CONFIGURE"
contains "(i) the history is append-only" 'The history is append-only' "$CONFIGURE"
contains "(i) the observation is local and gitignored" 'local, gitignored history' "$CONFIGURE"
contains "(i) it is scoped to tracker, harness, account or workspace" 'account or workspace where identifiable' "$CONFIGURE"
contains "(i) it holds no credentials or ticket contents" 'no credentials and no ticket contents' "$CONFIGURE"
contains "(i) it is evidence, not proof" 'evidence, never proof' "$CONFIGURE"
contains "(i) the session path is the store" '.sassywares/tickets/sessions/observations.jsonl' "$CONFIGURE"
contains "(i) the script refuses an unignored store" 'refuses to write when the session path is not gitignored' "$CONFIGURE"
contains "(i) the setup ignore-line claim is bounded to a repo topology" 'In a repo topology' "$CONFIGURE"
contains "(i) a workspace fails closed instead of storing beside it" 'no checkout whose ignore rules cover the' "$CONFIGURE"
contains "(i) the ticket contract bounds the setup claim too" 'a workspace or other non-repo root has no' "$TICKETS_REF"
contains "(i) a canonical spaced harness label is part of the contract" 'canonical harness label may be spaced' "$(cat "$TOOL")"
contains "(i) the ticket contract owns the store" '.sassywares/tickets/sessions/observations.jsonl' "$TICKETS_REF"
contains "(i) the ticket contract names the writer" 'scripts/ticket-observe' "$TICKETS_REF"
contains "(i) the ticket contract forbids auto re-probe" 'never re-probed automatically' "$TICKETS_REF"
contains "(i) the configuration guide names the local observation" '.sassywares/tickets/sessions/observations.jsonl' "$GUIDE"
contains "(i) the repo testing notes own the fixture" 'ticket-observe.sh' "$AGENTS"

if [ "$fails" -eq 0 ]; then
  printf '\n%s passed\n' "$0"
  exit 0
fi
printf '\n%d failed\n' "$fails"
exit 1
