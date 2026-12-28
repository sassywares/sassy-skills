#!/usr/bin/env bash
# Roster behaviour of sassy-setup's `detect.sh --check`: only names in
# skills/sassy-setup/assets/roster are "ours". Self-contained, offline, bash 3.2.
set -u

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/sassy-roster.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; [[ -n "${2:-}" ]] && printf '%s\n' "$2" | sed 's/^/     /'; fails=$((fails + 1)); }

# The lock is built with hash-skill.mjs's definitions (tests/hash-lock.mjs), never
# a second copy of them: a private copy is exactly how this check drifted from
# the skills CLI's hash and read a sound pin as 21 false drifts.
LOCK="$REPO/tests/hash-lock.mjs"
lock_for() { # lock_for <skills-dir> <names...> -> skills-lock.json on stdout
  node "$LOCK" "$@"
}

mkproject() { # mkproject <dir> <hooks-yaml-body>
  local p="$1"
  mkdir -p "$p/.agents/skills" "$p/.sassywares"
  cp -R "$REPO"/skills/* "$p/.agents/skills/"
  for s in sassy-tmp-release tap2-version proj-goal-hook; do
    mkdir -p "$p/.agents/skills/$s"
    printf -- '---\nname: %s\ndescription: project skill\n---\n' "$s" > "$p/.agents/skills/$s/SKILL.md"
  done
  # shellcheck disable=SC2046
  lock_for "$p/.agents/skills" $(ls "$REPO/skills") > "$p/skills-lock.json"
  git -C "$p" init -q 2>/dev/null
  git -C "$p" remote add origin https://example.invalid/x.git 2>/dev/null
  printf '%s\n' "$2" > "$p/.sassywares/config.yaml"
}

CFG_OK='git:
  repo: origin
  base_map:
    "*": main
commit:
  branch: current
hooks:
  pr:
    "*":
      before_create: [tap2-version]
  push:
    "*":
      after_push: [sassy-tmp-release]'

# Isolated lock checks: unrelated project pins do not imply a suite install.
L="$TMP/lock-only"; mkdir -p "$L/home" "$L/project/.agents/skills/other"
LC="$REPO/skills/sassy-setup/scripts/lockcheck.mjs"
printf '{"version":2,"skills":{"other":{"source":"example","computedHash":"abc"}}}\n' > "$L/project/skills-lock.json"
lockcheck() { HOME="$L/home" node "$LC" --root "$L/project" --roster sassy-setup,sassy-commit; }
out="$(lockcheck)"
if [[ "$out" == *'suite not found in the project or user scope'* && "$out" != *'drift'* && "$out" != *'suite installed in user scope'* ]]; then
  pass "unrelated lock without suite reports absence, not drift"
else fail "unrelated lock without suite reports absence, not drift" "$out"; fi
mv "$L/project/skills-lock.json" "$L/lock.json"
out2="$(lockcheck)"
if [[ "$out" == "$out2" ]]; then pass "unrelated lock agrees with no lock"; else fail "unrelated lock agrees with no lock" "$out2"; fi
mv "$L/lock.json" "$L/project/skills-lock.json"
mkdir -p "$L/home/.agents/skills/sassy-setup"
touch "$L/home/.agents/skills/sassy-setup/SKILL.md"
out="$(lockcheck)"
if [[ "$out" == *'suite installed in user scope'* && "$out" != *'drift'* ]]; then pass "unrelated lock reports observed user scope"; else fail "unrelated lock reports observed user scope" "$out"; fi
mkdir -p "$L/project/.agents/skills/sassy-commit"
touch "$L/project/.agents/skills/sassy-commit/SKILL.md"
out="$(lockcheck)"
if [[ "$out" == *'drift'*'pins no suite skill'* && "$out" == *' -p'* ]]; then pass "unrelated lock with vendored suite is drift"; else fail "unrelated lock with vendored suite is drift" "$out"; fi
printf '{broken\n' > "$L/project/skills-lock.json"
rm -rf "$L/project/.agents/skills/sassy-commit"
out="$(lockcheck)"
if [[ "$out" == *'drift'*'invalid JSON'* && "$out" != *'npx skills add'* ]]; then pass "malformed unrelated lock remains drift"; else fail "malformed unrelated lock remains drift" "$out"; fi
for invalid in 'null' '[]' '{}' '{"version":2,"skills":[]}' '{"version":2,"skills":{"other":null}}' '{"version":3,"skills":{}}'; do
  printf '%s\n' "$invalid" > "$L/project/skills-lock.json"
  out="$(lockcheck)"
  if [[ "$out" == *'drift'*'malformed shape'* && "$out" != *'npx skills add'* ]]; then pass "malformed lock shape is drift: $invalid"; else fail "malformed lock shape is drift: $invalid" "$out"; fi
done

# Public authored upstream shape examples, not claims of historic CLI output.
# vercel-labs/skills cf40f6eb937e8ec9212250622e95d59b276f6802:
# tests/local-lock.test.ts:139-147 and tests/install-from-lock.test.ts:370-383.
for fixture in \
  '{"version":1,"skills":{"alpha":{"source":"org/alpha","sourceType":"github","computedHash":"old-hash"}}}' \
  '{"version":2,"skills":{"alpha":{"source":"acme/skills","sourceType":"github","skillPath":"skills/alpha/SKILL.md","computedHash":"stale-hash"}}}' \
  '{"skills":{"fixture-alpha":{"computedHash":"3314a8fa804b9b41f295e0d27b4747de26a886d4d7f3402e225382c369cd75d0","source":"../source","sourceType":"local"}},"version":2}'; do
  printf '%s\n' "$fixture" > "$L/project/skills-lock.json"
  out="$(lockcheck)"
  HOME="$L/home" node "$LC" --root "$L/project" --roster sassy-setup,sassy-commit --has-suite-pins >/dev/null; rc=$?
  if [[ "$out" == *'suite installed in user scope'* && "$rc" == 1 ]]; then pass "foreign lock shape and ownership"; else fail "foreign lock shape and ownership" "$out rc=$rc"; fi
  mkdir -p "$L/project/.agents/skills/sassy-commit"
  out="$(lockcheck)"
  if [[ "$out" == *'drift'*'pins no suite skill'* ]]; then pass "partial project entry is drift"; else fail "partial project entry is drift" "$out"; fi
  rm -rf "$L/project/.agents/skills/sassy-commit"
  ln -s "$L/missing" "$L/project/.agents/skills/sassy-commit"
  out="$(lockcheck)"
  if [[ "$out" == *'drift'*'pins no suite skill'* ]]; then pass "dangling project entry is drift"; else fail "dangling project entry is drift" "$out"; fi
  rm "$L/project/.agents/skills/sassy-commit"
done
# Adapt the two upstream shapes to a suite pin and assert both paths.
for version in 1 2; do
  if [[ "$version" == 1 ]]; then
    printf '%s\n' '{"version":1,"skills":{"sassy-setup":{"source":"sassywares/sassy-skills","sourceType":"github","computedHash":"old-hash"}}}' > "$L/project/skills-lock.json"
  else
    printf '%s\n' '{"version":2,"skills":{"sassy-setup":{"source":"sassywares/sassy-skills","sourceType":"github","skillPath":"skills/sassy-setup/SKILL.md","computedHash":"stale-hash"}}}' > "$L/project/skills-lock.json"
  fi
  out="$(lockcheck)"
  HOME="$L/home" node "$LC" --root "$L/project" --roster sassy-setup,sassy-commit --has-suite-pins >/dev/null; rc=$?
  if [[ "$out" == *'drift'*'sassy-setup is missing'* && "$rc" == 0 ]]; then pass "v$version suite shape and ownership"; else fail "v$version suite shape and ownership" "$out rc=$rc"; fi
done
rm "$L/project/skills-lock.json"
mkdir -p "$L/project/.agents/skills/sassy-commit"
out="$(lockcheck)"
if [[ "$out" == *'drift'*'no skills-lock.json'* ]]; then pass "partial project without lock is drift"; else fail "partial project without lock is drift" "$out"; fi
rm -rf "$L/project/.agents/skills/sassy-commit"

# (a) project scope: project skills are not "ours", and the pin is really read
A="$TMP/a"; mkproject "$A" "$CFG_OK"
out="$(bash "$A/.agents/skills/sassy-setup/scripts/detect.sh" --root "$A" --check 2>&1)"
if printf '%s' "$out" | grep -q 'drift:'; then
  fail "(a) project scope has no drift" "$out"
elif ! printf '%s' "$out" | grep -q 'suite skill folders match skills-lock.json'; then
  fail "(a) project scope has no drift" "the pin was never checked: $out"
else pass "(a) project scope has no drift"; fi

# (b) a hook naming a suite skill is drift
B="$TMP/b"; mkproject "$B" "$(printf '%s' "$CFG_OK" | sed 's/sassy-tmp-release/sassy-commit/')"
out="$(bash "$B/.agents/skills/sassy-setup/scripts/detect.sh" --root "$B" --check 2>&1)"
if printf '%s' "$out" | grep -q "'sassy-commit' is one of our skills"; then pass "(b) suite skill as hook is drift"; else fail "(b) suite skill as hook is drift" "$out"; fi

# (c) a suite skill vendored but not pinned is drift
C="$TMP/c"; mkproject "$C" "$CFG_OK"
node -e '
  const fs = require("fs"); const f = process.argv[1]; const l = JSON.parse(fs.readFileSync(f, "utf8"));
  delete l.skills["sassy-commit"]; fs.writeFileSync(f, JSON.stringify(l, null, 2));
' "$C/skills-lock.json"
out="$(bash "$C/.agents/skills/sassy-setup/scripts/detect.sh" --root "$C" --check 2>&1)"
if printf '%s' "$out" | grep -q 'sassy-commit is installed but not pinned'; then pass "(c) unpinned vendored suite skill is drift"; else fail "(c) unpinned vendored suite skill is drift" "$out"; fi

# (d) user scope: run from the real repo, against SASSY_ROSTER_REPOS (space-separated
# paths) or, by default, the sibling checkouts and this repo itself
if [[ -n "${SASSY_ROSTER_REPOS:-}" ]]; then
  read -r -a repos <<< "$SASSY_ROSTER_REPOS"
else
  repos=("$REPO/../sassy-code" "$REPO/../sassy-pi-extensions" "$REPO")
fi
for root in "${repos[@]}"; do
  r="$(basename "$root")"
  if [[ ! -d "$root" ]]; then printf 'skip (d) %s: not on this machine\n' "$r"; continue; fi
  out="$(bash "$REPO/skills/sassy-setup/scripts/detect.sh" --root "$root" --check 2>&1)"
  if printf '%s' "$out" | grep -q 'config matches the tree' && ! printf '%s' "$out" | grep -q 'drift:'; then
    pass "(d) $r matches the tree"
  else fail "(d) $r matches the tree" "$out"; fi
done

# (e) roster missing: prefix fallback, announced
E="$TMP/e"; mkproject "$E" "$CFG_OK"
rm -f "$E/.agents/skills/sassy-setup/assets/roster"
out="$(bash "$E/.agents/skills/sassy-setup/scripts/detect.sh" --root "$E" --check 2>&1)"
if printf '%s' "$out" | grep -q 'suite roster not found — falling back to the sassy-\* name prefix'; then pass "(e) missing roster falls back with a note"; else fail "(e) missing roster falls back with a note" "$out"; fi

# (f) the roster equals ls skills/
if diff <(ls "$REPO/skills" | sort) <(sort "$REPO/skills/sassy-setup/assets/roster") >/dev/null; then
  pass "(f) roster equals ls skills/"
else fail "(f) roster equals ls skills/" "$(diff <(ls "$REPO/skills" | sort) <(sort "$REPO/skills/sassy-setup/assets/roster"))"; fi

# (f2) every roster name appears in the shipped AGENTS.md block. An agent that
# reads AGENTS.md instead of loading a skill must see the whole suite, and a
# name added to the roster without a row here would be invisible to it. The
# haystack is the block between the markers only: the asset's HTML header also
# names sassy-setup, so grepping the whole file would let a deleted row pass.
# The boundary keeps sassy-commit from matching inside sassy-commit-push-pr.
ASSET_MD="$REPO/skills/sassy-setup/assets/agents-md.md"
block="$(awk '/^<!-- sassywares:skills v[0-9][0-9]* -->$/ { f = 1 }
              f { print }
              f && /^<!-- \/sassywares:skills v[0-9][0-9]* -->$/ { exit }' "$ASSET_MD")"
if [[ -z "$block" ]]; then
  fail "(f2) every roster name appears in agents-md.md" "no shipped block found in $ASSET_MD"
else
  missing_rows=""
  while IFS= read -r name || [[ -n "$name" ]]; do
    [[ -n "$name" ]] || continue
    printf '%s\n' "$block" | grep -Eq "(^|[^a-z0-9-])${name}([^a-z0-9-]|$)" \
      || missing_rows="${missing_rows}${missing_rows:+ }${name}"
  done < "$REPO/skills/sassy-setup/assets/roster"
  if [[ -z "$missing_rows" ]]; then
    pass "(f2) every roster name appears in agents-md.md"
  else fail "(f2) every roster name appears in agents-md.md" "missing: $missing_rows"; fi
fi

# (g) a lock v1 (skills CLI <= 1.7.x) still verifies against the older hash
G="$TMP/g"; mkproject "$G" "$CFG_OK"
# shellcheck disable=SC2046
node "$LOCK" --legacy "$G/.agents/skills" $(ls "$REPO/skills") > "$G/skills-lock.json"
out="$(bash "$G/.agents/skills/sassy-setup/scripts/detect.sh" --root "$G" --check 2>&1)"
if printf '%s' "$out" | grep -q 'drift:'; then fail "(g) a v1 lock verifies" "$out"; else pass "(g) a v1 lock verifies"; fi

# (h) a v2 lock carrying the older hash still verifies, and says so
H="$TMP/h"; mkproject "$H" "$CFG_OK"
# shellcheck disable=SC2046
node "$LOCK" --legacy "$H/.agents/skills" $(ls "$REPO/skills") > "$H/skills-lock.json"
node -e '
  const fs = require("fs"); const f = process.argv[1]; const l = JSON.parse(fs.readFileSync(f, "utf8"));
  l.version = 2; fs.writeFileSync(f, JSON.stringify(l, null, 2));
' "$H/skills-lock.json"
out="$(bash "$H/.agents/skills/sassy-setup/scripts/detect.sh" --root "$H" --check 2>&1)"
if printf '%s' "$out" | grep -q 'drift:'; then
  fail "(h) a v2 lock with a v1 hash verifies" "$out"
elif ! printf '%s' "$out" | grep -q 'matched the other skills-lock hash era'; then
  fail "(h) a v2 lock with a v1 hash verifies" "no other-era note: $out"
else pass "(h) a v2 lock with a v1 hash verifies"; fi

# (i) an edited vendored skill is still drift: the fallback cannot hide it
I="$TMP/i"; mkproject "$I" "$CFG_OK"
printf '\nlocal edit\n' >> "$I/.agents/skills/sassy-commit/SKILL.md"
out="$(bash "$I/.agents/skills/sassy-setup/scripts/detect.sh" --root "$I" --check 2>&1)"
if printf '%s' "$out" | grep -q 'sassy-commit does not match the pin'; then
  pass "(i) an edited vendored skill is drift"
else fail "(i) an edited vendored skill is drift" "$out"; fi

# (j) both hash definitions still match the skills CLI. The current hash was
# captured from skills 1.8.1 (its own computeSkillFolderHash over this fixture)
# and the older one from the v1 collects: an LF SKILL.md, a CRLF file, a
# metadata.json and a __pycache__ the current definition must ignore, and a
# case pair (Z.md, a.md) that sorts one way by bytes and the other by locale.
J="$TMP/j"; mkdir -p "$J/nested" "$J/__pycache__"
printf -- '---\nname: golden\ndescription: fixture\n---\n' > "$J/SKILL.md"
printf 'a\r\nb\r\n' > "$J/notes.md"
printf '{"x":1}\n' > "$J/metadata.json"
printf 'Z\n' > "$J/Z.md"
printf 'a\n' > "$J/a.md"
printf 'caf\303\251\n' > "$J/nested/body.md"
printf 'junk' > "$J/__pycache__/junk.pyc"
read -r got_current got_legacy <<< "$(node "$LOCK" --hash "$J")"
want_current="9abae83494b9fbbe7ff3e54aee41fd4a02d275b03f94ea9f348298cd3f3e28b2"
want_legacy="9107e8238b7590124b459550e9f40ff43a59f68ef972b1c1505b7d4e1de27c6a"
if [[ "$got_current" == "$want_current" && "$got_legacy" == "$want_legacy" ]]; then
  pass "(j) hash definitions match the skills CLI"
else
  fail "(j) hash definitions match the skills CLI" "current $got_current (want $want_current)
legacy  $got_legacy (want $want_legacy)"
fi

# (k) goal hooks resolve per full folder name: the exact `<type>-<slug>` key wins,
# the rest falls back to "*" (an explicit [] is a value, and an absent entry
# inherits the "*" entry's args). A slug alone does not match.
CFG_GOAL='git:
  repo: origin
  base_map:
    "*": main
commit:
  branch: current
hooks:
  goal:
    "*":
      before_slice: [proj-goal-hook mode:auto]
      after_close: []
    feat-one-goal:
      before_slice: [proj-goal-hook]'
K="$TMP/k"; mkproject "$K" "$CFG_GOAL"
out="$(bash "$K/.agents/skills/sassy-setup/scripts/detect.sh" --root "$K" --check --goal feat-one-goal 2>&1)"
out2="$(bash "$K/.agents/skills/sassy-setup/scripts/detect.sh" --root "$K" --check --goal feat-other-goal 2>&1)"
out3="$(bash "$K/.agents/skills/sassy-setup/scripts/detect.sh" --root "$K" --check --goal one-goal 2>&1)"
if printf '%s\n' "$out" | grep -q "goal 'feat-one-goal' → before_slice: \[proj-goal-hook\]" \
   && printf '%s\n' "$out" | grep -q "goal 'feat-one-goal' → after_close: \[\]" \
   && ! printf '%s' "$out" | grep -q 'drift:' \
   && printf '%s\n' "$out2" | grep -q "goal 'feat-other-goal' → before_slice: \[proj-goal-hook mode:auto\]" \
   && printf '%s\n' "$out2" | grep -q "goal 'feat-other-goal' → after_close: \[\]" \
   && printf '%s\n' "$out3" | grep -q "goal 'one-goal' → before_slice: \[proj-goal-hook mode:auto\]"; then
  pass "(k) goal hooks resolve per full folder name with no drift"
else fail "(k) goal hooks resolve per full folder name with no drift" "$out
$out2
$out3"; fi

# Work hooks use branch precedence, reject points that never fire, and fail
# closed on a missing project skill.
CFG_WORK='git:
  repo: origin
  base_map:
    "*": main
hooks:
  work:
    "*":
      before_start: [proj-goal-hook mode:auto]
    feat/*:
      before_start: []
    feat/one:
      before_start: [proj-goal-hook exact]'
W="$TMP/work-hooks"; mkproject "$W" "$CFG_WORK"
wout="$(bash "$W/.agents/skills/sassy-setup/scripts/detect.sh" --root "$W" --check --head feat/one 2>&1)"
wout2="$(bash "$W/.agents/skills/sassy-setup/scripts/detect.sh" --root "$W" --check --head feat/example 2>&1)"
wout3="$(bash "$W/.agents/skills/sassy-setup/scripts/detect.sh" --root "$W" --check --head fix/example 2>&1)"
if printf '%s\n' "$wout" | grep -Fq "head 'feat/one' → before_start: [proj-goal-hook exact]" \
   && printf '%s\n' "$wout2" | grep -Fq "head 'feat/example' → before_start: []" \
   && printf '%s\n' "$wout3" | grep -Fq "head 'fix/example' → before_start: [proj-goal-hook mode:auto]" \
   && ! printf '%s\n%s\n%s\n' "$wout" "$wout2" "$wout3" | grep -q 'drift:'; then
  pass "work hooks resolve by exact head, family, then wildcard"
else fail "work hooks resolve by exact head, family, then wildcard" "$wout
$wout2
$wout3"; fi
WB="$TMP/work-hooks-bad"; mkproject "$WB" "$(printf '%s' "$CFG_WORK" | sed 's/before_start:/after_start:/g')"
wbad="$(bash "$WB/.agents/skills/sassy-setup/scripts/detect.sh" --root "$WB" --check 2>&1)"
if printf '%s' "$wbad" | grep -Fq "hooks.work point 'after_start' is not one of before_start"; then
  pass "unknown work hook point is drift"
else fail "unknown work hook point is drift" "$wbad"; fi
WM="$TMP/work-hooks-missing"; mkproject "$WM" "$(printf '%s' "$CFG_WORK" | sed 's/\[proj-goal-hook mode:auto\]/[missing-work-hook]/')"
wmiss="$(bash "$WM/.agents/skills/sassy-setup/scripts/detect.sh" --root "$WM" --check 2>&1)"
if printf '%s' "$wmiss" | grep -Fq "hooks.work.*.before_start: 'missing-work-hook' not found at .agents/skills/missing-work-hook/SKILL.md"; then
  pass "a missing work hook skill is drift"
else fail "a missing work hook skill is drift" "$wmiss"; fi

# A declared work hook survives --sync --write byte for byte, and the sync is
# otherwise complete enough that no template action remains. Without leaf_ok
# accepting hooks.work, the merge treated the entry as invalid and replaced it
# with the proposal's empty list.
CFG_WORK_SYNC='git:
  repo: origin
  base_map:
    "*": main
hooks:
  work:
    "*":
      before_start: [proj-goal-hook mode:auto]'
WS="$TMP/work-hooks-sync"; mkproject "$WS" "$CFG_WORK_SYNC"
bash "$WS/.agents/skills/sassy-setup/scripts/detect.sh" --root "$WS" --sync --write --no-agents >/dev/null 2>&1
wsout="$(bash "$WS/.agents/skills/sassy-setup/scripts/detect.sh" --root "$WS" --check 2>&1)"
if grep -Fqx '      before_start: [proj-goal-hook mode:auto]' "$WS/.sassywares/config.yaml" \
   && ! printf '%s' "$wsout" | grep -Fq 'action: template'; then
  pass "work hooks survive --sync --write with no template action"
else fail "work hooks survive --sync --write with no template action" "$(cat "$WS/.sassywares/config.yaml")
$wsout"; fi

# (l) a point name that is not one of hooks.goal's two points is drift
L="$TMP/l"; mkproject "$L" "$(printf '%s' "$CFG_GOAL" | sed 's/after_close: \[\]/after_check: [proj-goal-hook]/')"
out="$(bash "$L/.agents/skills/sassy-setup/scripts/detect.sh" --root "$L" --check 2>&1)"
if printf '%s' "$out" | grep -q "hooks.goal point 'after_check' is not one of before_slice|after_close"; then
  pass "(l) a bogus goal point is drift"
else fail "(l) a bogus goal point is drift" "$out"; fi

# (m) a goal hook naming a suite skill is drift, exactly like hooks.pr
M="$TMP/m"; mkproject "$M" "$(printf '%s' "$CFG_GOAL" | sed 's/proj-goal-hook/sassy-commit/')"
out="$(bash "$M/.agents/skills/sassy-setup/scripts/detect.sh" --root "$M" --check 2>&1)"
if printf '%s' "$out" | grep -q "'sassy-commit' is one of our skills"; then
  pass "(m) a suite skill as a goal hook is drift"
else fail "(m) a suite skill as a goal hook is drift" "$out"; fi

# (n) the installed worktree set is proven byte for byte against the shipped
# folder: an edited script is drift naming that file, and restoring the shipped
# copy is clean again. The expected hash is the shipped asset folder's — setup
# installs by copying it, so there is no separate state file to fall out of sync.
CFG_WT='git:
  repo: origin
  base_map:
    "*": main
commit:
  branch: new
worktrees:
  enabled: true'
mkworktree() { # mkworktree <dir> <config>
  mkproject "$1" "$2"
  mkdir -p "$1/.sassywares/worktree"
  cp -R "$REPO/skills/sassy-setup/assets/worktree/." "$1/.sassywares/worktree/"
  chmod +x "$1"/.sassywares/worktree/*
}
N="$TMP/n"; mkworktree "$N" "$CFG_WT"
printf '\n# local edit\n' >> "$N/.sassywares/worktree/create"
out="$(bash "$N/.agents/skills/sassy-setup/scripts/detect.sh" --root "$N" --check 2>&1)"
if printf '%s' "$out" | grep -q 'drift: .sassywares/worktree/create differs from the shipped copy' \
   && printf '%s' "$out" | grep -q 'drift: .sassywares/worktree hash '; then
  pass "(n) an edited installed worktree file is drift, named"
else fail "(n) an edited installed worktree file is drift, named" "$out"; fi
cp "$REPO/skills/sassy-setup/assets/worktree/create" "$N/.sassywares/worktree/create"
chmod +x "$N/.sassywares/worktree/create"
out="$(bash "$N/.agents/skills/sassy-setup/scripts/detect.sh" --root "$N" --check 2>&1)"
if printf '%s' "$out" | grep -q 'config matches the tree'; then
  pass "(n2) restoring the shipped copy is clean again"
else fail "(n2) restoring the shipped copy is clean again" "$out"; fi

# (o) worktrees.ports is removed: one drift line carrying the line to delete,
# and a leftover key never cascades into a second unknown-key finding.
O="$TMP/o"; mkworktree "$O" "$(printf '%s\n  ports: 3000-3099' "$CFG_WT")"
out="$(bash "$O/.agents/skills/sassy-setup/scripts/detect.sh" --root "$O" --check 2>&1)"
if printf '%s' "$out" | grep -q "drift: worktrees.ports is gone — delete the 'ports:' line under worktrees in .sassywares/config.yaml" \
   && ! printf '%s' "$out" | grep -q "unknown key 'worktrees.ports'"; then
  pass "(o) worktrees.ports is reported removed with its fix line"
else fail "(o) worktrees.ports is reported removed with its fix line" "$out"; fi

# (o2) worktrees.prune is a boolean the check reads, not an unknown
# key: true is noted and clean, an invalid value is drift naming the key.
O2="$TMP/o2"; mkworktree "$O2" "$(printf '%s\n  prune: true' "$CFG_WT")"
out="$(bash "$O2/.agents/skills/sassy-setup/scripts/detect.sh" --root "$O2" --check 2>&1)"; rc=$?
if [[ "$rc" -eq 0 ]] \
   && printf '%s' "$out" | grep -q 'worktrees.prune: true' \
   && ! printf '%s' "$out" | grep -q 'drift:'; then
  pass "(o2) prune: true is a valid, noted value"
else fail "(o2) prune: true is a valid, noted value" "exit $rc
$out"; fi

O3="$TMP/o3"; mkworktree "$O3" "$(printf '%s\n  prune: maybe' "$CFG_WT")"
out="$(bash "$O3/.agents/skills/sassy-setup/scripts/detect.sh" --root "$O3" --check 2>&1)"; rc=$?
if [[ "$rc" -ne 0 ]] \
   && printf '%s' "$out" | grep -q "drift: worktrees.prune 'maybe' must be true|false" \
   && ! printf '%s' "$out" | grep -q "unknown key 'worktrees.prune'"; then
  pass "(o3) prune: maybe is drift naming the key"
else fail "(o3) prune: maybe is drift naming the key" "exit $rc
$out"; fi

# (o4) the key is meaningless without a checkout: enabled false gets one note,
# not drift, because the value is legal and the combination is a prompt.
O4="$TMP/o4"; mkproject "$O4" "$(printf '%s\n  prune: true' "$(printf '%s' "$CFG_WT" | sed 's/enabled: true/enabled: false/')")"
out="$(bash "$O4/.agents/skills/sassy-setup/scripts/detect.sh" --root "$O4" --check 2>&1)"; rc=$?
if [[ "$rc" -eq 0 ]] \
   && printf '%s' "$out" | grep -q 'prune with worktrees.enabled: false' \
   && ! printf '%s' "$out" | grep -q 'drift:'; then
  pass "(o4) prune without an enabled switch is one note"
else fail "(o4) prune without an enabled switch is one note" "exit $rc
$out"; fi

# (p) the identify substitution: a named-scripts manifest with only some of the
# four aliases gets one optional note, never drift, (q) a project without
# the sassy-overview skill says the aliases went unchecked instead of guessing,
# and (r) a Deno workspace repo names its own manifest rather than going silent.
CFG_WS='git:
  repo: workspace
  remote: origin
  mirror_branch: main
repos:
  fe: main'
mkworkspace() { # mkworkspace <dir> <config>
  mkproject "$1" "$2"
  # A workspace root is not a repo; one nested repo makes the topology real.
  rm -rf "$1/.git"
  mkdir -p "$1/fe"
  git -C "$1/fe" init -q 2>/dev/null
  mkdir -p "$1/.sassywares/workspace"
  cp -R "$REPO/skills/sassy-setup/assets/workspace/." "$1/.sassywares/workspace/"
  cp "$REPO/skills/sassy-setup/assets/snapshot" "$1/.sassywares/workspace/snapshot"
  chmod +x "$1"/.sassywares/workspace/*
  printf '{\n  "name": "fixture",\n  "scripts": {\n    "workspace:branches": "bash .sassywares/workspace/branches",\n    "workspace:pull": "bash .sassywares/workspace/pull"\n  }\n}\n' > "$1/package.json"
}
P="$TMP/p"; mkworkspace "$P" "$CFG_WS"
out="$(bash "$P/.agents/skills/sassy-setup/scripts/detect.sh" --root "$P" --check 2>&1)"
if printf '%s' "$out" | grep -q 'aliases: workspace:checkout-bases, workspace:snapshot not wired in package.json (optional — the scripts run by path)' \
   && ! printf '%s' "$out" | grep -q 'drift:'; then
  pass "(p) partial workspace aliases are one optional note, not drift"
else fail "(p) partial workspace aliases are one optional note, not drift" "$out"; fi

Q="$TMP/q"; mkworkspace "$Q" "$CFG_WS"
rm -rf "$Q/.agents/skills/sassy-overview"
node -e '
  const fs = require("fs"); const f = process.argv[1]; const l = JSON.parse(fs.readFileSync(f, "utf8"));
  delete l.skills["sassy-overview"]; fs.writeFileSync(f, JSON.stringify(l, null, 2));
' "$Q/skills-lock.json"
out="$(bash "$Q/.agents/skills/sassy-setup/scripts/detect.sh" --root "$Q" --check 2>&1)"; rc=$?
if [[ "$rc" -eq 0 ]] \
   && printf '%s' "$out" | grep -q 'sassy-overview is not installed — workspace aliases unchecked' \
   && ! printf '%s' "$out" | grep -q 'drift:'; then
  pass "(q) no sassy-overview means the aliases go unchecked, exit 0"
else fail "(q) no sassy-overview means the aliases go unchecked, exit 0" "exit $rc
$out"; fi

# (r) identify names deno.json as the manifest for a Deno stack, so a Deno
# workspace repo gets the alias note instead of silence.
R="$TMP/r"; mkworkspace "$R" "$CFG_WS"
rm -f "$R/package.json"
printf '{\n  "tasks": {\n    "workspace:branches": "bash .sassywares/workspace/branches"\n  }\n}\n' > "$R/deno.json"
out="$(bash "$R/.agents/skills/sassy-setup/scripts/detect.sh" --root "$R" --check 2>&1)"; rc=$?
if [[ "$rc" -eq 0 ]] \
   && printf '%s' "$out" | grep -q 'aliases: workspace:pull, workspace:checkout-bases, workspace:snapshot not wired in deno.json (optional — the scripts run by path)' \
   && ! printf '%s' "$out" | grep -q 'drift:'; then
  pass "(r) a Deno workspace repo gets the alias note for deno.json"
else fail "(r) a Deno workspace repo gets the alias note for deno.json" "exit $rc
$out"; fi

# (s) --sync takes a whole missing block from the template, comments included:
# the check reports it before and is silent after the write.
CFG_SYNC='git:
  repo: origin
  base_map:
    "*": staging           # confirmed: staging is the integration branch
commit:
  branch: current            # confirmed: main is the only release line
hooks:
  pr:
    "*":
      before_create: [tap2-version]
  push:
    "*":
      after_push: [sassy-tmp-release]'
mksync() { # mksync <dir> <config>
  mkproject "$1" "$2"
  # A merged template configures dogfood, and its reports folder must be
  # gitignored: without the line the check would report the sync as new drift.
  printf '.sassywares/dogfood/reports/\n' > "$1/.gitignore"
}
S="$TMP/s"; mksync "$S" "$CFG_SYNC"
out="$(bash "$S/.agents/skills/sassy-setup/scripts/detect.sh" --root "$S" --check 2>&1)"
before_ok=0
printf '%s' "$out" | grep -q 'action: template — --sync --write would add' && before_ok=1
bash "$S/.agents/skills/sassy-setup/scripts/detect.sh" --root "$S" --sync --write >/dev/null 2>&1
out="$(bash "$S/.agents/skills/sassy-setup/scripts/detect.sh" --root "$S" --check 2>&1)"; rc=$?
if [[ "$before_ok" -eq 1 ]] \
   && grep -qxF 'worktrees:' "$S/.sassywares/config.yaml" \
   && grep -qxF 'dogfood:' "$S/.sassywares/config.yaml" \
   && grep -qxF '# --- Worktrees ------------------------------------------------------------' "$S/.sassywares/config.yaml" \
   && grep -qxF '  dir: ~/.sassywares/worktrees    # parent of the per-repo folder; ~ is allowed' "$S/.sassywares/config.yaml" \
   && grep -qE '^  prune: false' "$S/.sassywares/config.yaml" \
   && [[ "$rc" -eq 0 ]] && ! printf '%s' "$out" | grep -q 'action: template' \
   && ! printf '%s' "$out" | grep -q 'drift:'; then
  pass "(s) a missing block is added with its comments, and the note clears"
else fail "(s) a missing block is added with its comments, and the note clears" "before_ok=$before_ok rc=$rc
$out"; fi

# (t) a valid non-default value and its trailing comment survive byte for byte.
T="$TMP/t"; mksync "$T" "$CFG_SYNC"
bash "$T/.agents/skills/sassy-setup/scripts/detect.sh" --root "$T" --sync --write >/dev/null 2>&1
if grep -qxF '    "*": staging           # confirmed: staging is the integration branch' "$T/.sassywares/config.yaml" \
   && grep -qxF '  branch: current            # confirmed: main is the only release line' "$T/.sassywares/config.yaml"; then
  pass "(t) a confirmed non-default value and its comment survive byte for byte"
else fail "(t) a confirmed non-default value and its comment survive byte for byte" "$(sed -n '1,40p' "$T/.sassywares/config.yaml")"; fi

# (t2) prune is in the sync's accepted leaf set: an explicit value
# and its same-line comment survive a merge that adds the rest of the block.
T3="$TMP/t3"; mksync "$T3" "$(printf '%s\nworktrees:\n  prune: true   # confirmed: remove after hooks' "$CFG_SYNC")"
bash "$T3/.agents/skills/sassy-setup/scripts/detect.sh" --root "$T3" --sync --write >/dev/null 2>&1
if grep -qxF '  prune: true   # confirmed: remove after hooks' "$T3/.sassywares/config.yaml" \
   && grep -qE '^  enabled: false' "$T3/.sassywares/config.yaml"; then
  pass "(t2) prune and its comment survive a sync byte for byte"
else fail "(t2) prune and its comment survive a sync byte for byte" "$(sed -n '1,70p' "$T3/.sassywares/config.yaml")"; fi

# (u) the second --sync is a no-op that says so and exits 0.
T2="$TMP/t2"; mksync "$T2" "$CFG_SYNC"
bash "$T2/.agents/skills/sassy-setup/scripts/detect.sh" --root "$T2" --sync --write >/dev/null 2>&1
sum_before="$(shasum "$T2/.sassywares/config.yaml")"
err="$(bash "$T2/.agents/skills/sassy-setup/scripts/detect.sh" --root "$T2" --sync --write 2>&1 >/dev/null)"; rc=$?
sum_after="$(shasum "$T2/.sassywares/config.yaml")"
if [[ "$rc" -eq 0 && "$sum_before" == "$sum_after" ]] \
   && printf '%s' "$err" | grep -q 'is already current'; then
  pass "(u) a second --sync changes nothing and says already current"
else fail "(u) a second --sync changes nothing and says already current" "rc=$rc
$err"; fi

# (v) a malformed value is not "accepted": it comes from the proposal, comment
# and all, exactly as --check judges it.
V="$TMP/v"; mksync "$V" "$(printf '%s' "$CFG_SYNC" \
  | sed 's/branch: current            # confirmed: main is the only release line/branch: mainline   # wishful thinking/')"
bash "$V/.agents/skills/sassy-setup/scripts/detect.sh" --root "$V" --sync --write >/dev/null 2>&1
if grep -qxE '  branch: new +# current \| new' "$V/.sassywares/config.yaml" \
   && ! grep -q 'mainline' "$V/.sassywares/config.yaml"; then
  pass "(v) a malformed value is replaced by the proposal's"
else fail "(v) a malformed value is replaced by the proposal's" "$(sed -n '1,60p' "$V/.sassywares/config.yaml")"; fi

# (w) --sync without --write is a dry run: it prints the merged file and leaves
# the config untouched.
W="$TMP/w"; mksync "$W" "$CFG_SYNC"
sum_before="$(shasum "$W/.sassywares/config.yaml")"
out="$(bash "$W/.agents/skills/sassy-setup/scripts/detect.sh" --root "$W" --sync 2>/dev/null)"; rc=$?
sum_after="$(shasum "$W/.sassywares/config.yaml")"
if [[ "$rc" -eq 0 && "$sum_before" == "$sum_after" ]] \
   && printf '%s\n' "$out" | grep -qxF 'worktrees:'; then
  pass "(w) --sync without --write writes nothing"
else fail "(w) --sync without --write writes nothing" "rc=$rc"; fi

# (x) the check's template note: a passing check names the sync that closes it.
X="$TMP/x"; mksync "$X" "$CFG_SYNC"
out="$(bash "$X/.agents/skills/sassy-setup/scripts/detect.sh" --root "$X" --check 2>&1)"; rc=$?
if [[ "$rc" -eq 0 ]] \
   && printf '%s' "$out" | grep -q 'action: template — --sync --write would add' \
   && printf '%s' "$out" | grep -q -- '--sync --write' \
   && ! printf '%s' "$out" | grep -q 'drift:' \
   && printf '%s' "$out" | grep -q 'config matches the tree'; then
  pass "(x) a check reports template drift as a note, exit 0"
else fail "(x) a check reports template drift as a note, exit 0" "rc=$rc
$out"; fi

# (y) the concepts default is docs/concepts.md, in the proposal and in
# knowledge.read; (z) a legacy root CONCEPTS.md is the glossary when the config
# is silent, and naming it explicitly passes --check.
CFG_BARE='git:
  repo: origin
  base_map:
    "*": main
commit:
  branch: current'

mkbare() { # mkbare <dir>
  mkdir -p "$1/.sassywares"
  git -C "$1" init -q 2>/dev/null
  git -C "$1" remote add origin https://example.invalid/x.git 2>/dev/null
}
Y="$TMP/y"; mkbare "$Y"
out="$(bash "$REPO/skills/sassy-setup/scripts/detect.sh" --root "$Y" 2>&1)"
if printf '%s\n' "$out" | grep -q 'concepts: docs/concepts.md' \
   && printf '%s\n' "$out" | grep -q 'read: \[docs/solutions, docs/concepts.md\]'; then
  pass "(y) an empty project proposes docs/concepts.md"
else fail "(y) an empty project proposes docs/concepts.md" "$out"; fi

Z="$TMP/z"; mkbare "$Z"; printf '# Concepts\n' > "$Z/CONCEPTS.md"
out="$(bash "$REPO/skills/sassy-setup/scripts/detect.sh" --root "$Z" 2>&1)"
printf '%s\nartifacts:\n  concepts: CONCEPTS.md\n' "$CFG_BARE" > "$Z/.sassywares/config.yaml"
out2="$(bash "$REPO/skills/sassy-setup/scripts/detect.sh" --root "$Z" --check 2>&1)"; rc=$?
if printf '%s\n' "$out" | grep -q 'concepts: CONCEPTS.md' \
   && ! printf '%s\n' "$out" | grep -q 'concepts: docs/concepts.md' \
   && [[ "$rc" -eq 0 ]] && ! printf '%s' "$out2" | grep -q 'drift:'; then
  pass "(z) a legacy root CONCEPTS.md is the glossary, and the config naming it passes"
else fail "(z) a legacy root CONCEPTS.md is the glossary, and the config naming it passes" "rc=$rc
$out
---
$out2"; fi

# (aa) a fresh run proposes artifacts.strategy at docs/strategy.md; (ab) --check
# accepts the default even though the file does not exist yet, and fails an
# absolute or escaping path the same way it fails any other artifact.
AA="$TMP/aa"; mkbare "$AA"
out="$(bash "$REPO/skills/sassy-setup/scripts/detect.sh" --root "$AA" 2>&1)"
if printf '%s\n' "$out" | grep -q 'strategy: docs/strategy.md'; then
  pass "(aa) an empty project proposes docs/strategy.md"
else fail "(aa) an empty project proposes docs/strategy.md" "$out"; fi

AB="$TMP/ab"; mkbare "$AB"
printf '%s\nartifacts:\n  strategy: docs/strategy.md\n' "$CFG_BARE" > "$AB/.sassywares/config.yaml"
out="$(bash "$REPO/skills/sassy-setup/scripts/detect.sh" --root "$AB" --check 2>&1)"; rc=$?
if [[ "$rc" -eq 0 ]] && ! printf '%s' "$out" | grep -q 'drift:' \
   && printf '%s' "$out" | grep -q 'artifacts.strategy: docs/strategy.md (created on first write)'; then
  pass "(ab) docs/strategy.md passes, and the missing file is not drift"
else fail "(ab) docs/strategy.md passes, and the missing file is not drift" "rc=$rc
$out"; fi

for bad_path in '../strategy.md' '/tmp/strategy.md'; do
  printf '%s\nartifacts:\n  strategy: %s\n' "$CFG_BARE" "$bad_path" > "$AB/.sassywares/config.yaml"
  out="$(bash "$REPO/skills/sassy-setup/scripts/detect.sh" --root "$AB" --check 2>&1)"; rc=$?
  if [[ "$rc" -ne 0 ]] && printf '%s' "$out" | grep -q 'drift:' \
     && ! printf '%s' "$out" | grep -q 'config matches the tree'; then
    pass "(ab) artifacts.strategy '$bad_path' is drift"
  else fail "(ab) artifacts.strategy '$bad_path' is drift" "rc=$rc
$out"; fi
done

# (ac) a missing module exits 2 naming it: the load guard must not let a
# half-copied skill run. (ad) a module truncated to valid syntax but defining no
# functions exits 2 the same way, on the `declare -F` guard, instead of running
# on into `mode_check`, which would die there on `merged_config` and exit 127.
# The discriminator for both is the exit code; only (ad) also checks stdout.
# Two copies, so each damage stands on its own.
AC="$TMP/ac"; mkproject "$AC" "$CFG_OK"
rm "$AC/.agents/skills/sassy-setup/scripts/lib/check.sh"
out="$(bash "$AC/.agents/skills/sassy-setup/scripts/detect.sh" --root "$AC" --check 2>"$TMP/ac.err")"; rc=$?
err="$(cat "$TMP/ac.err")"
if [[ "$rc" -eq 2 ]] && printf '%s' "$err" | grep -q 'lib/check.sh' \
   && ! printf '%s' "$out" | grep -q 'config matches the tree'; then
  pass "(ac) a missing module exits 2 naming it"
else fail "(ac) a missing module exits 2 naming it" "rc=$rc
$err
$out"; fi

AD="$TMP/ad"; mkproject "$AD" "$CFG_OK"
printf '# truncated for the load guard\n' > "$AD/.agents/skills/sassy-setup/scripts/lib/agents-md.sh"
out="$(bash "$AD/.agents/skills/sassy-setup/scripts/detect.sh" --root "$AD" --check 2>"$TMP/ad.err")"; rc=$?
err="$(cat "$TMP/ad.err")"
if [[ "$rc" -eq 2 ]] && printf '%s' "$err" | grep -q 'lib/agents-md.sh' \
   && ! printf '%s' "$out" | grep -q 'config matches the tree'; then
  pass "(ad) a truncated module exits 2 naming it, with no false pass"
else fail "(ad) a truncated module exits 2 naming it, with no false pass" "rc=$rc
$err
$out"; fi

# (ae–aq) the recipe's **Capture:** lint: absent is legal, a surface passes, a
# product name anywhere is drift, a generic tool word is drift only when it is
# the whole value, placeholders and a reasonless `none` are drift, and a line
# under a `### ` subsection or inside a heading never hides another finding.
CFG_DG='git:
  repo: origin
  base_map:
    "*": main
commit:
  branch: current
dogfood:
  enabled: true
  recipe: docs/dogfood.md'
mkdog() { # mkdog <dir>
  mkproject "$1" "$CFG_DG"
  mkdir -p "$1/docs"
}
# One body for every fixture recipe: the sections, their Expectations, and the
# verdict step. The map and the single recipe write the same procedure.
DOGFOOD_STEPS='## catalog — a search returns products

1. **Do** `true`
   **Expect** exit 0

**Prove it:** step 1'
writedog() { # writedog <dir> <capture-line-or-empty>
  local p="$1" cap="$2"
  mkdir -p "$p/docs"
  {
    printf '# Dogfood — fixture\n\n'
    [[ -n "$cap" ]] && printf '%s\n\n' "$cap"
    printf '%s\n' "$DOGFOOD_STEPS"
  } > "$p/docs/dogfood.md"
}
DG_OUT=""; DG_RC=0
dgcheck() { # dgcheck <name> <dir> <clean|drift> [needle] [absent] — sets DG_OUT/DG_RC
  local name="$1" p="$2" mode="$3" needle="${4:-}" absent="${5:-}"
  DG_OUT="$(bash "$p/.agents/skills/sassy-setup/scripts/detect.sh" --root "$p" --check 2>&1)"; DG_RC=$?
  if [[ "$mode" == clean ]]; then
    if [[ "$DG_RC" -eq 0 ]] && ! printf '%s' "$DG_OUT" | grep -q 'drift:' \
       && { [[ -z "$needle" ]] || printf '%s' "$DG_OUT" | grep -q "$needle"; } \
       && { [[ -z "$absent" ]] || ! printf '%s' "$DG_OUT" | grep -q "$absent"; }; then
      pass "$name"
    else fail "$name" "rc=$DG_RC
$DG_OUT"; fi
  else
    if [[ "$DG_RC" -ne 0 ]] && printf '%s' "$DG_OUT" | grep -q "$needle"; then pass "$name"; else fail "$name" "rc=$DG_RC
$DG_OUT"; fi
  fi
}
AE="$TMP/ae"; mkdog "$AE"; writedog "$AE" ""
dgcheck "(ae) an absent **Capture:** line is legal" "$AE" clean
AF="$TMP/af"; mkdog "$AF"; writedog "$AF" '**Capture:** the catalog page'
dgcheck "(af) a surface value passes" "$AF" clean
AG="$TMP/ag"; mkdog "$AG"; writedog "$AG" '**Capture:** a Playwright screenshot'
dgcheck "(ag) a product name is drift naming it" "$AG" drift 'names a tool ("playwright")'
AH="$TMP/ah"; mkdog "$AH"; writedog "$AH" '**Capture:** the browser'
dgcheck "(ah) a bare generic tool word is drift" "$AH" drift 'names a tool ("browser")'
AI="$TMP/ai"; mkdog "$AI"; writedog "$AI" '**Capture:** none'
dgcheck "(ai) none without a reason is drift" "$AI" drift 'none needs a reason'
AJ="$TMP/aj"; mkdog "$AJ"; writedog "$AJ" '**Capture:** none — no display in this environment'
dgcheck "(aj) none with a reason passes" "$AJ" clean
AK="$TMP/ak"; mkdog "$AK"
printf '# Dogfood — fixture\n\n## catalog **Capture:** the page\n\n1. **Do** `true`\n' > "$AK/docs/dogfood.md"
dgcheck "(ak) a heading carrying the token does not swallow the step's missing Expect" "$AK" drift 'has no \*\*Expect\*\*'
AL="$TMP/al"; mkdog "$AL"; writedog "$AL" '**Capture:** the browser tab strip settings page'
dgcheck "(al) a generic word inside a surface is not mistaken for a tool" "$AL" clean
AM="$TMP/am"; mkdog "$AM"; writedog "$AM" '**Capture:** the simulator screen'
dgcheck "(am) the simulator screen is a surface" "$AM" clean
AN="$TMP/an"; mkdog "$AN"
for ph in '—' '?' 'TBD'; do
  writedog "$AN" "**Capture:** $ph"
  dgcheck "(an) '$ph' names nothing and is drift" "$AN" drift 'names nothing'
done
AO="$TMP/ao"; mkdog "$AO"
printf '# Dogfood — fixture\n\n## catalog — a search returns products\n\n### details\n\n**Capture:** the catalog page\n\n1. **Do** `true`\n   **Expect** exit 0\n\n**Prove it:** step 1\n' > "$AO/docs/dogfood.md"
dgcheck "(ao) a capture line under a subsection is drift" "$AO" drift 'subsection is never read'
AP="$TMP/ap"; mkdog "$AP"
cp "$REPO/skills/sassy-setup/assets/dogfood-recipe.md" "$AP/docs/dogfood.md"
dgcheck "(ap) the shipped scaffold lints clean" "$AP" clean
AQ="$TMP/aq"; mkdog "$AQ"; writedog "$AQ" '  **Capture:** the browser'
dgcheck "(aq) a capture line with leading whitespace is still linted" "$AQ" drift 'names a tool ("browser")'

# (ar–au) Retention. `dogfood.keep` caps run history **per repo**, and an
# over-quota reports directory is a note naming the count with exit 0 — run
# history is not config drift and must never block a close-out, and a check that
# deleted would be a run without evidence. A keep of 0, a negative, or a
# non-integer is drift naming the key. The nested case is the shape P5 writes:
# `reports/<repo>/<run-id>/`, counted per bucket, told apart from a flat
# `reports/<run-id>/` by the run-id name alone.
mkkeep() { # mkkeep <dir> [keep-value]
  local p="$1"
  mkdog "$p"
  writedog "$p" ""
  [[ -n "${2:-}" ]] && printf '  keep: %s\n' "$2" >> "$p/.sassywares/config.yaml"
  return 0
}
mkruns() { # mkruns <dir> <bucket-prefix> <count>
  local p="$1" prefix="$2" n="$3" i d
  mkdir -p "$p/.sassywares/dogfood/reports/$prefix"
  for ((i = 1; i <= n; i++)); do
    d="$(printf '%s/.sassywares/dogfood/reports/%s202601%02d-1200%02d' "$p" "$prefix" "$i" "$i")"
    mkdir -p "$d/steps" "$d/artifacts"
  done
}
AR="$TMP/ar"; mkkeep "$AR" 10
mkruns "$AR" "" 11
# A mix of complete and empty run directories is counted honestly, not skipped:
# (ar) writes the one non-empty run; an empty directory is what a killed run
# leaves behind.
printf '# Dogfood run\n\n**status:** failed\n' > "$AR/.sassywares/dogfood/reports/20260101-120001/summary.md"
arout="$(bash "$AR/.agents/skills/sassy-setup/scripts/detect.sh" --root "$AR" --check 2>&1)"; arrc=$?
ardirs="$(ls -1 "$AR/.sassywares/dogfood/reports" | wc -l | tr -d ' ')"
if [[ "$arrc" -eq 0 ]] && printf '%s' "$arout" | grep -q 'dogfood.reports holds 11 runs' \
   && ! printf '%s' "$arout" | grep -q 'drift:' && [[ "$ardirs" -eq 11 ]]; then
  pass "(ar) an over-quota reports dir is one note naming the count, exit 0, nothing deleted"
else fail "(ar) an over-quota reports dir is one note naming the count, exit 0, nothing deleted" "rc=$arrc dirs=$ardirs
$arout"; fi
AS="$TMP/as"; mkkeep "$AS" 10; mkruns "$AS" "" 2
asout="$(bash "$AS/.agents/skills/sassy-setup/scripts/detect.sh" --root "$AS" --check 2>&1)"; asrc=$?
if [[ "$asrc" -eq 0 ]] && ! printf '%s' "$asout" | grep -q 'dogfood.reports holds' \
   && ! printf '%s' "$asout" | grep -q 'drift:'; then
  pass "(as) a reports dir within keep prints no retention note"
else fail "(as) a reports dir within keep prints no retention note" "rc=$asrc
$asout"; fi
AT="$TMP/at"; mkkeep "$AT" 10; mkruns "$AT" "fe/" 11; mkruns "$AT" "urs/" 2
atout="$(bash "$AT/.agents/skills/sassy-setup/scripts/detect.sh" --root "$AT" --check 2>&1)"; atrc=$?
if [[ "$atrc" -eq 0 ]] && printf '%s' "$atout" | grep -q "dogfood.reports/fe holds 11 runs" \
   && ! printf '%s' "$atout" | grep -q 'dogfood.reports/urs holds' \
   && ! printf '%s' "$atout" | grep -q 'drift:'; then
  pass "(at) a nested reports dir is counted per repo, so an under-quota repo is silent"
else fail "(at) a nested reports dir is counted per repo, so an under-quota repo is silent" "rc=$atrc
$atout"; fi
# (at2) A labelled run directory is one run, not invisible. Older releases wrote
# `<run-id>-<label>` (`20261204-215042-messages`); the count includes it, so a
# bucket of ten plain runs plus two labelled ones is over quota. Removing the
# optional label from is_run_id must make this case see only ten and go silent.
AT2="$TMP/at2"; mkkeep "$AT2" 10; mkruns "$AT2" "" 10
for at2label in 20260111-120011-messages 20260112-120012-od; do
  mkdir -p "$AT2/.sassywares/dogfood/reports/$at2label/steps" "$AT2/.sassywares/dogfood/reports/$at2label/artifacts"
done
at2out="$(bash "$AT2/.agents/skills/sassy-setup/scripts/detect.sh" --root "$AT2" --check 2>&1)"; at2rc=$?
if [[ "$at2rc" -eq 0 ]] && printf '%s' "$at2out" | grep -q 'dogfood.reports holds 12 runs' \
   && ! printf '%s' "$at2out" | grep -q 'drift:'; then
  pass "(at2) a labelled run directory is counted as one run"
else fail "(at2) a labelled run directory is counted as one run" "rc=$at2rc
$at2out"; fi
for badkeep in 0 -1 1.5 abc 010 0109; do
  AU="$TMP/au-${badkeep//[^a-z0-9]/x}"; mkkeep "$AU" "$badkeep"
  dgcheck "(au) keep '$badkeep' is drift naming the key" "$AU" drift 'dogfood.keep'
done
for goodkeep in 1 10; do
  AU="$TMP/au-${goodkeep}"; mkkeep "$AU" "$goodkeep"
  dgcheck "(au) keep '$goodkeep' is accepted" "$AU" clean
done
# Exactly at quota is not over quota: changing the `>` to `>=` must fail this.
AV="$TMP/av"; mkkeep "$AV" 10; mkruns "$AV" "" 10
avout="$(bash "$AV/.agents/skills/sassy-setup/scripts/detect.sh" --root "$AV" --check 2>&1)"; avrc=$?
if [[ "$avrc" -eq 0 ]] && ! printf '%s' "$avout" | grep -q 'dogfood.reports holds' \
   && ! printf '%s' "$avout" | grep -q 'drift:'; then
  pass "(av) exactly at quota prints no retention note"
else fail "(av) exactly at quota prints no retention note" "rc=$avrc
$avout"; fi
# No `keep:` key means 10, not 0: deleting the default must fail this.
AW="$TMP/aw"; mkkeep "$AW"; mkruns "$AW" "" 11
awout="$(bash "$AW/.agents/skills/sassy-setup/scripts/detect.sh" --root "$AW" --check 2>&1)"; awrc=$?
if [[ "$awrc" -eq 0 ]] && printf '%s' "$awout" | grep -q 'dogfood.reports holds 11 runs — more than dogfood.keep (10)' \
   && ! printf '%s' "$awout" | grep -q 'drift:'; then
  pass "(aw) an absent keep uses the default 10"
else fail "(aw) an absent keep uses the default 10" "rc=$awrc
$awout"; fi

# (ax–bf) A workspace declares one recipe per repo, keyed by `repos:`. The map
# is read only in `workspace` topology, a key outside `repos:` is a hard error,
# a repo left out of it is one note with exit 0, `false` is the entry that
# records a deliberate off, and the single `recipe:` key is a stop naming the
# split — the shape a workspace carried before this rule.
CFG_WS_DG='git:
  repo: workspace
  remote: origin
  mirror_branch: main
repos:
  fe: main
  urs: main
dogfood:
  enabled: true'
mkwsdg() { # mkwsdg <dir> <config>
  mkworkspace "$1" "$2"
  mkdir -p "$1/urs"
  git -C "$1/urs" init -q 2>/dev/null
}
writerecipe() { # writerecipe <dir> <path>
  mkdir -p "$(dirname "$1/$2")"
  printf '# Dogfood — fixture\n\n%s\n' "$DOGFOOD_STEPS" > "$1/$2"
}
wscfg() { # wscfg <dir> <recipes-block-body> — the map, indented four spaces
  mkwsdg "$1" "$CFG_WS_DG"
  printf '  recipes:\n%b\n' "$2" >> "$1/.sassywares/config.yaml"
}
wscfg_off() { # wscfg_off <dir> <recipes-block-body> — the same map, dogfood disabled
  mkwsdg "$1" "${CFG_WS_DG/enabled: true/enabled: false}"
  printf '  recipes:\n%b\n' "$2" >> "$1/.sassywares/config.yaml"
}
dgmap() { # dgmap <config> — the recipes: block exactly as written
  awk '/^  recipes:/{f=1; print; next} f && /^    /{print; next} f{exit}' "$1"
}
# (ax) the single combined recipe is a hard stop in workspace topology, and the
# finding names the split. It prints no command: a `cp` can target its own
# source (`recipe: docs/dogfood/fe.md`) or overwrite a file the user already
# finished, and an `rm` would delete the project's file. So the text is checked
# for both, and the combined file is checked to still be there.
AX="$TMP/ax"; mkwsdg "$AX" "$CFG_WS_DG"
printf '  recipe: docs/dogfood.md\n' >> "$AX/.sassywares/config.yaml"
writerecipe "$AX" docs/dogfood.md
axout="$(bash "$AX/.agents/skills/sassy-setup/scripts/detect.sh" --root "$AX" --check 2>&1)"; axrc=$?
if [[ "$axrc" -ne 0 ]] \
   && printf '%s' "$axout" | grep -q "drift: dogfood.recipe is 'docs/dogfood.md', one combined procedure" \
   && printf '%s' "$axout" | grep -q 'create one file per repo (fe, urs) under docs/dogfood/' \
   && printf '%s' "$axout" | grep -q 'no command here copies or deletes it' \
   && printf '%s' "$axout" | grep -q "replace 'recipe: docs/dogfood.md' with 'recipes:'" \
   && printf '%s' "$axout" | grep -q 'fe: docs/dogfood/fe.md, urs: docs/dogfood/urs.md' \
   && ! printf '%s' "$axout" | grep -q 'rm ' \
   && ! printf '%s' "$axout" | grep -qE '(^|[^-])cp ' \
   && [[ -f "$AX/docs/dogfood.md" ]] \
   && ! printf '%s' "$axout" | grep -q 'config matches the tree'; then
  pass "(ax) a workspace holding one combined recipe is drift naming the split, with no unsafe command"
else fail "(ax) a workspace holding one combined recipe is drift naming the split, with no unsafe command" "rc=$axrc file=$([[ -f "$AX/docs/dogfood.md" ]] && echo kept || echo deleted)
$axout"; fi
# (ax2) the same-path shape: the map's own value is the combined file, which is
# the case a printed `cp` could not survive. The text still names the split and
# the file is untouched.
AX2="$TMP/ax2"; mkwsdg "$AX2" "$CFG_WS_DG"
printf '  recipe: docs/dogfood/fe.md\n' >> "$AX2/.sassywares/config.yaml"
writerecipe "$AX2" docs/dogfood/fe.md
ax2out="$(bash "$AX2/.agents/skills/sassy-setup/scripts/detect.sh" --root "$AX2" --check 2>&1)"; ax2rc=$?
if [[ "$ax2rc" -ne 0 ]] \
   && printf '%s' "$ax2out" | grep -q "drift: dogfood.recipe is 'docs/dogfood/fe.md'" \
   && ! printf '%s' "$ax2out" | grep -q 'rm ' \
   && ! printf '%s' "$ax2out" | grep -qE '(^|[^-])cp ' \
   && [[ -f "$AX2/docs/dogfood/fe.md" ]]; then
  pass "(ax2) a same-path combined recipe is named, never copied onto itself or deleted"
else fail "(ax2) a same-path combined recipe is named, never copied onto itself or deleted" "rc=$ax2rc
$ax2out"; fi
# (ax3) no repos: the split still names the split and prints a placeholder, not
# a command built from an empty inventory.
AX3="$TMP/ax3"; mkworkspace "$AX3" 'git:
  repo: workspace
  remote: origin
  mirror_branch: main
dogfood:
  enabled: true'
printf '  recipe: docs/dogfood.md\n' >> "$AX3/.sassywares/config.yaml"
writerecipe "$AX3" docs/dogfood.md
ax3out="$(bash "$AX3/.agents/skills/sassy-setup/scripts/detect.sh" --root "$AX3" --check 2>&1)"; ax3rc=$?
if [[ "$ax3rc" -ne 0 ]] \
   && printf '%s' "$ax3out" | grep -q 'create one file per repo (<repo>) under docs/dogfood/' \
   && printf '%s' "$ax3out" | grep -q '<repo>: docs/dogfood/<repo>.md' \
   && ! printf '%s' "$ax3out" | grep -q 'rm ' \
   && ! printf '%s' "$ax3out" | grep -qE '(^|[^-])cp '; then
  pass "(ax3) an empty repos: prints the placeholder, no command"
else fail "(ax3) an empty repos: prints the placeholder, no command" "rc=$ax3rc
$ax3out"; fi
# (ax4) A workspace still holding the pre-P1 recipe at
# `.sassywares/dogfood/recipe.md`, with no `recipe:` key, is a split — not the
# single-file move a repo topology is told. The finding names the old file, the
# per-repo paths, and the `recipes:` map; the reader decides the sections; and
# no command copies, moves, or deletes a project-owned document. Enabled is
# drift, disabled is a note with exit 0, matching the existing gate.
AX4="$TMP/ax4"; mkwsdg "$AX4" "$CFG_WS_DG"
writerecipe "$AX4" .sassywares/dogfood/recipe.md
ax4out="$(bash "$AX4/.agents/skills/sassy-setup/scripts/detect.sh" --root "$AX4" --check 2>&1)"; ax4rc=$?
if [[ "$ax4rc" -ne 0 ]] \
   && printf '%s' "$ax4out" | grep -q "drift: dogfood.recipe is still '.sassywares/dogfood/recipe.md'" \
   && printf '%s' "$ax4out" | grep -q 'a workspace keeps one recipe per repo at docs/dogfood/<repo>.md' \
   && printf '%s' "$ax4out" | grep -q 'you decide which sections belong to which repo' \
   && printf '%s' "$ax4out" | grep -q 'fe: docs/dogfood/fe.md, urs: docs/dogfood/urs.md' \
   && ! printf '%s' "$ax4out" | grep -q 'git mv' \
   && ! printf '%s' "$ax4out" | grep -qE '(^|[^-])cp ' \
   && ! printf '%s' "$ax4out" | grep -q 'rm ' \
   && [[ -f "$AX4/.sassywares/dogfood/recipe.md" ]]; then
  pass "(ax4) a workspace's legacy recipe with dogfood enabled is drift naming the per-repo split, no command"
else fail "(ax4) a workspace's legacy recipe with dogfood enabled is drift naming the per-repo split, no command" "rc=$ax4rc file=$([[ -f "$AX4/.sassywares/dogfood/recipe.md" ]] && echo kept || echo deleted)
$ax4out"; fi
# (ax5) the same legacy file with dogfood disabled is an action and exits 0: it
# still names the split and says why nothing reads it yet, and it carries the
# split as its one closing — there is no accept label any more.
AX5="$TMP/ax5"; mkwsdg "$AX5" "${CFG_WS_DG/enabled: true/enabled: false}"
writerecipe "$AX5" .sassywares/dogfood/recipe.md
ax5out="$(bash "$AX5/.agents/skills/sassy-setup/scripts/detect.sh" --root "$AX5" --check 2>&1)"; ax5rc=$?
if [[ "$ax5rc" -eq 0 ]] \
   && ! printf '%s' "$ax5out" | grep -q 'drift:' \
   && printf '%s' "$ax5out" | grep -q "action: dogfood.recipe path — dogfood.recipe is at the old path '.sassywares/dogfood/recipe.md'" \
   && printf '%s' "$ax5out" | grep -q 'a workspace keeps one recipe per repo at docs/dogfood/<repo>.md' \
   && printf '%s' "$ax5out" | grep -q 'dogfood.enabled is false, so nothing reads it; it is split before dogfood is turned on.' \
   && printf '%s' "$ax5out" | grep -q 'you decide which sections belong to which repo' \
   && ! printf '%s' "$ax5out" | grep -q 'accept: add' \
   && ! printf '%s' "$ax5out" | grep -q 'git mv' \
   && ! printf '%s' "$ax5out" | grep -qE '(^|[^-])cp ' \
   && ! printf '%s' "$ax5out" | grep -q 'rm ' \
   && [[ -f "$AX5/.sassywares/dogfood/recipe.md" ]]; then
  pass "(ax5) a workspace's legacy recipe with dogfood disabled is an action, exit 0, naming the split"
else fail "(ax5) a workspace's legacy recipe with dogfood disabled is an action, exit 0, naming the split" "rc=$ax5rc file=$([[ -f "$AX5/.sassywares/dogfood/recipe.md" ]] && echo kept || echo deleted)
$ax5out"; fi
# (ax6) the third legacy state: the `recipes:` map is already declared, dogfood is
# on, and the old file is still on disk — a workspace mid-migration. That is a note
# with exit 0, not the ax4 stop: a stop could only be cleared by deleting a
# project-owned file the message says to keep, so a close-out would be impossible
# until the migration finished. The leftover is asserted to be the one thing not
# linted — its section has no **Prove it:**, so it would drift if it were — while
# the map's two entries are linted and clean.
AX6="$TMP/ax6"; wscfg "$AX6" '    fe: docs/dogfood/fe.md\n    urs: docs/dogfood/urs.md'
writerecipe "$AX6" docs/dogfood/fe.md; writerecipe "$AX6" docs/dogfood/urs.md
mkdir -p "$AX6/.sassywares/dogfood"
printf '# Dogfood — legacy\n\n## checkout — an order is placed\n\n1. **Do** `true`\n   **Expect** exit 0\n' > "$AX6/.sassywares/dogfood/recipe.md"
ax6out="$(bash "$AX6/.agents/skills/sassy-setup/scripts/detect.sh" --root "$AX6" --check 2>&1)"; ax6rc=$?
if [[ "$ax6rc" -eq 0 ]] \
   && ! printf '%s' "$ax6out" | grep -q 'drift:' \
   && printf '%s' "$ax6out" | grep -q "dogfood.recipe is still '.sassywares/dogfood/recipe.md' beside the 'recipes:' map — the split may not be finished" \
   && printf '%s' "$ax6out" | grep -q 'Keep it until every section is distributed, then delete it yourself' \
   && printf '%s' "$ax6out" | grep -q 'it is no longer the recipe, and nothing here reads or deletes it' \
   && printf '%s' "$ax6out" | grep -q 'dogfood.recipes.fe: docs/dogfood/fe.md' \
   && printf '%s' "$ax6out" | grep -q 'dogfood.recipes.urs: docs/dogfood/urs.md' \
   && ! printf '%s' "$ax6out" | grep -q 'has no \*\*Prove it:\*\* line' \
   && [[ -f "$AX6/.sassywares/dogfood/recipe.md" ]]; then
  pass "(ax6) a leftover legacy recipe beside a declared map is a note, exit 0, and is the one file not linted"
else fail "(ax6) a leftover legacy recipe beside a declared map is a note, exit 0, and is the one file not linted" "rc=$ax6rc file=$([[ -f "$AX6/.sassywares/dogfood/recipe.md" ]] && echo kept || echo deleted)
$ax6out"; fi
# (ay) a complete map whose files exist is clean: no drift, no missing-entry note.
AY="$TMP/ay"; wscfg "$AY" '    fe: docs/dogfood/fe.md\n    urs: docs/dogfood/urs.md'
writerecipe "$AY" docs/dogfood/fe.md; writerecipe "$AY" docs/dogfood/urs.md
dgcheck "(ay) a complete per-repo map checks clean" "$AY" clean
ayout="$(bash "$AY/.agents/skills/sassy-setup/scripts/detect.sh" --root "$AY" --check 2>&1)"
if ! printf '%s' "$ayout" | grep -q 'dogfood.recipes has no entry' \
   && ! printf '%s' "$ayout" | grep -q 'still exists beside'; then
  pass "(ay2) a complete map prints no missing-entry note and no leftover-file note"
else fail "(ay2) a complete map prints no missing-entry note and no leftover-file note" "$ayout"; fi
# (az) a key that is not in repos: names no repo, so it is a hard error.
AZ="$TMP/az"; wscfg "$AZ" '    fe: docs/dogfood/fe.md\n    urs: docs/dogfood/urs.md\n    ghost: docs/dogfood/ghost.md'
writerecipe "$AZ" docs/dogfood/fe.md; writerecipe "$AZ" docs/dogfood/urs.md; writerecipe "$AZ" docs/dogfood/ghost.md
dgcheck "(az) a recipes key outside repos is drift naming the key" "$AZ" drift "dogfood.recipes.ghost is not a repo"
# (ba) a repo in repos: but absent from the map is one note naming it, exit 0.
BA="$TMP/ba"; wscfg "$BA" '    fe: docs/dogfood/fe.md'
writerecipe "$BA" docs/dogfood/fe.md
baout="$(bash "$BA/.agents/skills/sassy-setup/scripts/detect.sh" --root "$BA" --check 2>&1)"; barc=$?
if [[ "$barc" -eq 0 ]] \
   && printf '%s' "$baout" | grep -q "dogfood.recipes has no entry for 'urs'" \
   && ! printf '%s' "$baout" | grep -q "no entry for 'fe'" \
   && ! printf '%s' "$baout" | grep -q 'drift:'; then
  pass "(ba) an unmapped repo is one note naming it, exit 0"
else fail "(ba) an unmapped repo is one note naming it, exit 0" "rc=$barc
$baout"; fi
# (bb) the same repo declared false is not named and is not drift: the entry
# records that the decision was made, which deleting it would erase.
BB="$TMP/bb"; wscfg "$BB" '    fe: docs/dogfood/fe.md\n    urs: false'
writerecipe "$BB" docs/dogfood/fe.md
bbout="$(bash "$BB/.agents/skills/sassy-setup/scripts/detect.sh" --root "$BB" --check 2>&1)"; bbrc=$?
if [[ "$bbrc" -eq 0 ]] \
   && printf '%s' "$bbout" | grep -q 'dogfood.recipes.urs: false (deliberately not dogfooded)' \
   && ! printf '%s' "$bbout" | grep -q 'dogfood.recipes has no entry' \
   && ! printf '%s' "$bbout" | grep -q 'drift:'; then
  pass "(bb) a repo declared false is silent and not drift"
else fail "(bb) a repo declared false is silent and not drift" "rc=$bbrc
$bbout"; fi
# (bc) a bad value is drift: absolute, escaping, a block where a path belongs,
# a list, and a bare on/off. A parsed but unusable map is exactly what a run
# would act on, so all of them fail.
for badrec in '    fe: /tmp/fe.md' '    fe: ../fe.md' '    fe:\n      path: docs/dogfood/fe.md' '    fe: [docs/dogfood/fe.md]' '    fe: on'; do
  BC="$TMP/bc-$(printf '%s' "$badrec" | shasum | cut -c1-8)"; wscfg "$BC" "$badrec
    urs: false"
  dgcheck "(bc) recipes '$badrec' is drift" "$BC" drift 'dogfood.recipes'
done
# (bd) --sync --write keeps a valid map byte-identical: the merge keeps what the
# check accepts, and a map the check accepts must never be rewritten.
BD="$TMP/bd"; wscfg "$BD" '    fe: docs/dogfood/fe.md\n    urs: false'
writerecipe "$BD" docs/dogfood/fe.md
map_before="$(dgmap "$BD/.sassywares/config.yaml")"
bash "$BD/.agents/skills/sassy-setup/scripts/detect.sh" --root "$BD" --sync --write >/dev/null 2>&1
map_after="$(dgmap "$BD/.sassywares/config.yaml")"
if [[ -n "$map_before" && "$map_before" == "$map_after" ]] \
   && printf '%s' "$map_after" | grep -qx '    fe: docs/dogfood/fe.md' \
   && printf '%s' "$map_after" | grep -qx '    urs: false'; then
  pass "(bd) --sync --write keeps a valid map byte-identical"
else fail "(bd) --sync --write keeps a valid map byte-identical" "before:
$map_before
after:
$map_after"; fi
# (be) the proposal never writes recipes: into a repo-topology project, and a
# stray recipes: key there is drift naming the topology — a dead block a reader
# would trust over the single recipe that applies.
BE="$TMP/be"; mkdog "$BE"; writedog "$BE" ''
beout="$(bash "$BE/.agents/skills/sassy-setup/scripts/detect.sh" --root "$BE" 2>&1)"
if ! printf '%s' "$beout" | grep -q 'recipes:' \
   && printf '%s' "$beout" | grep -q 'recipe: docs/dogfood.md'; then
  pass "(be) a repo-topology proposal emits no recipes: map"
else fail "(be) a repo-topology proposal emits no recipes: map" "$beout"; fi
printf '  recipes:\n    fe: docs/dogfood/fe.md\n' >> "$BE/.sassywares/config.yaml"
dgcheck "(be2) a repo-topology recipes key is drift naming the topology" "$BE" drift "dogfood.recipes is workspace-only — git.repo is 'origin'"

# (bf–bm) The map's values are held to their shape before `enabled` is consulted:
# an empty value, a list, an absolute or escaping path, the root, and on/off are
# drift whether dogfood runs or not, and so is a file that is not this repo's
# `docs/dogfood/<repo>.md`. Only a missing file is left to the first run while
# the block is off.
BF="$TMP/bf"; wscfg "$BF" '    fe: ""\n    urs: false'
dgcheck "(bf) an empty recipes value is drift naming the key" "$BF" drift "dogfood.recipes.fe '' must be a path or false, never empty"
for badoff in '    fe: ""' '    fe: [docs/dogfood/fe.md]' '    fe: /tmp/fe.md' '    fe: ~/fe.md' '    fe: .' '    fe: ..' '    fe: on'; do
  BG="$TMP/bg-$(printf '%s' "$badoff" | shasum | cut -c1-8)"; wscfg_off "$BG" "$badoff
    urs: false"
  dgcheck "(bg) recipes '$badoff' is drift even with dogfood disabled" "$BG" drift 'dogfood.recipes'
done
BH="$TMP/bh"; wscfg_off "$BH" '    fe: docs/dogfood/fe.md\n    urs: false'
bhout="$(bash "$BH/.agents/skills/sassy-setup/scripts/detect.sh" --root "$BH" --check 2>&1)"; bhrc=$?
if [[ "$bhrc" -eq 0 ]] && printf '%s' "$bhout" | grep -q 'dogfood.recipes.fe: docs/dogfood/fe.md (written by the first sassy-dogfood run)' \
   && ! printf '%s' "$bhout" | grep -q 'drift:'; then
  pass "(bh) a missing recipe file is only a note while dogfood is disabled"
else fail "(bh) a missing recipe file is only a note while dogfood is disabled" "rc=$bhrc
$bhout"; fi
# (bi) the name is part of the rule: `web.md` and another repo's file are drift
# naming the path the map requires.
for wrongname in web.md docs/dogfood/api.md; do
  BI="$TMP/bi-$(printf '%s' "$wrongname" | shasum | cut -c1-8)"; wscfg "$BI" "    fe: $wrongname\n    urs: false"
  writerecipe "$BI" "$wrongname"
  biout="$(bash "$BI/.agents/skills/sassy-setup/scripts/detect.sh" --root "$BI" --check 2>&1)"; birc=$?
  if [[ "$birc" -ne 0 ]] && printf '%s' "$biout" | grep -q "dogfood.recipes.fe '$wrongname' is not this repo's recipe" \
     && printf '%s' "$biout" | grep -q "docs/dogfood/fe.md"; then
    pass "(bi) recipes '$wrongname' is drift naming docs/dogfood/fe.md"
  else fail "(bi) recipes '$wrongname' is drift naming docs/dogfood/fe.md" "rc=$birc
$biout"; fi
done
# (bj) a nested block is one mistake and one finding: it marks the repo mapped,
# so the missing-entry note does not ask for the entry the user just wrote.
BJ="$TMP/bj"; wscfg "$BJ" '    fe:\n      path: docs/dogfood/fe.md\n    urs: false'
bjout="$(bash "$BJ/.agents/skills/sassy-setup/scripts/detect.sh" --root "$BJ" --check 2>&1)"; bjrc=$?
bjcount="$(printf '%s\n' "$bjout" | grep -c 'drift: dogfood.recipes.fe.path is a nested block')"
if [[ "$bjrc" -ne 0 && "$bjcount" -eq 1 ]] \
   && ! printf '%s' "$bjout" | grep -q "no entry for 'fe'"; then
  pass "(bj) a nested block is exactly one finding"
else fail "(bj) a nested block is exactly one finding" "rc=$bjrc count=$bjcount
$bjout"; fi
# (bk) a leftover docs/dogfood.md beside the map is one note, exit 0: the split
# may not be finished and the reader decides. The check never deletes it.
BK="$TMP/bk"; wscfg "$BK" '    fe: docs/dogfood/fe.md\n    urs: false'
writerecipe "$BK" docs/dogfood/fe.md; writerecipe "$BK" docs/dogfood.md
bkout="$(bash "$BK/.agents/skills/sassy-setup/scripts/detect.sh" --root "$BK" --check 2>&1)"; bkrc=$?
if [[ "$bkrc" -eq 0 ]] \
   && printf '%s' "$bkout" | grep -q "docs/dogfood.md still exists beside the 'recipes:' map" \
   && ! printf '%s' "$bkout" | grep -q 'drift:' \
   && [[ -f "$BK/docs/dogfood.md" ]]; then
  pass "(bk) a leftover docs/dogfood.md beside the map is one note, exit 0"
else fail "(bk) a leftover docs/dogfood.md beside the map is one note, exit 0" "rc=$bkrc
$bkout"; fi
# (bl) a workspace whose nested repos are not cloned (no .git) is still a
# workspace by its config: the stop is keyed on git.repo, so a combined recipe
# is drift there too rather than silently passing.
BL="$TMP/bl"; mkwsdg "$BL" "$CFG_WS_DG"
printf '  recipe: docs/dogfood.md\n' >> "$BL/.sassywares/config.yaml"
writerecipe "$BL" docs/dogfood.md
rm -rf "$BL/fe/.git" "$BL/urs/.git"
dgcheck "(bl) a configured workspace with no cloned repos still stops a combined recipe" "$BL" drift "one combined procedure"
# (bm) the proposed map comes from repos: when the config has one, never from a
# disk folder the config does not list; without repos:, the disk is the fallback.
BM="$TMP/bm"; mkwsdg "$BM" "$CFG_WS_DG"
mkdir -p "$BM/extra"; git -C "$BM/extra" init -q 2>/dev/null
bmout="$(bash "$BM/.agents/skills/sassy-setup/scripts/detect.sh" --root "$BM" 2>&1)"
if printf '%s' "$bmout" | grep -q '#   fe: docs/dogfood/fe.md' \
   && printf '%s' "$bmout" | grep -q '#   urs: docs/dogfood/urs.md' \
   && ! printf '%s' "$bmout" | grep -q '#   extra:'; then
  pass "(bm) the proposed recipes map is keyed by repos:, not by disk folders"
else fail "(bm) the proposed recipes map is keyed by repos:, not by disk folders" "$bmout"; fi
BN="$TMP/bn"; mkworkspace "$BN" 'git:
  repo: workspace
  remote: origin
  mirror_branch: main'
bnout="$(bash "$BN/.agents/skills/sassy-setup/scripts/detect.sh" --root "$BN" 2>&1)"
if printf '%s' "$bnout" | grep -q '#   fe: docs/dogfood/fe.md'; then
  pass "(bn) without repos:, the proposal falls back to the disk folders"
else fail "(bn) without repos:, the proposal falls back to the disk folders" "$bnout"; fi

# (bo-bs) A workspace run files per repo, so retention is counted in the shape a
# run writes — `reports/<repo>/<run-id>/` — and per bucket: one repo's count never
# decides another's. A bucket at the cap is silent, and a repo that is not
# dogfooded (`false` or unmapped) is not counted at all, because no run will ever
# prune it and a note there would be permanent noise with nothing to act on.
BO="$TMP/bo"; wscfg "$BO" '    fe: docs/dogfood/fe.md\n    urs: docs/dogfood/urs.md'
writerecipe "$BO" docs/dogfood/fe.md; writerecipe "$BO" docs/dogfood/urs.md
mkruns "$BO" "fe/" 11; mkruns "$BO" "urs/" 3
dgcheck "(bo) nested buckets are counted per repo: over quota names the repo, under quota is silent" \
  "$BO" clean 'dogfood.reports/fe holds 11 runs' 'dogfood.reports/urs holds'
# (bp) Exactly at the cap is not over the cap; (bq) a `false` repo is never run,
# so its bucket is frozen history. Both are the same predicate — clean, with no
# retention note — so one loop builds them and each keeps its own message.
for dgfix in bp bq; do
  case "$dgfix" in
    bp) dgdir="$TMP/bp"; wscfg "$dgdir" '    fe: docs/dogfood/fe.md\n    urs: docs/dogfood/urs.md'
        writerecipe "$dgdir" docs/dogfood/fe.md; writerecipe "$dgdir" docs/dogfood/urs.md
        mkruns "$dgdir" "fe/" 10; mkruns "$dgdir" "urs/" 10
        dgname="(bp) two nested buckets exactly at quota print no retention note" ;;
    bq) dgdir="$TMP/bq"; wscfg "$dgdir" '    fe: docs/dogfood/fe.md\n    urs: false'
        writerecipe "$dgdir" docs/dogfood/fe.md
        mkruns "$dgdir" "fe/" 2; mkruns "$dgdir" "urs/" 11
        dgname="(bq) a false repo's over-quota bucket is not counted" ;;
  esac
  dgcheck "$dgname" "$dgdir" clean '' 'dogfood.reports/.* holds'
done
# (br) An unmapped repo's bucket is frozen history too, and a mapped over-quota
# bucket is still named beside it — the skip is per bucket, not a blanket off.
BR="$TMP/br"; wscfg "$BR" '    fe: docs/dogfood/fe.md'
writerecipe "$BR" docs/dogfood/fe.md
mkruns "$BR" "fe/" 11; mkruns "$BR" "urs/" 11
dgcheck "(br) an unmapped repo's bucket is skipped while a mapped one is still named" \
  "$BR" clean 'dogfood.reports/fe holds 11 runs' 'dogfood.reports/urs holds'
# (bs) A workspace cover is N runs, so ship names each with its repo: the review
# gate's own sentence must say so. Slice that section first — the rules row says
# the same words, so a grep over the whole file would pass on the row alone and
# never notice the summary sentence losing its repo.
shipgate="$(sed -n '/^1\. \*\*Review gate\./,/^2\. \*\*Compound/p' "$REPO/skills/sassy-ship/SKILL.md")"
if printf '%s' "$shipgate" | grep -q 'named with its repo'; then
  pass "(bs) the shipping summary names each run with its repo"
else fail "(bs) the shipping summary names each run with its repo" "the review gate no longer names each run with its repo"; fi

(( fails == 0 )) && echo "all passed" || { echo "$fails failed"; exit 1; }
