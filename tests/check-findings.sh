#!/usr/bin/env bash
# The third finding class and the verdict line in sassy-setup's
# `detect.sh --check`, and `check.accept` in a project's config.
#
# P1 of docs/plans/feat-check-findings. No existing finding is reclassified
# here, so the stale-accept action is the vehicle: `check.accept: [hooks]` with
# no declared hook raises the one action that exists. Self-contained, offline,
# bash 3.2.
set -u

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
DETECT="$REPO/skills/sassy-setup/scripts/detect.sh"
LOCK="$REPO/tests/hash-lock.mjs"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/sassy-check-findings.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; [[ -n "${2:-}" ]] && printf '%s\n' "$2" | sed 's/^/     /'; fails=$((fails + 1)); }
expect() { # <name> <expected> <actual>
  if [ "$2" = "$3" ]; then pass "$1"; else fail "$1" "$(printf -- '--- expected ---\n%s\n--- actual ---\n%s' "$2" "$3")"; fi
}
expect_contains() { # <name> <needle> <haystack>
  if printf '%s' "$3" | grep -qF -- "$2"; then pass "$1"; else fail "$1" "expected: $2
got:
$3"; fi
}
expect_not_contains() { # <name> <needle> <haystack>
  if printf '%s' "$3" | grep -qF -- "$2"; then fail "$1" "unexpected: $2
got:
$3"; else pass "$1"; fi
}
expect_rc() { # <name> <expected> <actual>
  if [[ "$3" -eq "$2" ]]; then pass "$1"; else fail "$1" "expected exit $2, got $3"; fi
}
expect_line() { # <name> <exact line> <haystack>
  if printf '%s\n' "$3" | grep -qxF -- "$2"; then pass "$1"; else fail "$1" "expected line: $2
got:
$3"; fi
}

# --- fixture --------------------------------------------------------------
# A real repo with a real bare origin: the setup checks git.repo against the
# remotes, and a fixture that could not push would prove nothing about a repo
# topology. The suite is vendored and pinned the way a project installs it, so
# the pin has something to verify and no drift is manufactured by the fixture.
ORIGIN="$TMP/origin.git"
git init -q --bare "$ORIGIN"

mkproject() { # <dir> <config-yaml>
  local p="$1"
  mkdir -p "$p/.agents/skills" "$p/.sassywares"
  cp -R "$REPO"/skills/* "$p/.agents/skills/"
  # shellcheck disable=SC2046
  node "$LOCK" "$p/.agents/skills" $(ls "$REPO/skills") > "$p/skills-lock.json"
  git -C "$p" init -q 2>/dev/null
  git -C "$p" remote add origin "$ORIGIN"
  printf '%s\n' "$2" > "$p/.sassywares/config.yaml"
}

CFG_OK='git:
  repo: origin
  base_map:
    "*": main
commit:
  branch: current'

CFG_ACCEPT="$CFG_OK
check:
  accept: [hooks]"

CFG_INVALID="$CFG_OK
check:
  accept: hooks"

CFG_DRIFT_ACCEPT="${CFG_OK/repo: origin/repo: missing-remote}
check:
  accept: [hooks]"

# (a) clean, nothing accepted: exactly one verdict line, last, exit 0.
A="$TMP/clean"; mkproject "$A" "$CFG_OK"
out="$(bash "$DETECT" --root "$A" --check 2>&1)"; rc=$?
expect_rc "(a) a clean check exits 0" 0 "$rc"
expect_line "(a) the clean verdict line is verbatim" \
  "verdict: clean — config matches the tree" "$out"
expect "(a) the verdict line is the last line" \
  "verdict: clean — config matches the tree" "$(printf '%s\n' "$out" | tail -n 1)"
expect "(a) there is exactly one verdict line" "1" "$(printf '%s\n' "$out" | grep -c '^verdict:')"
expect_not_contains "(a) nothing is accepted" "accepted" "$out"

# (b) a stale accept is an action, never silence: the label is accepted and no
# finding raised it, so the run names it, still exits 0, and the verdict counts
# one action without listing that same label as accepted.
B="$TMP/stale"; mkproject "$B" "$CFG_ACCEPT"
out="$(bash "$DETECT" --root "$B" --check 2>&1)"; rc=$?
expect_rc "(b) a stale accept still exits 0" 0 "$rc"
expect_contains "(b) the stale accept is one action naming its label" \
  "action: hooks — check.accept accepts 'hooks', but no finding raised it this run" "$out"
expect_line "(b) the verdict counts the action and lists the label once" \
  "verdict: 1 action, not drift — config matches the tree: hooks" "$out"
expect "(b) the verdict line is verbatim and last, with no accept clause" \
  "verdict: 1 action, not drift — config matches the tree: hooks" \
  "$(printf '%s\n' "$out" | tail -n 1)"
expect_contains "(b) the stale accept is not drift" "config matches the tree" "$out"
expect_not_contains "(b) the stale accept is not drift" "  drift:" "$out"

# (c) accept never silences drift, and a drift run prints no verdict line.
C="$TMP/invalid"; mkproject "$C" "$CFG_INVALID"
out="$(bash "$DETECT" --root "$C" --check 2>&1)"; rc=$?
expect_rc "(c) an invalid accept exits 1" 1 "$rc"
expect_contains "(c) an invalid accept is drift in the existing style" \
  "drift: check.accept must be an inline list of finding labels" "$out"
expect_not_contains "(c) a drift run prints no verdict line" "verdict:" "$out"
expect_not_contains "(c) a drift run prints no clean phrase" "config matches the tree" "$out"

# (c2) a valid accept never silences a real drift: the label is valid, but the
# repo names a remote that does not exist, so the run is drift, exits 1, and
# still prints no verdict line.
C2="$TMP/accept-drift"; mkproject "$C2" "$CFG_DRIFT_ACCEPT"
out="$(bash "$DETECT" --root "$C2" --check 2>&1)"; rc=$?
expect_rc "(c2) a valid accept with real drift exits 1" 1 "$rc"
expect_contains "(c2) the real drift is reported" \
  "drift: git.repo 'missing-remote' is not a remote of this repo" "$out"
expect_not_contains "(c2) a valid accept never silences drift" "verdict:" "$out"

# (d) --sync --write keeps the accepted list byte for byte and adds the missing
# template blocks, so the record survives the one mode that writes.
D="$TMP/sync"; mkproject "$D" "$CFG_ACCEPT"
bash "$DETECT" --root "$D" --sync --write >/dev/null 2>&1
if grep -qxF '  accept: [hooks]' "$D/.sassywares/config.yaml"; then
  pass "(d) --sync --write keeps check.accept byte for byte"
else fail "(d) --sync --write keeps check.accept byte for byte" "$(sed -n '1,60p' "$D/.sassywares/config.yaml")"; fi
if grep -qxF 'worktrees:' "$D/.sassywares/config.yaml" \
   && grep -qxF 'dogfood:' "$D/.sassywares/config.yaml" \
   && grep -qxF 'check:' "$D/.sassywares/config.yaml"; then
  pass "(d) --sync --write adds the missing template blocks"
else fail "(d) --sync --write adds the missing template blocks" "$(sed -n '1,80p' "$D/.sassywares/config.yaml")"; fi
# A second write is a no-op: the accepted value is accepted, not replaced.
sum_before="$(shasum "$D/.sassywares/config.yaml")"
bash "$DETECT" --root "$D" --sync --write >/dev/null 2>&1
sum_after="$(shasum "$D/.sassywares/config.yaml")"
if [[ "$sum_before" == "$sum_after" ]]; then
  pass "(d) a second --sync --write changes nothing"
else fail "(d) a second --sync --write changes nothing" "the accepted list was rewritten"; fi

# (e) a node checker's action is admitted, not dropped as an unknown kind. The
# protocol is `<action>\t<label>\t<message>`; a fake node on PATH proves the
# shell reads it rather than exiting on an unknown kind.
E="$TMP/node"; mkproject "$E" "$CFG_OK"
mkdir -p "$TMP/bin"
cat > "$TMP/bin/node" <<'EOF'
#!/usr/bin/env bash
printf 'action\tlock\ta fake node finding\n'
exit 0
EOF
chmod +x "$TMP/bin/node"
out="$(PATH="$TMP/bin:$PATH" bash "$DETECT" --root "$E" --check 2>&1)"; rc=$?
expect_rc "(e) a node action still exits 0" 0 "$rc"
expect_contains "(e) a node action is admitted with its label" \
  "action: lock — a fake node finding" "$out"
expect_line "(e) a node action reaches the verdict line" \
  "verdict: 1 action, not drift — config matches the tree: lock" "$out"

# (f) an action line with no label is still an action: it can never match an
# accept (the empty label is not a member of any list), and it is reported and
# counted under `node`, so the printed action and the verdict reconcile.
F="$TMP/node-empty-label"; mkproject "$F" "$CFG_OK"
mkdir -p "$TMP/bin-empty"
cat > "$TMP/bin-empty/node" <<'EOF'
#!/usr/bin/env bash
case "$*" in
  *lockcheck.mjs*) printf 'action\t\tmessage-with-no-label\n' ;;
esac
exit 0
EOF
chmod +x "$TMP/bin-empty/node"
out="$(PATH="$TMP/bin-empty:$PATH" bash "$DETECT" --root "$F" --check 2>&1)"; rc=$?
expect_rc "(f) an unlabelled node action still exits 0" 0 "$rc"
expect_contains "(f) an unlabelled action is printed under the node label" \
  "action: node — message-with-no-label" "$out"
expect_line "(f) an unlabelled action is counted and named in the verdict" \
  "verdict: 1 action, not drift — config matches the tree: node" "$out"

# (g) two findings sharing one label are two actions: the verdict counts emitted
# occurrences while the label list stays unique, in first-raised order.
G="$TMP/node-repeat"; mkproject "$G" "$CFG_OK"
mkdir -p "$TMP/bin-repeat"
cat > "$TMP/bin-repeat/node" <<'EOF'
#!/usr/bin/env bash
case "$*" in
  *lockcheck.mjs*)
    printf 'action\tlock\tfirst finding\n'
    printf 'action\tlock\tsecond finding\n' ;;
esac
exit 0
EOF
chmod +x "$TMP/bin-repeat/node"
out="$(PATH="$TMP/bin-repeat:$PATH" bash "$DETECT" --root "$G" --check 2>&1)"; rc=$?
expect_rc "(g) two actions sharing a label still exit 0" 0 "$rc"
expect "(g) two action lines are printed" "2" "$(printf '%s\n' "$out" | grep -c '^  action: lock — ')"
expect_line "(g) the verdict counts occurrences and lists the label once" \
  "verdict: 2 actions, not drift — config matches the tree: lock" "$out"

# (h) clean plus accepted: an accepted label a finding really raises is reported
# as accepted, not as an action.
H="$TMP/node-accepted"; mkproject "$H" "$CFG_ACCEPT"
mkdir -p "$TMP/bin-accepted"
cat > "$TMP/bin-accepted/node" <<'EOF'
#!/usr/bin/env bash
case "$*" in
  *lockcheck.mjs*) printf 'action\thooks\ta genuine finding the project accepted\n' ;;
esac
exit 0
EOF
chmod +x "$TMP/bin-accepted/node"
out="$(PATH="$TMP/bin-accepted:$PATH" bash "$DETECT" --root "$H" --check 2>&1)"; rc=$?
expect_rc "(h) a used accept still exits 0" 0 "$rc"
expect_not_contains "(h) an accepted finding prints no action line" "action: hooks" "$out"
expect_line "(h) the clean verdict names what was accepted" \
  "verdict: clean — config matches the tree, 1 accepted: hooks" "$out"

# (i) actions plus accepted: the accepted clause trails the label list, after a
# ` — `, so a reader can split the verdict on that separator.
I="$TMP/node-actions-accepted"; mkproject "$I" "$CFG_ACCEPT"
mkdir -p "$TMP/bin-actions-accepted"
cat > "$TMP/bin-actions-accepted/node" <<'EOF'
#!/usr/bin/env bash
case "$*" in
  *lockcheck.mjs*)
    printf 'action\tagents-md\tthe routing block is missing\n'
    printf 'action\tstrategy\tthe strategy is a draft\n'
    printf 'action\thooks\ta genuine finding the project accepted\n' ;;
esac
exit 0
EOF
chmod +x "$TMP/bin-actions-accepted/node"
out="$(PATH="$TMP/bin-actions-accepted:$PATH" bash "$DETECT" --root "$I" --check 2>&1)"; rc=$?
expect_rc "(i) actions plus accepted still exits 0" 0 "$rc"
expect "(i) two action lines are printed, the accepted one is not" "2" "$(printf '%s\n' "$out" | grep -c '^  action:')"
expect_line "(i) the accepted clause trails the action label list" \
  "verdict: 2 actions, not drift — config matches the tree: agents-md, strategy — 1 accepted: hooks" "$out"

printf '\n'
if (( fails )); then printf '%d failed\n' "$fails"; exit 1; fi
printf 'all check-findings assertions passed\n'
