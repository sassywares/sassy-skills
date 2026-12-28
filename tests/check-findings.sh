#!/usr/bin/env bash
# The third finding class and the verdict line in sassy-setup's
# `detect.sh --check`, and the removed `check.accept` key in a project's config.
#
# A config from an older setup may still carry `check.accept`. It is compatible,
# never drift, reported once as a cleanup action, and preserved by --sync; the
# key no longer suppresses any finding. The rest proves each label, its closing,
# the three-finding fixture, and the note fence that stays a note. Self-contained,
# offline, bash 3.2.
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
  git -C "$p" add skills-lock.json
  printf '%s\n' "$2" > "$p/.sassywares/config.yaml"
}

# The two ignore lines setup is documented to write, in the suite-owned file.
# The fixture writes them by hand: these cases prove --check's reading, never
# that a setup run wrote the file.
write_suite_ignore() { # <dir>
  mkdir -p "$1/.sassywares"
  printf '/session/\n/dogfood/reports/\n' > "$1/.sassywares/.gitignore"
}

# The ignore a dogfood report write needs, then one sync with the flags the case
# wants. Shared so an environment the check depends on cannot drift between
# fixtures.
readify() { # <dir> [sync flags...]
  local p="$1"; shift
  write_suite_ignore "$p"
  bash "$DETECT" --root "$p" --sync --write "$@" >/dev/null 2>&1
}

# A synced config with the reports key removed: the state that proves an
# omitted key is not judged.
drop_reports_key() { # <dir>
  sed -i.bak '/^  reports: /d' "$1/.sassywares/config.yaml"
}

# A fixture whose config is already at the shipped template, with its routing
# block rendered: the only findings left are the ones the case is about.
mkready() { # <dir> <config-yaml>
  mkproject "$1" "$2"
  readify "$1"
}

# The same, but with no AGENTS.md, so a routing block is still a finding.
mksynced() { # <dir> <config-yaml>
  mkproject "$1" "$2"
  readify "$1" --no-agents
}

CFG_OK='git:
  repo: origin
  base_map:
    "*": main
commit:
  branch: current'

CFG_LEGACY_INLINE="$CFG_OK
check:
  accept: [hooks]"

CFG_LEGACY_SCALAR="$CFG_OK
check:
  accept: hooks"

# The two shapes the old README documented that a value reader alone misses:
# the block header carrying its explanation as a trailing comment, and the list
# written as a block sequence instead of an inline one.
CFG_LEGACY_HEADER="$CFG_OK
check:                           # findings this project has declined to act on
  accept: []                     # e.g. [agents-md, concepts path]"

CFG_LEGACY_BLOCK="$CFG_OK
check:
  accept:
    - hooks
    - agents-md"

CFG_LEGACY_DRIFT="${CFG_OK/repo: origin/repo: missing-remote}
check:
  accept: [hooks]"

# (a) clean, no removed key: exactly one verdict line, last, exit 0.
A="$TMP/clean"; mkready "$A" "$CFG_OK"
out="$(bash "$DETECT" --root "$A" --check 2>&1)"; rc=$?
expect_rc "(a) a clean check exits 0" 0 "$rc"
expect_line "(a) the clean verdict line is verbatim" \
  "verdict: clean — config matches the tree" "$out"
expect "(a) the verdict line is the last line" \
  "verdict: clean — config matches the tree" "$(printf '%s\n' "$out" | tail -n 1)"
expect "(a) there is exactly one verdict line" "1" "$(printf '%s\n' "$out" | grep -c '^verdict:')"
expect_not_contains "(a) a clean run prints no accept action" "action: check.accept" "$out"
expect_not_contains "(a) a fresh config carries no generated Check section" "# --- Check" "$(cat "$A/.sassywares/config.yaml")"
if grep -qxF 'check:' "$A/.sassywares/config.yaml"; then
  fail "(a) a fresh config carries no generated check block" "$(cat "$A/.sassywares/config.yaml")"
else
  pass "(a) a fresh config carries no generated check block"
fi

# (b) A check.accept block from an older setup is compatible, never drift: the
# run reports one cleanup action naming the deletion, still exits 0, and the
# verdict counts it like any other action.
B="$TMP/legacy"; mkready "$B" "$CFG_LEGACY_INLINE"
out="$(bash "$DETECT" --root "$B" --check 2>&1)"; rc=$?
expect_rc "(b) a legacy check.accept still exits 0" 0 "$rc"
expect_contains "(b) the legacy key is one cleanup action naming the deletion" \
  "action: check.accept — check.accept is gone" "$out"
expect_contains "(b) the cleanup action names the block to delete" \
  "Delete the 'check:' block from .sassywares/config.yaml" "$out"
expect_line "(b) the verdict counts the cleanup action" \
  "verdict: 1 action, not drift — config matches the tree: check.accept" "$out"
expect "(b) the verdict line is verbatim and last" \
  "verdict: 1 action, not drift — config matches the tree: check.accept" \
  "$(printf '%s\n' "$out" | tail -n 1)"
expect_not_contains "(b) the legacy key is never drift" "  drift:" "$out"
expect_not_contains "(b) no accept closing is printed" "accept: add" "$out"
# Deleting the block is the whole cleanup: a sync adds the shipped comments
# like any other template lag, and then the run is clean — no follow-up action
# and no leftover key.
sed -i.bak '/^check:$/,/^  accept:/d' "$B/.sassywares/config.yaml"
bash "$DETECT" --root "$B" --sync --write >/dev/null 2>&1
out="$(bash "$DETECT" --root "$B" --check 2>&1)"; rc=$?
expect_rc "(b) deleting the block leaves a clean run" 0 "$rc"
expect_not_contains "(b) the cleanup action is gone" "action: check.accept" "$out"
expect_line "(b) the clean verdict is back" "verdict: clean — config matches the tree" "$out"

# (c) The removed key's value is no longer validated: even the shape the old
# schema rejected is compatible, still exits 0, and is reported once.
C="$TMP/legacy-shape"; mkready "$C" "$CFG_LEGACY_SCALAR"
out="$(bash "$DETECT" --root "$C" --check 2>&1)"; rc=$?
expect_rc "(c) a legacy invalid shape exits 0" 0 "$rc"
expect_contains "(c) the legacy shape is still one cleanup action" "action: check.accept — check.accept is gone" "$out"
expect_not_contains "(c) the removed shape is never drift" "  drift:" "$out"
expect_line "(c) the verdict counts only the cleanup action" \
  "verdict: 1 action, not drift — config matches the tree: check.accept" "$out"

# (c1) The two documented legacy shapes are compatible too: a block header with
# its trailing comment, and an accept list written as a block sequence. Both are
# one cleanup action, never drift, and --sync keeps the block as written.
for _case in header block; do
  case "$_case" in
    header) _cfg="$CFG_LEGACY_HEADER" ;;
    block)  _cfg="$CFG_LEGACY_BLOCK" ;;
  esac
  L="$TMP/legacy-$_case"; mkready "$L" "$_cfg"
  out="$(bash "$DETECT" --root "$L" --check 2>&1)"; rc=$?
  expect_rc "($_case) a documented legacy shape exits 0" 0 "$rc"
  expect_contains "($_case) the documented legacy shape is one cleanup action" \
    "action: check.accept — check.accept is gone" "$out"
  expect_not_contains "($_case) the documented legacy shape is never drift" "  drift:" "$out"
  expect_line "($_case) the verdict counts only the cleanup action" \
    "verdict: 1 action, not drift — config matches the tree: check.accept" "$out"
  bash "$DETECT" --root "$L" --sync --write >/dev/null 2>&1
  if [[ "$_case" == block ]]; then
    _kept="$(grep -c '^    - hooks$' "$L/.sassywares/config.yaml")"
    if [[ "$_kept" == 1 ]]; then
      pass "($_case) --sync --write keeps the block-list value byte for byte"
    else fail "($_case) --sync --write keeps the block-list value byte for byte" "$(cat "$L/.sassywares/config.yaml")"; fi
  else
    if grep -qxF 'check:                           # findings this project has declined to act on' "$L/.sassywares/config.yaml" \
       && grep -qxF '  accept: []                     # e.g. [agents-md, concepts path]' "$L/.sassywares/config.yaml"; then
      pass "($_case) --sync --write keeps the inline comments byte for byte"
    else fail "($_case) --sync --write keeps the inline comments byte for byte" "$(cat "$L/.sassywares/config.yaml")"; fi
  fi
  if grep -q '^# --- Check' "$L/.sassywares/config.yaml"; then
    fail "($_case) --sync --write generates no Check comment section" "$(cat "$L/.sassywares/config.yaml")"
  else pass "($_case) --sync --write generates no Check comment section"; fi
done

# (c2) The legacy key never silences real drift: the repo names a remote that
# does not exist, so the run is drift, exits 1, prints the cleanup action, and
# prints no verdict line.
C2="$TMP/legacy-drift"; mkproject "$C2" "$CFG_LEGACY_DRIFT"
cp "$C2/.sassywares/config.yaml" "$TMP/legacy-drift-before"
git -C "$C2" status --porcelain > "$TMP/legacy-status-before"
git -C "$C2" diff --cached > "$TMP/legacy-index-before"
out="$(bash "$DETECT" --root "$C2" --check 2>&1)"; rc=$?
expect_rc "(c2) a legacy key with real drift exits 1" 1 "$rc"
expect_contains "(c2) the real drift is reported" \
  "drift: git.repo 'missing-remote' is not a remote of this repo" "$out"
expect_contains "(c2) the cleanup action still prints beside drift" "action: check.accept" "$out"
expect_contains "(c2) cleanup does not mislabel drift" "This cleanup alone is nonblocking; drift still blocks" "$out"
expect_not_contains "(c2) no blanket nonblocking claim" "findings are reported on every run as nonblocking actions" "$out"
expect_not_contains "(c2) a drift run prints no verdict line" "verdict:" "$out"
expect_cmp() { cmp -s "$2" "$3" && pass "$1" || fail "$1" "$4"; }
expect_cmp "(c2) config unchanged" "$TMP/legacy-drift-before" "$C2/.sassywares/config.yaml" "config changed"
git -C "$C2" status --porcelain > "$TMP/legacy-status-after"
git -C "$C2" diff --cached > "$TMP/legacy-index-after"
expect_cmp "(c2) status unchanged" "$TMP/legacy-status-before" "$TMP/legacy-status-after" "status changed"
expect_cmp "(c2) index unchanged" "$TMP/legacy-index-before" "$TMP/legacy-index-after" "index changed"

# (d) --sync --write keeps the legacy block byte for byte and adds the missing
# template blocks, so an old config is never rewritten behind its owner.
D="$TMP/sync"; mkproject "$D" "$CFG_LEGACY_INLINE"
bash "$DETECT" --root "$D" --sync --write >/dev/null 2>&1
if grep -qxF '  accept: [hooks]' "$D/.sassywares/config.yaml"; then
  pass "(d) --sync --write keeps check.accept byte for byte"
else fail "(d) --sync --write keeps check.accept byte for byte" "$(sed -n '1,80p' "$D/.sassywares/config.yaml")"; fi
if grep -qxF 'worktrees:' "$D/.sassywares/config.yaml" \
   && grep -qxF 'dogfood:' "$D/.sassywares/config.yaml" \
   && grep -qxF '  accept: [hooks]' "$D/.sassywares/config.yaml"; then
  pass "(d) --sync --write adds the missing template blocks and keeps the legacy one"
else fail "(d) --sync --write adds the missing template blocks and keeps the legacy one" "$(sed -n '1,80p' "$D/.sassywares/config.yaml")"; fi
if grep -q '^# --- Check' "$D/.sassywares/config.yaml"; then
  fail "(d) --sync --write generates no Check comment section" "$(cat "$D/.sassywares/config.yaml")"
else pass "(d) --sync --write generates no Check comment section"; fi
# A second write is a no-op: the legacy block is preserved, not replaced.
sum_before="$(shasum "$D/.sassywares/config.yaml")"
bash "$DETECT" --root "$D" --sync --write >/dev/null 2>&1
sum_after="$(shasum "$D/.sassywares/config.yaml")"
if [[ "$sum_before" == "$sum_after" ]]; then
  pass "(d) a second --sync --write changes nothing"
else fail "(d) a second --sync --write changes nothing" "the legacy block was rewritten"; fi

# (e) a node checker's action is admitted, not dropped as an unknown kind. The
# protocol is `<action>\t<label>\t<message>`; a fake node on PATH proves the
# shell reads it rather than exiting on an unknown kind.
E="$TMP/node"; mkready "$E" "$CFG_OK"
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

# (f) an action line with no label is still an action: it is reported and
# counted under `node`, so the printed action and the verdict reconcile.
F="$TMP/node-empty-label"; mkready "$F" "$CFG_OK"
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
G="$TMP/node-repeat"; mkready "$G" "$CFG_OK"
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

# (h) The removed key suppresses nothing: a finding really raised under a label
# the old accept named is still printed as an action, beside the cleanup action.
H="$TMP/node-legacy"; mkready "$H" "$CFG_LEGACY_INLINE"
mkdir -p "$TMP/bin-legacy"
cat > "$TMP/bin-legacy/node" <<'EOF'
#!/usr/bin/env bash
case "$*" in
  *lockcheck.mjs*) printf 'action\thooks\ta genuine finding the project used to accept\n' ;;
esac
exit 0
EOF
chmod +x "$TMP/bin-legacy/node"
out="$(PATH="$TMP/bin-legacy:$PATH" bash "$DETECT" --root "$H" --check 2>&1)"; rc=$?
expect_rc "(h) a legacy key with a raised label exits 0" 0 "$rc"
expect_contains "(h) the raised finding is still printed" "action: hooks — a genuine finding" "$out"
expect_not_contains "(h) the raised finding is not named accepted" "accepted" "$out"
expect "(h) both the cleanup and the raised finding are actions" "2" \
  "$(printf '%s\n' "$out" | grep -c '^  action:')"
expect_line "(h) the verdict lists the cleanup then the raised label" \
  "verdict: 2 actions, not drift — config matches the tree: check.accept, hooks" "$out"

# (i) Actions plus the cleanup action: the verdict is a plain label list; there
# is no accepted clause to trail it.
I="$TMP/node-actions-legacy"; mkready "$I" "$CFG_LEGACY_INLINE"
mkdir -p "$TMP/bin-actions-legacy"
cat > "$TMP/bin-actions-legacy/node" <<'EOF'
#!/usr/bin/env bash
case "$*" in
  *lockcheck.mjs*)
    printf 'action\tagents-md\tthe routing block is missing\n'
    printf 'action\tstrategy\tthe strategy is a draft\n' ;;
esac
exit 0
EOF
chmod +x "$TMP/bin-actions-legacy/node"
out="$(PATH="$TMP/bin-actions-legacy:$PATH" bash "$DETECT" --root "$I" --check 2>&1)"; rc=$?
expect_rc "(i) actions plus the cleanup action still exit 0" 0 "$rc"
expect "(i) three action lines are printed" "3" "$(printf '%s\n' "$out" | grep -c '^  action:')"
expect_line "(i) the verdict is the cleanup and both labels, no accepted clause" \
  "verdict: 3 actions, not drift — config matches the tree: check.accept, agents-md, strategy" "$out"


# --- P2: the promoted findings --------------------------------------------
CFG_FINDINGS="$CFG_OK
artifacts:
  concepts: CONCEPTS.md
  strategy: docs/strategy.md
knowledge:
  read: [docs/solutions, CONCEPTS.md]"

# (j) The three-finding fixture: a root glossary, a draft strategy, and no
# routing block. Exactly three actions, in first-raised order, exit 0, and a
# verdict line naming all three. Each carries the command that closes it.
J="$TMP/findings"; mksynced "$J" "$CFG_FINDINGS"
printf '# Concepts\n' > "$J/CONCEPTS.md"
mkdir -p "$J/docs"
printf -- '---\nstatus: draft\n---\n\n# Direction\n' > "$J/docs/strategy.md"
out="$(bash "$DETECT" --root "$J" --check 2>&1)"; rc=$?
expect_rc "(j) the three-finding fixture exits 0" 0 "$rc"
expect "(j) exactly three actions are printed" "3" "$(printf '%s\n' "$out" | grep -c '^  action:')"
expect_contains "(j) the glossary is one action" "action: concepts path — " "$out"
expect_contains "(j) the glossary action carries the move" "mv CONCEPTS.md docs/concepts.md" "$out"
expect_contains "(j) the glossary action carries the artifacts line" "artifacts.concepts: docs/concepts.md" "$out"
expect_contains "(j) the glossary action carries the knowledge.read entry" "knowledge.read entry that names CONCEPTS.md" "$out"
expect_contains "(j) the glossary action says why both lines are needed" "moving the glossary alone leaves knowledge.read pointing at a file that no longer exists" "$out"
expect_contains "(j) the draft strategy is one action" "action: strategy — the strategy at 'docs/strategy.md' is a draft — sassy-strategy closes it" "$out"
expect_contains "(j) the missing routing block is one action" "action: agents-md — AGENTS.md is missing" "$out"
expect_contains "(j) the routing block names --sync --write" "--sync --write" "$out"
expect_line "(j) the verdict names all three labels in order" \
  "verdict: 3 actions, not drift — config matches the tree: concepts path, strategy, agents-md" "$out"

# (k) Fixing one finding clears only its own action: move the glossary and
# update both config lines, and the two other actions remain. The glossary is
# untracked here, so stage it first — an untracked `git mv` would fail and leave
# the fixture half-migrated without ever exercising the documented move.
git -C "$J" add CONCEPTS.md
git -C "$J" mv CONCEPTS.md docs/concepts.md
[ -f "$J/docs/concepts.md" ] && pass "(k) the glossary move created docs/concepts.md" \
  || fail "(k) the glossary move created docs/concepts.md"
sed -i.bak 's#CONCEPTS.md#docs/concepts.md#g' "$J/.sassywares/config.yaml"
out="$(bash "$DETECT" --root "$J" --check 2>&1)"; rc=$?
expect_rc "(k) clearing the glossary action still exits 0" 0 "$rc"
expect "(k) exactly two actions remain" "2" "$(printf '%s\n' "$out" | grep -c '^  action:')"
expect_not_contains "(k) the glossary action is gone" "action: concepts path" "$out"
expect_line "(k) the verdict no longer names the glossary" \
  "verdict: 2 actions, not drift — config matches the tree: strategy, agents-md" "$out"

# Fixing the strategy clears only its action too.
sed -i.bak 's/^status: draft/status: active/' "$J/docs/strategy.md"
out="$(bash "$DETECT" --root "$J" --check 2>&1)"; rc=$?
expect_rc "(k) clearing the strategy action still exits 0" 0 "$rc"
expect "(k) exactly one action remains" "1" "$(printf '%s\n' "$out" | grep -c '^  action:')"
expect_not_contains "(k) the strategy action is gone" "action: strategy" "$out"
expect_line "(k) the verdict names only the routing block" \
  "verdict: 1 action, not drift — config matches the tree: agents-md" "$out"

# And syncing the routing block leaves a clean run.
bash "$DETECT" --root "$J" --sync --write >/dev/null 2>&1
out="$(bash "$DETECT" --root "$J" --check 2>&1)"; rc=$?
expect_rc "(k) all three fixed exits 0" 0 "$rc"
expect_line "(k) the fixed fixture is clean" "verdict: clean — config matches the tree" "$out"

# (k1) The glossary action is guarded by the file: a configured legacy path with
# no file at it is not a move, and a destination already at docs/concepts.md is
# named as taken instead of being overwritten by a command.
K1="$TMP/concepts-absent"; mkready "$K1" "$CFG_FINDINGS"
out="$(bash "$DETECT" --root "$K1" --check 2>&1)"; rc=$?
expect_rc "(k1) a missing legacy glossary still exits 0" 0 "$rc"
expect_not_contains "(k1) a missing legacy glossary is not a move" "action: concepts path" "$out"

K2="$TMP/concepts-taken"; mkready "$K2" "$CFG_FINDINGS"
printf '# old\n' > "$K2/CONCEPTS.md"
mkdir -p "$K2/docs"; printf '# new\n' > "$K2/docs/concepts.md"
out="$(bash "$DETECT" --root "$K2" --check 2>&1)"; rc=$?
expect_rc "(k2) a taken glossary destination exits 0" 0 "$rc"
expect_contains "(k2) the taken destination is named" \
  "docs/concepts.md already exists, so the destination is taken" "$out"
expect_not_contains "(k2) a taken destination is never a move command" "git mv CONCEPTS.md" "$out"
expect_not_contains "(k2) a taken destination is never an mv command" "mv CONCEPTS.md" "$out"

K3="$TMP/concepts-dot"; mkready "$K3" "$CFG_OK
artifacts:
  concepts: ./CONCEPTS.md"
printf '# old\n' > "$K3/CONCEPTS.md"
out="$(bash "$DETECT" --root "$K3" --check 2>&1)"; rc=$?
expect_rc "(k3) a ./-prefixed glossary path exits 0" 0 "$rc"
expect_contains "(k3) ./CONCEPTS.md is normalised to the legacy row" "action: concepts path — " "$out"
expect_contains "(k3) the normalised row still carries the move" "mv CONCEPTS.md docs/concepts.md" "$out"
expect_contains "(k3) a knowledge.read that does not name the old file gets the conditional wording" \
  "if knowledge.read names CONCEPTS.md anywhere, add docs/concepts.md there" "$out"

K4="$TMP/concepts-tracked"; mkready "$K4" "$CFG_FINDINGS"
printf '# old\n' > "$K4/CONCEPTS.md"
git -C "$K4" add CONCEPTS.md
out="$(bash "$DETECT" --root "$K4" --check 2>&1)"; rc=$?
expect_rc "(k4) a tracked glossary exits 0" 0 "$rc"
expect_contains "(k4) a tracked glossary uses git mv" \
  "git mv CONCEPTS.md docs/concepts.md" "$out"

# (l) A present strategy with no status is an action; an active one is not.
L="$TMP/statusless"; mkready "$L" "$CFG_OK"
mkdir -p "$L/docs"
printf -- '---\ntitle: Direction\n---\n\n# Direction\n' > "$L/docs/strategy.md"
out="$(bash "$DETECT" --root "$L" --check 2>&1)"; rc=$?
expect_rc "(l) a status-less strategy exits 0" 0 "$rc"
expect_contains "(l) a status-less strategy is an action" \
  "action: strategy — the strategy at 'docs/strategy.md' has no status — sassy-strategy closes it" "$out"
expect_line "(l) the status-less strategy reaches the verdict" \
  "verdict: 1 action, not drift — config matches the tree: strategy" "$out"

M="$TMP/strategy-active"; mkready "$M" "$CFG_OK"
mkdir -p "$M/docs"
printf -- '---\nstatus: active\n---\n\n# Direction\n' > "$M/docs/strategy.md"
out="$(bash "$DETECT" --root "$M" --check 2>&1)"; rc=$?
expect_rc "(l) an active strategy exits 0" 0 "$rc"
expect_not_contains "(l) an active strategy is not an action" "action: strategy" "$out"
expect_line "(l) an active strategy leaves a clean run" "verdict: clean — config matches the tree" "$out"

# (l1)-(l6) The frontmatter reader accepts the shapes a real strategy arrives
# in, and refuses to read a status without a closing fence.
FM1="$TMP/fm-crlf"; mkready "$FM1" "$CFG_OK"
mkdir -p "$FM1/docs"; printf -- '---\r\nstatus: draft\r\n---\r\n\n# Direction\n' > "$FM1/docs/strategy.md"
out="$(bash "$DETECT" --root "$FM1" --check 2>&1)"; rc=$?
expect_rc "(l1) a CRLF strategy exits 0" 0 "$rc"
expect_contains "(l1) a CRLF frontmatter fence closes and reads draft" \
  "action: strategy — the strategy at 'docs/strategy.md' is a draft" "$out"

FM2="$TMP/fm-quoted"; mkready "$FM2" "$CFG_OK"
mkdir -p "$FM2/docs"; printf -- '---\nstatus: "draft"\n---\n' > "$FM2/docs/strategy.md"
out="$(bash "$DETECT" --root "$FM2" --check 2>&1)"
expect_contains "(l2) a quoted draft is a draft" \
  "action: strategy — the strategy at 'docs/strategy.md' is a draft" "$out"

FM3="$TMP/fm-commented"; mkready "$FM3" "$CFG_OK"
mkdir -p "$FM3/docs"; printf -- '---\nstatus: draft  # wip\n---\n' > "$FM3/docs/strategy.md"
out="$(bash "$DETECT" --root "$FM3" --check 2>&1)"
expect_contains "(l3) a commented draft is a draft" \
  "action: strategy — the strategy at 'docs/strategy.md' is a draft" "$out"

FM4="$TMP/fm-case"; mkready "$FM4" "$CFG_OK"
mkdir -p "$FM4/docs"; printf -- '---\nstatus: Draft\n---\n' > "$FM4/docs/strategy.md"
out="$(bash "$DETECT" --root "$FM4" --check 2>&1)"
expect_contains "(l4) a capitalised Draft is a draft" \
  "action: strategy — the strategy at 'docs/strategy.md' is a draft" "$out"

FM5="$TMP/fm-no-newline"; mkready "$FM5" "$CFG_OK"
mkdir -p "$FM5/docs"; printf -- '---\nstatus: draft\n---' > "$FM5/docs/strategy.md"
out="$(bash "$DETECT" --root "$FM5" --check 2>&1)"
expect_contains "(l5) a final line with no newline still reads draft" \
  "action: strategy — the strategy at 'docs/strategy.md' is a draft" "$out"

FM6="$TMP/fm-unclosed"; mkready "$FM6" "$CFG_OK"
mkdir -p "$FM6/docs"; printf -- '---\nstatus: active\n\n# Direction\n\nstatus: active\n' > "$FM6/docs/strategy.md"
out="$(bash "$DETECT" --root "$FM6" --check 2>&1)"
expect_contains "(l6) an unclosed fence has no status" \
  "action: strategy — the strategy at 'docs/strategy.md' has no status" "$out"
expect_not_contains "(l6) an unclosed fence never reads the body status" "is a draft" "$out"

FM7="$TMP/fm-bom"; mkready "$FM7" "$CFG_OK"
mkdir -p "$FM7/docs"; printf -- '\xef\xbb\xbf\n\n---\nstatus: draft\n---\n' > "$FM7/docs/strategy.md"
out="$(bash "$DETECT" --root "$FM7" --check 2>&1)"
expect_contains "(l7) a BOM and leading blank lines still open the fence" \
  "action: strategy — the strategy at 'docs/strategy.md' is a draft" "$out"

# (m) Template lag is an action naming the sync.
N="$TMP/template"; mkready "$N" "$CFG_OK"
sed -i.bak '/^worktrees:/,$d' "$N/.sassywares/config.yaml"
out="$(bash "$DETECT" --root "$N" --check 2>&1)"; rc=$?
expect_rc "(m) template lag exits 0" 0 "$rc"
expect_contains "(m) template lag is an action" "action: template — --sync --write would add" "$out"
expect_contains "(m) the template action keeps the accepted-values clause" "values the check accepts stay" "$out"
expect_line "(m) the template action reaches the verdict" \
  "verdict: 1 action, not drift — config matches the tree: template" "$out"

# (n) An untracked, present lock is an action.
O="$TMP/lock"; mkready "$O" "$CFG_OK"
git -C "$O" rm --cached -q skills-lock.json
out="$(bash "$DETECT" --root "$O" --check 2>&1)"; rc=$?
expect_rc "(n) an untracked lock exits 0" 0 "$rc"
expect_contains "(n) an untracked lock is an action" \
  "action: lock — skills-lock.json is not tracked yet" "$out"
expect_contains "(n) the lock action requires inspection and separation" \
  "inspect its complete contents; block a mixed or uncertain lock" "$out"
expect_not_contains "(n) no blanket staging advice" "git add skills-lock.json" "$out"
expect_not_contains "(n) the lock action carries no accept closing" "accept: add" "$out"
expect_line "(n) the lock action reaches the verdict" \
  "verdict: 1 action, not drift — config matches the tree: lock" "$out"

# A mixed untracked lock must retain the foreign entry and index unchanged.
node -e 'const fs=require("fs"), p=process.argv[1], x=JSON.parse(fs.readFileSync(p)); x.skills.foreign={source:"other/repo",sourceType:"local",computedHash:"abc"}; fs.writeFileSync(p,JSON.stringify(x,null,2)+"\n")' "$O/skills-lock.json"
cp "$O/skills-lock.json" "$TMP/mixed-lock-before"
git -C "$O" status --porcelain > "$TMP/mixed-status-before"
git -C "$O" diff --cached > "$TMP/mixed-index-before"
out="$(bash "$DETECT" --root "$O" --check 2>&1)"; rc=$?
expect_rc "mixed untracked lock remains nonblocking" 0 "$rc"
expect_contains "mixed lock is an action" "action: lock" "$out"
expect_contains "mixed lock can be blocked" "block a mixed or uncertain lock" "$out"
expect_contains "mixed lock requires gate approval" "preview and approve only an entirely attributable file" "$out"
expect_not_contains "mixed lock has no blanket staging advice" "git add skills-lock.json" "$out"
expect_cmp "mixed lock unchanged" "$TMP/mixed-lock-before" "$O/skills-lock.json" "lock changed"
git -C "$O" status --porcelain > "$TMP/mixed-status-after"
git -C "$O" diff --cached > "$TMP/mixed-index-after"
expect_cmp "mixed status unchanged" "$TMP/mixed-status-before" "$TMP/mixed-status-after" "status changed"
expect_cmp "mixed index unchanged" "$TMP/mixed-index-before" "$TMP/mixed-index-after" "index changed"

# Full detector ownership: isolate HOME and mutate only this disposable fixture.
Q="$TMP/lock-ownership"; mkready "$Q" "$CFG_OK"
git -C "$Q" rm --cached -q skills-lock.json
mkdir -p "$TMP/empty-home"
cp "$Q/skills-lock.json" "$TMP/suite-lock.json"
rm -rf "$Q/.agents/skills"
printf '%s\n' '{"version":2,"skills":{"other":{"source":"other/repo","sourceType":"local","computedHash":"abc"}}}' > "$Q/skills-lock.json"
out="$(HOME="$TMP/empty-home" bash "$DETECT" --root "$Q" --check 2>&1)"
expect_not_contains "unrelated untracked lock has no lock action" "action: lock" "$out"
expect_not_contains "unrelated untracked lock has no lock drift" "drift: skills-lock.json" "$out"
expect_not_contains "unrelated lock does not invent user install" "suite installed in user scope" "$out"
printf '%s\n' '{broken' > "$Q/skills-lock.json"
out="$(HOME="$TMP/empty-home" bash "$DETECT" --root "$Q" --check 2>&1)"
expect_contains "malformed lock is drift" "invalid JSON" "$out"
expect_not_contains "malformed lock has no commit advice" "action: lock" "$out"
expect_not_contains "malformed lock has no install advice" "npx skills add" "$out"
printf '%s\n' '{"version":2,"skills":{"other":{"source":"other/repo"}}}' > "$Q/skills-lock.json"
out="$(HOME="$TMP/empty-home" bash "$DETECT" --root "$Q" --check 2>&1)"
expect_contains "malformed entry is drift" "malformed shape" "$out"
expect_not_contains "malformed entry has no commit advice" "action: lock" "$out"
printf '%s\n' '{"version":2,"skills":{"other":{"source":"other/repo","computedHash":"abc"}}}' > "$Q/skills-lock.json"
mkdir -p "$Q/.agents/skills/sassy-setup"
out="$(HOME="$TMP/empty-home" bash "$DETECT" --root "$Q" --check 2>&1)"; rc=$?
expect_rc "partial project with foreign lock fails" 1 "$rc"
expect_contains "partial project with foreign lock is drift" "pins no suite skill" "$out"
expect_not_contains "partial project does not fall back" "suite not found in the project or user scope" "$out"
touch "$Q/.agents/skills/sassy-setup/SKILL.md"
out="$(HOME="$TMP/empty-home" bash "$DETECT" --root "$Q" --check 2>&1)"
expect_contains "vendored suite without pin is drift" "pins no suite skill" "$out"
expect_not_contains "unrelated lock with vendored suite has no commit advice" "action: lock" "$out"
rm -rf "$Q/.agents/skills"
cp "$TMP/suite-lock.json" "$Q/skills-lock.json"
out="$(HOME="$TMP/empty-home" bash "$DETECT" --root "$Q" --check 2>&1)"
expect_contains "suite pins without files are drift" "vendored copies are missing" "$out"
expect_contains "untracked genuine suite pins are an action" "action: lock" "$out"
mkdir -p "$TMP/bin-probe"
REAL_NODE="$(command -v node)"
cat > "$TMP/bin-probe/node" <<EOF
#!/usr/bin/env bash
case "\$*" in *--has-suite-pins*) exit 42 ;; esac
exec "$REAL_NODE" "\$@"
EOF
chmod +x "$TMP/bin-probe/node"
out="$(HOME="$TMP/empty-home" PATH="$TMP/bin-probe:$PATH" bash "$DETECT" --root "$Q" --check 2>&1)"; rc=$?
expect_rc "ownership probe failure fails closed" 1 "$rc"
expect_contains "ownership probe failure is diagnosed" "could not determine skills-lock.json ownership" "$out"
expect_not_contains "ownership probe failure does not claim action" "action: lock" "$out"

# (o) A hook that can never fire is an action, with the same message.
CFG_HOOKS="$CFG_OK
hooks:
  pr:
    \"*\":
      before_create: [my-hook]"
P="$TMP/hooks"; mkproject "$P" "$CFG_HOOKS"
mkdir -p "$P/.agents/skills/my-hook"
printf -- '---\nname: my-hook\ndescription: a project hook\n---\n' > "$P/.agents/skills/my-hook/SKILL.md"
readify "$P"
out="$(bash "$DETECT" --root "$P" --check 2>&1)"; rc=$?
expect_rc "(o) a dead hook exits 0" 0 "$rc"
expect_contains "(o) a dead hook is an action" \
  "action: hooks — hooks.pr entries are declared but commit.branch is current — no PR, so they never run" "$out"
expect_contains "(o) the hooks action names its fix" \
  "Fix: install the skill each dead hooks.pr.<pattern>.<point> entry names, or remove the entry" "$out"
expect_not_contains "(o) the hooks action carries no accept closing" "accept: add" "$out"
expect_line "(o) the hooks action reaches the verdict" \
  "verdict: 1 action, not drift — config matches the tree: hooks" "$out"

# (p) Two declared worktree scripts that are gone are two actions sharing one
# label: the verdict counts occurrences and names the label once.
CFG_WT="$CFG_OK
worktrees:
  create: scripts/worktrees/create
  remove: scripts/worktrees/remove"
Q="$TMP/worktree-script"; mkready "$Q" "$CFG_WT"
out="$(bash "$DETECT" --root "$Q" --check 2>&1)"; rc=$?
expect_rc "(p) missing worktree scripts exit 0" 0 "$rc"
expect "(p) both missing scripts are actions" "2" "$(printf '%s\n' "$out" | grep -c '^  action: worktree-script — ')"
expect_contains "(p) the create script is named" "worktrees.create 'scripts/worktrees/create' is missing or not executable" "$out"
expect_contains "(p) the remove script is named" "worktrees.remove 'scripts/worktrees/remove' is missing or not executable" "$out"
expect_contains "(p) the create script action names its fix" \
  "Fix: recreate 'scripts/worktrees/create', or remove the 'worktrees.create' key" "$out"
expect_not_contains "(p) the worktree action carries no accept closing" "accept: add" "$out"
expect_line "(p) the verdict counts two actions and names the label once" \
  "verdict: 2 actions, not drift — config matches the tree: worktree-script" "$out"

# (q) The legacy dogfood recipe with dogfood off is an action with the move and
# the config line; with dogfood on the same state stays the existing drift.
CFG_DG="$CFG_OK
dogfood:
  enabled: false
  recipe: .sassywares/dogfood/recipe.md"
R="$TMP/dogfood-legacy"; mkready "$R" "$CFG_DG"
mkdir -p "$R/.sassywares/dogfood"
printf '# Dogfood\n\n## checkout — an order is placed\n\n1. **Do** `true`\n   **Expect** exit 0\n' > "$R/.sassywares/dogfood/recipe.md"
out="$(bash "$DETECT" --root "$R" --check 2>&1)"; rc=$?
expect_rc "(q) the disabled legacy recipe exits 0" 0 "$rc"
expect_contains "(q) the legacy recipe is an action" "action: dogfood.recipe path — " "$out"
expect_contains "(q) the recipe action carries the move" "git mv .sassywares/dogfood/recipe.md docs/dogfood.md" "$out"
expect_contains "(q) the recipe action carries the config line" "set 'recipe: docs/dogfood.md' under dogfood:" "$out"
expect_line "(q) the recipe action reaches the verdict" \
  "verdict: 1 action, not drift — config matches the tree: dogfood.recipe path" "$out"
# enabled: true keeps the drift line, not an action.
sed -i.bak 's/enabled: false/enabled: true/' "$R/.sassywares/config.yaml"
out="$(bash "$DETECT" --root "$R" --check 2>&1)"; rc=$?
expect_rc "(q) an enabled legacy recipe is drift" 1 "$rc"
expect_contains "(q) the enabled recipe keeps its drift line" \
  "drift: dogfood.recipe is still '.sassywares/dogfood/recipe.md'" "$out"
expect_not_contains "(q) an enabled legacy recipe is not an action" "action: dogfood.recipe path" "$out"

# (r) The malformed routing block names the hand edit, never "fix it by hand"
# alone.
T="$TMP/malformed"; mkready "$T" "$CFG_OK"
printf '<!-- sassywares:skills v2 -->\n' > "$T/AGENTS.md"
out="$(bash "$DETECT" --root "$T" --check 2>&1)"; rc=$?
expect_rc "(r) an unterminated block exits 0" 0 "$rc"
expect_contains "(r) an unterminated block is an action" \
  "action: agents-md — AGENTS.md has an opening sassywares:skills marker with no matching closing marker" "$out"
expect_contains "(r) the hand edit says delete both markers" "delete both markers, then run: bash" "$out"
expect_contains "(r) the hand edit names the sync" "--sync --write" "$out"
expect_not_contains "(r) no outcome is 'fix it by hand' alone" "fix it by hand" "$out"
printf '<!-- sassywares:skills v2 -->\n\n<!-- /sassywares:skills v1 -->\n' > "$T/AGENTS.md"
out="$(bash "$DETECT" --root "$T" --check 2>&1)"; rc=$?
expect_rc "(r) mismatched markers exit 0" 0 "$rc"
expect_contains "(r) mismatched markers are an action" \
  "action: agents-md — AGENTS.md routing block markers disagree on the version" "$out"
expect_contains "(r) the mismatch hand edit says delete both markers" "delete both markers, then run: bash" "$out"

# (t) A root STRATEGY.md that is not the configured path is a location note
# naming both paths, and its status is not reported.
ST="$TMP/strategy-location"; mkready "$ST" "$CFG_OK"
printf -- '---\nstatus: draft\n---\n\n# Direction\n' > "$ST/STRATEGY.md"
out="$(bash "$DETECT" --root "$ST" --check 2>&1)"; rc=$?
expect_rc "(t) a root STRATEGY.md exits 0" 0 "$rc"
expect_contains "(t) the root strategy is a location note naming both paths" \
  "strategy location: STRATEGY.md is at the root, but artifacts.strategy names 'docs/strategy.md'" "$out"
expect_not_contains "(t) a root strategy's status is never an action" "action: strategy" "$out"
expect_line "(t) the root strategy leaves the run clean" "verdict: clean — config matches the tree" "$out"

# (u) The built-in worktree scripts are the fallback note, never an action.
WT="$TMP/worktree-fallback"; mkready "$WT" "$CFG_OK
worktrees:
  enabled: true"
mkdir -p "$WT/.sassywares"; cp -R "$REPO/skills/sassy-setup/assets/worktree" "$WT/.sassywares/worktree"
out="$(bash "$DETECT" --root "$WT" --check 2>&1)"; rc=$?
expect_rc "(u) an enabled worktree switch exits 0" 0 "$rc"
expect_contains "(u) the built-in scripts are named as the fallback" \
  "no create/remove declared — the built-in .sassywares/worktree/create and .sassywares/worktree/remove scripts are the fallback" "$out"
expect_not_contains "(u) the fallback is never an action" "action: worktree-script" "$out"
expect_line "(u) the fallback leaves the run clean" "verdict: clean — config matches the tree" "$out"

# (s) The note fence stays a fence: each of these is a note, never an action,
# and the run still ends clean.
S="$TMP/notes"; mkready "$S" "$CFG_OK
knowledge:
  read: [docs/solutions, docs/missing.md]"
mkdir -p "$S/.claude/skills"
for n in $(seq 1 11); do
  mkdir -p "$S/.sassywares/dogfood/reports/20260101-$(printf '%06d' "$n")"
done
out="$(bash "$DETECT" --root "$S" --check 2>&1)"; rc=$?
expect_rc "(s) the note fixture exits 0" 0 "$rc"
expect_contains "(s) .claude/skills is a note" ".claude/skills is not gitignored" "$out"
expect_contains "(s) dogfood off is a note" "dogfood.enabled: false" "$out"
expect_contains "(s) a missing knowledge.read path is a note" \
  "knowledge.read 'docs/missing.md' does not exist — skipped, not fatal" "$out"
expect_contains "(s) an over-quota reports folder is a note" \
  "holds 11 runs — more than dogfood.keep (10); a completed green run prunes the oldest" "$out"
expect "(s) no note became an action" "0" "$(printf '%s\n' "$out" | grep -c '^  action:')"
expect_line "(s) the note fixture still ends clean" "verdict: clean — config matches the tree" "$out"

# (v) The old key never hides the routing block: with check.accept naming
# `agents-md`, the action is still printed, beside the cleanup action. The
# control — the same fixture without the key — has the same finding and no
# cleanup action, so the case cannot pass on a project that never had it.
CFG_LEGACY_AGENTS_MD="$CFG_OK
check:
  accept: [agents-md]"
V="$TMP/legacy-agents-md"; mksynced "$V" "$CFG_LEGACY_AGENTS_MD"
out="$(bash "$DETECT" --root "$V" --check 2>&1)"; rc=$?
expect_rc "(v) a legacy accept with a real finding exits 0" 0 "$rc"
expect_not_contains "(v) the fixture really has no routing block" "sassywares:skills" "$(cat "$V/AGENTS.md" 2>/dev/null)"
expect_contains "(v) the routing block is still an action" "action: agents-md" "$out"
expect_contains "(v) the cleanup action is reported too" "action: check.accept" "$out"
expect_line "(v) the verdict names both labels" \
  "verdict: 2 actions, not drift — config matches the tree: check.accept, agents-md" "$out"
# The control: without the removed key the same fixture reports only the action.
W="$TMP/legacy-agents-md-control"; mksynced "$W" "$CFG_OK"
out="$(bash "$DETECT" --root "$W" --check 2>&1)"; rc=$?
expect_rc "(v) the control still exits 0" 0 "$rc"
expect_contains "(v) the control reports the routing block as an action" \
  "action: agents-md" "$out"
expect_not_contains "(v) the control has no cleanup action" "action: check.accept" "$out"
expect_line "(v) the control's verdict names only the label" \
  "verdict: 1 action, not drift — config matches the tree: agents-md" "$out"

# (w) An explicit reports key with dogfood off and no reports directory is
# silent: nothing can be written yet, so there is nothing to ignore. This is
# the behavior the earlier fix preserved, and it is why a fresh project does not
# start with drift it cannot fix.
CFG_REPORTS="$CFG_OK
dogfood:
  enabled: false
  reports: .sassywares/dogfood/reports"
W="$TMP/reports-explicit-off"; mkproject "$W" "$CFG_REPORTS"
bash "$DETECT" --root "$W" --sync --write >/dev/null 2>&1
out="$(bash "$DETECT" --root "$W" --check 2>&1)"; rc=$?
expect_rc "(w) an explicit reports key with dogfood off and no directory exits 0" 0 "$rc"
expect_not_contains "(w) no directory means no reports finding yet" \
  "is not gitignored" "$out"

# (x) The same explicit key with the directory already present is drift: a run
# could write there now. The fixture writes the ignore file in the documented
# setup shape; it does not prove setup wrote it. The correct line clears the
# drift.
mkdir -p "$W/.sassywares/dogfood/reports"
out="$(bash "$DETECT" --root "$W" --check 2>&1)"; rc=$?
expect_rc "(x) an existing reports directory makes the missing ignore drift" 1 "$rc"
expect_contains "(x) the drift names the configured reports path" \
  "drift: dogfood.reports '.sassywares/dogfood/reports' is not gitignored" "$out"
write_suite_ignore "$W"
out="$(bash "$DETECT" --root "$W" --check 2>&1)"; rc=$?
expect_rc "(x) the ignore line clears the existing-directory drift" 0 "$rc"
expect_not_contains "(x) the ignored path is no longer drift" \
  "is not gitignored" "$out"
expect_contains "(x) the ignored path is named as a note" \
  "dogfood.reports is gitignored" "$out"

# (y) Enabled dogfood is the other state where a run could write: the explicit
# key owes the ignore line even before a report exists.
CFG_REPORTS_ON="$CFG_OK
dogfood:
  enabled: true
  reports: .sassywares/dogfood/reports"
Y="$TMP/reports-explicit-on"; mkproject "$Y" "$CFG_REPORTS_ON"
mkdir -p "$Y/docs"
printf '# Dogfood — fixture\n\n## catalog — a search returns products\n\n1. **Do** `true`\n   **Expect** exit 0\n\n**Prove it:** step 1\n' > "$Y/docs/dogfood.md"
bash "$DETECT" --root "$Y" --sync --write >/dev/null 2>&1
out="$(bash "$DETECT" --root "$Y" --check 2>&1)"; rc=$?
expect_rc "(y) enabled dogfood with an explicit key and no directory still fails" 1 "$rc"
expect_contains "(y) enabled dogfood raises the configured reports drift" \
  "drift: dogfood.reports '.sassywares/dogfood/reports' is not gitignored" "$out"
write_suite_ignore "$Y"
out="$(bash "$DETECT" --root "$Y" --check 2>&1)"; rc=$?
expect_rc "(y) the ignore line clears enabled dogfood's reports drift" 0 "$rc"
expect_not_contains "(y) enabled dogfood with the correct ignore is not drift" \
  "is not gitignored" "$out"

# (z) An omitted reports key stays unjudged even when dogfood is enabled and the
# default directory already exists. This is the documented limitation, not a
# claim that the default is safe: setup writes the default line, but --check
# never assumes a key the user did not write.
Z="$TMP/reports-key-omitted"
CFG_DG_ON='git:
  repo: origin
  base_map:
    "*": main
commit:
  branch: current
dogfood:
  enabled: true'
mkproject "$Z" "$CFG_DG_ON"
mkdir -p "$Z/docs" "$Z/.sassywares/dogfood/reports"
printf '# Dogfood — fixture\n\n## catalog — a search returns products\n\n1. **Do** `true`\n   **Expect** exit 0\n\n**Prove it:** step 1\n' > "$Z/docs/dogfood.md"
bash "$DETECT" --root "$Z" --sync --write >/dev/null 2>&1
drop_reports_key "$Z"
out="$(bash "$DETECT" --root "$Z" --check 2>&1)"; rc=$?
expect_rc "(z) an omitted reports key remains nonblocking" 0 "$rc"
expect_not_contains "(z) an omitted reports key raises no reports drift" \
  "is not gitignored" "$out"
expect_line "(z) the omitted-key fixture only reports unrelated template lag" \
  "verdict: 1 action, not drift — config matches the tree: template" "$out"
printf '\n'
if (( fails )); then printf '%d failed\n' "$fails"; exit 1; fi
printf 'all check-findings assertions passed\n'
