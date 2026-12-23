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
cp "$SETUP/assets/templates/workspace-worktrees-start" "$WS/scripts/workspace-worktrees/start"
cp "$SETUP/assets/templates/workspace-worktrees-stop" "$WS/scripts/workspace-worktrees/stop"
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
sed 's/^# workspace-worktree-version: 2/# workspace-worktree-version: 0/' "$ASSETS/_lib.sh" > "$WS/.sassywares/workspace/worktree/_lib.sh"
chmod +x "$WS/.sassywares/workspace/worktree/_lib.sh"
"$DETECT" --root "$WS" --check >"$TMP/chk-stale" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "stale workspace toolbox is drift" || fail "stale workspace toolbox is drift"
expect_contains "stale drift uses stale wording" "stale" "$(cat "$TMP/chk-stale")"
cp "$ASSETS/_lib.sh" "$WS/.sassywares/workspace/worktree/_lib.sh"
chmod +x "$WS/.sassywares/workspace/worktree/_lib.sh"
sed 's/^# workspace-worktree-version: 2/# workspace-worktree-version: 99/' "$ASSETS/_lib.sh" > "$WS/.sassywares/workspace/worktree/_lib.sh"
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

# Runtime start/stop is project-owned, separate from create, and blocked means not-run.
cat >> "$WS/.sassywares/config.yaml" <<YAML
  start: scripts/workspace-worktrees/start
  stop: scripts/workspace-worktrees/stop
YAML
# Rebuild config cleanly (append above would nest under wrong indentation), then verify resolver.
python3 - "$WS/.sassywares/config.yaml" <<'PYCFG'
import sys
p=sys.argv[1]
s=open(p).read()
# Remove the just-appended lines outside worktrees (they are indented with two spaces but at EOF after worktrees block, so valid actually).
open(p,'w').write(s)
PYCFG
P2_CFG_BEFORE="$(cat "$WS/.sassywares/config.yaml")"
resolved_start="$("$DETECT" --root "$WS" --worktree-script start)"
resolved_stop="$("$DETECT" --root "$WS" --worktree-script stop)"
WS_REAL="$(cd "$WS" && pwd -P)"
expect "p2 runtime resolver returns start wrapper" "$WS_REAL/scripts/workspace-worktrees/start" "$resolved_start"
expect "p2 runtime resolver returns stop wrapper" "$WS_REAL/scripts/workspace-worktrees/stop" "$resolved_stop"
"$DETECT" --root "$WS" --check >"$TMP/p2-check.out" 2>&1; rc=$?
[ "$rc" -eq 0 ] && pass "p2 start/stop config checks clean" || fail "p2 start/stop config checks clean" "$(cat "$TMP/p2-check.out")"
# Untouched scaffold fails closed and never claims started.
"$resolved_start" feat/p2 >/dev/null 2>"$TMP/p2-start-unimpl.err"; rc=$?
[ "$rc" -ne 0 ] && pass "p2 untouched start scaffold fails closed" || fail "p2 untouched start scaffold fails closed"
# Selector no-match is a refusal (not exit 3, which is reserved for not-run),
# for both the untouched project scaffold and the built-in wrappers.
for mode in start stop; do
  resolved="$resolved_start"
  [ "$mode" = stop ] && resolved="$resolved_stop"
  "$resolved" no-such-workspace >/dev/null 2>"$TMP/p2-$mode-scaffold-nomatch.err"; rc=$?
  expect_rc "f5 scaffold $mode selector no-match is a refusal" 1 "$rc"
  expect_contains "f5 scaffold $mode no-match preserves diagnostic" "no-such-workspace" "$(cat "$TMP/p2-$mode-scaffold-nomatch.err")"
  "$WS/.sassywares/workspace/worktree/$mode" no-such-workspace >/dev/null 2>"$TMP/p2-$mode-builtin-nomatch.err"; rc=$?
  expect_rc "f5 built-in $mode selector no-match is a refusal" 1 "$rc"
  expect_contains "f5 built-in $mode no-match preserves diagnostic" "no-such-workspace" "$(cat "$TMP/p2-$mode-builtin-nomatch.err")"
done
# --worktree-script start/stop is workspace-only and --help states that scope.
"$DETECT" --root "$REPO_TOP" --worktree-script start >/dev/null 2>"$TMP/p2-repo-resolve.err"; rc=$?
expect_rc "f5 runtime resolver refuses repo topology" 2 "$rc"
expect_contains "f5 runtime resolver names workspace-only" "workspace-only" "$(cat "$TMP/p2-repo-resolve.err")"
help_out="$("$DETECT" --help)"
expect_contains "f5 detect help lists runtime modes" "start, or stop" "$help_out"
expect_contains "f5 detect help scopes head to check" "--check [--head BRANCH]" "$help_out"
expect_not_contains "f5 detect help has no standalone head mode" "detect.sh [--head BRANCH]" "$help_out"
# Project-owned environment-only stub: no network/listener; env selects the occupied case.
SENTINEL="$TMP/p2-existing-process"
printf 'still here\n' > "$SENTINEL"
cat > "$WS/scripts/workspace-worktrees/start" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
[ "$#" -eq 1 ] || exit 2
env_block="$("$ROOT/.sassywares/workspace/worktree/list" --env "$1")"
eval "$env_block"
printf '%s\n' "${STUB_EVENT:-start}" >> "$ROOT/scripts/workspace-worktrees/runtime.log"
if [ "${STUB_ENDPOINT_BUSY:-0}" = "1" ]; then
  printf 'not-run: runtime start — required endpoint occupied; existing process left up\n' >&2
  exit 3
fi
printf '%s|%s|%s\n' "$WW_NAMESPACE" "$WW_WORKING" "$WW_SUPPORTING" > "$ROOT/scripts/workspace-worktrees/started"
STUB
cat > "$WS/scripts/workspace-worktrees/stop" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
[ "$#" -eq 1 ] || exit 2
env_block="$("$ROOT/.sassywares/workspace/worktree/list" --env "$1")"
eval "$env_block"
if [ "${STUB_PROVIDER_DOWN:-0}" = "1" ]; then
  printf 'not-run: runtime stop — provider unavailable; nothing was changed\n' >&2
  exit 3
fi
printf '%s\n' "$WW_NAMESPACE" > "$ROOT/scripts/workspace-worktrees/stopped"
STUB
chmod +x "$WS/scripts/workspace-worktrees/start" "$WS/scripts/workspace-worktrees/stop"
STUB_ENDPOINT_BUSY=1 "$resolved_start" feat/p2 >/dev/null 2>"$TMP/p2-start-busy.err"; rc=$?
expect_rc "p2 occupied runtime exits blocked/not-run" 3 "$rc"
expect_contains "p2 blocked runtime reports not-run" "not-run: runtime start" "$(cat "$TMP/p2-start-busy.err")"
expect "p2 blocked runtime leaves existing process untouched" "still here" "$(cat "$SENTINEL")"
[ ! -f "$WS/scripts/workspace-worktrees/started" ] && pass "p2 blocked runtime did not claim ready" || fail "p2 blocked runtime did not claim ready"
"$RESUME" feat/p2 >"$TMP/p2-check-without-dep.out" 2>/dev/null; rc=$?
expect_rc "p2 unrelated check still works while runtime blocked" 0 "$rc"
[ ! -f "$WS/scripts/workspace-worktrees/started" ] && pass "p2 create never auto-started runtime" || fail "p2 create never auto-started runtime"
STUB_ENDPOINT_BUSY=0 "$resolved_start" feat/p2 >/dev/null 2>"$TMP/p2-start-ok.err"; rc=$?
expect_rc "p2 environment stub start succeeds when endpoint free" 0 "$rc"
expect_contains "p2 start receives toolbox namespace and selection" "web,lib,extra" "$(cat "$WS/scripts/workspace-worktrees/started")"
STUB_PROVIDER_DOWN=1 "$resolved_stop" feat/p2 >/dev/null 2>"$TMP/p2-stop-down.err"; rc=$?
expect_rc "p2 unavailable provider stop is not-run" 3 "$rc"
expect_contains "p2 blocked stop reports not-run" "not-run: runtime stop" "$(cat "$TMP/p2-stop-down.err")"
STUB_PROVIDER_DOWN=0 "$resolved_stop" feat/p2 >/dev/null 2>"$TMP/p2-stop-ok.err"; rc=$?
expect_rc "p2 environment stub stop succeeds" 0 "$rc"
[ -f "$WS/scripts/workspace-worktrees/stopped" ] && pass "p2 stop receives workspace namespace" || fail "p2 stop receives workspace namespace"
# Runtime wrappers belong to the project; check never hashes their contents.
expect_contains "p2 check names project-owned runtime scripts" "worktrees.start: scripts/workspace-worktrees/start" "$(cat "$TMP/p2-check.out")"
# Repo topology rejects workspace-only runtime keys.
cat >> "$REPO_TOP/.sassywares/config.yaml" <<YAML
  start: scripts/start
  stop: scripts/stop
YAML
"$DETECT" --root "$REPO_TOP" --check >"$TMP/p2-repo-rt.out" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "p2 runtime keys are workspace-only drift in repo" || fail "p2 runtime keys are workspace-only drift in repo"
expect_contains "p2 repo start drift names key" "worktrees.start is workspace-only" "$(cat "$TMP/p2-repo-rt.out")"
# A workspace runtime script written as a list names the workspace scaffold path.
cp "$WS/.sassywares/config.yaml" "$TMP/p2-cfg-before-list.bak"
python3 - "$WS/.sassywares/config.yaml" <<'PYBAD'
import sys
p = sys.argv[1]
s = open(p).read()
s = s.replace('  start: scripts/workspace-worktrees/start', '  start: [scripts/workspace-worktrees/start]')
open(p, 'w').write(s)
PYBAD
"$DETECT" --root "$WS" --check >"$TMP/p2-bad-shape.out" 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "f5 workspace list-shaped script is drift" || fail "f5 workspace list-shaped script is drift"
expect_contains "f5 workspace script-shape error samples workspace path" "scripts/workspace-worktrees/start" "$(cat "$TMP/p2-bad-shape.out")"
cp "$TMP/p2-cfg-before-list.bak" "$WS/.sassywares/config.yaml"

if [ "$fails" -eq 0 ]; then printf '\nall workspace-worktree checks passed\n'; else printf '\n%d check(s) failed\n' "$fails"; exit 1; fi
