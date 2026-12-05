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
# as it stands and not the last release. The consumer registry is emptied before
# the fixture's first commit: a fixture must never be able to push to a real
# consumer listed by this repo.
#
# Self-contained, offline, bash 3.2.
set -u

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/sassy-closeout.XXXXXX")"
TMP="$(cd "$TMP" && pwd -P)"   # macOS: /var -> /private/var, so paths compare
trap 'rm -rf "$TMP"' EXIT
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
rsync -a --exclude '.git' --exclude 'node_modules' --exclude 'last-synced-head' \
  "$REPO/" "$W/"
: > "$W/.sassywares/consumers"
# A known version, so these assertions never track this repo's. The fixture has no
# tags, so the first release is tagged as it stands and a consumer-facing change
# after it bumps the patch — whatever `package.json` says today.
python3 - "$W/package.json" <<'PYV'
import re, sys
p = sys.argv[1]
s = open(p).read()
out = re.sub(r'("version"[ \t]*:[ \t]*")[^"]*(")', r'\g<1>9.9.2\g<2>', s, count=1)
assert out != s, "no version field in package.json"
open(p, "w").write(out)
PYV
git_q init -q --bare "$ORIGIN"
git_q init -q -b main "$W"
git_q -C "$W" config user.email test@example.invalid
git_q -C "$W" config user.name test
git_q -C "$W" config commit.gpgsign false
git_q -C "$W" config tag.gpgsign false
git_q -C "$W" add -A
git_q -C "$W" commit -qm "fixture: the suite as it stands"
git_q -C "$W" remote add origin "$ORIGIN"
git_q -C "$W" push -q -u origin main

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
  out="$( cd "$W" && ./.agents/skills/sassy-skills-closeout/scripts/closeout "$@" 2>&1 )"; rc=$?
}

git_q -C "$W" checkout -q -b feat/one
printf '\nfixture probe\n' >> "$W/README.md"
git_q -C "$W" commit -qam "docs: fixture probe"
git_q -C "$W" push -q -u origin feat/one
ONE_HEAD="$(git -C "$W" rev-parse HEAD)"
merge_on_remote feat/one
MERGE="$(git -C "$M" rev-parse HEAD)"

# --- the base checked out nowhere: it is created, used, and disposed --------
out=""; rc=0
closeout --head feat/one
expect_rc "a base checked out nowhere is not a failure" 0 "$rc"
expect_contains "the run says it created a checkout" "(created)" "$out"
expect "origin/main carries the merge" "yes" \
  "$(git -C "$ORIGIN" merge-base --is-ancestor "$MERGE" main && echo yes || echo no)"
expect "the first release is tagged as it stands" "v9.9.2" \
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
expect "no checkout is left registered" "1" "$(git -C "$W" worktree list --porcelain | grep -c '^worktree ')"

# --- the base held by a linked worktree: reused, never moved by the run -----
MAIN_WT="$TMP/main-wt"
git_q -C "$W" worktree add -q "$MAIN_WT" main
out=""; rc=0
closeout --head feat/one
expect_rc "a held base is reused" 0 "$rc"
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

# --- a skills/ change and a consumer: the whole chain in one run -----------
C="$TMP/consumer"
CBARE="$TMP/consumer-origin.git"
git_q init -q --bare "$CBARE"
git_q init -q -b main "$C"
git_q -C "$C" config user.email test@example.invalid
git_q -C "$C" config user.name test
git_q -C "$C" config commit.gpgsign false
git_q -C "$C" remote add origin "$CBARE"
mkdir -p "$C/.sassywares"
{
  printf 'git:\n  repo: origin\n  base_map:\n    "*": main\n'
  printf 'worktrees:\n  enabled: true\n  dir: %s/wt\n' "$TMP"
} > "$C/.sassywares/config.yaml"
printf 'consumer\n' > "$C/README.md"
git_q -C "$C" add -A
git_q -C "$C" commit -qm "vendor the suite"
git_q -C "$C" push -q -u origin main

git_q -C "$W" fetch -q origin
git_q -C "$W" checkout -q -B feat/two origin/main
printf '\n<!-- probe -->\n' >> "$W/skills/sassy-setup/references/config.md"
printf '%s main\n' "$C" >> "$W/.sassywares/consumers"
git_q -C "$W" add -A
git_q -C "$W" commit -qm "docs: probe a skill change and a consumer"
git_q -C "$W" push -q -u origin feat/two
merge_on_remote feat/two

# A dry run with a release waiting: the bump, its commits, and its tag are
# exactly what it must not produce.
DRY_MAIN="$(git -C "$ORIGIN" rev-parse main)"
DRY_TAGS="$(git -C "$ORIGIN" tag -l | wc -l | tr -d ' ')"
out=""; rc=0
closeout --head feat/two --dry-run
expect_rc "a dry run succeeds without running a step" 0 "$rc"
expect_contains "the dry run names the checkout and the order" "release → selfcheck → sync" "$out"
expect "the dry run moves no branch" "$DRY_MAIN" "$(git -C "$ORIGIN" rev-parse main)"
expect "the dry run makes no tag" "$DRY_TAGS" "$(git -C "$ORIGIN" tag -l | wc -l | tr -d ' ')"

out=""; rc=0
closeout --head feat/two
expect_rc "release, selfcheck, and sync run in one pass" 0 "$rc"
expect_contains "the release bumps the patch version" "released v9.9.3" "$out"
expect "the bump is committed to the base" "yes" \
  "$(git -C "$ORIGIN" log --format=%s main | grep -q '^chore: release v9.9.3' && echo yes || echo no)"
expect "the tag follows the bump" "yes" \
  "$(git -C "$ORIGIN" tag -l | grep -qx v9.9.3 && echo yes || echo no)"
expect "the consumer's origin gets the sync commit" "yes" \
  "$(git -C "$CBARE" log --format=%s main | grep -q '^chore: sync sassy skills to v9.9.3' && echo yes || echo no)"
expect "the consumer's origin gets the mirrored skill" "yes" \
  "$(git -C "$CBARE" cat-file -e main:.agents/skills/sassy-setup/SKILL.md && echo yes || echo no)"
expect "the consumer's own checkout is never touched" "no" \
  "$(test -e "$C/.agents/skills" && echo yes || echo no)"
expect "the sync disposes its own checkout" "1" \
  "$(git -C "$C" worktree list --porcelain | grep -c '^worktree ')"
expect "the consumer's setup is reported, not rewritten" "" "$(git -C "$C" status --porcelain)"

# --- the config step: drift stops it, a template gap merges and pushes -----
# Drift is a failure: a merge that rewrites a value the check rejects would hide
# the problem behind the sync. Proven on the layer the check actually guards —
# `worktrees.enabled` with the toolbox gone.
level
git_q -C "$M" rm -q .sassywares/worktree/_lib.sh
git_q -C "$M" commit -qm "break the worktree toolbox"
git_q -C "$M" push -q origin main
out=""; rc=0
closeout --head feat/two
expect_rc "config drift stops the close-out" 1 "$rc"
expect_contains "the drift is named, not merged over" "config drift" "$out"
expect "the drift is not papered over by a merge" "" "$(git -C "$MAIN_WT" status --porcelain)"
level
git_q -C "$M" checkout -q HEAD~1 -- .sassywares/worktree
git_q -C "$M" commit -qm "restore the worktree toolbox"
git_q -C "$M" push -q origin main

# A template gap is not drift: the keys the template has and the file lacks are
# added, committed, and pushed to the base.
level
python3 - "$M/.sassywares/config.yaml" <<'PY2'
import re, sys
p = sys.argv[1]
s = open(p).read()
s = re.sub(r"(?ms)^dogfood:\n(?:[ \t].*\n|\s*\n)*?(?=^[a-z#]|\Z)", "", s)
open(p, "w").write(s)
PY2
git_q -C "$M" commit -qam "drop the dogfood block"
git_q -C "$M" push -q origin main
out=""; rc=0
closeout --head feat/two
expect_rc "a template gap is closed out" 0 "$rc"
expect_contains "the config step commits and pushes" "config    committed and pushed (.sassywares/config.yaml)" "$out"
expect "the merged config is on the base" "yes" \
  "$(git -C "$ORIGIN" log --format=%s main | grep -q '^chore: sync config template' && echo yes || echo no)"
expect "the missing key comes back" "yes" \
  "$(git -C "$ORIGIN" show main:.sassywares/config.yaml | grep -q '^dogfood:' && echo yes || echo no)"

# --- a diverged base is a stop, and the created checkout still goes away ---
git_q -C "$W" worktree remove --force "$MAIN_WT"
git_q -C "$M" reset -q --hard HEAD~1
git_q -C "$M" commit -q --allow-empty -m "rewritten history"
git_q -C "$M" push -q --force origin main
out=""; rc=0
closeout --head feat/two
expect_rc "a diverged base stops the run" 1 "$rc"
expect_contains "the stop says the base diverged" "the base diverged" "$out"
expect "a failed run disposes the checkout it created" "gone" \
  "$([ -e "$(printf '%s' "$out" | sed -n 's/^  ok      checkout  \(.*\) (created)$/\1/p')" ] && echo kept || echo gone)"

printf '\n%s\n' "fails: $fails"
[ "$fails" -eq 0 ]
