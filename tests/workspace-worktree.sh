#!/usr/bin/env bash
# Selective workspace worktrees: confirmed groups/copies, identity, resume, check
# drift, snapshot guard, and the P1 teardown seam. Offline fixture with own bare
# origins only; self-contained, bash 3.2.
set -u

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
SETUP="$REPO/skills/sassy-setup"
ASSETS="$SETUP/assets/workspace-worktree"
DETECT="$SETUP/scripts/detect.sh"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/sassy-workspace-worktree.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
export HOME="$TMP/home"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; [[ -n "${2:-}" ]] && printf '%s\n' "$2" | sed 's/^/     /'; fails=$((fails + 1)); }
expect_rc() { if [ "$2" = "$3" ]; then pass "$1"; else fail "$1" "expected exit $2, got $3"; fi; }
expect() { if [ "$2" = "$3" ]; then pass "$1"; else fail "$1" "$(printf -- '--- expected ---\n%s\n--- actual ---\n%s' "$2" "$3")"; fi; }
expect_contains() { case "${3:-}" in *"$2"*) pass "$1" ;; *) fail "$1" "missing: $2"$'\n'"${3:-}" ;; esac; }
expect_not_contains() { case "${3:-}" in *"$2"*) fail "$1" "unexpected: $2"$'\n'"${3:-}" ;; *) pass "$1" ;; esac; }
git_q() { git -c user.name=test -c user.email=test@example.invalid "$@"; }

WS="$TMP/ws"
mkdir -p "$WS/.sassywares/workspace" "$WS/docs/plans"
printf '# agents\n' > "$WS/AGENTS.md"
printf '# plan\n' > "$WS/docs/plans/a.md"
for repo in api web lib extra; do
  git_q init -q --bare "$TMP/$repo.git"
  git_q init -q "$WS/$repo"
  printf '%s\n' "$repo" > "$WS/$repo/README"
  git_q -C "$WS/$repo" add -A
  git_q -C "$WS/$repo" commit -qm init
  git_q -C "$WS/$repo" branch -M main
  git_q -C "$WS/$repo" remote add origin "$TMP/$repo.git"
  git_q -C "$WS/$repo" push -q -u origin main
done
# web has a distinct base (develop) built only in a seed clone, so the primary
# has neither the commit nor refs/remotes/origin/develop.
git_q clone -q "$TMP/web.git" "$TMP/web-seed"
git_q -C "$TMP/web-seed" checkout -q -b develop
printf 'develop\n' > "$TMP/web-seed/DEVELOP"
git_q -C "$TMP/web-seed" add -A
git_q -C "$TMP/web-seed" commit -qm develop
git_q -C "$TMP/web-seed" push -q origin develop
rm -rf "$TMP/web-seed"
API_BASE_SHA="$(git_q -C "$TMP/api.git" rev-parse refs/heads/main)"
WEB_BASE_SHA="$(git_q -C "$TMP/web.git" rev-parse refs/heads/develop)"
LIB_BASE_SHA="$(git_q -C "$TMP/lib.git" rev-parse refs/heads/main)"
cp -R "$ASSETS" "$WS/.sassywares/workspace/worktree"
chmod +x "$WS/.sassywares/workspace/worktree"/*
mkdir -p "$WS/scripts/workspace-worktrees"
cp "$SETUP/assets/templates/workspace-worktrees-create" "$WS/scripts/workspace-worktrees/create"
cp "$SETUP/assets/templates/workspace-worktrees-remove" "$WS/scripts/workspace-worktrees/remove"
chmod +x "$WS/scripts/workspace-worktrees"/*
cp "$SETUP/assets/snapshot" "$WS/.sassywares/workspace/snapshot"
cat > "$WS/.sassywares/config.yaml" <<YAML
git:
  repo: workspace
  remote: origin
  base_map:
    "*": main
repos:
  api: main
  web: develop
  lib: main
  extra: main
worktrees:
  enabled: true
  dir: $TMP/worktrees
  create: scripts/workspace-worktrees/create
  remove: scripts/workspace-worktrees/remove
  groups:
    core: [api, lib]
  copy: [AGENTS.md, docs/plans]
YAML
CREATE="$WS/.sassywares/workspace/worktree/create"
LIST="$WS/.sassywares/workspace/worktree/list"
RESUME="$WS/.sassywares/workspace/worktree/resume"
REMOVE="$WS/scripts/workspace-worktrees/remove"

cd "$WS" || exit 1
# 1. Confirmed selection creates isolated checkouts and prints identity only.
"$CREATE" feat/demo --group core --working web --supporting api --exclude extra >"$TMP/out" 2>"$TMP/err"; rc=$?
expect_rc "create exits 0" 0 "$rc"
ROOT="$TMP/worktrees/ws/feat-demo"
expect "create prints exactly the 12 identity lines" "12" "$(grep -Ec '^(WT|WW)_(PATH|ROOT|BRANCH|SLUG|NAMESPACE|WORKSPACE|WORKING|SUPPORTING)=' "$TMP/out")"
expect_not_contains "create stdout has no narration" "✓" "$(cat "$TMP/out")"
expect_contains "create narrates on stderr" "workspace ready" "$(cat "$TMP/err")"
( eval "$(cat "$TMP/out")"; printf '%s|%s|%s\n' "$WW_PATH" "$WW_WORKING" "$WW_SUPPORTING" > "$TMP/id" )
ROOT_REAL="$(cd "$ROOT" && pwd -P)"
expect "identity records paths and selections" "$ROOT_REAL|web|api,lib" "$(cat "$TMP/id")"
expect "manifest records excluded repo" "extra" "$(awk -F'\t' '$1=="excluded"{print $2}' "$ROOT/.sassywares/workspace-worktree/manifest.tsv")"
expect "working repo is on the shared feature branch in the managed root" "feat/demo" "$(git -C "$ROOT/web" rev-parse --abbrev-ref HEAD)"
for r in api lib; do
  [ "$(git -C "$ROOT/$r" rev-parse --abbrev-ref HEAD)" = "HEAD" ] && pass "supporting $r is detached" || fail "supporting $r is detached"
done
[ ! -d "$ROOT/extra" ] && pass "excluded repo is absent" || fail "excluded repo is absent"
for r in api web lib extra; do
  expect "primary $r stays on main" "main" "$(git -C "$WS/$r" rev-parse --abbrev-ref HEAD)"
done
expect "working web is cut from its distinct base" "$WEB_BASE_SHA" "$(git -C "$ROOT/web" rev-parse HEAD)"
expect "supporting api is at its own base" "$API_BASE_SHA" "$(git -C "$ROOT/api" rev-parse HEAD)"
expect "supporting lib is at its own base" "$LIB_BASE_SHA" "$(git -C "$ROOT/lib" rev-parse HEAD)"
[ -z "$(git -C "$WS/web" show-ref refs/remotes/origin/develop 2>/dev/null || true)" ] \
  && pass "create did not create or force-update the primary tracking ref" \
  || fail "create did not create or force-update the primary tracking ref"
expect "primary web HEAD is unchanged" "$(git_q -C "$TMP/web.git" rev-parse refs/heads/main)" "$(git -C "$WS/web" rev-parse HEAD)"
expect "primary web working tree is clean" "" "$(git -C "$WS/web" status --porcelain)"
expect "approved root file copied" "# agents" "$(cat "$ROOT/AGENTS.md")"
expect "approved root directory copied" "# plan" "$(cat "$ROOT/docs/plans/a.md")"
grep -q $'^file\tdocs/plans/a.md\t' "$ROOT/.sassywares/workspace-worktree/manifest.tsv" \
  && pass "baseline records every copied file" || fail "baseline records every copied file"
bsha="$(shasum -a 256 "$ROOT/.sassywares/workspace-worktree/baseline/docs/plans/a.md" | awk '{print $1}')"
grep -q "$bsha" "$ROOT/.sassywares/workspace-worktree/manifest.tsv" \
  && pass "manifest records baseline sha256" || fail "manifest records baseline sha256"

# 2. List, resume with no selection, and resume from inside the managed root.
"$LIST" > "$TMP/list" 2>/dev/null
expect_contains "list names the workspace and selections" $'feat-demo\tfeat/demo\tcomplete\tweb\tapi,lib' "$(cat "$TMP/list")"
"$CREATE" feat/demo > "$TMP/resume.out" 2>/dev/null; rc=$?
expect_rc "create resume without selection exits 0" 0 "$rc"
expect "resume prints the same identity" "$(cat "$TMP/out")" "$(cat "$TMP/resume.out")"
(cd "$ROOT" && "$RESUME" feat/demo > "$TMP/resume2.out" 2>/dev/null); rc=$?
expect_rc "resume from managed root exits 0" 0 "$rc"
expect "managed-root resume matches identity" "$(cat "$TMP/out")" "$(cat "$TMP/resume2.out")"
"$LIST" --env feat/demo >/dev/null 2>&1; expect_rc "list --env verifies identity" 0 "$?"
"$LIST" --env nope >/dev/null 2>&1; expect_rc "list --env no-match exit 3" 3 "$?"

# 3. A different explicit selection is refused; no primary or workspace drift.
"$CREATE" feat/demo --working api >"$TMP/mis.out" 2>"$TMP/mis.err"; rc=$?
[ "$rc" -ne 0 ] && pass "different selection refuses resume" || fail "different selection refuses resume"
expect_contains "selection refusal explains how to resume" "different selection" "$(cat "$TMP/mis.err")"
# 3b. Partial creation verifies identity/selection and retries only missing rows.
"$CREATE" feat/partial --working web --supporting api,lib >"$TMP/p.out" 2>"$TMP/p.err"; rc=$?
expect_rc "partial fixture creates complete workspace" 0 "$rc"
PROOT="$TMP/worktrees/ws/feat-partial"
printf 'local edit\n' >> "$PROOT/web/README"
git -C "$WS/lib" worktree remove --force "$PROOT/lib" >/dev/null 2>&1
awk -F'\t' -v OFS='\t' '$1=="status"{$2="creating"} {print}' "$PROOT/.sassywares/workspace-worktree/manifest.tsv" > "$PROOT/.sassywares/workspace-worktree/m.tmp"
mv "$PROOT/.sassywares/workspace-worktree/m.tmp" "$PROOT/.sassywares/workspace-worktree/manifest.tsv"
"$CREATE" feat/partial >/dev/null 2>"$TMP/p-nosel.err"; rc=$?
[ "$rc" -ne 0 ] && pass "no-selection partial resume refuses ready" || fail "no-selection partial resume refuses ready"
expect_contains "partial refusal explains original members" "--working web" "$(cat "$TMP/p-nosel.err")"
expect_contains "partial refusal names supporting members" "--supporting api,lib" "$(cat "$TMP/p-nosel.err")"
[ ! -d "$PROOT/lib" ] && pass "partial refusal does not create or loop" || fail "partial refusal does not create or loop"
"$CREATE" feat/partial --working api >/dev/null 2>"$TMP/p-wrong.err"; rc=$?
[ "$rc" -ne 0 ] && pass "partial mismatch selection refuses before mutation" || fail "partial mismatch selection refuses before mutation"
expect_contains "partial mismatch names original selection" "different selection" "$(cat "$TMP/p-wrong.err")"
[ ! -d "$PROOT/lib" ] && pass "partial mismatch mutated nothing" || fail "partial mismatch mutated nothing"
"$CREATE" feat/partial --working web --supporting api,lib >"$TMP/p-retry.out" 2>"$TMP/p-retry.err"; rc=$?
expect_rc "partial retry with original members succeeds" 0 "$rc"
[ -d "$PROOT/lib" ] && [ "$(git -C "$PROOT/lib" rev-parse --abbrev-ref HEAD)" = "HEAD" ] \
  && pass "partial retry recreated missing supporting row" || fail "partial retry recreated missing supporting row"
expect "partial retry preserved edits in existing member" "local edit" "$(tail -n 1 "$PROOT/web/README")"
expect "partial retry marks workspace complete" "complete" "$(awk -F'\t' '$1=="status"{print $2}' "$PROOT/.sassywares/workspace-worktree/manifest.tsv")"
mkdir -p "$TMP/worktrees/ws/.locks/feat-lock.lock"
"$CREATE" feat/lock --working web >/dev/null 2>"$TMP/lock.err"; rc=$?
[ "$rc" -ne 0 ] && pass "existing lock fails closed" || fail "existing lock fails closed"
expect_contains "lock refusal names the lock" "lock:" "$(cat "$TMP/lock.err")"
[ -d "$TMP/worktrees/ws/.locks/feat-lock.lock" ] && pass "lock refusal does not auto-delete lock" || fail "lock refusal does not auto-delete lock"
rmdir "$TMP/worktrees/ws/.locks/feat-lock.lock"

# 3c. Interrupted copy state fails closed without deleting known work.
"$CREATE" feat/interrupt --working api >/dev/null 2>"$TMP/i.err"; rc=$?
expect_rc "interrupted fixture creates workspace" 0 "$rc"
IROOT="$TMP/worktrees/ws/feat-interrupt"
IMAN="$IROOT/.sassywares/workspace-worktree/manifest.tsv"
awk -F'\t' -v OFS='\t' '$1=="status"{$2="creating"} $1=="copied" && $2=="AGENTS.md"{next} $1=="file" && $2=="AGENTS.md"{next} {print}' "$IMAN" > "$IMAN.tmp"
mv "$IMAN.tmp" "$IMAN"
before_agents="$(shasum -a 256 "$IROOT/AGENTS.md" | awk '{print $1}')"
before_base="$(shasum -a 256 "$IROOT/.sassywares/workspace-worktree/baseline/AGENTS.md" | awk '{print $1}')"
"$CREATE" feat/interrupt --working api >/dev/null 2>"$TMP/i-retry.err"; rc=$?
[ "$rc" -ne 0 ] && pass "interrupted copy state refuses retry" || fail "interrupted copy state refuses retry"
expect_contains "interrupted copy refusal fails closed" "interrupted or inconsistent copy state" "$(cat "$TMP/i-retry.err")"
expect "interrupted copy refusal kept dest bytes" "$before_agents" "$(shasum -a 256 "$IROOT/AGENTS.md" | awk '{print $1}')"
expect "interrupted copy refusal kept baseline bytes" "$before_base" "$(shasum -a 256 "$IROOT/.sassywares/workspace-worktree/baseline/AGENTS.md" | awk '{print $1}')"
expect "interrupted copy refusal leaves status partial" "creating" "$(awk -F'\t' '$1=="status"{print $2}' "$IMAN")"

# 4. Refusals before writing: unknown group, base branch, mapped-repo copy.
"$CREATE" feat/bad --group nope >/dev/null 2>"$TMP/g.err"; rc=$?
[ "$rc" -ne 0 ] && pass "unknown group refused" || fail "unknown group refused"
expect_contains "unknown group names it" "unknown worktrees.groups entry 'nope'" "$(cat "$TMP/g.err")"
"$CREATE" main --working web >/dev/null 2>"$TMP/b.err"; rc=$?
[ "$rc" -ne 0 ] && pass "base branch refused" || fail "base branch refused"
expect_contains "base branch refusal names base" "configured base branch" "$(cat "$TMP/b.err")"
cat > "$WS/.sassywares/config.yaml" <<YAML
git:
  repo: workspace
  remote: origin
  base_map:
    "*": main
repos:
  api: main
  web: develop
  lib: main
  extra: main
worktrees:
  enabled: true
  dir: $TMP/worktrees
  create: scripts/workspace-worktrees/create
  remove: scripts/workspace-worktrees/remove
  groups:
    core: [api, lib]
  copy: [web]
YAML
"$DETECT" --root "$WS" --check >"$TMP/chk-copy" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "check rejects copying a mapped repo" || fail "check rejects copying a mapped repo"
expect_contains "copy repo drift names it" "worktrees.copy entry 'web' is a mapped repo" "$(cat "$TMP/chk-copy")"
# Restore full valid config.
cat > "$WS/.sassywares/config.yaml" <<YAML
git:
  repo: workspace
  remote: origin
  base_map:
    "*": main
repos:
  api: main
  web: develop
  lib: main
  extra: main
worktrees:
  enabled: true
  dir: $TMP/worktrees
  create: scripts/workspace-worktrees/create
  remove: scripts/workspace-worktrees/remove
  groups:
    core: [api, lib]
  copy: [AGENTS.md, docs/plans]
YAML

cp "$WS/.sassywares/config.yaml" "$TMP/base-config.yaml"
restore_config() { cp "$TMP/base-config.yaml" "$WS/.sassywares/config.yaml"; }

# 4b. Setup proposed block is a read-only workspace preview and disabled refuses.
cfg_before="$(shasum -a 256 "$WS/.sassywares/config.yaml" | awk '{print $1}')"
"$DETECT" --root "$WS" >"$TMP/proposal.out" 2>&1; rc=$?
expect_rc "setup proposal exits 0" 0 "$rc"
expect_contains "proposal previews commented groups" "# groups:" "$(cat "$TMP/proposal.out")"
expect_contains "proposal previews commented copy" "# copy: [AGENTS.md, docs/plans]" "$(cat "$TMP/proposal.out")"
expect_contains "proposal names workspace lifecycle wrappers" "# create: scripts/workspace-worktrees/create" "$(cat "$TMP/proposal.out")"
expect "setup proposal is read-only" "$cfg_before" "$(shasum -a 256 "$WS/.sassywares/config.yaml" | awk '{print $1}')"
sed 's/^  enabled: true$/  enabled: false/' "$TMP/base-config.yaml" > "$WS/.sassywares/config.yaml"
"$CREATE" feat/disabled --working web >/dev/null 2>"$TMP/disabled.err"; rc=$?
[ "$rc" -ne 0 ] && pass "disabled workspace worktrees refuse create" || fail "disabled workspace worktrees refuse create"
expect_contains "disabled refusal names the switch" "not enabled" "$(cat "$TMP/disabled.err")"
[ ! -d "$TMP/worktrees/ws/feat-disabled" ] && pass "disabled refusal created no root" || fail "disabled refusal created no root"
restore_config

# 4c. Actual lifecycle resolver returns the wrapper, and invoking it works.
WS_REAL="$(cd "$WS" && pwd -P)"
resolved_create="$("$DETECT" --root "$WS" --worktree-script create)"
resolved_remove="$("$DETECT" --root "$WS" --worktree-script remove)"
expect "lifecycle resolver returns workspace create wrapper" "$WS_REAL/scripts/workspace-worktrees/create" "$resolved_create"
expect "lifecycle resolver returns workspace remove wrapper" "$WS_REAL/scripts/workspace-worktrees/remove" "$resolved_remove"
"$resolved_create" feat/wrapped --working web --supporting api >"$TMP/wrap.out" 2>"$TMP/wrap.err"; rc=$?
expect_rc "lifecycle wrapper invokes workspace toolbox" 0 "$rc"
expect "lifecycle wrapper prints 12 identity lines" "12" "$(grep -Ec '^(WT|WW)_(PATH|ROOT|BRANCH|SLUG|NAMESPACE|WORKSPACE|WORKING|SUPPORTING)=' "$TMP/wrap.out")"
[ -d "$TMP/worktrees/ws/feat-wrapped/web" ] && pass "lifecycle wrapper materialized checkout" || fail "lifecycle wrapper materialized checkout"

# 4d. Canonical overlap between workspace home/root and primary is refused before mkdir and is drift.
sed "s#^  dir: .*#  dir: $TMP#" "$TMP/base-config.yaml" > "$WS/.sassywares/config.yaml"
"$DETECT" --root "$WS" --check >"$TMP/chk-overlap" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "check reports workspace home overlap" || fail "check reports workspace home overlap"
expect_contains "overlap drift names primary" "overlaps the primary workspace" "$(cat "$TMP/chk-overlap")"
"$CREATE" feat/overlap --working web >/dev/null 2>"$TMP/overlap.err"; rc=$?
[ "$rc" -ne 0 ] && pass "runtime refuses workspace home overlap" || fail "runtime refuses workspace home overlap"
expect_contains "overlap refusal names overlap" "overlaps the primary workspace" "$(cat "$TMP/overlap.err")"
[ ! -e "$WS/feat-overlap" ] && pass "overlap refusal created no path" || fail "overlap refusal created no path"
restore_config

# 4e. Copy protections: beneath repo, block shapes, overlap, and unsafe directory entries.
sed 's#^  copy: .*#  copy: [web/docs]#' "$TMP/base-config.yaml" > "$WS/.sassywares/config.yaml"
"$DETECT" --root "$WS" --check >"$TMP/chk-beneath" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "check rejects copy beneath mapped repo" || fail "check rejects copy beneath mapped repo"
expect_contains "copy beneath drift names repo" "is a mapped repo (at or beneath 'web')" "$(cat "$TMP/chk-beneath")"
"$CREATE" feat/beneath --working api >/dev/null 2>"$TMP/beneath.err"; rc=$?
[ "$rc" -ne 0 ] && pass "runtime rejects copy beneath mapped repo" || fail "runtime rejects copy beneath mapped repo"
expect_contains "runtime beneath refusal names repo" "is a mapped repo (at or beneath 'web')" "$(cat "$TMP/beneath.err")"
restore_config
cat > "$WS/.sassywares/config.yaml" <<YAML
git:
  repo: workspace
  remote: origin
repos:
  api: main
  web: develop
  lib: main
  extra: main
worktrees:
  enabled: true
  dir: $TMP/worktrees
  groups:
    - api
    - lib
  copy:
    - AGENTS.md
YAML
"$DETECT" --root "$WS" --check >"$TMP/chk-shape" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "check rejects block-shaped groups/copy" || fail "check rejects block-shaped groups/copy"
expect_contains "shape drift names groups" "worktrees.groups must be a map" "$(cat "$TMP/chk-shape")"
expect_contains "shape drift names copy" "worktrees.copy must be an inline list" "$(cat "$TMP/chk-shape")"
"$CREATE" feat/shape --working api >/dev/null 2>"$TMP/shape.err"; rc=$?
[ "$rc" -ne 0 ] && pass "runtime rejects block-shaped groups/copy" || fail "runtime rejects block-shaped groups/copy"
expect_contains "runtime shape refusal names shape" "worktrees.groups must be a map" "$(cat "$TMP/shape.err")"
restore_config
sed 's#^  copy: .*#  copy: [docs, docs/plans]#' "$TMP/base-config.yaml" > "$WS/.sassywares/config.yaml"
"$DETECT" --root "$WS" --check >"$TMP/chk-ovcopy" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "check rejects overlapping copy paths" || fail "check rejects overlapping copy paths"
expect_contains "copy overlap drift names overlap" "overlaps worktrees.copy entry" "$(cat "$TMP/chk-ovcopy")"
"$CREATE" feat/ovcopy --working api >/dev/null 2>"$TMP/ovcopy.err"; rc=$?
[ "$rc" -ne 0 ] && pass "runtime rejects overlapping copy paths" || fail "runtime rejects overlapping copy paths"
restore_config
mkdir -p "$WS/badcopy"
printf 'secret\n' > "$WS/badcopy/secret.key"
sed 's#^  copy: .*#  copy: [badcopy]#' "$TMP/base-config.yaml" > "$WS/.sassywares/config.yaml"
"$DETECT" --root "$WS" --check >"$TMP/chk-baddir" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "check rejects unsafe directory entry" || fail "check rejects unsafe directory entry"
expect_contains "unsafe dir drift names entry" "disallowed secret/runtime/generated or repository path" "$(cat "$TMP/chk-baddir")"
"$CREATE" feat/baddir --working api >/dev/null 2>"$TMP/baddir.err"; rc=$?
[ "$rc" -ne 0 ] && pass "runtime rejects unsafe directory entry" || fail "runtime rejects unsafe directory entry"
expect_contains "unsafe dir refusal names entry" "contains disallowed path" "$(cat "$TMP/baddir.err")"
rm -rf "$WS/badcopy"
restore_config

# 4f. Baseline tampering, supporting drift, and wrong common-dir are refused by list/resume.
"$CREATE" feat/tamper --working api >/dev/null 2>/dev/null
TROOT="$TMP/worktrees/ws/feat-tamper"
printf 'tampered\n' >> "$TROOT/.sassywares/workspace-worktree/baseline/AGENTS.md"
"$LIST" --env feat/tamper >/dev/null 2>"$TMP/tamper-list.err"; rc=$?
[ "$rc" -ne 0 ] && pass "list --env rejects tampered baseline" || fail "list --env rejects tampered baseline"
expect_contains "tampered baseline names checksum" "baseline checksum" "$(cat "$TMP/tamper-list.err")"
"$RESUME" feat/tamper >/dev/null 2>"$TMP/tamper-resume.err"; rc=$?
[ "$rc" -ne 0 ] && pass "resume rejects tampered baseline" || fail "resume rejects tampered baseline"
"$CREATE" feat/tamper >/dev/null 2>"$TMP/tamper-create.err"; rc=$?
[ "$rc" -ne 0 ] && pass "create resume rejects tampered baseline" || fail "create resume rejects tampered baseline"
"$CREATE" feat/head --working web --supporting api >/dev/null 2>/dev/null
HROOT="$TMP/worktrees/ws/feat-head"
printf 'ahead\n' >> "$HROOT/api/README"
git_q -C "$HROOT/api" commit -aqm ahead
"$LIST" --env feat/head >/dev/null 2>"$TMP/head.err"; rc=$?
[ "$rc" -ne 0 ] && pass "supporting HEAD drift is refused" || fail "supporting HEAD drift is refused"
expect_contains "supporting drift names recorded base" "does not match its recorded base" "$(cat "$TMP/head.err")"
"$CREATE" feat/fake --working api >/dev/null 2>/dev/null
FROOT="$TMP/worktrees/ws/feat-fake"
git -C "$WS/api" worktree remove --force "$FROOT/api" >/dev/null 2>&1
git_q clone -q "$TMP/api.git" "$FROOT/api"
git_q -C "$FROOT/api" checkout -q -b feat/fake
"$LIST" --env feat/fake >/dev/null 2>"$TMP/fake.err"; rc=$?
[ "$rc" -ne 0 ] && pass "foreign checkout common-dir is refused" || fail "foreign checkout common-dir is refused"
expect_contains "foreign common-dir names link failure" "not linked to the primary repo" "$(cat "$TMP/fake.err")"

# 5. Check detects an edited or stale toolbox as drift, never silently upgrades.
"$DETECT" --root "$WS" --check >"$TMP/chk-ok" 2>&1; rc=$?
expect_rc "valid workspace check exits 0" 0 "$rc"; [ "$rc" -eq 0 ] || fail "valid check output" "$(cat "$TMP/chk-ok")"
printf '\n# local edit\n' >> "$WS/.sassywares/workspace/worktree/list"
"$DETECT" --root "$WS" --check >"$TMP/chk-edit" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "edited workspace toolbox is drift" || fail "edited workspace toolbox is drift"
expect_contains "drift names the edited helper" "workspace/worktree/list differs" "$(cat "$TMP/chk-edit")"
cp "$ASSETS/list" "$WS/.sassywares/workspace/worktree/list"
chmod +x "$WS/.sassywares/workspace/worktree/list"
sed 's/^# workspace-worktree-version: 1/# workspace-worktree-version: 0/' "$ASSETS/_lib.sh" > "$WS/.sassywares/workspace/worktree/_lib.sh"
chmod +x "$WS/.sassywares/workspace/worktree/_lib.sh"
"$DETECT" --root "$WS" --check >"$TMP/chk-stale" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "stale workspace toolbox is drift" || fail "stale workspace toolbox is drift"
expect_contains "stale drift uses stale wording" "stale" "$(cat "$TMP/chk-stale")"
cp "$ASSETS/_lib.sh" "$WS/.sassywares/workspace/worktree/_lib.sh"
chmod +x "$WS/.sassywares/workspace/worktree/_lib.sh"
sed 's/^# workspace-worktree-version: 1/# workspace-worktree-version: 99/' "$ASSETS/_lib.sh" > "$WS/.sassywares/workspace/worktree/_lib.sh"
chmod +x "$WS/.sassywares/workspace/worktree/_lib.sh"
"$DETECT" --root "$WS" --check >"$TMP/chk-ahead" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "ahead workspace toolbox is drift" || fail "ahead workspace toolbox is drift"
expect_contains "ahead drift uses ahead wording" "ahead of the shipped set" "$(cat "$TMP/chk-ahead")"
expect_not_contains "ahead drift does not borrow stale wording" "setup is stale" "$(cat "$TMP/chk-ahead")"
cp "$ASSETS/_lib.sh" "$WS/.sassywares/workspace/worktree/_lib.sh"
chmod +x "$WS/.sassywares/workspace/worktree/_lib.sh"

# 6. Snapshot refuses a managed root and does not touch it.
mkdir -p "$ROOT/.sassywares/workspace"
cp "$SETUP/assets/snapshot" "$ROOT/.sassywares/workspace/snapshot"
chmod +x "$ROOT/.sassywares/workspace/snapshot"
(cd "$ROOT" && ./.sassywares/workspace/snapshot >"$TMP/snap.out" 2>"$TMP/snap.err"); rc=$?
[ "$rc" -ne 0 ] && pass "snapshot refuses managed workspace" || fail "snapshot refuses managed workspace"
expect_contains "snapshot refusal explains primary" "snapshot from the primary workspace" "$(cat "$TMP/snap.err")"
[ ! -d "$ROOT/.sassywares/workspace/mirror" ] && pass "refused snapshot wrote no mirror" || fail "refused snapshot wrote no mirror"

# 7. P1 teardown seam refuses, leaves workspace intact and prints nothing extra.
"$REMOVE" feat/demo >"$TMP/rm.out" 2>"$TMP/rm.err"; rc=$?
[ "$rc" -ne 0 ] && pass "workspace remove seam refuses" || fail "workspace remove seam refuses"
expect_contains "remove seam says nothing was removed" "no checkout was removed" "$(cat "$TMP/rm.err")"
[ -d "$ROOT/web" ] && pass "remove seam leaves workspace intact" || fail "remove seam leaves workspace intact"

# 8. Workspace-only keys are drift in a repo topology.
REPO_TOP="$TMP/repo-top"
git_q init -q "$REPO_TOP"
git_q -C "$REPO_TOP" commit -q --allow-empty -m init
mkdir -p "$REPO_TOP/.sassywares"
cat > "$REPO_TOP/.sassywares/config.yaml" <<YAML
git:
  repo: repo
worktrees:
  groups:
    core: [web]
  copy: [AGENTS.md]
YAML
"$DETECT" --root "$REPO_TOP" --check >"$TMP/chk-repo" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "workspace-only keys drift in repo" || fail "workspace-only keys drift in repo"
expect_contains "groups repo drift" "worktrees.groups is workspace-only" "$(cat "$TMP/chk-repo")"
expect_contains "copy repo drift" "worktrees.copy is workspace-only" "$(cat "$TMP/chk-repo")"

# 9. Nested config base_map and actual remote override workspace repos rung,
# without updating the primary repo's tracking refs or files.
git_q init -q --bare "$TMP/lib-upstream.git"
git_q clone -q "$TMP/lib-upstream.git" "$TMP/lib-up-seed"
git_q -C "$TMP/lib-up-seed" checkout -q -b main
printf 'upstream main\n' > "$TMP/lib-up-seed/README"
git_q -C "$TMP/lib-up-seed" add -A
git_q -C "$TMP/lib-up-seed" commit -qm "upstream main"
git_q -C "$TMP/lib-up-seed" checkout -q -b release
printf 'upstream release\n' > "$TMP/lib-up-seed/RELEASE"
git_q -C "$TMP/lib-up-seed" add -A
git_q -C "$TMP/lib-up-seed" commit -qm "upstream release"
git_q -C "$TMP/lib-up-seed" push -q origin main release
UPSTREAM_RELEASE_SHA="$(git_q -C "$TMP/lib-upstream.git" rev-parse refs/heads/release)"
LIB_MAIN_SHA="$(git -C "$WS/lib" rev-parse HEAD)"
git -C "$WS/lib" remote add upstream "$TMP/lib-upstream.git"
mkdir -p "$WS/lib/.sassywares"
cat > "$WS/lib/.sassywares/config.yaml" <<YAML
git:
  repo: upstream
  base_map:
    "feat/*": release
    "*": main
YAML
"$CREATE" feat/nested --supporting lib >"$TMP/nested.out" 2>"$TMP/nested.err"; rc=$?
expect_rc "nested base_map and actual remote resolve create" 0 "$rc"
NROOT="$TMP/worktrees/ws/feat-nested"
expect "nested per-head base wins over repos rung" "$UPSTREAM_RELEASE_SHA" "$(git -C "$NROOT/lib" rev-parse HEAD)"
[ -z "$(git -C "$WS/lib" show-ref refs/remotes/upstream/release 2>/dev/null || true)" ] \
  && pass "nested base fetch suppressed tracking ref mapping" \
  || fail "nested base fetch suppressed tracking ref mapping"
expect "nested base did not move primary lib HEAD" "$LIB_MAIN_SHA" "$(git -C "$WS/lib" rev-parse HEAD)"
expect "nested base did not change primary lib branch" "main" "$(git -C "$WS/lib" rev-parse --abbrev-ref HEAD)"
expect "nested base did not change primary lib files" "lib" "$(cat "$WS/lib/README")"
rm -f "$WS/lib/.sassywares/config.yaml"
rmdir "$WS/lib/.sassywares" 2>/dev/null || true

if [ "$fails" -eq 0 ]; then printf '\nall workspace-worktree checks passed\n'; else printf '\n%d check(s) failed\n' "$fails"; exit 1; fi
