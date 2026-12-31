#!/usr/bin/env bash
# Run the shipped foreground waiter against a disposable gh transcript.
# Caller/merge decisions remain skill instructions, asserted as text below.
set -euo pipefail

REPO=$(cd "$(dirname "$0")/.." && pwd)
WATCH="$REPO/skills/starcrew-babysit/scripts/watch-pr"
source "$REPO/tests/runtime-user-fixture.sh" --fixture-only babysit-watch || exit 1
# A colon-free TMPDIR symlink can still resolve to multiple PATH entries.
[[ "$TMP" != *:* ]] || { printf 'babysit-watch: colon in physical fixture path\n' >&2; exit 1; }
mkdir "$TMP/bin"
export TRACE="$TMP/trace" EVENTS="$TMP/events" PR_URL=https://github.example/fixture/repo/pull/1

cat > "$TMP/bin/gh" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
# Do not allow any write or a probe of a different PR, even by accident.
[[ "$#" == 5 && "$1 $2 $3 $4" == "pr view $PR_URL --json" &&
   "$5" == *,headRefOid,* && "$5" == *,reviewDecision,* && "$5" == *,statusCheckRollup,* ]] || exit 99
printf 'probe\n' >> "$TRACE"
read -r event < "$EVENTS"
tail -n +2 "$EVENTS" > "$EVENTS.next"
mv "$EVENTS.next" "$EVENTS"
case "$event" in
  pending) printf '%s\n' '{"state":"OPEN","headRefOid":"abc","statusCheckRollup":[{"status":"IN_PROGRESS"}]}' ;;
  ready) printf '%s\n' '{"state":"OPEN","headRefOid":"abc","statusCheckRollup":[{"status":"COMPLETED","conclusion":"SUCCESS"}]}' ;;
  new-head) printf '%s\n' '{"state":"OPEN","headRefOid":"def","statusCheckRollup":[]}' ;;
  ready-new-head) printf '%s\n' '{"state":"OPEN","headRefOid":"def","statusCheckRollup":[{"status":"COMPLETED","conclusion":"SUCCESS"}]}' ;;
  merged) printf '%s\n' '{"state":"MERGED","headRefOid":"abc","statusCheckRollup":[]}' ;;
  error) printf '%s\n' 'fixture: API unavailable' >&2; exit 7 ;;
  *) exit 98 ;;
esac
SH
cat > "$TMP/bin/sleep" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
[[ "$#" == 1 && "$1" == 15 ]] || exit 99
printf 'wait\n' >> "$TRACE"
SH
chmod +x "$TMP/bin/gh" "$TMP/bin/sleep"
export PATH="$TMP/bin:$PATH"
[[ $(command -v gh) == "$TMP/bin/gh" ]] || { printf 'babysit-watch: expected fixture gh\n' >&2; exit 1; }

fixture() {
  : > "$TRACE"
  printf '%s\n' "$@" > "$EVENTS"
}
expect() {
  printf '%s\n' "$@" > "$TMP/expected"
  diff -u "$TMP/expected" "$TRACE"
  test ! -s "$EVENTS"
}

fixture pending
[[ $("$WATCH" "$PR_URL") == *IN_PROGRESS* ]]
expect probe

fixture pending pending pending ready
[[ $("$WATCH" "$PR_URL" --wait) == *SUCCESS* ]]
expect probe wait probe wait probe wait probe

fixture pending pending pending pending pending
[[ $("$WATCH" "$PR_URL" --wait) == *IN_PROGRESS* ]]
expect probe wait probe wait probe wait probe wait probe

fixture pending new-head
[[ $("$WATCH" "$PR_URL" --wait) == *'"headRefOid":"def"'* ]]
expect probe wait probe

# Even a successful check on a different head is returned as new state, not
# silently collapsed into the earlier ready snapshot. The fake gh refuses writes;
# this tests observation only, not whether an agent re-confirms a decision.
fixture ready ready-new-head
[[ $("$WATCH" "$PR_URL" --wait) == *'"headRefOid":"def"'* ]]
expect probe wait probe

fixture pending merged
[[ $("$WATCH" "$PR_URL" --wait) == *'"state":"MERGED"'* ]]
expect probe wait probe

fixture pending error
rc=0
"$WATCH" "$PR_URL" --wait > "$TMP/out" 2> "$TMP/err" || rc=$?
[[ "$rc" == 7 && ! -s "$TMP/out" ]]
grep -Fq 'fixture: API unavailable' "$TMP/err"
expect probe wait probe

: > "$TRACE"
rc=0
"$WATCH" --help --wait > "$TMP/out" 2> "$TMP/err" || rc=$?
[[ "$rc" == 2 && ! -s "$TRACE" ]]

SHIP="$REPO/skills/starcrew-ship/SKILL.md"
CPP="$REPO/skills/starcrew-commit-push-pr/SKILL.md"
BABY="$REPO/skills/starcrew-babysit/SKILL.md"
assert_contains() { grep -Fq -- "$2" "$1" || { printf 'missing in %s: %s\n' "$1" "$2" >&2; exit 1; }; }
assert_contains "$SHIP" 'keep watching the PR in the foreground until it reaches a stop condition'
assert_contains "$SHIP" 'Do not inject `checkpoint`'
assert_contains "$SHIP" 'pending checks are progress, not a final result'
assert_contains "$SHIP" 'a slice forces `merge:off`'
assert_contains "$SHIP" 'Pass `merge:off` to each watch unless that PR has its own explicit merge authorization'
assert_contains "$CPP" 'session, then `pr.babysit`'
assert_contains "$CPP" 'only if the caller supplied them'
assert_contains "$BABY" 'run `scripts/watch-pr <PR URL> --wait` in the foreground'
assert_contains "$BABY" 'only when explicitly requested, run one tick'
assert_contains "$BABY" 'With `merge:off`, report ready and leave the PR open. With `merge:on`, follow the merge workflow'
assert_contains "$BABY" 'report merged only after observing `MERGED`'
assert_contains "$CPP" 'Confirm an unmapped remote HEAD before any operation depending on that base'
assert_contains "$CPP" 'a changed base needs fresh confirmation'
assert_contains "$BABY" 'return the precise question, PR/head context and completed results'
assert_contains "$BABY" 're-snapshot and revalidate before acting'
assert_contains "$SHIP" "passes only the user's exact explicit answer and prior results back to resume"
assert_contains "$SHIP" 'independent safe hooks and foreground watching may continue'

printf 'babysit-watch: real read-only waiter against fake PR state passed; caller contracts are text only (base and decisions require harness QA)\n'
