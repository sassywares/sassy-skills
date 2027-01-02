#!/usr/bin/env bash
# The close-out's checkout contract: the steps run on the base, the run does not.
#
# A run under `commit.branch: new` ends on the PR's head — and under
# `worktrees.enabled`, in a linked worktree. Its `hooks.pr.after_merge` step still
# has to release from the base, so `sassy-skills-closeout` resolves a checkout
# holding the base, fast-forwards it, and runs there. Everything about that
# resolution is easy to get silently wrong:
#
#   * it switches, rebases, or dirties the run's own checkout, which then diverges
#     from the PR head the merge was based on;
#   * it fast-forwards a base that diverged, publishing a merge nobody reviewed, or
#     it runs the release in a checkout that is not on the base at all;
#   * it leaves a temp checkout behind, or removes one it did not create;
#   * a failed run keeps its checkout, so the next one finds a stale holder.
#
# Every fixture is a throwaway repo with a real `git init --bare` origin, and the
# suite under test is a copy of this working tree, so the run exercises the skill
# as it stands and not the last release. Only the fixture origin is configured.
#
# Self-contained, offline, bash 3.2.
set -u

umask 077
unset CDPATH
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)" || exit 1
# Clear all inherited Git overrides before even the first fixture init. Only
# the fixture's private config and file-only transport policy may remain.
. "$REPO/tests/runtime-user-fixture.sh" --fixture-only sassy-closeout || exit 1
for var in "${!GIT_@}"; do
  case "$var" in
    GIT_CONFIG_NOSYSTEM|GIT_CONFIG_GLOBAL|GIT_ALLOW_PROTOCOL) ;;
    *) printf 'unexpected inherited Git override: %s\n' "$var" >&2; exit 1 ;;
  esac
done
export TMP TMPDIR="$TMP" TEMP="$TMP" GIT_AUTHOR_NAME=Test GIT_COMMITTER_NAME=Test
export GIT_AUTHOR_EMAIL=test@example.invalid GIT_COMMITTER_EMAIL=test@example.invalid
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/     /'; fails=$((fails + 1)); }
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
git_q() { git "$@" >/dev/null 2>&1; }

# --- the fixture -----------------------------------------------------------
# A copy of this working tree, with its own bare origin and one PR merged on the
# remote — the shape `gh pr merge` leaves: origin/main moved, the run's checkout
# still on the head.
W="$TMP/work"
ORIGIN="$TMP/origin.git"
mkdir -p "$W/.sassywares" "$W/.agents/skills" || exit 1
cp "$REPO/.sassywares/config.yaml" "$W/.sassywares/" || exit 1
cp -R "$REPO/.agents/skills/sassy-skills-closeout" "$W/.agents/skills/" || exit 1
cp -R "$REPO"/{skills,bin,scripts,docs,AGENTS.md,README.md,LICENSE,package.json,.gitignore} "$W/" || exit 1
# A known cutover version, independent of this repo's current version. The
# supervised release uses the real vendor, as do all later automatic releases.
python3 - "$W/package.json" <<'PYV'
import re, sys
p = sys.argv[1]
s = open(p).read()
out = re.sub(r'("version"[ \t]*:[ \t]*")[^"]*(")', r'\g<1>9.9.2\g<2>', s, count=1)
assert out != s, "no version field in package.json"
open(p, "w").write(out)
PYV
git_q init -q --bare -b main "$ORIGIN"
git_q init -q -b main "$W"
git_q -C "$W" config user.email test@example.invalid
git_q -C "$W" config user.name test
git_q -C "$W" config commit.gpgsign false
git_q -C "$W" config tag.gpgsign false
mv "$W/package.json" "$TMP/new-package.json" || exit 1
printf '%s\n' '{"name":"@sassywares/sassy-skills","version":"9.9.1"}' > "$W/package.json"
git_q -C "$W" add package.json .sassywares/config.yaml || exit 1
git_q -C "$W" commit -qm "fixture: previous package" || exit 1
OLD="$(git -C "$W" rev-parse HEAD)" || exit 1
git_q -C "$W" remote add origin "$ORIGIN"
git_q -C "$W" push -q -u origin main || exit 1
git_q -C "$W" checkout -q -b feat/cutover || exit 1
mv "$TMP/new-package.json" "$W/package.json" || exit 1
git_q -C "$W" add -A || exit 1
git_q -C "$W" commit -qm "fixture: the renamed suite" || exit 1
INTERMEDIATE="$(git -C "$W" rev-parse HEAD)" || exit 1
git_q -C "$W" commit -q --allow-empty -m "fixture: final migration changes" || exit 1
git_q -C "$W" push -q -u origin feat/cutover || exit 1

# Every change to origin/main is made from the second clone, so the fixture's own
# checkout is never the one that moves. Level it first: a close-out run pushes the
# release, so the clone is behind after every earlier case, and a commit made on a
# stale `main` is rejected on push.
level() {
  git_q -C "$M" fetch -q origin
  git_q -C "$M" checkout -q main
  git_q -C "$M" merge -q --ff-only origin/main
}
M="$TMP/merger"
git_q clone -q "$ORIGIN" "$M"
git_q -C "$M" config user.email test@example.invalid
git_q -C "$M" config user.name test
git_q -C "$M" config commit.gpgsign false
git_q -C "$M" config tag.gpgsign false
merge_on_remote() {
  level
  git_q -C "$M" merge -q --no-ff "origin/$1" -m "Merge pull request from $1"
  git_q -C "$M" push -q origin main
}
closeout() { # closeout [args...] — run from the fixture's checkout; sets rc, out
  out="$( cd "$W" && GIT_TRACE2_EVENT="$TMP/transport.jsonl" ./.agents/skills/sassy-skills-closeout/scripts/closeout "$@" 2>&1 )"; rc=$?
}

# A hold must precede even a temporary checkout, not just roll it back. A
# post-checkout marker catches a create/dispose pair hidden by final state.
merge_on_remote feat/cutover || exit 1
git_q -C "$W" branch -D main || exit 1
mkdir -p "$W/.git/hooks" || exit 1
printf '#!/bin/sh\ntouch "$HOME/checkout-ran"\n' > "$W/.git/hooks/post-checkout"
chmod +x "$W/.git/hooks/post-checkout" || exit 1
hold() {
  local label="$1" why="$2" before remote local_refs
  shift 2
  before="$(git -C "$W" worktree list --porcelain)" || exit 1
  remote="$(git -C "$ORIGIN" show-ref)" || exit 1
  local_refs="$(git -C "$W" show-ref)" || exit 1
  rm -f "$HOME/checkout-ran" || exit 1
  closeout "$@"
  expect_rc "$label stops" 1 "$rc"
  expect_contains "$label identifies the cutover hold" 'Starcrew cutover hold' "$out"
  expect_contains "$label names the missing evidence" "$why" "$out"
  expect "$label never starts release" 0 "$(printf '%s\n' "$out" | grep -c '^== release')"
  expect "$label creates no checkout" no "$([ -e "$HOME/checkout-ran" ] && echo yes || echo no)"
  expect "$label preserves checkouts" "$before" "$(git -C "$W" worktree list --porcelain)"
  expect "$label preserves origin" "$remote" "$(git -C "$ORIGIN" show-ref)"
  expect "$label preserves local refs" "$local_refs" "$(git -C "$W" show-ref)"
}
# Exercise the unmodified dispatcher first: it must reach the history gate
# even with an empty caller override, not stop at the inactive-source guard.
DISPATCHER="$W/.agents/skills/sassy-skills-closeout/scripts/closeout"
SHIPPED_FIRST=ccf7f426617703a387feff562bd2de8c9352fbfc
expect 'shipped pin is the supervised v1.0.0 commit' "readonly FIRST_STARCREW_RELEASE='$SHIPPED_FIRST'" \
  "$(grep '^readonly FIRST_STARCREW_RELEASE=' "$DISPATCHER")"
FIRST_STARCREW_RELEASE='' hold 'shipped activation without release history' 'no prior release tag on origin' --base main

# Only the disposable copy may simulate an inactive build or pin the local
# supervised release. No caller-supplied switch exists in the dispatcher.
fixture_pin() {
  python3 - "$DISPATCHER" "$1" "$2" <<'PIN' || exit 1
from pathlib import Path
import sys
script = Path(sys.argv[1])
source = script.read_text()
old, new = (f"readonly FIRST_STARCREW_RELEASE='{value}'\n" for value in sys.argv[2:])
if source.count(old) != 1:
    sys.exit('unexpected fixture pin')
script.write_text(source.replace(old, new))
PIN
  expect "$3" "readonly FIRST_STARCREW_RELEASE='$2'" "$(grep '^readonly FIRST_STARCREW_RELEASE=' "$DISPATCHER")"
}
fixture_pin "$SHIPPED_FIRST" invalid 'fixture has malformed pin'
hold 'malformed fixture pin' 'not activated' --base main
fixture_pin invalid '' 'fixture is inactive'
closeout --base main --dry-run
expect_rc 'unactivated dry run previews routing' 0 "$rc"
expect 'unactivated dry run does not fetch' no "$([ -e "$W/.git/FETCH_HEAD" ] && echo yes || echo no)"
git_q -C "$W" tag v9.9.2 || exit 1
hold 'local-only tag, absent base and explicit override' 'not activated' --base main
expect 'absence of a local base is preserved' '' "$(git -C "$W" branch --list main)"
git_q -C "$W" tag -d v9.9.2 || exit 1
git_q -C "$M" tag -a v9.9.1 -m previous "$OLD" || exit 1
git_q -C "$M" push origin refs/tags/v9.9.1 || exit 1
hold 'previous package on origin' 'not activated' --head feat/cutover
git_q -C "$M" tag v9.9.2 origin/feat/cutover || exit 1
git_q -C "$M" push origin refs/tags/v9.9.2 || exit 1
hold 'a tag on the cutover head is not a prior release' 'not activated' --base main
git_q -C "$M" push origin :refs/tags/v9.9.2 || exit 1
git_q -C "$M" tag -d v9.9.2 || exit 1

# This tag passes the old highest-tag and strict run-ancestor checks. It
# still cannot activate the hook, even with an environment override.
git_q -C "$M" tag -a v9.9.2 -m premature "$INTERMEDIATE" || exit 1
git_q -C "$M" push origin refs/tags/v9.9.2 || exit 1
FIRST_STARCREW_RELEASE="$INTERMEDIATE" hold 'premature intermediate tag' 'not activated' --base main
expect 'unactivated hook never fetched' no "$([ -e "$W/.git/FETCH_HEAD" ] && echo yes || echo no)"
git_q -C "$M" push origin :refs/tags/v9.9.2 || exit 1
git_q -C "$M" tag -d v9.9.2 || exit 1
PREVIOUS="$TMP/previous"
git_q -C "$W" worktree add -q -b main "$PREVIOUS" "$OLD" || exit 1
hold 'old base holder' 'not activated' --base main

# Simulate a separately supervised first release on the merged base. The
# dispatcher cannot bootstrap itself, even if the new tag later appears.
(cd "$M" && GIT_TRACE2_EVENT="$TMP/transport.jsonl" ./bin/release) || exit 1
expect 'supervised first release tags the new version' "$(git -C "$M" rev-parse HEAD)" \
  "$(git -C "$ORIGIN" rev-parse 'v9.9.2^{commit}')"
hold 'supervised tag alone cannot activate the hook' 'not activated' --base main

# Simulate separate source review in the disposable dispatcher only. Its
# activation is committed below on the first post-release PR.
FIRST="$(git -C "$ORIGIN" rev-parse 'v9.9.2^{commit}')" || exit 1
git_q -C "$W" fetch -q --no-tags origin main || exit 1
fixture_pin '' "$FIRST" 'fixture pins its own supervised release commit'
hold 'new tag but old holder' 'local main' --base main
expect 'old holder still at previous release' "$OLD" "$(git -C "$PREVIOUS" rev-parse HEAD)"
expect 'old holder untouched' '' "$(git -C "$PREVIOUS" status --porcelain)"
git_q -C "$W" worktree remove "$PREVIOUS" || exit 1
hold 'new tag but unheld old local base' 'local main' --head feat/cutover
git_q -C "$W" branch -f main origin/main || exit 1
hold 'cutover head replay after manual release' 'strictly follow the pinned first release' --base main

# A genuinely later PR, descended from the supervised tag. A non-consumer
# change exercises the no-bump path first; feat/two below earns a patch.
git_q -C "$W" checkout -q -b feat/one main || exit 1
hold 'first release itself cannot replay' 'strictly follow the pinned first release' --base main
printf '\nfixture probe\n' >> "$W/AGENTS.md"
git_q -C "$W" commit -qam "docs: fixture probe"
git_q -C "$W" push -q -u origin feat/one
ONE_HEAD="$(git -C "$W" rev-parse HEAD)"
merge_on_remote feat/one
MERGE="$(git -C "$M" rev-parse HEAD)"
hold 'base predating supervised release' 'does not contain the pinned first release' --base feat/cutover

# The active dispatcher must reject a valid local witness when origin's
# corresponding tag is missing or wrong, before advancing the stale base
# or creating a checkout. Change only the disposable bare origin's tag ref.
FIRST_REF=refs/tags/v9.9.2
FIRST_TAG="$(git -C "$ORIGIN" rev-parse "$FIRST_REF")" || exit 1
git_q -C "$W" fetch --no-tags --no-write-fetch-head origin "$FIRST_REF:$FIRST_REF" || exit 1
expect 'the local tag peels to the pinned release' "$FIRST" "$(git -C "$W" rev-parse "$FIRST_REF^{commit}")"
expect 'the local origin/main still trails the merge' "$FIRST" "$(git -C "$W" rev-parse origin/main)"
git_q -C "$ORIGIN" update-ref -d "$FIRST_REF" "$FIRST_TAG" || exit 1
hold 'active pin with local tag but missing origin tag' 'origin v9.9.2 does not match the pinned first release' --base main
git_q -C "$ORIGIN" update-ref "$FIRST_REF" "$INTERMEDIATE" '' || exit 1
hold 'active pin with local tag but wrong origin tag' 'origin v9.9.2 does not match the pinned first release' --base main
git_q -C "$ORIGIN" update-ref "$FIRST_REF" "$FIRST_TAG" "$INTERMEDIATE" || exit 1
git_q -C "$W" tag -d v9.9.2 || exit 1

git_q -C "$M" tag v9.9.3 main || exit 1
git_q -C "$M" push origin refs/tags/v9.9.3 || exit 1
hold 'conflicting highest tag version' 'origin v9.9.3' --base main
git_q -C "$M" push origin :refs/tags/v9.9.3 || exit 1
git_q -C "$M" tag -d v9.9.3 || exit 1
rm "$W/.git/hooks/post-checkout" || exit 1

# Set a different remote default locally: the configured mapping must win.
git_q -C "$W" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/feat/one
closeout --head feat/one --dry-run
expect_rc "dry run resolves a mapped base" 0 "$rc"
expect_contains "base_map wins over origin/HEAD" "would be created for 'main'" "$out"
expect "dry run creates no checkout" 1 "$(git -C "$W" worktree list --porcelain | grep -c '^worktree ')"
closeout --base alternate --dry-run
expect_contains "explicit base wins over the mapping" "would be created for 'alternate'" "$out"
# Mixed checkout: the linked PR head has the new dispatcher but the primary
# still has only the pre-cutover detector. Its rung is neither main nor HEAD.
PR="$TMP/pr-head"
git_q -C "$W" worktree add -q --detach "$PR" HEAD || exit 1
mv "$W/skills/starcrew-setup" "$TMP/current-setup" || exit 1
old="$W/skills/sassy-setup/scripts"
mkdir -p "$old" || exit 1
cat > "$old/detect.sh" <<'DETECT'
touch "$HOME/detector-ran"
for var in GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_CONFIG_COUNT GIT_CONFIG_KEY_0 GIT_CONFIG_VALUE_0; do
  [ -z "${!var+x}" ] || exit 2
done
[ "$#" = 5 ] && [ "$1" = --root ] && [ "$2" = "$PRIMARY" ] && [ "$3" = --check ] && [ "$4" = --head ] || exit 2
case "$5" in
  feat/one) echo "  base for 'feat/one': release/rung"; exit 1 ;;
  feat/error) echo "  base for 'feat/error': main"; exit 2 ;;
  feat/empty) exit 0 ;;
  *) exit 2 ;;
esac
DETECT
# Simulate a hook carrying another repository's Git environment. Keep every
# sentinel inside the fixture, even if the dispatcher regresses.
sentinel="$TMP/sentinel"
mkdir "$sentinel" || exit 1
mixed_closeout() {
  out="$(cd "$PR" && PRIMARY="$W" GIT_DIR="$sentinel/git" GIT_WORK_TREE="$sentinel" \
    GIT_INDEX_FILE="$sentinel/index" GIT_COMMON_DIR="$sentinel/common" \
    GIT_OBJECT_DIRECTORY="$sentinel/objects" GIT_ALTERNATE_OBJECT_DIRECTORIES="$sentinel/alternate" \
    GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.worktree GIT_CONFIG_VALUE_0="$sentinel" \
    ./.agents/skills/sassy-skills-closeout/scripts/closeout --dry-run --head "$1" 2>&1)"; rc=$?
}
mixed_closeout feat/one
expect_rc "linked Starcrew head queries the pre-cutover primary" 0 "$rc"
expect_contains "pre-cutover base_map wins over both defaults" "would be created for 'release/rung'" "$out"
for head in feat/error feat/empty; do
  mixed_closeout "$head"
  expect_rc "unusable pre-cutover mapping stops close-out for $head" 1 "$rc"
  expect_contains "no fallback for $head" "could not resolve the configured base" "$out"
done
mkdir "$W/skills/starcrew-setup" || exit 1
mixed_closeout feat/one
expect_rc "broken current detector never retries the old one" 1 "$rc"
rmdir "$W/skills/starcrew-setup" || exit 1
# A regular detector reached through any linked directory must never run.
for setup in sassy-setup starcrew-setup; do
  for dir in "$W/skills" "$W/skills/$setup" "$W/skills/$setup/scripts"; do
    mv "$dir" "$TMP/redirect" && ln -s "$TMP/redirect" "$dir" || exit 1
    rm -f "$HOME/detector-ran" || exit 1
    mixed_closeout feat/one
    expect_rc "dry run rejects symlinked ${dir#"$W"/} ($setup)" 1 "$rc"
    expect "redirected detector never ran" no "$([ -e "$HOME/detector-ran" ] && echo yes || echo no)"
    rm "$dir" && mv "$TMP/redirect" "$dir" || exit 1
  done
  mv "$W/skills/$setup" "$TMP/old-setup" || exit 1
  if [ "$setup" = sassy-setup ]; then
    mv "$TMP/old-setup" "$W/skills/starcrew-setup" || exit 1
  fi
done
expect "inherited Git paths were untouched" "" "$(find "$sentinel" -mindepth 1 -print)"
mv "$TMP/current-setup" "$W/skills/starcrew-setup" || exit 1
git_q -C "$W" worktree remove "$PR" || exit 1
git_q -C "$W" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main

# --- the base checked out nowhere: it is created, used, and disposed --------
# Model macOS /var/.../T/: Git records the physical path, not the TMPDIR alias.
mkdir "$TMP/physical-tmp" && ln -s "$TMP/physical-tmp" "$TMP/linked-tmp" || exit 1
out=""; rc=0
TMPDIR="$TMP/linked-tmp/" closeout --head feat/one
expect_rc "a base checked out nowhere is not a failure" 0 "$rc"
expect "the only steps run on the base, in order" $'== base main\n== release\n== selfcheck\n== done' \
  "$(printf '%s\n' "$out" | grep '^== ')"
expect_contains "the real detector returned a verdict" "config    verdict:" "$out"
VENDOR=skills/starcrew-setup/scripts/runtime/vendor
expect "the first release preserves parser and license" "$(git -C "$W" rev-parse "HEAD:$VENDOR")" \
  "$(git -C "$ORIGIN" rev-parse "v9.9.2:$VENDOR")"
expect_contains "the run says it created a checkout" "(created)" "$out"
expect "origin/main carries the merge" "yes" \
  "$(git -C "$ORIGIN" merge-base --is-ancestor "$MERGE" main && echo yes || echo no)"
expect_contains "activation alone earns no release" "nothing to release (only ignored paths changed since v9.9.2)" "$out"
expect "activation leaves origin/main at the merge" "$MERGE" "$(git -C "$ORIGIN" rev-parse main)"
expect "the first automatic close-out leaves both release tags intact" "v9.9.1 v9.9.2" \
  "$(git -C "$ORIGIN" tag -l 'v*' | tr '\n' ' ' | sed 's/ $//')"
expect_contains "the release stamped provenance" "chore: stamp skill provenance" \
  "$(git -C "$ORIGIN" log --format=%s main)"
expect "the run's checkout stays on the PR head" "feat/one" "$(git -C "$W" symbolic-ref --short HEAD)"
expect "the run's checkout stays at the pre-merge head" "$ONE_HEAD" "$(git -C "$W" rev-parse HEAD)"
expect "the run's checkout is clean" "" "$(git -C "$W" status --porcelain)"
CREATED_PATH="$(printf '%s' "$out" | sed -n 's/^  ok      checkout  \(.*\) (created)$/\1/p')"
expect "the run names where it created the checkout" "yes" "$([ -n "$CREATED_PATH" ] && echo yes || echo no)"
expect "the created checkout is disposed" "gone" \
  "$([ -e "$CREATED_PATH" ] && echo "still there: $CREATED_PATH" || echo gone)"
if [ -d "$TMP/physical-tmp" ] && physical_tmp_entries="$(ls -Aq "$TMP/physical-tmp")" && [ -z "$physical_tmp_entries" ]; then
  pass "the physical temp directory remains empty"
else
  fail "the physical temp directory is missing, cannot be inspected, or is not empty"
fi
expect "no checkout is left registered" "1" "$(git -C "$W" worktree list --porcelain | grep -c '^worktree ')"

# --- the base held by a linked worktree: reused, never moved by the run -----
MAIN_WT="$TMP/main-wt"
git_q -C "$W" worktree add -q "$MAIN_WT" main
# A previously used base can still contain the old, untracked marker.
legacy="$MAIN_WT/.sassywares/last-synced-head"
printf '%s\n' "$ONE_HEAD" > "$legacy"
expect "legacy state is inert in an existing holder" "" "$(git -C "$MAIN_WT" status --porcelain)"
check="$(bash "$W/skills/starcrew-setup/scripts/detect.sh" --root "$W" --check 2>&1)"
expect_contains "a base parked in another checkout is still reported" "a worktree holds 'main'" "$check"
check="$(cd "$MAIN_WT" && bash skills/starcrew-setup/scripts/detect.sh --root . --check 2>&1)"
expect_rc "an ordinary check from the linked base still fails" 1 "$?"
expect_contains "the active linked base is still a finding" "a worktree holds 'main'" "$check"
check="$(cd "$MAIN_WT" && SASSY_MAINTENANCE_CHECK="$MAIN_WT:main:$ONE_HEAD" \
  bash skills/starcrew-setup/scripts/detect.sh --root . --check 2>&1)"
expect_contains "stale maintenance evidence does not exempt the holder" "a worktree holds 'main'" "$check"
out=""; rc=0
closeout --head feat/one
expect_rc "a held base is reused" 0 "$rc"
expect_contains "verified maintenance tolerates the intentional routing action" "agents-md" "$out"
expect_contains "the run names the checkout it used" "checkout  $MAIN_WT" "$out"
expect "the reused checkout is level with origin/main" "$(git -C "$W" rev-parse origin/main)" \
  "$(git -C "$MAIN_WT" rev-parse HEAD)"
expect "the reused checkout is left in place" "yes" "$(test -e "$MAIN_WT/.git" && echo yes || echo no)"
expect "the run's checkout stays on the PR head" "feat/one" "$(git -C "$W" symbolic-ref --short HEAD)"

# --- a dirty holder is a stop, and its file is the user's ------------------
printf 'uncommitted\n' > "$MAIN_WT/scratch.txt"
out=""; rc=0
closeout --head feat/one
expect_rc "a dirty base checkout stops the run" 1 "$rc"
expect_contains "the stop names the checkout and the fix" \
  "holds 'main' but its tree is dirty" "$out"
expect "the user's file is left alone" "uncommitted" "$(cat "$MAIN_WT/scratch.txt" 2>/dev/null)"
rm -f "$MAIN_WT/scratch.txt"

# --- usage errors exit 2, and run nothing --------------------------------
out=""; rc=0
closeout --nope
expect_rc "an unknown argument exits 2" 2 "$rc"
expect_contains "the usage error names the argument" "unknown argument: --nope" "$out"
out=""; rc=0
closeout --base
expect_rc "a flag with no value exits 2" 2 "$rc"
expect "the value is what the flag complains about" "yes" \
  "$(printf '%s' "$out" | grep -q -- '--base needs a branch' && echo yes || echo no)"
mkdir -p "$TMP/notrepo"
out="$( cd "$TMP/notrepo" && "$W/.agents/skills/sassy-skills-closeout/scripts/closeout" 2>&1 )"; rc=$?
expect_rc "a directory that is not a repo exits 2" 2 "$rc"

# --- no arguments: the base comes from the config, not from the caller -----
out=""; rc=0
closeout
expect_rc "the base resolves without an argument" 0 "$rc"
expect_contains "the resolved base is named" "== base main" "$out"

# --- a second PR changes a skill; dry run first ----------------------------
git_q -C "$W" fetch -q origin
git_q -C "$W" checkout -q -B feat/two origin/main
printf '\n<!-- probe -->\n' >> "$W/skills/starcrew-setup/references/config.md"
git_q -C "$W" add -A
git_q -C "$W" commit -qm "docs: probe a skill change"
git_q -C "$W" push -q -u origin feat/two
merge_on_remote feat/two

# A dry run with a release waiting: the bump, its commits, and its tag are
# exactly what it must not produce.
DRY_MAIN="$(git -C "$ORIGIN" rev-parse main)"
DRY_TAGS="$(git -C "$ORIGIN" tag -l | wc -l | tr -d ' ')"
out=""; rc=0
closeout --head feat/two --dry-run
expect_rc "a dry run succeeds without running a step" 0 "$rc"
expect "the dry run schedules only release and self-check" \
  "$(printf 'closeout: dry run — nothing written\n  base      main\n  checkout  %s (existing)\n  steps     release → selfcheck' "$MAIN_WT")" "$out"
expect "the dry run moves no branch" "$DRY_MAIN" "$(git -C "$ORIGIN" rev-parse main)"
expect "the dry run makes no tag" "$DRY_TAGS" "$(git -C "$ORIGIN" tag -l | wc -l | tr -d ' ')"

out=""; rc=0
closeout --head feat/two
expect_rc "release and selfcheck run in one pass" 0 "$rc"
expect_contains "the release bumps the patch version" "released v9.9.3" "$out"
expect "release leaves the legacy marker intact" "$ONE_HEAD" "$(cat "$legacy")"
expect "the bump is committed to the base" "yes" \
  "$(git -C "$ORIGIN" log --format=%s main | grep -q '^chore: release v9.9.3' && echo yes || echo no)"
expect "the tag follows the bump" "yes" \
  "$(git -C "$ORIGIN" tag -l | grep -qx v9.9.3 && echo yes || echo no)"
expect "patch stamping preserves upstream bytes" "$(git -C "$W" rev-parse "HEAD:$VENDOR")" \
  "$(git -C "$ORIGIN" rev-parse "v9.9.3:$VENDOR")"

# Neither the new highest release nor a matching local tag can substitute
# for the exact supervised commit on origin. Preserve the held checkout.
git_q -C "$M" push origin :refs/tags/v9.9.2 || exit 1
hold 'missing pinned tag behind later release' 'does not match the pinned first release' --base main
git_q -C "$M" push origin "$INTERMEDIATE:refs/tags/v9.9.2" || exit 1
hold 'same-version tag moved to intermediate commit' 'does not match the pinned first release' --base main
git_q -C "$M" push origin :refs/tags/v9.9.2 || exit 1
git_q -C "$M" push origin refs/tags/v9.9.2 || exit 1

# --- selfcheck is read-only; omission inherits, real drift stops -----------
level
python3 - "$M/.sassywares/config.yaml" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
s = p.read_text()
assert 'dogfood:\n' in s
p.write_text(s.split('dogfood:\n', 1)[0])
PY
git_q -C "$M" commit -qam "leave dogfood settings inherited"
git_q -C "$M" push -q origin main
closeout --head feat/two
expect_rc "omitting optional settings is valid" 0 "$rc"
expect "selfcheck made no commit" "$(git -C "$M" rev-parse HEAD)" "$(git -C "$ORIGIN" rev-parse main)"
expect "selfcheck did not expand omitted settings or write routing" "" "$(git -C "$MAIN_WT" status --porcelain)"

level
git_q -C "$M" rm -q scripts/worktrees/create
git_q -C "$M" commit -qm "remove a configured lifecycle script"
git_q -C "$M" push -q origin main
closeout --head feat/two
expect_rc "config drift stops the close-out" 1 "$rc"
expect_contains "the drift is named" "worktrees.create" "$out"
expect "drift leaves base unchanged" "" "$(git -C "$MAIN_WT" status --porcelain)"

# merge --ff-only alone accepts an already-ahead holder. Never release its
# unpublished content, move its branch or remove the user's checkout.
printf '\nunreviewed change\n' >> "$MAIN_WT/README.md"
git_q -C "$MAIN_WT" commit -qam "unpublished base change"
local_tip="$(git -C "$MAIN_WT" rev-parse HEAD)"
check="$(cd "$MAIN_WT" && SASSY_MAINTENANCE_CHECK="$MAIN_WT:main:$local_tip" \
  bash skills/starcrew-setup/scripts/detect.sh --root . --check 2>&1)"
expect_contains "unpublished local evidence cannot exempt a base" "a worktree holds 'main'" "$check"
refs="$(git -C "$ORIGIN" show-ref)"
closeout --head feat/two
expect_rc "a clean local base ahead of origin stops the run" 1 "$rc"
expect_contains "the refusal distinguishes an ahead base" "ahead of origin/main" "$out"
expect "release was never started" "0" "$(printf '%s\n' "$out" | grep -c '^== release')"
expect "the ahead holder and local commit are preserved" "$local_tip" "$(git -C "$MAIN_WT" rev-parse HEAD)"
expect "the ahead base publishes neither commits nor tags" "$refs" "$(git -C "$ORIGIN" show-ref)"
git_q -C "$W" worktree remove "$MAIN_WT"
git_q -C "$W" branch -f main origin/main

# A failing checker need not print a drift line. Use the actual release with
# a damaged checker in the disposable base only.
level
git_q -C "$M" checkout -q HEAD~1 -- scripts/worktrees/create
cat > "$M/skills/starcrew-setup/scripts/detect.sh" <<'CHECK'
#!/bin/bash
case " $* " in *" --sync "*) touch "$HOME/unexpected-sync"; exit 1 ;; esac
if [ -f "$HOME/check-output" ]; then
  cat "$HOME/check-output"
  exit 0
fi
echo incomplete >&2
exit 2
CHECK
git_q -C "$M" commit -qam "simulate an incomplete detector"
git_q -C "$M" push -q origin main
closeout --head feat/two
expect_rc "detector failure is fatal" 1 "$rc"
expect_contains "detector status is reported" "incomplete check (exit 2)" "$out"
expect "failed selfcheck leaves no checkout" "1" "$(git -C "$W" worktree list --porcelain | grep -c '^worktree ')"

# Reuse the already released checker so even the release step should
# publish nothing while the checker simulates different legacy results.
refs="$(git -C "$ORIGIN" show-ref)"
printf '  config looks good\n' > "$HOME/check-output"
closeout --head feat/two
expect_rc "success without a verdict is fatal" 1 "$rc"
expect_contains "the missing verdict is reported" "incomplete check (exit 0)" "$out"
expect "no verdict leaves no temporary checkout" 1 "$(git -C "$W" worktree list --porcelain | grep -c '^worktree ')"
expect "no verdict publishes nothing new" "$refs" "$(git -C "$ORIGIN" show-ref)"

printf '  action: template — old defaults missing\nverdict: 1 action, not drift — config matches the tree: template\n' > "$HOME/check-output"
closeout --head feat/two
expect_rc "an outstanding legacy template action stops close-out" 1 "$rc"
expect_contains "the stop identifies the required maintenance" "template repair required" "$out"
expect_contains "the stop names the approval route" "separate approved PR" "$out"
expect "no legacy sync was attempted" "no" "$([ -e "$HOME/unexpected-sync" ] && echo yes || echo no)"
expect "the template failure leaves no checkout" 1 "$(git -C "$W" worktree list --porcelain | grep -c '^worktree ')"
expect "the template failure publishes no repair" "$refs" "$(git -C "$ORIGIN" show-ref)"

level
printf '#!/bin/bash\nexit 1\n' > "$M/bin/release"
git_q -C "$M" commit -qam "simulate release failure"
git_q -C "$M" push -q origin main
closeout --head feat/two
expect_rc "release failure is fatal" 1 "$rc"
expect_contains "release failure is reported" "release failed" "$out"
expect "selfcheck did not run after failed release" "0" "$(printf '%s\n' "$out" | grep -c '^== selfcheck')"
expect "failed release leaves no checkout" "1" "$(git -C "$W" worktree list --porcelain | grep -c '^worktree ')"

# --- a diverged base is a stop, and the created checkout still goes away ---
git_q -C "$M" reset -q --hard HEAD~1
git_q -C "$M" commit -q --allow-empty -m "rewritten history"
git_q -C "$M" push -q --force origin main
out=""; rc=0
closeout --head feat/two
expect_rc "a diverged base stops the run" 1 "$rc"
expect_contains "the stop says the base diverged" "the base diverged" "$out"
expect "a failed run disposes the checkout it created" "gone" \
  "$([ -e "$(printf '%s' "$out" | sed -n 's/^  ok      checkout  \(.*\) (created)$/\1/p')" ] && echo kept || echo gone)"

expect "no successful or failed close-out leaves a temporary pool" "" \
  "$(find "$TMP" -mindepth 1 -maxdepth 1 -name 'sassy-closeout.*' -print)"
expect "only the fixture origin was fetched or pushed" "$ORIGIN" "$(python3 - "$TMP/transport.jsonl" <<'PY'
import json, shlex, sys
paths = set()
with open(sys.argv[1]) as log:
    for line in log:
        row = json.loads(line)
        if row['event'] == 'child_start' and row.get('child_class') == 'transport/file':
            paths.add(shlex.split(row['argv'][-1])[-1])
print('\n'.join(sorted(paths)))
PY
)"

printf '\n%s\n' "fails: $fails"
[ "$fails" -eq 0 ]
