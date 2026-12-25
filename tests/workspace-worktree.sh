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
mkdir -p "$HOME"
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
ROOT_HOOK="$WS/scripts/workspace-worktrees/create"
printf '# sassy-worktree-copy: AGENTS.md\n# sassy-worktree-copy: docs/plans\n' >> "$ROOT_HOOK"
cp "$ROOT_HOOK" "$TMP/root-create"
copy_paths() {
  cp "$TMP/root-create" "$ROOT_HOOK"
  awk '!/^# sassy-worktree-copy:/' "$TMP/root-create" > "$ROOT_HOOK"
  printf '# sassy-worktree-copy: %s\n' "$@" >> "$ROOT_HOOK"
}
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
  repos:
    api: {}
    web: {}
    lib: {}
    extra: {}
  groups:
    core: [api, lib]
YAML
CREATE="$WS/.sassywares/workspace/worktree/create"
LIST="$WS/.sassywares/workspace/worktree/list"
RESUME="$WS/.sassywares/workspace/worktree/resume"
REMOVE="$WS/.sassywares/workspace/worktree/remove"

cd "$WS" || exit 1
# 1. Confirmed selection creates isolated checkouts and prints identity only.
"$CREATE" feat/demo --group core --working web --supporting api --exclude extra >"$TMP/out" 2>"$TMP/err"; rc=$?
expect_rc "create exits 0" 0 "$rc"
ROOT="$TMP/worktrees/ws/feat-demo"
expect "create prints exactly the 12 identity lines" "12" "$(grep -Ec '^(WT|WW)_(PATH|ROOT|BRANCH|SLUG|NAMESPACE|WORKSPACE|WORKING|SUPPORTING)=' "$TMP/out")"
expect_not_contains "create stdout has no narration" "✓" "$(cat "$TMP/out")"
expect_contains "create narrates on stderr" "workspace ready" "$(cat "$TMP/err")"
( while IFS='=' read -r key value; do
    case "$key" in WT_PATH|WW_PATH|WW_WORKING|WW_SUPPORTING|WW_ROOT|WW_BRANCH|WW_SLUG|WW_NAMESPACE|WW_WORKSPACE|WT_BRANCH|WT_SLUG|WT_NAMESPACE) printf -v "$key" '%s' "$value" ;; esac
  done < "$TMP/out"; printf '%s|%s|%s\n' "$WW_PATH" "$WW_WORKING" "$WW_SUPPORTING" > "$TMP/id" )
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
  repos:
    api: {}
    web: {}
    lib: {}
    extra: {}
  groups:
    core: [api, lib]
YAML
copy_paths web
"$DETECT" --root "$WS" --check >"$TMP/chk-copy" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "check rejects copying a mapped repo" || fail "check rejects copying a mapped repo"
expect_contains "copy repo drift names it" "root create copy entry 'web' is a mapped repo" "$(cat "$TMP/chk-copy")"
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
  repos:
    api: {}
    web: {}
    lib: {}
    extra: {}
  groups:
    core: [api, lib]
YAML
cp "$TMP/root-create" "$ROOT_HOOK"
cp "$WS/.sassywares/config.yaml" "$TMP/base-config.yaml"
restore_config() { cp "$TMP/base-config.yaml" "$WS/.sassywares/config.yaml"; cp "$TMP/root-create" "$ROOT_HOOK"; }

# 4b. Setup proposed block is a read-only workspace preview and disabled refuses.
cfg_before="$(shasum -a 256 "$WS/.sassywares/config.yaml" | awk '{print $1}')"
"$DETECT" --root "$WS" >"$TMP/proposal.out" 2>&1; rc=$?
expect_rc "setup proposal exits 0" 0 "$rc"
expect_contains "proposal previews commented groups" "# groups:" "$(cat "$TMP/proposal.out")"
expect_contains "proposal previews member opt-in" "#   web: {}" "$(cat "$TMP/proposal.out")"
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
expect "lifecycle resolver returns workspace create toolbox" "$WS_REAL/.sassywares/workspace/worktree/create" "$resolved_create"
expect "lifecycle resolver returns workspace remove toolbox" "$WS_REAL/.sassywares/workspace/worktree/remove" "$resolved_remove"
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
copy_paths web/docs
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
YAML
"$DETECT" --root "$WS" --check >"$TMP/chk-shape" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "check rejects block-shaped groups/copy" || fail "check rejects block-shaped groups/copy"
expect_contains "shape drift names groups" "worktrees.groups must be a map" "$(cat "$TMP/chk-shape")"
"$CREATE" feat/shape --working api >/dev/null 2>"$TMP/shape.err"; rc=$?
[ "$rc" -ne 0 ] && pass "runtime rejects block-shaped groups/copy" || fail "runtime rejects block-shaped groups/copy"
expect_contains "runtime shape refusal names shape" "worktrees.groups must be a map" "$(cat "$TMP/shape.err")"
restore_config
copy_paths docs docs/plans
"$DETECT" --root "$WS" --check >"$TMP/chk-ovcopy" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "check rejects overlapping copy paths" || fail "check rejects overlapping copy paths"
expect_contains "copy overlap drift names overlap" "overlap — keep only the parent path" "$(cat "$TMP/chk-ovcopy")"
"$CREATE" feat/ovcopy --working api >/dev/null 2>"$TMP/ovcopy.err"; rc=$?
[ "$rc" -ne 0 ] && pass "runtime rejects overlapping copy paths" || fail "runtime rejects overlapping copy paths"
restore_config
mkdir -p "$WS/badcopy"
printf 'secret\n' > "$WS/badcopy/secret.key"
copy_paths badcopy
"$DETECT" --root "$WS" --check >"$TMP/chk-baddir" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "check rejects unsafe directory entry" || fail "check rejects unsafe directory entry"
expect_contains "unsafe dir drift names entry" "contains disallowed path" "$(cat "$TMP/chk-baddir")"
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
sed 's/^# workspace-worktree-version: 5/# workspace-worktree-version: 0/' "$ASSETS/_lib.sh" > "$WS/.sassywares/workspace/worktree/_lib.sh"
chmod +x "$WS/.sassywares/workspace/worktree/_lib.sh"
"$DETECT" --root "$WS" --check >"$TMP/chk-stale" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "stale workspace toolbox is drift" || fail "stale workspace toolbox is drift"
expect_contains "stale drift uses stale wording" "stale" "$(cat "$TMP/chk-stale")"
cp "$ASSETS/_lib.sh" "$WS/.sassywares/workspace/worktree/_lib.sh"
chmod +x "$WS/.sassywares/workspace/worktree/_lib.sh"
sed 's/^# workspace-worktree-version: 5/# workspace-worktree-version: 99/' "$ASSETS/_lib.sh" > "$WS/.sassywares/workspace/worktree/_lib.sh"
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

# 7. P3 remove preview reports blockers read-only and leaves the workspace intact.
"$REMOVE" feat/demo >"$TMP/rm.out" 2>"$TMP/rm.err"; rc=$?
expect_rc "workspace remove preview exits 0" 0 "$rc"
expect_contains "remove preview reports blocked preflight" "preflight: blocked" "$(cat "$TMP/rm.out")"
expect_contains "remove preview names missing delivery" "no proven delivery outcome" "$(cat "$TMP/rm.out")"
[ -d "$ROOT/web" ] && pass "remove preview leaves workspace intact" || fail "remove preview leaves workspace intact"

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
  repos:
    web: {}
YAML
"$DETECT" --root "$REPO_TOP" --check >"$TMP/chk-repo" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "workspace-only keys drift in repo" || fail "workspace-only keys drift in repo"
expect_contains "groups repo drift" "worktrees.groups.core is workspace-only" "$(cat "$TMP/chk-repo")"
expect_contains "member map repo drift" "worktrees.repos.web is workspace-only" "$(cat "$TMP/chk-repo")"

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


# 10. P2 expansion: read-only preview, in-place promotion, added working repo,
# occupied ref refusal, owned lock/journal partial retry, and separate runtime.
EXPAND="$WS/.sassywares/workspace/worktree/expand"
"$CREATE" feat/p2 --working web --supporting api,lib --exclude extra >"$TMP/p2-create.out" 2>"$TMP/p2-create.err"; rc=$?
expect_rc "p2 fixture creates complete workspace" 0 "$rc"
P2ROOT="$TMP/worktrees/ws/feat-p2"
P2MAN="$P2ROOT/.sassywares/workspace-worktree/manifest.tsv"
printf 'p2 web edit\n' >> "$P2ROOT/web/README"
printf 'p2 lib edit\n' >> "$P2ROOT/lib/README"
printf 'ahead\n' >> "$P2ROOT/lib/AHEAD"
git_q -C "$P2ROOT/lib" add AHEAD
git_q -C "$P2ROOT/lib" commit -qm "supporting work ahead of base"
P2_LIB_HEAD="$(git -C "$P2ROOT/lib" rev-parse HEAD)"
P2_BEFORE_MAN="$(shasum -a 256 "$P2MAN" | awk '{print $1}')"
"$EXPAND" feat/p2 --promote lib --add-working extra >"$TMP/p2-preview.out" 2>"$TMP/p2-preview.err"; rc=$?
expect_rc "p2 expand preview exits 0" 0 "$rc"
expect_contains "p2 preview names proposed branch" "proposed branch: feat/p2" "$(cat "$TMP/p2-preview.out")"
expect_contains "p2 preview names promotion" "promote: lib (supporting -> working)" "$(cat "$TMP/p2-preview.out")"
expect_contains "p2 preview names added working repo" "add working: extra" "$(cat "$TMP/p2-preview.out")"
expect_contains "p2 preview surfaces lib edits" "lib:" "$(cat "$TMP/p2-preview.out")"
expect_contains "p2 preview shows README edit" "README" "$(cat "$TMP/p2-preview.out")"
expect "p2 preview leaves manifest byte-identical" "$P2_BEFORE_MAN" "$(shasum -a 256 "$P2MAN" | awk '{print $1}')"
expect "p2 preview leaves lib detached" "HEAD" "$(git -C "$P2ROOT/lib" rev-parse --abbrev-ref HEAD)"
[ ! -d "$P2ROOT/extra" ] && pass "p2 preview did not add extra" || fail "p2 preview did not add extra"
# Occupy lib's feature ref in a foreign checkout; promotion must refuse and move nothing.
git_q -C "$WS/lib" worktree add -q -b feat/p2 "$TMP/foreign-lib" main
"$EXPAND" feat/p2 --promote lib --add-working extra --apply >/dev/null 2>"$TMP/p2-held.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p2 occupied feature ref refuses promotion" || fail "p2 occupied feature ref refuses promotion"
expect_contains "p2 occupied ref refusal names conflict" "branch 'feat/p2' is already checked out" "$(cat "$TMP/p2-held.err")"
expect "p2 occupied ref leaves lib on foreign ref" "feat/p2" "$(git -C "$TMP/foreign-lib" rev-parse --abbrev-ref HEAD)"
expect "p2 occupied ref leaves managed lib detached" "HEAD" "$(git -C "$P2ROOT/lib" rev-parse --abbrev-ref HEAD)"
expect "p2 occupied ref preserves lib edit" "p2 lib edit" "$(tail -n 1 "$P2ROOT/lib/README")"
[ ! -d "$P2ROOT/extra" ] && pass "p2 occupied ref added no member" || fail "p2 occupied ref added no member"
git_q -C "$WS/lib" worktree remove --force "$TMP/foreign-lib" >/dev/null 2>&1
git_q -C "$WS/lib" branch -D feat/p2 >/dev/null 2>&1

# Simulate an interruption on adding extra after lib has been promoted.
REAL_GIT="$(command -v git)"
mkdir -p "$TMP/fakebin"
cat > "$TMP/fakebin/git" <<FAKE
#!/usr/bin/env bash
case "\${2:-}" in */extra)
  if [ "\${1:-}" = "-C" ] && [ "\${3:-}" = "worktree" ] && [ "\${4:-}" = "add" ]; then
    printf 'simulated interruption before extra checkout\\n' >&2
    exit 1
  fi ;;
esac
exec "$REAL_GIT" "\$@"
FAKE
chmod +x "$TMP/fakebin/git"
PATH="$TMP/fakebin:$PATH" "$EXPAND" feat/p2 --promote lib --add-working extra --apply >/dev/null 2>"$TMP/p2-fail.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p2 simulated interruption fails expansion" || fail "p2 simulated interruption fails expansion"
expect_contains "p2 failed add reports repo" "extra" "$(cat "$TMP/p2-fail.err")"
expect "p2 partial expansion keeps promoted lib working" "feat/p2" "$(git -C "$P2ROOT/lib" rev-parse --abbrev-ref HEAD)"
expect "p2 partial expansion keeps lib edit" "p2 lib edit" "$(tail -n 1 "$P2ROOT/lib/README")"
expect "p2 partial expansion keeps lib commits" "$P2_LIB_HEAD" "$(git -C "$P2ROOT/lib" rev-parse HEAD)"
expect "p2 partial expansion status is partial" "partial" "$(awk -F'\t' '$1=="status"{print $2}' "$P2MAN")"
expect_contains "p2 partial expansion records pending target" "working=web,lib,extra" "$(cat "$P2ROOT/.sassywares/workspace-worktree/journal.tsv")"
expect_contains "p2 journal records owned failure" "failed" "$(cat "$P2ROOT/.sassywares/workspace-worktree/journal.tsv")"
[ ! -d "$P2ROOT/extra" ] && pass "p2 partial expansion has no extra checkout" || fail "p2 partial expansion has no extra checkout"
P2_MAN_PARTIAL="$(shasum -a 256 "$P2MAN" | awk '{print $1}')"
"$EXPAND" feat/p2 --add-working api >/dev/null 2>"$TMP/p2-mismatch.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p2 pending expansion refuses different selection" || fail "p2 pending expansion refuses different selection"
expect_contains "p2 pending mismatch names pending selection" "pending expansion" "$(cat "$TMP/p2-mismatch.err")"
expect "p2 pending mismatch mutated nothing" "$P2_MAN_PARTIAL" "$(shasum -a 256 "$P2MAN" | awk '{print $1}')"
"$EXPAND" feat/p2 --promote lib --add-working extra --apply >"$TMP/p2-retry.out" 2>"$TMP/p2-retry.err"; rc=$?
expect_rc "p2 retry resumes missing member" 0 "$rc"
expect "p2 retry added extra on shared branch" "feat/p2" "$(git -C "$P2ROOT/extra" rev-parse --abbrev-ref HEAD)"
expect "p2 retry preserved web edit" "p2 web edit" "$(tail -n 1 "$P2ROOT/web/README")"
expect "p2 retry preserved lib edit and commit" "$P2_LIB_HEAD" "$(git -C "$P2ROOT/lib" rev-parse HEAD)"
expect "p2 retry marks complete" "complete" "$(awk -F'\t' '$1=="status"{print $2}' "$P2MAN")"
expect "p2 retry leaves no pending rows" "0" "$(awk -F'\t' '$1=="pending" || $1=="pending-member"{c++} END{print c+0}' "$P2MAN")"
expect "p2 retry updated selection" "web,lib,extra" "$(awk -F'\t' '$1=="role" && $2=="working"{print $3}' "$P2MAN")"
expect "p2 retry removed extra from excluded" "" "$(awk -F'\t' '$1=="excluded"{print $2}' "$P2MAN")"
expect_contains "p2 journal records promotion and add" "promote" "$(cat "$P2ROOT/.sassywares/workspace-worktree/journal.tsv")"

# Owned stale lock is reclaimed by moving it aside to a unique path; a live or
# foreign lock, and an abandoned reclamation guard, refuse without touching it.
P2_LOCK="$TMP/worktrees/ws/.locks/feat-p2.lock"
P2_STALE_OLD="$P2_LOCK.stale.stale"
mkdir -p "$P2_LOCK" "$P2_STALE_OLD"
printf 'keep\n' > "$P2_STALE_OLD/sentinel"
write_dead_lock() { # <lock> <token>
  mkdir -p "$1"
  {
    printf 'sassywares-workspace-lock\tv1\n'
    printf 'token\t%s\n' "$2"
    printf 'pid\t999999\n'
    printf 'host\t%s\n' "$(hostname 2>/dev/null || uname -n)"
    printf 'operation\tprior\n'
  } > "$1/owner"
}
write_dead_lock "$P2_LOCK" stale
"$EXPAND" feat/p2 --apply >/dev/null 2>"$TMP/p2-lock-reclaim.err"; rc=$?
expect_rc "p2 owned stale lock is reclaimed" 0 "$rc"
STALE_FOUND="$(find "$TMP/worktrees/ws/.locks" -maxdepth 1 -type d -name 'feat-p2.lock.stale.stale.*' | head -n 1)"
[ -n "$STALE_FOUND" ] && pass "p2 stale owned lock moved aside to a unique path" || fail "p2 stale owned lock moved aside to a unique path"
[ -f "$P2_STALE_OLD/sentinel" ] && pass "p2 preexisting stale path was not overwritten" || fail "p2 preexisting stale path was not overwritten"
[ ! -e "$P2_LOCK.reclaim" ] && pass "p2 reclamation guard cleaned up" || fail "p2 reclamation guard cleaned up"
[ ! -e "$P2_LOCK" ] && pass "p2 stale lock released after expansion" || fail "p2 stale lock released after expansion"
write_dead_lock "$P2_LOCK" guardstale
mkdir -p "$P2_LOCK.reclaim"
printf 'active\n' > "$P2_LOCK.reclaim/sentinel"
"$EXPAND" feat/p2 --apply >/dev/null 2>"$TMP/p2-lock-guard.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p2 abandoned reclaim guard fails safely" || fail "p2 abandoned reclaim guard fails safely"
[ -f "$P2_LOCK/owner" ] && pass "p2 guard failure leaves stale lock intact" || fail "p2 guard failure leaves stale lock intact"
[ -f "$P2_LOCK.reclaim/sentinel" ] && pass "p2 guard failure leaves guard untouched" || fail "p2 guard failure leaves guard untouched"
rm -rf "$P2_LOCK.reclaim"
"$EXPAND" feat/p2 --apply >/dev/null 2>"$TMP/p2-lock-guard-retry.err"; rc=$?
expect_rc "p2 stale lock reclaims after guard clears" 0 "$rc"
[ ! -e "$P2_LOCK.reclaim" ] && pass "p2 retry guard cleaned up" || fail "p2 retry guard cleaned up"
mkdir -p "$P2_LOCK"
{
  printf 'sassywares-workspace-lock\tv1\n'
  printf 'token\tlive\n'
  printf 'pid\t%s\n' "$$"
  printf 'host\t%s\n' "$(hostname 2>/dev/null || uname -n)"
  printf 'operation\tactive\n'
} > "$P2_LOCK/owner"
"$EXPAND" feat/p2 --apply >/dev/null 2>"$TMP/p2-live-lock.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p2 active owned lock refuses contention" || fail "p2 active owned lock refuses contention"
expect_contains "p2 lock contention names owner" "another workspace operation is in progress" "$(cat "$TMP/p2-live-lock.err")"
[ -f "$P2_LOCK/owner" ] && pass "p2 lock contention leaves lock intact" || fail "p2 lock contention leaves lock intact"
rm -rf "$P2_LOCK"

# Token-only release: acquire must set the parent shell token, not a subshell's;
# empty or wrong tokens refuse to release another owner's lock.
TEST_LIB="$WS/.sassywares/workspace/worktree/_lib.sh"
TOKEN_HOME="$TMP/token-home"
cat > "$TMP/token-lock.sh" <<'TOK'
#!/usr/bin/env bash
. "$1"
ww_lock_acquire "$2" "feat-token" "token regression"
[ -n "${WW_LOCK:-}" ] && [ -n "${WW_LOCK_TOKEN:-}" ] || exit 90
if ww_lock_release "$WW_LOCK" "wrong-token"; then exit 91; fi
[ -f "$WW_LOCK/owner" ] || exit 92
if ww_lock_release "$WW_LOCK" ""; then exit 93; fi
[ -f "$WW_LOCK/owner" ] || exit 94
ww_lock_release "$WW_LOCK" "$WW_LOCK_TOKEN" || exit 95
[ ! -e "$WW_LOCK" ] || exit 96
TOK
chmod +x "$TMP/token-lock.sh"
token_out="$(bash "$TMP/token-lock.sh" "$TEST_LIB" "$TOKEN_HOME" 2>"$TMP/token-lock.err")"; rc=$?
expect_rc "p2 lock acquire sets parent token and release requires it" 0 "$rc"
expect "p2 lock acquire prints no stdout" "" "$token_out"

# Two contenders race for one stale lock: exactly one owns it, the other fails
# without moving the winner's fresh lock; the guard is removed afterwards.
RACE_HOME="$TMP/race-home"
RACE_LOCK="$RACE_HOME/.locks/feat-race.lock"
write_dead_lock "$RACE_LOCK" race-stale
cat > "$TMP/race-worker.sh" <<'RACE'
#!/usr/bin/env bash
. "$1"
home="$2"; slug="$3"; go="$4"; out="$5"; hold="$6"
while [ ! -e "$go" ]; do sleep 0.01; done
ww_lock_acquire "$home" "$slug" "race"
printf '%s\n' "${WW_LOCK_TOKEN:-}" > "$out"
sleep "$hold"
ww_lock_release "$WW_LOCK" "$WW_LOCK_TOKEN"
RACE
chmod +x "$TMP/race-worker.sh"
rm -f "$TMP/race1.out" "$TMP/race2.out" "$TMP/race.go"
bash "$TMP/race-worker.sh" "$TEST_LIB" "$RACE_HOME" feat-race "$TMP/race.go" "$TMP/race1.out" 1 >/dev/null 2>"$TMP/race1.err" & race_p1=$!
bash "$TMP/race-worker.sh" "$TEST_LIB" "$RACE_HOME" feat-race "$TMP/race.go" "$TMP/race2.out" 1 >/dev/null 2>"$TMP/race2.err" & race_p2=$!
sleep 0.2
touch "$TMP/race.go"
wait "$race_p1"; race_r1=$?
wait "$race_p2"; race_r2=$?
race_wins=0
[ -f "$TMP/race1.out" ] && race_wins=$((race_wins + 1))
[ -f "$TMP/race2.out" ] && race_wins=$((race_wins + 1))
expect "p2 two contenders have exactly one lock winner" "1" "$race_wins"
[ "$race_r1" -eq 0 ] || [ "$race_r2" -eq 0 ] && pass "p2 contender race has a successful owner" || fail "p2 contender race has a successful owner"
[ ! -e "$RACE_LOCK" ] && pass "p2 contender winner released its lock" || fail "p2 contender winner released its lock"
[ ! -e "$RACE_LOCK.reclaim" ] && pass "p2 contender race cleaned reclamation guard" || fail "p2 contender race cleaned reclamation guard"
race_stale_count="$(find "$RACE_HOME/.locks" -maxdepth 1 -type d -name 'feat-race.lock.stale.race-stale.*' | wc -l | tr -d ' ')"
expect "p2 contender race moved stale lock aside once" "1" "$race_stale_count"

# F2/F4: interrupted promotion after checkout but before the manifest role commit.
# Preview allows only the exact journaled pending promotion, writes nothing, and
# a foreign supporting branch without that journal is still refused.
"$CREATE" feat/interrupt-promo --working web --supporting lib >/dev/null 2>"$TMP/ip-create.err"; rc=$?
expect_rc "f2 fixture creates workspace" 0 "$rc"
IPROOT="$(cd "$TMP/worktrees/ws/feat-interrupt-promo" && pwd -P)"
IPMAN="$IPROOT/.sassywares/workspace-worktree/manifest.tsv"
IPJOURNAL="$IPROOT/.sassywares/workspace-worktree/journal.tsv"
printf 'ip lib edit\n' >> "$IPROOT/lib/README"
mkdir -p "$TMP/fakebin-promo"
cat > "$TMP/fakebin-promo/git" <<FAKE
#!/usr/bin/env bash
if [ "\${1:-}" = "-C" ] && case "\${2:-}" in */feat-interrupt-promo/lib) true ;; *) false ;; esac && [ "\${3:-}" = "checkout" ]; then
  "$REAL_GIT" "\$@"
  exit 137
fi
exec "$REAL_GIT" "\$@"
FAKE
chmod +x "$TMP/fakebin-promo/git"
PATH="$TMP/fakebin-promo:$PATH" "$EXPAND" feat/interrupt-promo --promote lib --apply >/dev/null 2>"$TMP/ip-fail.err"; rc=$?
[ "$rc" -ne 0 ] && pass "f2 simulated pre-role interruption fails" || fail "f2 simulated pre-role interruption fails"
expect "f2 checkout landed on feature branch" "feat/interrupt-promo" "$(git -C "$IPROOT/lib" rev-parse --abbrev-ref HEAD)"
expect "f2 manifest role is still supporting" "supporting" "$(awk -F'\t' '$1=="member" && $3=="lib"{print $2}' "$IPMAN")"
expect "f2 pending row remains" "1" "$(awk -F'\t' '$1=="pending"{c++} END{print c+0}' "$IPMAN")"
expect_contains "f2 journal records promote started" "promote	lib	started" "$(cat "$IPJOURNAL")"
[ "$(awk -F'\t' '$3=="promote" && $4=="lib" && $5=="ok"{c++} END{print c+0}' "$IPJOURNAL")" = "0" ] \
  && pass "f2 interrupted promote is not recorded ok" || fail "f2 interrupted promote is not recorded ok"
meta_digest() {
  find "$1" -type f | LC_ALL=C sort | while IFS= read -r f; do
    printf '%s ' "${f#$1/}"
    shasum -a 256 "$f" | awk '{print $1}'
  done
}
IP_META_BEFORE="$(meta_digest "$IPROOT/.sassywares/workspace-worktree")"
"$EXPAND" feat/interrupt-promo --promote lib >"$TMP/ip-preview.out" 2>"$TMP/ip-preview.err"; rc=$?
expect_rc "f2/f4 interrupted promotion preview succeeds" 0 "$rc"
expect_contains "f2 preview names proposed branch" "proposed branch: feat/interrupt-promo" "$(cat "$TMP/ip-preview.out")"
expect_contains "f2 preview stays read-only" "read-only preview" "$(cat "$TMP/ip-preview.out")"
expect "f4 preview leaves all workspace metadata byte-identical" "$IP_META_BEFORE" "$(meta_digest "$IPROOT/.sassywares/workspace-worktree")"
"$EXPAND" feat/interrupt-promo --promote lib --apply >/dev/null 2>"$TMP/ip-retry.err"; rc=$?
expect_rc "f2 pending promotion retry completes" 0 "$rc"
expect "f2 retry flips manifest role to working" "working" "$(awk -F'\t' '$1=="member" && $3=="lib"{print $2}' "$IPMAN")"
expect "f2 retry preserves lib branch" "feat/interrupt-promo" "$(git -C "$IPROOT/lib" rev-parse --abbrev-ref HEAD)"
expect "f2 retry preserves lib edit" "ip lib edit" "$(tail -n 1 "$IPROOT/lib/README")"
expect "f2 retry marks complete" "complete" "$(awk -F'\t' '$1=="status"{print $2}' "$IPMAN")"
expect "f2 retry clears pending" "0" "$(awk -F'\t' '$1=="pending" || $1=="pending-member"{c++} END{print c+0}' "$IPMAN")"
expect_contains "f2 retry journal records verify" "verify	lib	interrupted-promotion" "$(cat "$IPJOURNAL")"
expect_contains "f2 retry journal records promote ok" "promote	lib	ok" "$(cat "$IPJOURNAL")"

"$CREATE" feat/unjournaled --working web --supporting lib >/dev/null 2>"$TMP/uj-create.err"; rc=$?
expect_rc "f2 unjournaled fixture creates workspace" 0 "$rc"
UJROOT="$TMP/worktrees/ws/feat-unjournaled"
git -C "$UJROOT/lib" checkout -q -b feat/unjournaled
"$LIST" --env feat/unjournaled >/dev/null 2>"$TMP/uj-list.err"; rc=$?
[ "$rc" -ne 0 ] && pass "f2 foreign supporting branch is refused by list" || fail "f2 foreign supporting branch is refused by list"
expect_contains "f2 list refusal says supporting stays detached" "supporting repo 'lib' must stay detached" "$(cat "$TMP/uj-list.err")"
UJ_META_BEFORE="$(meta_digest "$UJROOT/.sassywares/workspace-worktree")"
"$EXPAND" feat/unjournaled --promote lib >/dev/null 2>"$TMP/uj-expand.err"; rc=$?
[ "$rc" -ne 0 ] && pass "f2 unjournaled supporting branch refuses preview" || fail "f2 unjournaled supporting branch refuses preview"
expect_contains "f2 unjournaled refusal says detached" "supporting repo 'lib' must stay detached" "$(cat "$TMP/uj-expand.err")"
expect "f4 unjournaled refusal leaves metadata byte-identical" "$UJ_META_BEFORE" "$(meta_digest "$UJROOT/.sassywares/workspace-worktree")"

# F3: pending retry after death between pending and target/status writes must
# restore target summaries and partial status before verifying and finishing.
"$CREATE" feat/f3 --working web --supporting lib --exclude extra >/dev/null 2>"$TMP/f3-create.err"; rc=$?
expect_rc "f3 fixture creates workspace" 0 "$rc"
F3ROOT="$(cd "$TMP/worktrees/ws/feat-f3" && pwd -P)"
F3MAN="$F3ROOT/.sassywares/workspace-worktree/manifest.tsv"
F3JOURNAL="$F3ROOT/.sassywares/workspace-worktree/journal.tsv"
F3_EXTRA_START="$(git_q -C "$TMP/extra.git" rev-parse refs/heads/main)"
printf 'pending\top-f3\tweb,lib,extra\t\t\n' >> "$F3MAN"
printf 'pending-member\tworking\textra\tmain\t%s\t%s/extra\n' "$F3_EXTRA_START" "$F3ROOT" >> "$F3MAN"
expect "f3 simulated manifest keeps old target working" "web" "$(awk -F'\t' '$1=="role" && $2=="working"{print $3}' "$F3MAN")"
expect "f3 simulated manifest keeps old complete status" "complete" "$(awk -F'\t' '$1=="status"{print $2}' "$F3MAN")"
expect "f3 simulated manifest has no begin journal" "0" "$(awk -F'\t' '$2=="op-f3" && $3=="begin"{c++} END{print c+0}' "$F3JOURNAL")"
"$EXPAND" feat/f3 --apply >/dev/null 2>"$TMP/f3-retry.err"; rc=$?
expect_rc "f3 pending retry finishes from stale target/status" 0 "$rc"
expect "f3 retry updates working target" "web,lib,extra" "$(awk -F'\t' '$1=="role" && $2=="working"{print $3}' "$F3MAN")"
expect "f3 retry clears supporting target" "" "$(awk -F'\t' '$1=="role" && $2=="supporting"{print $3}' "$F3MAN")"
expect "f3 retry clears excluded target" "" "$(awk -F'\t' '$1=="excluded"{print $2}' "$F3MAN")"
expect "f3 retry ends complete" "complete" "$(awk -F'\t' '$1=="status"{print $2}' "$F3MAN")"
expect "f3 retry leaves no pending rows" "0" "$(awk -F'\t' '$1=="pending" || $1=="pending-member"{c++} END{print c+0}' "$F3MAN")"
expect "f3 retry records begin journal" "1" "$(awk -F'\t' '$2=="op-f3" && $3=="begin"{c++} END{print c+0}' "$F3JOURNAL")"
"$LIST" >"$TMP/f3-list.out" 2>"$TMP/f3-list.err"; rc=$?
expect_rc "f3 list coherent after retry" 0 "$rc"
expect_contains "f3 list reports complete selection" $'feat-f3\tfeat/f3\tcomplete\tweb,lib,extra' "$(cat "$TMP/f3-list.out")"
expect "f3 list entry has empty supporting field" "complete|web,lib,extra|" "$(awk -F'\t' '$1=="feat-f3"{print $3"|"$4"|"$5}' "$TMP/f3-list.out")"
expect "f3 list shows lib promoted" "feat/f3" "$(git -C "$F3ROOT/lib" rev-parse --abbrev-ref HEAD)"
expect "f3 list shows extra added" "feat/f3" "$(git -C "$F3ROOT/extra" rev-parse --abbrev-ref HEAD)"

# Runtime commands are project-owned, outside the suite resolver.
"$DETECT" --root "$WS" --worktree-script start >"$TMP/p2-start.out" 2>&1; rc=$?
expect_rc "suite resolver does not dispatch runtime commands" 2 "$rc"
printf '  start: scripts/workspace-worktrees/start\n' >> "$WS/.sassywares/config.yaml"
"$DETECT" --root "$WS" --check >"$TMP/p2-start-check.out" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "retired runtime key drifts" || fail "retired runtime key drifts"
expect_contains "retired runtime key names migration" "worktrees.start is retired" "$(cat "$TMP/p2-start-check.out")"
restore_config

# 11. P3 reconcile and guarded group prune. All remotes remain local bare repos;
# delivery is recorded through the toolbox as a fake GitHub outcome, never a
# real PR or push.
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
  prune: true
  dir: $TMP/worktrees
  create: scripts/workspace-worktrees/create
  remove: scripts/workspace-worktrees/remove
  repos:
    api: {}
    web: {}
    lib: {}
    extra: {}
  groups:
    core: [api, lib]
YAML
printf '# second plan\n' > "$WS/docs/plans/b.md"
CLEANUP="$REPO/skills/sassy-babysit/scripts/cleanup-worktree"
RECONCILE="$WS/.sassywares/workspace/worktree/reconcile"
DELIVER="$WS/.sassywares/workspace/worktree/deliver"
WREMOVE="$WS/.sassywares/workspace/worktree/remove"

# Offline live-PR proof fixture: gh reads per-URL state from FAKE_GH_DIR and
# fails closed when no record exists. Repo remotes use GitHub URLs so the
# primary resolution proves owner/name cleanly; no network is touched.
mkdir -p "$TMP/fake-gh" "$TMP/gh"
cat > "$TMP/fake-gh/gh" <<'GH'
#!/usr/bin/env bash
set -euo pipefail
[ "${1:-}" = "pr" ] && [ "${2:-}" = "view" ] || exit 1
url="$3"
key="$(printf '%s' "$url" | tr '/:' '__')"
file="${FAKE_GH_DIR:-}/$key"
[ -f "$file" ] || exit 1
state="$(cat "$file")"
IFS=$'\t' read -r st oid href bref merged rurl <<< "$state"
printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$st" "$oid" "$href" "$bref" "$merged" "$rurl"
GH
chmod +x "$TMP/fake-gh/gh"
export PATH="$TMP/fake-gh:$PATH"
export FAKE_GH_DIR="$TMP/gh"
gh_key() { printf '%s' "$1" | tr '/:' '__'; }
set_pr_state() { # <url> <state> <head-sha> <head-branch> <base> [mergedAt]
  printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$2" "$3" "$4" "$5" "${6:-2026-01-01T00:00:00Z}" "$1" > "$FAKE_GH_DIR/$(gh_key "$1")"
}
WEB_PR="https://github.com/fixture/web/pull/11"
API_PR="https://github.com/fixture/api/pull/12"

# Fake project-owned runtime teardown (edit only the disposable project file).
cat > "$WS/scripts/workspace-worktrees/remove" <<'STOP'
#!/usr/bin/env bash
[ "${FAKE_STOP_FAIL:-0}" = "1" ] && { printf 'stop failed\n' >&2; exit 1; }
printf '%s\n' "$WW_SLUG" >> "${FAKE_STOP_LOG:-/dev/null}"
exit 0
STOP
chmod +x "$WS/scripts/workspace-worktrees/remove"
export FAKE_STOP_LOG="$TMP/p3-stop.log"
: > "$FAKE_STOP_LOG"

"$CREATE" feat/p3 --working web,api --supporting lib --exclude extra >"$TMP/p3-create.out" 2>"$TMP/p3-create.err"; rc=$?
expect_rc "p3 fixture creates complete workspace" 0 "$rc"
P3ROOT="$TMP/worktrees/ws/feat-p3"
P3MAN="$P3ROOT/.sassywares/workspace-worktree/manifest.tsv"
P3META="$P3ROOT/.sassywares/workspace-worktree"
git_q -C "$WS/web" remote set-url origin https://github.com/fixture/web.git
git_q -C "$WS/api" remote set-url origin https://github.com/fixture/api.git
# Offline transport for later fixture fetches despite GitHub-shaped remote URLs;
# git config --get remote.origin.url still reports the literal GitHub slug.
git config --global url."$TMP/web.git".insteadOf https://github.com/fixture/web.git
git config --global url."$TMP/api.git".insteadOf https://github.com/fixture/api.git
P3_WEB_HEAD="$(git -C "$P3ROOT/web" rev-parse HEAD)"
P3_API_HEAD="$(git -C "$P3ROOT/api" rev-parse HEAD)"
P3_TAG_REF="$(git -C "$P3ROOT/web" rev-parse HEAD)"
api_origin_before="$(git -C "$TMP/api.git" for-each-ref)"
web_origin_before="$(git -C "$TMP/web.git" for-each-ref)"
lib_origin_before="$(git -C "$TMP/lib.git" for-each-ref)"
web_primary_head_before="$(git -C "$WS/web" rev-parse HEAD)"

# Baseline preview is deterministic and read-only; apply requires the digest.
printf 'worktree edit\n' >> "$P3ROOT/docs/plans/a.md"
P3_META_BEFORE="$(meta_digest "$P3META")"
"$RECONCILE" feat/p3 >"$TMP/p3-prev1.out" 2>"$TMP/p3-prev1.err"; rc=$?
expect_rc "p3 reconcile preview exits 0" 0 "$rc"
expect_contains "p3 preview classifies one-sided edit as apply" "apply     docs/plans/a.md" "$(cat "$TMP/p3-prev1.out")"
expect_contains "p3 preview prints a plan digest" "plan digest:" "$(cat "$TMP/p3-prev1.out")"
P3_DIGEST="$(awk '/^plan digest:/{print $3}' "$TMP/p3-prev1.out")"
"$RECONCILE" feat/p3 >"$TMP/p3-prev2.out" 2>/dev/null
expect "p3 preview is deterministic and read-only" "$(cat "$TMP/p3-prev1.out")" "$(cat "$TMP/p3-prev2.out")"
expect "p3 preview leaves workspace metadata byte-identical" "$P3_META_BEFORE" "$(meta_digest "$P3META")"
expect "p3 preview leaves primary unchanged" "# plan" "$(cat "$WS/docs/plans/a.md")"
printf '# plan\n' > "$WS/docs/plans/a.md"
P3_META_BEFORE="$(meta_digest "$P3META")"
"$RECONCILE" feat/p3 --apply --plan deadbeef >/dev/null 2>"$TMP/p3-baddigest.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3 apply refuses a wrong plan digest" || fail "p3 apply refuses a wrong plan digest"
expect_contains "p3 wrong digest explains re-preview" "re-preview" "$(cat "$TMP/p3-baddigest.err")"
expect "p3 wrong digest leaves primary unchanged" "# plan" "$(cat "$WS/docs/plans/a.md")"
expect "p3 wrong digest leaves workspace metadata byte-identical" "$P3_META_BEFORE" "$(meta_digest "$P3META")"
"$RECONCILE" feat/p3 --apply --plan "$P3_DIGEST" >"$TMP/p3-apply.out" 2>"$TMP/p3-apply.err"; rc=$?
expect_rc "p3 reconcile apply exits 0" 0 "$rc"
expect "p3 apply carries safe change to primary" $'# plan\nworktree edit' "$(cat "$WS/docs/plans/a.md")"
expect "p3 apply updates baseline" $'# plan\nworktree edit' "$(cat "$P3ROOT/.sassywares/workspace-worktree/baseline/docs/plans/a.md")"
"$RECONCILE" feat/p3 --check >/dev/null 2>&1; expect_rc "p3 replay check is clean" 0 "$?"
"$RECONCILE" feat/p3 --apply --plan "$P3_DIGEST" >/dev/null 2>"$TMP/p3-replay.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3 stale digest replay is refused" || fail "p3 stale digest replay is refused"
"$RECONCILE" feat/p3 >"$TMP/p3-prev-after.out" 2>/dev/null
expect_contains "p3 replay preview has no pending change" "summary: 0 change(s), 0 conflict(s)" "$(cat "$TMP/p3-prev-after.out")"

# Deletion preview is an approved apply row; declining leaves the primary file.
rm -f "$P3ROOT/docs/plans/b.md"
"$RECONCILE" feat/p3 >"$TMP/p3-del-prev.out" 2>/dev/null
expect_contains "p3 deletion preview classifies apply" "apply     docs/plans/b.md" "$(cat "$TMP/p3-del-prev.out")"
expect_contains "p3 deletion preview names primary deletion" "docs/plans/b.md (delete in primary)" "$(cat "$TMP/p3-del-prev.out")"
[ -f "$WS/docs/plans/b.md" ] && pass "p3 declined deletion wrote nothing to primary" || fail "p3 declined deletion wrote nothing to primary"
# Restore workspace b.md to baseline so later conflict/snapshot tests see a clean copy.
cp "$P3ROOT/.sassywares/workspace-worktree/baseline/docs/plans/b.md" "$P3ROOT/docs/plans/b.md"

# Conflict preserves both sides and writes nothing; snapshot/remove stay blocked.
printf 'primary conflict\n' >> "$WS/docs/plans/a.md"
printf 'workspace conflict\n' >> "$P3ROOT/docs/plans/a.md"
P3_META_BEFORE="$(meta_digest "$P3META")"
"$RECONCILE" feat/p3 >"$TMP/p3-conflict-prev.out" 2>/dev/null
expect_contains "p3 conflict preview names conflict" "conflict  docs/plans/a.md" "$(cat "$TMP/p3-conflict-prev.out")"
P3_CONFLICT_DIGEST="$(awk '/^plan digest:/{print $3}' "$TMP/p3-conflict-prev.out")"
"$RECONCILE" feat/p3 --apply --plan "$P3_CONFLICT_DIGEST" >/dev/null 2>"$TMP/p3-conflict.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3 conflict apply refuses" || fail "p3 conflict apply refuses"
expect_contains "p3 conflict refusal says both preserved" "both versions were preserved" "$(cat "$TMP/p3-conflict.err")"
expect "p3 conflict keeps primary version" "primary conflict" "$(tail -n 1 "$WS/docs/plans/a.md")"
expect "p3 conflict keeps workspace version" "workspace conflict" "$(tail -n 1 "$P3ROOT/docs/plans/a.md")"
expect "p3 conflict write leaves metadata byte-identical" "$P3_META_BEFORE" "$(meta_digest "$P3META")"
"$WREMOVE" feat/p3 --apply --auto >/dev/null 2>"$TMP/p3-conflict-remove.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3 conflict blocks group removal" || fail "p3 conflict blocks group removal"
expect_contains "p3 blocked removal names unreconciled" "unreconciled or in conflict" "$(cat "$TMP/p3-conflict-remove.err")"
expect "p3 blocked removal leaves workspace metadata byte-identical" "$P3_META_BEFORE" "$(meta_digest "$P3META")"
# Converge both sides to the same content, then apply only the baseline update.
printf '# converged\n' > "$WS/docs/plans/a.md"
printf '# converged\n' > "$P3ROOT/docs/plans/a.md"
"$RECONCILE" feat/p3 >"$TMP/p3-conv.out" 2>/dev/null
expect_contains "p3 converged preview classifies converged" "converged docs/plans/a.md" "$(cat "$TMP/p3-conv.out")"
P3_CONV_DIGEST="$(awk '/^plan digest:/{print $3}' "$TMP/p3-conv.out")"
"$RECONCILE" feat/p3 --apply --plan "$P3_CONV_DIGEST" >/dev/null 2>"$TMP/p3-conv.err"; rc=$?
expect_rc "p3 converged apply succeeds" 0 "$rc"
"$RECONCILE" feat/p3 --check >/dev/null 2>&1; expect_rc "p3 reconciled baseline checks clean" 0 "$?"

# Prune off does nothing; merged delivery with failed hooks is refused.
cp "$WS/.sassywares/config.yaml" "$TMP/p3-config-on.yaml"
sed 's/^  prune: true$/  prune: false/' "$WS/.sassywares/config.yaml" > "$TMP/p3-config-off.yaml"
cp "$TMP/p3-config-off.yaml" "$WS/.sassywares/config.yaml"
(cd "$P3ROOT/web" && "$CLEANUP" feat/p3) >"$TMP/p3-prune-off.out" 2>"$TMP/p3-prune-off.err"; rc=$?
expect_rc "p3 prune off exits 0" 0 "$rc"
expect_contains "p3 prune off names the switch" "worktrees.prune is off" "$(cat "$TMP/p3-prune-off.out")"
[ -d "$P3ROOT/web" ] && pass "p3 prune off leaves workspace intact" || fail "p3 prune off leaves workspace intact"
cp "$TMP/p3-config-on.yaml" "$WS/.sassywares/config.yaml"
# Auto prune is also off when worktrees.enabled is false.
sed 's/^  enabled: true$/  enabled: false/' "$TMP/p3-config-on.yaml" > "$WS/.sassywares/config.yaml"
"$WREMOVE" feat/p3 --apply --auto >/dev/null 2>"$TMP/p3-auto-disabled.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3 auto prune refuses worktrees.enabled false" || fail "p3 auto prune refuses worktrees.enabled false"
expect_contains "p3 disabled auto names enabled" "worktrees.enabled is not true" "$(cat "$TMP/p3-auto-disabled.err")"
cp "$TMP/p3-config-on.yaml" "$WS/.sassywares/config.yaml"
# A broken workspace toolbox fails closed instead of reading as prune-off.
cp "$WS/.sassywares/workspace/worktree/_lib.sh" "$TMP/p3-lib.bak"
printf '\nif broken shell syntax then\n' >> "$WS/.sassywares/workspace/worktree/_lib.sh"
(cd "$P3ROOT/web" && "$CLEANUP" feat/p3) >"$TMP/p3-broken-lib.err" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "p3 broken toolbox refuses cleanup" || fail "p3 broken toolbox refuses cleanup"
expect_contains "p3 broken toolbox does not report prune off" "broken workspace toolbox or config" "$(cat "$TMP/p3-broken-lib.err")"
cp "$TMP/p3-lib.bak" "$WS/.sassywares/workspace/worktree/_lib.sh"
chmod +x "$WS/.sassywares/workspace/worktree/_lib.sh"

set_pr_state "$WEB_PR" MERGED "$P3_WEB_HEAD" feat/p3 develop
"$DELIVER" feat/p3 --repo web --outcome merged --commit "$P3_WEB_HEAD" --pr "$WEB_PR" --from after_merge --checkout "$P3ROOT/web" --hooks failed >/dev/null 2>"$TMP/p3-hookfail.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3 failed hook delivery is refused" || fail "p3 failed hook delivery is refused"
expect_contains "p3 hook refusal names hooks" "requires --hooks ok" "$(cat "$TMP/p3-hookfail.err")"
# Live PR proof refusals: missing, wrong head/branch/base/repo and advanced HEAD never record proof.
rm -f "$FAKE_GH_DIR/$(gh_key "$WEB_PR")"
"$DELIVER" feat/p3 --repo web --outcome merged --commit "$P3_WEB_HEAD" --pr "$WEB_PR" --from after_merge --checkout "$P3ROOT/web" --hooks ok >/dev/null 2>"$TMP/p3-pr-missing.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3 missing PR record refuses merged delivery" || fail "p3 missing PR record refuses merged delivery"
expect_contains "p3 missing PR names live proof" "cannot read live PR" "$(cat "$TMP/p3-pr-missing.err")"
set_pr_state "$WEB_PR" MERGED "0000000000000000000000000000000000000000" feat/p3 develop
"$DELIVER" feat/p3 --repo web --outcome merged --commit "$P3_WEB_HEAD" --pr "$WEB_PR" --from after_merge --checkout "$P3ROOT/web" --hooks ok >/dev/null 2>"$TMP/p3-pr-wronghead.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3 wrong PR head refuses merged delivery" || fail "p3 wrong PR head refuses merged delivery"
expect_contains "p3 wrong PR head names stale proof" "stale or advanced PR proof refused" "$(cat "$TMP/p3-pr-wronghead.err")"
set_pr_state "$WEB_PR" MERGED "$P3_WEB_HEAD" feat/other develop
"$DELIVER" feat/p3 --repo web --outcome merged --commit "$P3_WEB_HEAD" --pr "$WEB_PR" --from after_merge --checkout "$P3ROOT/web" --hooks ok >/dev/null 2>"$TMP/p3-pr-wrongbranch.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3 wrong PR branch refuses merged delivery" || fail "p3 wrong PR branch refuses merged delivery"
expect_contains "p3 wrong PR branch names branch" "head branch" "$(cat "$TMP/p3-pr-wrongbranch.err")"
set_pr_state "$WEB_PR" MERGED "$P3_WEB_HEAD" feat/p3 main
"$DELIVER" feat/p3 --repo web --outcome merged --commit "$P3_WEB_HEAD" --pr "$WEB_PR" --from after_merge --checkout "$P3ROOT/web" --hooks ok >/dev/null 2>"$TMP/p3-pr-wrongbase.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3 wrong PR base refuses merged delivery" || fail "p3 wrong PR base refuses merged delivery"
expect_contains "p3 wrong PR base names base" "base 'main'" "$(cat "$TMP/p3-pr-wrongbase.err")"
set_pr_state "$WEB_PR" MERGED "$P3_WEB_HEAD" feat/p3 develop
"$DELIVER" feat/p3 --repo web --outcome merged --commit "$P3_WEB_HEAD" --pr "$API_PR" --from after_merge --checkout "$P3ROOT/web" --hooks ok >/dev/null 2>"$TMP/p3-pr-cross.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3 cross-repo PR refuses merged delivery" || fail "p3 cross-repo PR refuses merged delivery"
expect_contains "p3 cross-repo proof names repo mismatch" "does not match repo 'web'" "$(cat "$TMP/p3-pr-cross.err")"
"$DELIVER" feat/p3 --repo web --outcome merged --commit "$P3_WEB_HEAD" --pr "$WEB_PR" --from after_merge --checkout "$P3ROOT/api" --hooks ok >/dev/null 2>"$TMP/p3-wrongcheckout.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3 wrong checkout refuses merged delivery" || fail "p3 wrong checkout refuses merged delivery"
expect_contains "p3 wrong checkout names managed checkout" "is not the managed checkout for 'web'" "$(cat "$TMP/p3-wrongcheckout.err")"
git_q -C "$P3ROOT/web" commit -q --allow-empty -m "advanced checkout head"
P3_ADVANCED="$(git -C "$P3ROOT/web" rev-parse HEAD)"
"$DELIVER" feat/p3 --repo web --outcome merged --commit "$P3_WEB_HEAD" --pr "$WEB_PR" --from after_merge --checkout "$P3ROOT/web" --hooks ok >/dev/null 2>"$TMP/p3-advanced.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3 advanced local HEAD refuses merged delivery" || fail "p3 advanced local HEAD refuses merged delivery"
expect_contains "p3 advanced HEAD names observed commit mismatch" "does not match observed delivered commit" "$(cat "$TMP/p3-advanced.err")"
git_q -C "$P3ROOT/web" reset -q --hard "$P3_WEB_HEAD"
"$DELIVER" feat/p3 --repo web --outcome merged --commit "$P3_WEB_HEAD" --pr "$WEB_PR" --from after_merge --checkout "$P3ROOT/web" --hooks ok >/dev/null 2>"$TMP/p3-deliver-web.err"; rc=$?
expect_rc "p3 web merged delivery recorded after hooks ok" 0 "$rc"
# First PR merged, second still undelivered: cleanup exits 0 with expected retention and leaves all checkouts.
(cd "$P3ROOT/web" && "$CLEANUP" feat/p3 --pr "$WEB_PR" --head "$P3_WEB_HEAD" --hooks ok) >"$TMP/p3-first-cleanup.out" 2>"$TMP/p3-first-cleanup.err"; rc=$?
expect_rc "p3 first merged cleanup reports non-failing retention" 0 "$rc"
expect_contains "p3 first merged cleanup says retained expected" "retained (expected)" "$(cat "$TMP/p3-first-cleanup.out")"
[ -d "$P3ROOT/web" ] && [ -d "$P3ROOT/api" ] && [ -d "$P3ROOT/lib" ]   && pass "p3 first merged cleanup left every checkout path" || fail "p3 first merged cleanup left every checkout path"
[ ! -s "$FAKE_STOP_LOG" ] && pass "p3 first merged cleanup did not run teardown" || fail "p3 first merged cleanup did not run teardown"
# Pending plus a dirty member is not expected retention: cleanup must fail,
# report both blockers, and preserve the group.
printf 'dirty pending\n' >> "$P3ROOT/api/README"
(cd "$P3ROOT/web" && "$CLEANUP" feat/p3 --pr "$WEB_PR" --head "$P3_WEB_HEAD" --hooks ok) >"$TMP/p3-pending-dirty.out" 2>"$TMP/p3-pending-dirty.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3 pending plus dirty cleanup is nonzero" || fail "p3 pending plus dirty cleanup is nonzero"
expect_contains "p3 pending plus dirty reports pending delivery" "api has no proven delivery" "$(cat "$TMP/p3-pending-dirty.out" "$TMP/p3-pending-dirty.err")"
expect_contains "p3 pending plus dirty reports dirty member" "api has uncommitted changes" "$(cat "$TMP/p3-pending-dirty.out" "$TMP/p3-pending-dirty.err")"
[ -d "$P3ROOT/web" ] && [ -d "$P3ROOT/api" ] && [ -d "$P3ROOT/lib" ]   && pass "p3 pending plus dirty cleanup preserved the group" || fail "p3 pending plus dirty cleanup preserved the group"
git -C "$P3ROOT/api" checkout -- README
# Direct auto prune still reports the pending blocker non-zero.
"$WREMOVE" feat/p3 --apply --auto >/dev/null 2>"$TMP/p3-one-merged.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3 one merged pending repo keeps group" || fail "p3 one merged pending repo keeps group"
expect_contains "p3 one merged names missing proof" "api has no proven delivery" "$(cat "$TMP/p3-one-merged.err")"
[ -d "$P3ROOT/api" ] && [ -d "$P3ROOT/lib" ] && pass "p3 blocked prune removed nothing" || fail "p3 blocked prune removed nothing"
[ ! -s "$FAKE_STOP_LOG" ] && pass "p3 blocked prune did not run teardown" || fail "p3 blocked prune did not run teardown"
# Unknown outcome also blocks.
"$DELIVER" feat/p3 --repo api --outcome unknown >/dev/null 2>&1
(cd "$P3ROOT/web" && "$CLEANUP" feat/p3 --pr "$WEB_PR" --head "$P3_WEB_HEAD" --hooks ok) >"$TMP/p3-cleanup-unknown.out" 2>"$TMP/p3-cleanup-unknown.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3 unknown cleanup is nonzero" || fail "p3 unknown cleanup is nonzero"
expect_contains "p3 unknown cleanup reports outcome" "outcome is 'unknown'" "$(cat "$TMP/p3-cleanup-unknown.out" "$TMP/p3-cleanup-unknown.err")"
[ -d "$P3ROOT/web" ] && [ -d "$P3ROOT/api" ] && [ -d "$P3ROOT/lib" ]   && pass "p3 unknown cleanup preserved the group" || fail "p3 unknown cleanup preserved the group"
"$WREMOVE" feat/p3 --apply --auto >/dev/null 2>"$TMP/p3-unknown.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3 unknown delivery keeps group" || fail "p3 unknown delivery keeps group"
expect_contains "p3 unknown names outcome" "outcome is 'unknown'" "$(cat "$TMP/p3-unknown.err")"
# A failed delivery outcome is also a hard blocker, not expected retention.
"$DELIVER" feat/p3 --repo api --outcome failed >/dev/null 2>&1
(cd "$P3ROOT/web" && "$CLEANUP" feat/p3 --pr "$WEB_PR" --head "$P3_WEB_HEAD" --hooks ok) >"$TMP/p3-cleanup-failed.out" 2>"$TMP/p3-cleanup-failed.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3 failed cleanup is nonzero" || fail "p3 failed cleanup is nonzero"
expect_contains "p3 failed cleanup reports outcome" "outcome is 'failed'" "$(cat "$TMP/p3-cleanup-failed.out" "$TMP/p3-cleanup-failed.err")"
[ -d "$P3ROOT/web" ] && [ -d "$P3ROOT/api" ] && [ -d "$P3ROOT/lib" ]   && pass "p3 failed cleanup preserved the group" || fail "p3 failed cleanup preserved the group"
set_pr_state "$API_PR" MERGED "$P3_API_HEAD" feat/p3 main
"$DELIVER" feat/p3 --repo api --outcome merged --commit "$P3_API_HEAD" --pr "$API_PR" --from after_merge --checkout "$P3ROOT/api" --hooks ok >/dev/null 2>&1
# Dirty working repo blocks.
printf 'dirty\n' >> "$P3ROOT/api/README"
"$WREMOVE" feat/p3 --apply --auto >/dev/null 2>"$TMP/p3-dirty.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3 dirty member blocks prune" || fail "p3 dirty member blocks prune"
expect_contains "p3 dirty blocker names repo" "api has uncommitted changes" "$(cat "$TMP/p3-dirty.err")"
git -C "$P3ROOT/api" checkout -- README
# Unpublished supporting commit blocks.
printf 'unpublished\n' >> "$P3ROOT/lib/README"
git_q -C "$P3ROOT/lib" commit -aqm "supporting unpublished"
"$WREMOVE" feat/p3 --apply --auto >/dev/null 2>"$TMP/p3-support.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3 unpublished supporting repo blocks prune" || fail "p3 unpublished supporting repo blocks prune"
expect_contains "p3 supporting blocker names repo" "supporting repo 'lib'" "$(cat "$TMP/p3-support.err")"
git -C "$P3ROOT/lib" reset -q --hard "$LIB_BASE_SHA"
# Unreconciled workspace file blocks.
printf 'unreconciled\n' >> "$P3ROOT/AGENTS.md"
"$WREMOVE" feat/p3 --apply --auto >/dev/null 2>"$TMP/p3-unrec.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3 unreconciled file blocks prune" || fail "p3 unreconciled file blocks prune"
expect_contains "p3 unreconciled blocker names reconciliation" "unreconciled or in conflict" "$(cat "$TMP/p3-unrec.err")"
"$RECONCILE" feat/p3 >"$TMP/p3-unrec-prev.out" 2>/dev/null
P3_UNREC_DIGEST="$(awk '/^plan digest:/{print $3}' "$TMP/p3-unrec-prev.out")"
"$RECONCILE" feat/p3 --apply --plan "$P3_UNREC_DIGEST" >/dev/null 2>&1
# Runtime teardown failure blocks and removes nothing.
FAKE_STOP_FAIL=1 "$WREMOVE" feat/p3 --apply --auto >/dev/null 2>"$TMP/p3-stopfail.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3 failed runtime teardown blocks prune" || fail "p3 failed runtime teardown blocks prune"
expect_contains "p3 teardown failure says checkouts retained" "checkouts and edits retained" "$(cat "$TMP/p3-stopfail.err")"
[ -d "$P3ROOT/web" ] && pass "p3 teardown failure left workspace intact" || fail "p3 teardown failure left workspace intact"
# Auto prune via cleanup after merged PR + hooks ok removes only this group, retains branches.
(cd "$P3ROOT/web" && "$CLEANUP" feat/p3 --pr "$WEB_PR" --head "$P3_WEB_HEAD" --hooks ok) >"$TMP/p3-cleanup.out" 2>"$TMP/p3-cleanup.err"; rc=$?
expect_rc "p3 cleanup final prune exits 0" 0 "$rc"
expect_contains "p3 cleanup reports removed workspace" "removed managed workspace" "$(cat "$TMP/p3-cleanup.out")"
[ ! -e "$P3ROOT" ] && pass "p3 cleanup removed only its managed root" || fail "p3 cleanup removed only its managed root"
[ "$(git -C "$WS/web" rev-parse --verify refs/heads/feat/p3 2>/dev/null || true)" = "$P3_WEB_HEAD" ] \
  && pass "p3 prune retained web feature branch ref" || fail "p3 prune retained web feature branch ref"
[ "$(git -C "$WS/api" rev-parse --verify refs/heads/feat/p3 2>/dev/null || true)" = "$P3_API_HEAD" ] \
  && pass "p3 prune retained api feature branch ref" || fail "p3 prune retained api feature branch ref"
expect "p3 prune left primary web HEAD unchanged" "$web_primary_head_before" "$(git -C "$WS/web" rev-parse HEAD)"
expect "p3 prune never touched api origin refs" "$api_origin_before" "$(git -C "$TMP/api.git" for-each-ref)"
expect "p3 prune never touched web origin refs" "$web_origin_before" "$(git -C "$TMP/web.git" for-each-ref)"
expect "p3 prune never touched lib origin refs" "$lib_origin_before" "$(git -C "$TMP/lib.git" for-each-ref)"
expect_contains "p3 teardown ran with the slug" "feat-p3" "$(cat "$FAKE_STOP_LOG")"
"$LIST" --env feat/p3 >/dev/null 2>&1; expect_rc "p3 pruned workspace no longer resolves" 3 "$?"

# Snapshot still refuses any managed root before writing a mirror.
"$CREATE" feat/p3snap --working web >/dev/null 2>"$TMP/p3snap-create.err"; rc=$?
expect_rc "p3 snapshot fixture creates workspace" 0 "$rc"
SROOT="$TMP/worktrees/ws/feat-p3snap"
mkdir -p "$SROOT/.sassywares/workspace"
cp "$SETUP/assets/snapshot" "$SROOT/.sassywares/workspace/snapshot"
chmod +x "$SROOT/.sassywares/workspace/snapshot"
(cd "$SROOT" && ./.sassywares/workspace/snapshot >/dev/null 2>"$TMP/p3snap.err"); rc=$?
[ "$rc" -ne 0 ] && pass "p3 snapshot guard still refuses managed root" || fail "p3 snapshot guard still refuses managed root"
expect_contains "p3 snapshot guard names primary/reconcile" "snapshot from the primary workspace after reconciliation" "$(cat "$TMP/p3snap.err")"
[ ! -d "$SROOT/.sassywares/workspace/mirror" ] && pass "p3 refused snapshot wrote no mirror" || fail "p3 refused snapshot wrote no mirror"

# 12. Unchanged proof requires a clean tree at the recorded base; dirty or advanced work is refused.
"$CREATE" feat/p3unch --working web >/dev/null 2>"$TMP/p3unch-create.err"; rc=$?
expect_rc "p3unch fixture creates workspace" 0 "$rc"
UROOT="$TMP/worktrees/ws/feat-p3unch"
UBASE="$(git -C "$UROOT/web" rev-parse HEAD)"
"$DELIVER" feat/p3unch --repo web --outcome unchanged >/dev/null 2>"$TMP/p3unch-ok.err"; rc=$?
expect_rc "p3unch clean base records unchanged" 0 "$rc"
printf 'dirty\n' >> "$UROOT/web/README"
"$DELIVER" feat/p3unch --repo web --outcome unchanged >/dev/null 2>"$TMP/p3unch-dirty.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3unch dirty tree refuses unchanged" || fail "p3unch dirty tree refuses unchanged"
expect_contains "p3unch dirty names clean requirement" "clean working tree" "$(cat "$TMP/p3unch-dirty.err")"
rm -f "$UROOT/web/README"
git_q -C "$UROOT/web" commit -q --allow-empty -m "advanced beyond base"
"$DELIVER" feat/p3unch --repo web --outcome unchanged >/dev/null 2>"$TMP/p3unch-ahead.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3unch advanced HEAD refuses unchanged" || fail "p3unch advanced HEAD refuses unchanged"
expect_contains "p3unch advanced names recorded base" "recorded base $UBASE" "$(cat "$TMP/p3unch-ahead.err")"
git_q -C "$UROOT/web" reset -q --hard "$UBASE"
"$WREMOVE" feat/p3unch --apply --auto >/dev/null 2>"$TMP/p3unch-remove.err"; rc=$?
expect_rc "p3unch clean unchanged workspace prunes" 0 "$rc"
[ ! -e "$UROOT" ] && pass "p3unch prune removed workspace root" || fail "p3unch prune removed workspace root"
expect "p3unch prune retained web branch" "$UBASE" "$(git -C "$WS/web" rev-parse --verify refs/heads/feat/p3unch)"

# 13. Failed hooks and partial post-stop removal retry safely with private state.
"$CREATE" feat/p3partial --working web,api >/dev/null 2>"$TMP/p3partial-create.err"; rc=$?
expect_rc "p3partial fixture creates workspace" 0 "$rc"
PROOT="$TMP/worktrees/ws/feat-p3partial"
PWEB_HEAD="$(git -C "$PROOT/web" rev-parse HEAD)"
PAPI_HEAD="$(git -C "$PROOT/api" rev-parse HEAD)"
set_pr_state "$WEB_PR" MERGED "$PWEB_HEAD" feat/p3partial develop
set_pr_state "$API_PR" MERGED "$PAPI_HEAD" feat/p3partial main
"$DELIVER" feat/p3partial --repo web --outcome merged --commit "$PWEB_HEAD" --pr "$WEB_PR" --from after_merge --checkout "$PROOT/web" --hooks ok >/dev/null 2>&1
"$DELIVER" feat/p3partial --repo api --outcome merged --commit "$PAPI_HEAD" --pr "$API_PR" --from after_merge --checkout "$PROOT/api" --hooks ok >/dev/null 2>&1
mkdir -p "$TMP/fail-remove-bin"
cat > "$TMP/fail-remove-bin/git" <<'FAILREMOVE'
#!/usr/bin/env bash
if [ "${3:-}" = worktree ] && [ "${4:-}" = remove ] && [[ "${5:-}" == */api ]]; then
  printf 'fixture: Git removal blocked\n' >&2
  exit 1
fi
exec "$REAL_GIT" "$@"
FAILREMOVE
chmod +x "$TMP/fail-remove-bin/git"
REAL_GIT="$(command -v git)" PATH="$TMP/fail-remove-bin:$PATH" "$WREMOVE" feat/p3partial --apply --auto >"$TMP/p3partial-partial.out" 2>"$TMP/p3partial-partial.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3partial post-stop failure exits non-zero" || fail "p3partial post-stop failure exits non-zero"
expect_contains "p3partial partial result explains retry" "partial removal" "$(cat "$TMP/p3partial-partial.err")"
[ ! -e "$PROOT/web" ] && [ -d "$PROOT/api" ] && [ -d "$PROOT" ]   && pass "p3partial first attempt removed only the first member" || fail "p3partial first attempt removed only the first member"
expect "p3partial web branch survived partial failure" "$PWEB_HEAD" "$(git -C "$WS/web" rev-parse --verify refs/heads/feat/p3partial)"
expect "p3partial api branch survived partial failure" "$PAPI_HEAD" "$(git -C "$WS/api" rev-parse --verify refs/heads/feat/p3partial)"
[ "$(grep -c '^feat-p3partial$' "$FAKE_STOP_LOG")" = "1" ]   && pass "p3partial stop ran once before partial failure" || fail "p3partial stop ran once before partial failure"
"$WREMOVE" feat/p3partial --apply --auto >"$TMP/p3partial-retry.out" 2>"$TMP/p3partial-retry.err"; rc=$?
expect_rc "p3partial retry completes" 0 "$rc"
[ ! -e "$PROOT" ] && pass "p3partial retry removed remaining member and root" || fail "p3partial retry removed remaining member and root"
expect "p3partial web branch survived retry" "$PWEB_HEAD" "$(git -C "$WS/web" rev-parse --verify refs/heads/feat/p3partial)"
expect "p3partial api branch survived retry" "$PAPI_HEAD" "$(git -C "$WS/api" rev-parse --verify refs/heads/feat/p3partial)"
[ "$(grep -c '^feat-p3partial$' "$FAKE_STOP_LOG")" = "1" ]   && pass "p3partial retry did not repeat teardown" || fail "p3partial retry did not repeat teardown"

# 14. Forged manifest rows, out-of-scope paths and symlinks refuse before writes.
: > "$FAKE_STOP_LOG"
"$CREATE" feat/p3guard --working web >/dev/null 2>"$TMP/p3guard-create.err"; rc=$?
expect_rc "p3guard fixture creates workspace" 0 "$rc"
GROOT="$TMP/worktrees/ws/feat-p3guard"
GMAN="$GROOT/.sassywares/workspace-worktree/manifest.tsv"
cp "$GMAN" "$TMP/p3guard-manifest.bak"
cp "$WS/AGENTS.md" "$TMP/p3guard-agents.bak"
GPRIMARY_BEFORE="$(cat "$WS/AGENTS.md")"
printf 'copy\tREADME.md\tfile\n' >> "$GMAN"
GMETA_BEFORE="$(meta_digest "$GROOT/.sassywares/workspace-worktree")"
"$RECONCILE" feat/p3guard >/dev/null 2>"$TMP/p3guard-forged-rec.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3guard forged copy row refuses reconcile" || fail "p3guard forged copy row refuses reconcile"
expect_contains "p3guard forged reconcile names surface mismatch" "manifest copy surface does not match" "$(cat "$TMP/p3guard-forged-rec.err")"
"$WREMOVE" feat/p3guard --apply --auto >"$TMP/p3guard-forged-rm.out" 2>"$TMP/p3guard-forged-rm.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3guard forged copy row refuses removal apply" || fail "p3guard forged copy row refuses removal apply"
expect_contains "p3guard forged removal names manifest rows" "manifest copy/file rows" "$(cat "$TMP/p3guard-forged-rm.err")"
expect "p3guard forged refusal left metadata byte-identical" "$GMETA_BEFORE" "$(meta_digest "$GROOT/.sassywares/workspace-worktree")"
[ -d "$GROOT" ] && [ ! -s "$FAKE_STOP_LOG" ] && pass "p3guard forged refusal changed nothing" || fail "p3guard forged refusal changed nothing"
cp "$TMP/p3guard-manifest.bak" "$GMAN"
printf 'file\t.sassywares/config.yaml\t%s\t.sassywares/config.yaml\n' "$(printf '%064d' 0)" >> "$GMAN"
"$WREMOVE" feat/p3guard >"$TMP/p3guard-meta-rm.out" 2>&1; rc=$?
expect_rc "p3guard metadata file row preview reports blocked" 0 "$rc"
expect_contains "p3guard metadata row names suite-owned path" "suite-owned" "$(cat "$TMP/p3guard-meta-rm.out")"
expect_contains "p3guard metadata row preview says blocked" "preflight: blocked" "$(cat "$TMP/p3guard-meta-rm.out")"
cp "$TMP/p3guard-manifest.bak" "$GMAN"
# Primary approved copy path symlink refuses create before mkdir.
rm -f "$WS/AGENTS.md"
ln -s "$TMP/p3guard-agents.bak" "$WS/AGENTS.md"
"$CREATE" feat/p3sym --working web >/dev/null 2>"$TMP/p3sym-create.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3guard primary copy symlink refuses create" || fail "p3guard primary copy symlink refuses create"
expect_contains "p3guard primary copy symlink names refusal" "approved copy path 'AGENTS.md' is a symlink — refused" "$(cat "$TMP/p3sym-create.err")"
[ ! -e "$TMP/worktrees/ws/feat-p3sym" ] && pass "p3guard symlink refusal created no root" || fail "p3guard symlink refusal created no root"
rm -f "$WS/AGENTS.md"
cp "$TMP/p3guard-agents.bak" "$WS/AGENTS.md"
# Workspace approved file replaced by symlink refuses reconcile/remove before writes.
rm -f "$GROOT/AGENTS.md"
ln -s "$WS/AGENTS.md" "$GROOT/AGENTS.md"
GMETA_BEFORE="$(meta_digest "$GROOT/.sassywares/workspace-worktree")"
"$RECONCILE" feat/p3guard >/dev/null 2>"$TMP/p3guard-sym-rec.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3guard workspace symlink refuses reconcile" || fail "p3guard workspace symlink refuses reconcile"
expect_contains "p3guard workspace symlink names symlink" "symlink" "$(cat "$TMP/p3guard-sym-rec.err")"
"$WREMOVE" feat/p3guard --apply --auto >"$TMP/p3guard-sym-rm.out" 2>"$TMP/p3guard-sym-rm.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p3guard workspace symlink refuses removal apply" || fail "p3guard workspace symlink refuses removal apply"
expect "p3guard symlink refusal left metadata byte-identical" "$GMETA_BEFORE" "$(meta_digest "$GROOT/.sassywares/workspace-worktree")"
expect "p3guard symlink refusal left primary unchanged" "$GPRIMARY_BEFORE" "$(cat "$WS/AGENTS.md")"
[ -L "$GROOT/AGENTS.md" ] && [ -d "$GROOT" ] && pass "p3guard symlink refusal did not mutate workspace" || fail "p3guard symlink refusal did not mutate workspace"

# R01: the root and member lifecycle is ordered, scoped and retryable.
cp "$WS/.sassywares/config.yaml" "$TMP/r01-config"
cp "$ROOT_HOOK" "$TMP/r01-root-create"
cp "$WS/scripts/workspace-worktrees/remove" "$TMP/r01-root-remove"
export WW_TEST_LOG="$TMP/r01.log"
: > "$WW_TEST_LOG"
R01_ROOT="$TMP/worktrees/ws/feat-r01"
cat > "$TMP/r01-hook" <<'HOOK'
#!/usr/bin/env bash
set -euo pipefail
[ "$#" -eq 0 ]
op="${0##*/}"
if [ "$WW_REPO" = '@root' ]; then
  [ "$PWD" = "$WW_PRIMARY" ] && [ "$WW_PATH" = "$WW_ROOT" ] && [ "$WW_ROLE" = root ]
  [ -e "$WW_ROOT/web/.git" ] && [ -f "$WW_ROOT/AGENTS.md" ]
else
  [ "$PWD" = "$WW_PRIMARY/$WW_REPO" ] && [ "$WW_PATH" = "$WW_ROOT/$WW_REPO" ]
  [ -f "$WW_PATH/.git" ]
fi
[ "$WW_BRANCH" = feat/r01 ] && [ "$WW_SLUG" = feat-r01 ] && [ -n "$WW_NAMESPACE" ]
# A hook can read stdin without consuming the coordinator's member rows.
[ -z "$(cat)" ]
printf '%s:%s:%s:%s/%s\n' "$op" "$WW_REPO" "$WW_ROLE" "$WW_WORKING" "$WW_SUPPORTING" >> "$WW_TEST_LOG"
[ "${WW_TEST_FAIL:-}" != "$op:$WW_REPO" ]
HOOK
for r in api web lib; do
  mkdir -p "$WS/$r/scripts/r01"
  for op in create remove; do cp "$TMP/r01-hook" "$WS/$r/scripts/r01/$op"; chmod +x "$WS/$r/scripts/r01/$op"; done
done
cp "$TMP/r01-hook" "$ROOT_HOOK"
printf '# sassy-worktree-copy: AGENTS.md\n# sassy-worktree-copy: docs/plans\n' >> "$ROOT_HOOK"
cp "$TMP/r01-hook" "$WS/scripts/workspace-worktrees/remove"
awk '
  /^    (web|api|lib): \{\}$/ {
    sub(/ \{\}$/, "")
    print
    print "      create: scripts/r01/create"
    print "      remove: scripts/r01/remove"
    next
  }
  /^    extra: \{\}$/ { next }
  {print}
' "$TMP/r01-config" > "$WS/.sassywares/config.yaml"
"$DETECT" --root "$WS" --check >"$TMP/r01-check.out" 2>&1; rc=$?
expect_rc "r01 setup checks validate root and repo-relative hooks" 0 "$rc"
[ ! -s "$WW_TEST_LOG" ] && pass "r01 setup never ran hooks" || fail "r01 setup never ran hooks"
cp "$WS/.sassywares/config.yaml" "$TMP/r01-config-good"
awk '/^worktrees:$/ {print; print "  start: scripts/retired"; print "  stop: scripts/retired"; print "  copy: [AGENTS.md]"; next} {print}' \
  "$TMP/r01-config-good" > "$WS/.sassywares/config.yaml"
"$DETECT" --root "$WS" --sync --write --no-agents >"$TMP/r01-sync.out" 2>&1; rc=$?
expect_rc "r01 config sync writes successfully" 0 "$rc"
[ "$(grep -c -F 'create: scripts/r01/create' "$WS/.sassywares/config.yaml")" -eq 3 ] \
  && [ "$(grep -c -F 'remove: scripts/r01/remove' "$WS/.sassywares/config.yaml")" -eq 3 ] \
  && pass "r01 sync preserves all configured member hooks" || fail "r01 sync preserves all configured member hooks"
! grep -Eq '^  (start|stop|copy):' "$WS/.sassywares/config.yaml" \
  && pass "r01 sync retires old workspace keys" || fail "r01 sync retires old workspace keys"
"$DETECT" --root "$WS" --check >"$TMP/r01-sync-check.out" 2>&1; rc=$?
expect_rc "r01 sync result passes configuration check" 0 "$rc"
[ ! -s "$WW_TEST_LOG" ] && pass "r01 sync never ran hooks" || fail "r01 sync never ran hooks"
cp "$TMP/r01-config-good" "$WS/.sassywares/config.yaml"
awk '$0 == "  repos:" {$0="  repos: [web]"} $0=="  groups:" {p=1} $0 !~ /^    / || p' \
  "$TMP/r01-config-good" > "$WS/.sassywares/config.yaml"
"$DETECT" --root "$WS" --check >"$TMP/r01-bad-repos.out" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "r01 malformed allowlist drifts" || fail "r01 malformed allowlist drifts"
expect_contains "r01 malformed allowlist names schema" "worktrees.repos" "$(cat "$TMP/r01-bad-repos.out")"
cp "$TMP/r01-config-good" "$WS/.sassywares/config.yaml"
mkdir -p "$TMP/fake-r01"
cat > "$TMP/fake-r01/git" <<'FAKE'
#!/usr/bin/env bash
if [ "${3:-}" = ls-remote ]; then
  printf '# sassy-worktree-copy: changed.md\n' >> "$WW_TEST_ROOT_SCRIPT"
fi
exec "$REAL_GIT" "$@"
FAKE
chmod +x "$TMP/fake-r01/git"
cp "$ROOT_HOOK" "$TMP/r01-copy-before"
printf '# newly declared\n' > "$WS/changed.md"
PATH="$TMP/fake-r01:$PATH" REAL_GIT="$REAL_GIT" WW_TEST_ROOT_SCRIPT="$ROOT_HOOK" \
  "$CREATE" feat/r01-surface --working web >"$TMP/r01-race.out" 2>"$TMP/r01-race.err"; rc=$?
[ "$rc" -ne 0 ] && [ ! -e "$TMP/worktrees/ws/feat-r01-surface" ] \
  && pass "r01 changed copy surface did not publish a workspace" || fail "r01 changed copy surface did not publish a workspace"
expect_contains "r01 changed copy surface refusal is explicit" "approved copy surface changed" "$(cat "$TMP/r01-race.err")"
cp "$TMP/r01-copy-before" "$ROOT_HOOK"
rm "$WS/changed.md"
"$CREATE" feat/r01-disabled --working web --supporting extra >/dev/null 2>"$TMP/r01-disabled.err"; rc=$?
[ "$rc" -ne 0 ] && pass "r01 a required disabled supporting repo refuses" || fail "r01 a required disabled supporting repo refuses"
expect_contains "r01 refusal names the missing opt-in" "repo 'extra' is disabled" "$(cat "$TMP/r01-disabled.err")"
[ ! -e "$TMP/worktrees/ws/feat-r01-disabled" ] && pass "r01 disabled selection writes no workspace" || fail "r01 disabled selection writes no workspace"

WW_TEST_FAIL=create:api "$CREATE" feat/r01 --working web --supporting api >"$TMP/r01-fail.out" 2>"$TMP/r01-fail.err"; rc=$?
[ "$rc" -ne 0 ] && [ ! -s "$TMP/r01-fail.out" ] && pass "r01 failed prep emits no ready identity" || fail "r01 failed prep emits no ready identity"
expect_contains "r01 failed prep names its member" "project-owned create failed for 'api'" "$(cat "$TMP/r01-fail.err")"
expect "r01 root then working then supporting prep" $'create:@root:root:web/api\ncreate:web:working:web/api\ncreate:api:supporting:web/api' "$(cat "$WW_TEST_LOG")"
printf 'preserve me\n' > "$R01_ROOT/web/r01-edit"
"$CREATE" feat/r01 --working web --supporting api >/dev/null 2>"$TMP/r01-retry.err"; rc=$?
expect_rc "r01 prep retry finishes original selection" 0 "$rc"
expect "r01 skips successful root and member hooks on retry" $'create:@root:root:web/api\ncreate:web:working:web/api\ncreate:api:supporting:web/api\ncreate:api:supporting:web/api' "$(cat "$WW_TEST_LOG")"
expect "r01 retry retains managed edits" "preserve me" "$(cat "$R01_ROOT/web/r01-edit")"
R01_MAN="$R01_ROOT/.sassywares/workspace-worktree/manifest.tsv"
cp "$R01_MAN" "$TMP/r01-manifest"
awk -F'\t' -v OFS='\t' '$1=="schema" {$2=1} {print}' "$TMP/r01-manifest" > "$R01_MAN"
"$RESUME" feat/r01 >/dev/null 2>"$TMP/r01-schema.err"; rc=$?
[ "$rc" -ne 0 ] && pass "r01 old lifecycle schema refused before readiness" || fail "r01 old lifecycle schema refused before readiness"
expect_contains "r01 old schema names refusal" "workspace lifecycle schema is older or unknown" "$(cat "$TMP/r01-schema.err")"
cp "$TMP/r01-manifest" "$R01_MAN"

"$EXPAND" feat/r01 --promote api --add-working lib >/dev/null 2>"$TMP/r01-preview.err"; rc=$?
expect_rc "r01 expand preview succeeds without creating or invoking hooks" 0 "$rc"
expect "r01 preview did not run hooks" 4 "$(wc -l < "$WW_TEST_LOG" | tr -d ' ')"
[ ! -e "$R01_ROOT/lib" ] && pass "r01 expand preview wrote no checkout" || fail "r01 expand preview wrote no checkout"
"$EXPAND" feat/r01 --promote api --add-working lib --apply >/dev/null 2>"$TMP/r01-expand.err"; rc=$?
expect_rc "r01 expansion creates requested member" 0 "$rc"
expect "r01 expansion ran one additional hook" 5 "$(wc -l < "$WW_TEST_LOG" | tr -d ' ')"
expect "r01 only new member gets expanded selection" "create:lib:working:web,api,lib/" "$(tail -1 "$WW_TEST_LOG")"
rm "$R01_ROOT/web/r01-edit"
for r in web api lib; do
  "$DELIVER" feat/r01 --repo "$r" --outcome unchanged >/dev/null 2>"$TMP/r01-deliver.err"
  expect_rc "r01 $r unchanged delivery recorded" 0 "$?"
done
: > "$WW_TEST_LOG"
cp "$WS/web/scripts/r01/remove" "$WS/web/scripts/r01/alternate"
awk '/^    web:$/ {p=1} p && /^      remove:/ {sub(/\/remove$/, "/alternate"); p=0} {print}' \
  "$TMP/r01-config-good" > "$WS/.sassywares/config.yaml"
"$WREMOVE" feat/r01 --apply >"$TMP/r01-path-drift.out" 2>"$TMP/r01-path-drift.err"; rc=$?
[ "$rc" -ne 0 ] && [ ! -s "$WW_TEST_LOG" ] && [ -f "$R01_ROOT/web/.git" ] \
  && pass "r01 changed member hook path blocks all teardown" || fail "r01 changed member hook path blocks all teardown"
expect_contains "r01 path drift identifies recorded contract" "workspace lifecycle paths for 'web' changed" "$(cat "$TMP/r01-path-drift.err")"
cp "$TMP/r01-config-good" "$WS/.sassywares/config.yaml"
"$WREMOVE" feat/r01 >"$TMP/r01-preflight.out" 2>"$TMP/r01-preflight.err"; rc=$?
expect_rc "r01 removal preview exits 0" 0 "$rc"
[ ! -s "$WW_TEST_LOG" ] && pass "r01 removal preview did not run teardown" || fail "r01 removal preview did not run teardown"
WW_TEST_FAIL=remove:api "$WREMOVE" feat/r01 --apply >/dev/null 2>"$TMP/r01-remove.err"; rc=$?
[ "$rc" -ne 0 ] && [ -f "$R01_ROOT/lib/.git" ] && [ -f "$R01_ROOT/api/.git" ] && [ -f "$R01_ROOT/web/.git" ] \
  && pass "r01 failed teardown leaves every checkout" || fail "r01 failed teardown leaves every checkout"
expect "r01 teardown starts in reverse checkout order" $'remove:lib:working:web,api,lib/\nremove:api:working:web,api,lib/' "$(cat "$WW_TEST_LOG")"
"$WREMOVE" feat/r01 --apply >/dev/null 2>"$TMP/r01-remove-retry.err"; rc=$?
expect_rc "r01 teardown retry removes workspace" 0 "$rc"
expect "r01 skips successful teardown and root runs last" $'remove:lib:working:web,api,lib/\nremove:api:working:web,api,lib/\nremove:api:working:web,api,lib/\nremove:web:working:web,api,lib/\nremove:@root:root:web,api,lib/' "$(cat "$WW_TEST_LOG")"
[ ! -e "$R01_ROOT" ] && [ ! -e "$TMP/worktrees/ws/.lifecycle/feat-r01" ] \
  && pass "r01 removes only the managed root and its lifecycle records" || fail "r01 removes only the managed root and its lifecycle records"
for r in web api lib; do
  expect "r01 $r primary stayed on main" main "$(git -C "$WS/$r" branch --show-current)"
  git -C "$WS/$r" show-ref --verify --quiet refs/heads/feat/r01
  expect_rc "r01 $r feature ref preserved" 0 "$?"
done
cp "$TMP/r01-config" "$WS/.sassywares/config.yaml"
cp "$TMP/r01-root-create" "$ROOT_HOOK"
cp "$TMP/r01-root-remove" "$WS/scripts/workspace-worktrees/remove"

# R02: workspace lifecycle hooks are create/remove pairs at root and member scope.
cp "$WS/.sassywares/config.yaml" "$TMP/r02-base-config"
export WW_TEST_LOG="$TMP/r02.log"
: > "$WW_TEST_LOG"
cat > "$TMP/r02-hook" <<'HOOK'
#!/usr/bin/env bash
set -euo pipefail
op="${0##*/}"
printf '%s:%s\n' "$op" "$WW_REPO" >> "$WW_TEST_LOG"
HOOK
mkdir -p "$WS/scripts/r02-root" "$WS/web/scripts/r02"
for op in create remove; do
  cp "$TMP/r02-hook" "$WS/scripts/r02-root/$op"
  cp "$TMP/r02-hook" "$WS/web/scripts/r02/$op"
  chmod +x "$WS/scripts/r02-root/$op" "$WS/web/scripts/r02/$op"
done
printf '# sassy-worktree-copy: AGENTS.md\n# sassy-worktree-copy: docs/plans\n' >> "$WS/scripts/r02-root/create"
r02_config() { # <root-mode> <web-mode>: pair|create|remove|none
  local rm="$1" wm="$2" r mode
  {
    cat <<YAML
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
YAML
    case "$rm" in
      pair) printf '  create: scripts/r02-root/create\n  remove: scripts/r02-root/remove\n' ;;
      create) printf '  create: scripts/r02-root/create\n' ;;
      remove) printf '  remove: scripts/r02-root/remove\n' ;;
      none) ;;
    esac
    printf '  repos:\n'
    for r in api web lib extra; do
      if [ "$r" = web ]; then mode="$wm"; else mode=none; fi
      case "$mode" in
        pair) printf '    %s:\n      create: scripts/r02/create\n      remove: scripts/r02/remove\n' "$r" ;;
        create) printf '    %s:\n      create: scripts/r02/create\n' "$r" ;;
        remove) printf '    %s:\n      remove: scripts/r02/remove\n' "$r" ;;
        none) printf '    %s: {}\n' "$r" ;;
      esac
    done
    printf '  groups:\n    core: [api, lib]\n'
  } > "$WS/.sassywares/config.yaml"
}
r02_legacy_contract() { # <slug> <scope> <blank-line-number>
  local file="$TMP/worktrees/ws/.lifecycle/$1/$2/contract"
  awk -v n="$3" 'NR==n {print ""; next} {print}' "$file" > "$file.tmp"
  mv "$file.tmp" "$file"
}
r02_script_hashes() {
  shasum -a 256 "$WS/scripts/r02-root/create" "$WS/scripts/r02-root/remove" \
    "$WS/web/scripts/r02/create" "$WS/web/scripts/r02/remove" | awk '{print $1}' | paste -sd, -
}

# Paired and absent hook declarations are valid; no hook runs during check.
for modes in "none none" "pair none" "none pair"; do
  r02_config $modes
  "$DETECT" --root "$WS" --check >"$TMP/r02-valid.out" 2>&1; rc=$?
  expect_rc "r02 check accepts lifecycle modes: $modes" 0 "$rc"
done
[ ! -s "$WW_TEST_LOG" ] && pass "r02 check never executes lifecycle hooks" || fail "r02 check never executes lifecycle hooks"

# Single-sided root declarations are drift and refuse new create/expand before writes.
r02_config create none
"$DETECT" --root "$WS" --check >"$TMP/r02-root-create-check.out" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "r02 check rejects root create without remove" || fail "r02 check rejects root create without remove"
expect_contains "r02 root create-only drift names missing remove" "worktrees.create is declared without worktrees.remove" "$(cat "$TMP/r02-root-create-check.out")"
: > "$WW_TEST_LOG"
"$CREATE" feat/r02-root-create --working web >/dev/null 2>"$TMP/r02-root-create.err"; rc=$?
[ "$rc" -ne 0 ] && [ ! -s "$WW_TEST_LOG" ] && [ ! -e "$TMP/worktrees/ws/feat-r02-root-create" ] \
  && pass "r02 new create rejects root create-only with no hook or write" || fail "r02 new create rejects root create-only with no hook or write"
expect_contains "r02 root create-only runtime refusal is actionable" "declare worktrees.remove" "$(cat "$TMP/r02-root-create.err")"
R02_MAN_BEFORE="$(shasum -a 256 "$ROOT/.sassywares/workspace-worktree/manifest.tsv" | awk '{print $1}')"
"$EXPAND" feat/demo --promote api >/dev/null 2>"$TMP/r02-root-expand.err"; rc=$?
[ "$rc" -ne 0 ] && [ ! -s "$WW_TEST_LOG" ] && [ "$(shasum -a 256 "$ROOT/.sassywares/workspace-worktree/manifest.tsv" | awk '{print $1}')" = "$R02_MAN_BEFORE" ] \
  && pass "r02 expansion rejects root create-only before mutation" || fail "r02 expansion rejects root create-only before mutation"

r02_config remove none
"$DETECT" --root "$WS" --check >"$TMP/r02-root-remove-check.out" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "r02 check rejects root remove without create" || fail "r02 check rejects root remove without create"
expect_contains "r02 root remove-only drift names missing create" "worktrees.remove is declared without worktrees.create" "$(cat "$TMP/r02-root-remove-check.out")"
: > "$WW_TEST_LOG"
"$CREATE" feat/r02-root-remove --working web >/dev/null 2>"$TMP/r02-root-remove.err"; rc=$?
[ "$rc" -ne 0 ] && [ ! -s "$WW_TEST_LOG" ] && [ ! -e "$TMP/worktrees/ws/feat-r02-root-remove" ] \
  && pass "r02 new create rejects root remove-only with no hook or write" || fail "r02 new create rejects root remove-only with no hook or write"

# Single-sided member declarations are drift and refuse new create/extension before writes.
r02_config pair create
"$DETECT" --root "$WS" --check >"$TMP/r02-web-create-check.out" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "r02 check rejects member create without remove" || fail "r02 check rejects member create without remove"
expect_contains "r02 member create-only drift names missing remove" "worktrees.repos.web.create is declared without worktrees.repos.web.remove" "$(cat "$TMP/r02-web-create-check.out")"
: > "$WW_TEST_LOG"
"$CREATE" feat/r02-web-create --working web >/dev/null 2>"$TMP/r02-web-create.err"; rc=$?
[ "$rc" -ne 0 ] && [ ! -s "$WW_TEST_LOG" ] && [ ! -e "$TMP/worktrees/ws/feat-r02-web-create" ] \
  && pass "r02 new create rejects member create-only with no hook or write" || fail "r02 new create rejects member create-only with no hook or write"
"$CREATE" feat/r02-web-unselected --working api >/dev/null 2>"$TMP/r02-web-unselected.err"; rc=$?
[ "$rc" -ne 0 ] && [ ! -s "$WW_TEST_LOG" ] && [ ! -e "$TMP/worktrees/ws/feat-r02-web-unselected" ] \
  && pass "r02 new create rejects any single-sided configured scope" || fail "r02 new create rejects any single-sided configured scope"
R02_MAN_BEFORE="$(shasum -a 256 "$ROOT/.sassywares/workspace-worktree/manifest.tsv" | awk '{print $1}')"
"$EXPAND" feat/demo --promote api >/dev/null 2>"$TMP/r02-web-expand.err"; rc=$?
[ "$rc" -ne 0 ] && [ ! -s "$WW_TEST_LOG" ] && [ "$(shasum -a 256 "$ROOT/.sassywares/workspace-worktree/manifest.tsv" | awk '{print $1}')" = "$R02_MAN_BEFORE" ] \
  && pass "r02 expansion rejects member create-only before mutation" || fail "r02 expansion rejects member create-only before mutation"

r02_config pair remove
"$DETECT" --root "$WS" --check >"$TMP/r02-web-remove-check.out" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "r02 check rejects member remove without create" || fail "r02 check rejects member remove without create"
expect_contains "r02 member remove-only drift names missing create" "worktrees.repos.web.remove is declared without worktrees.repos.web.create" "$(cat "$TMP/r02-web-remove-check.out")"
: > "$WW_TEST_LOG"
"$CREATE" feat/r02-web-remove --working web >/dev/null 2>"$TMP/r02-web-remove.err"; rc=$?
[ "$rc" -ne 0 ] && [ ! -s "$WW_TEST_LOG" ] && [ ! -e "$TMP/worktrees/ws/feat-r02-web-remove" ] \
  && pass "r02 new create rejects member remove-only with no hook or write" || fail "r02 new create rejects member remove-only with no hook or write"

# Sync preserves single-sided declarations verbatim and never invents a counterpart or rewrites scripts.
r02_config create create
R02_HASHES="$(r02_script_hashes)"
"$DETECT" --root "$WS" --sync --write --no-agents >"$TMP/r02-sync-create.out" 2>&1; rc=$?
expect_rc "r02 sync writes create-only config" 0 "$rc"
grep -Fqx '  create: scripts/r02-root/create' "$WS/.sassywares/config.yaml" \
  && grep -Fqx '      create: scripts/r02/create' "$WS/.sassywares/config.yaml" \
  && ! grep -Fq 'scripts/r02-root/remove' "$WS/.sassywares/config.yaml" \
  && ! grep -Fq 'scripts/r02/remove' "$WS/.sassywares/config.yaml" \
  && pass "r02 sync keeps create-only lines and invents no remove" || fail "r02 sync keeps create-only lines and invents no remove"
expect "r02 sync create-only leaves project scripts untouched" "$R02_HASHES" "$(r02_script_hashes)"
"$DETECT" --root "$WS" --check >"$TMP/r02-sync-create-check.out" 2>&1; rc=$?
[ "$rc" -ne 0 ] && expect_contains "r02 sync create-only remains drift" "worktrees.create is declared without worktrees.remove" "$(cat "$TMP/r02-sync-create-check.out")"

r02_config remove remove
R02_HASHES="$(r02_script_hashes)"
"$DETECT" --root "$WS" --sync --write --no-agents >"$TMP/r02-sync-remove.out" 2>&1; rc=$?
expect_rc "r02 sync writes remove-only config" 0 "$rc"
grep -Fqx '  remove: scripts/r02-root/remove' "$WS/.sassywares/config.yaml" \
  && grep -Fqx '      remove: scripts/r02/remove' "$WS/.sassywares/config.yaml" \
  && ! grep -Fq 'scripts/r02-root/create' "$WS/.sassywares/config.yaml" \
  && ! grep -Fq 'scripts/r02/create' "$WS/.sassywares/config.yaml" \
  && pass "r02 sync keeps remove-only lines and invents no create" || fail "r02 sync keeps remove-only lines and invents no create"
expect "r02 sync remove-only leaves project scripts untouched" "$R02_HASHES" "$(r02_script_hashes)"
"$DETECT" --root "$WS" --check >"$TMP/r02-sync-remove-check.out" 2>&1; rc=$?
[ "$rc" -ne 0 ] && expect_contains "r02 sync remove-only remains drift" "worktrees.remove is declared without worktrees.create" "$(cat "$TMP/r02-sync-remove-check.out")"

# Legacy create-only pins survive a partial create retry, list/resume, and safe removal.
r02_config pair pair
"$CREATE" feat/r02-legacy-create --supporting web >/dev/null 2>"$TMP/r02-legacy-create.err"; rc=$?
expect_rc "r02 legacy fixture creates with paired hooks" 0 "$rc"
L1="$TMP/worktrees/ws/feat-r02-legacy-create"
r02_config create create
r02_legacy_contract feat-r02-legacy-create @root 6
r02_legacy_contract feat-r02-legacy-create web 6
L1_ROOT_SHA="$(shasum -a 256 "$TMP/worktrees/ws/.lifecycle/feat-r02-legacy-create/@root/contract" | awk '{print $1}')"
L1_WEB_SHA="$(shasum -a 256 "$TMP/worktrees/ws/.lifecycle/feat-r02-legacy-create/web/contract" | awk '{print $1}')"
awk -F'\t' -v OFS='\t' '$1=="status"{$2="creating"} {print}' "$L1/.sassywares/workspace-worktree/manifest.tsv" > "$L1/.sassywares/workspace-worktree/m.tmp"
mv "$L1/.sassywares/workspace-worktree/m.tmp" "$L1/.sassywares/workspace-worktree/manifest.tsv"
git_q -C "$WS/web" worktree remove --force "$L1/web" >/dev/null 2>&1
find "$TMP/worktrees/ws/.lifecycle/feat-r02-legacy-create" -type f -name 'contract.create-ok' -delete
: > "$WW_TEST_LOG"
"$CREATE" feat/r02-legacy-create --supporting web >/dev/null 2>"$TMP/r02-legacy-retry.err"; rc=$?
expect_rc "r02 legacy create retry uses verified pins without new pairing" 0 "$rc"
expect "r02 legacy retry ran pinned create-only hooks" $'create:@root\ncreate:web' "$(cat "$WW_TEST_LOG")"
expect "r02 legacy retry kept root contract byte-identical" "$L1_ROOT_SHA" "$(shasum -a 256 "$TMP/worktrees/ws/.lifecycle/feat-r02-legacy-create/@root/contract" | awk '{print $1}')"
expect "r02 legacy retry kept member contract byte-identical" "$L1_WEB_SHA" "$(shasum -a 256 "$TMP/worktrees/ws/.lifecycle/feat-r02-legacy-create/web/contract" | awk '{print $1}')"
"$LIST" --env feat/r02-legacy-create >/dev/null 2>"$TMP/r02-legacy-list.err"; rc=$?
expect_rc "r02 legacy create-only list verifies" 0 "$rc"
"$RESUME" feat/r02-legacy-create >/dev/null 2>"$TMP/r02-legacy-resume.err"; rc=$?
expect_rc "r02 legacy create-only resume verifies" 0 "$rc"

# A different branch sharing the managed slug is refused by identity, not as an unpaired pin.
L1_MAN_SHA="$(shasum -a 256 "$L1/.sassywares/workspace-worktree/manifest.tsv" | awk '{print $1}')"
: > "$WW_TEST_LOG"
"$CREATE" feat-r02-legacy-create --supporting web >/dev/null 2>"$TMP/r02-slug-collision.err"; rc=$?
[ "$rc" -ne 0 ] && [ ! -s "$WW_TEST_LOG" ] \
  && pass "r02 slug collision refuses a different branch before hooks" || fail "r02 slug collision refuses a different branch before hooks"
expect_contains "r02 slug collision names the different branch" "belongs to a different branch" "$(cat "$TMP/r02-slug-collision.err")"
expect_not_contains "r02 slug collision is not a pairing misdiagnosis" "declared without" "$(cat "$TMP/r02-slug-collision.err")"
expect "r02 slug collision kept root contract byte-identical" "$L1_ROOT_SHA" "$(shasum -a 256 "$TMP/worktrees/ws/.lifecycle/feat-r02-legacy-create/@root/contract" | awk '{print $1}')"
expect "r02 slug collision kept member contract byte-identical" "$L1_WEB_SHA" "$(shasum -a 256 "$TMP/worktrees/ws/.lifecycle/feat-r02-legacy-create/web/contract" | awk '{print $1}')"
expect "r02 slug collision kept manifest byte-identical" "$L1_MAN_SHA" "$(shasum -a 256 "$L1/.sassywares/workspace-worktree/manifest.tsv" | awk '{print $1}')"

# Adding a counterpart in primary config alone does not rewrite or loosen existing pins.
r02_config pair pair
"$RESUME" feat/r02-legacy-create >/dev/null 2>"$TMP/r02-legacy-pin.err"; rc=$?
[ "$rc" -ne 0 ] && [ -d "$L1" ] && pass "r02 adding a lifecycle counterpart blocks without rewriting pins" || fail "r02 adding a lifecycle counterpart blocks without rewriting pins"
expect_contains "r02 pin protection names root contract" "workspace lifecycle paths for '@root' changed" "$(cat "$TMP/r02-legacy-pin.err")"
expect "r02 pin protection did not rewrite root contract" "$L1_ROOT_SHA" "$(shasum -a 256 "$TMP/worktrees/ws/.lifecycle/feat-r02-legacy-create/@root/contract" | awk '{print $1}')"
expect "r02 pin protection did not rewrite member contract" "$L1_WEB_SHA" "$(shasum -a 256 "$TMP/worktrees/ws/.lifecycle/feat-r02-legacy-create/web/contract" | awk '{print $1}')"
r02_config create create
: > "$WW_TEST_LOG"
"$WREMOVE" feat/r02-legacy-create --apply >/dev/null 2>"$TMP/r02-legacy-remove.err"; rc=$?
expect_rc "r02 legacy create-only group removes safely" 0 "$rc"
[ ! -e "$L1" ] && [ ! -e "$TMP/worktrees/ws/.lifecycle/feat-r02-legacy-create" ] && [ ! -s "$WW_TEST_LOG" ] \
  && pass "r02 legacy create-only removal cleaned workspace without remove hooks" || fail "r02 legacy create-only removal cleaned workspace without remove hooks"

# Legacy remove-only pins still list/resume and execute pinned teardown hooks.
# A remove-only legacy scope has no root create script, hence no copy surface.
cp "$WS/scripts/r02-root/create" "$TMP/r02-root-create-with-copies"
grep -v '^# sassy-worktree-copy:' "$TMP/r02-root-create-with-copies" > "$WS/scripts/r02-root/create"
chmod +x "$WS/scripts/r02-root/create"
r02_config pair pair
"$CREATE" feat/r02-legacy-remove --supporting web >/dev/null 2>"$TMP/r02-legacy-remove-create.err"; rc=$?
cp "$TMP/r02-root-create-with-copies" "$WS/scripts/r02-root/create"
chmod +x "$WS/scripts/r02-root/create"
expect_rc "r02 legacy remove fixture creates with paired hooks" 0 "$rc"
L2="$TMP/worktrees/ws/feat-r02-legacy-remove"
r02_config remove remove
r02_legacy_contract feat-r02-legacy-remove @root 5
r02_legacy_contract feat-r02-legacy-remove web 5
"$LIST" --env feat/r02-legacy-remove >/dev/null 2>"$TMP/r02-legacy-list2.err"; rc=$?
expect_rc "r02 legacy remove-only list verifies" 0 "$rc"
"$RESUME" feat/r02-legacy-remove >/dev/null 2>"$TMP/r02-legacy-resume2.err"; rc=$?
expect_rc "r02 legacy remove-only resume verifies" 0 "$rc"
: > "$WW_TEST_LOG"
"$WREMOVE" feat/r02-legacy-remove --apply >/dev/null 2>"$TMP/r02-legacy-remove2.err"; rc=$?
expect_rc "r02 legacy remove-only group removes safely" 0 "$rc"
expect "r02 legacy remove-only teardown runs pinned member then root hooks" $'remove:web\nremove:@root' "$(cat "$WW_TEST_LOG")"
[ ! -e "$L2" ] && [ ! -e "$TMP/worktrees/ws/.lifecycle/feat-r02-legacy-remove" ] \
  && pass "r02 legacy remove-only removal cleaned workspace and records" || fail "r02 legacy remove-only removal cleaned workspace and records"

cp "$TMP/r02-base-config" "$WS/.sassywares/config.yaml"
rm -rf "$WS/scripts/r02-root" "$WS/web/scripts/r02"

# 15. Primary snapshot excludes linked-worktree checkouts carrying a .git file.
git_q init -q --bare "$TMP/snap-primary.git"
git_q -C "$WS/web" worktree add -q --detach "$WS/linked-demo" HEAD
(cd "$WS" && SASSY_WORKSPACE_REMOTE="$TMP/snap-primary.git" SASSY_WORKSPACE_BRANCH=main ./.sassywares/workspace/snapshot -m "snapshot guard" --no-push) >"$TMP/snap-linked.out" 2>"$TMP/snap-linked.err"; rc=$?
expect_rc "snapshot primary fixture commits mirror" 0 "$rc"
SNAP_TREE="$(git -C "$WS/.sassywares/workspace/mirror" ls-tree -r --name-only HEAD 2>/dev/null || true)"
case "$SNAP_TREE" in *linked-demo/*) fail "snapshot excluded .git-file checkout" ;; *) pass "snapshot excludes .git-file linked checkout" ;; esac
case "$SNAP_TREE" in *".sassywares/config.yaml"*) pass "snapshot still includes workspace glue" ;; *) fail "snapshot still includes workspace glue" ;; esac
git_q -C "$WS/web" worktree remove --force "$WS/linked-demo" >/dev/null 2>&1 || true

if [ "$fails" -eq 0 ]; then printf '\nall workspace-worktree checks passed\n'; else printf '\n%d check(s) failed\n' "$fails"; exit 1; fi
