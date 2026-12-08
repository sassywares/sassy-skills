#!/usr/bin/env bash
# The automatic post-merge cleanup contract.
#
# This is a destructive path, so the fixture proves the boundaries rather than the
# happy path alone: the key is permission, the checkout must be the one the run is
# standing in, the project's configured remove script is the entry point, --force
# is never passed, and a refusal or failure leaves the checkout and its branch.
#
# Self-contained, offline, bash 3.2.
set -u

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
ASSETS="$REPO/skills/sassy-setup/assets/worktree"
CLEANUP="$REPO/skills/sassy-babysit/scripts/cleanup-worktree"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/sassy-worktree-cleanup.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; [[ -n "${2:-}" ]] && printf '%s\n' "$2" | sed 's/^/     /'; fails=$((fails + 1)); }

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
expect_not_contains() { # expect_not_contains <name> <needle> [haystack]
  case "${3:-}" in
    *"$2"*) fail "$1" "unexpected: $2"$'\n'"${3:-}" ;;
    *) pass "$1" ;;
  esac
}

git_q() { git -c user.name=test -c user.email=test@example.invalid "$@"; }

# mkfixture <name> <key|absent> <declared|fail>
# A repo with a real origin, the toolbox installed, and a managed checkout on
# feat/<name>. The project's remove script records the arguments it receives, so
# the "one slug, no --force" assertions are about what was actually executed.
mkfixture() {
  local name="$1" key="$2" mode="$3" d script
  d="$TMP/$name"
  mkdir -p "$d"
  git_q init -q --bare "$d/remote.git"
  git_q init -q "$d/main"
  F_MAIN="$d/main"
  F_REMOTE="$d/remote.git"
  git_q -C "$F_MAIN" remote add origin "$F_REMOTE"
  printf 'readme\n' > "$F_MAIN/README.md"

  mkdir -p "$F_MAIN/.sassywares/worktree"
  cp "$ASSETS"/* "$F_MAIN/.sassywares/worktree/"
  chmod +x "$F_MAIN"/.sassywares/worktree/*

  mkdir -p "$F_MAIN/scripts/worktrees"
  script="$F_MAIN/scripts/worktrees/remove"
  if [ "$mode" = fail ]; then
    cat > "$script" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" > "$(git rev-parse --path-format=absolute --git-common-dir)/../removed-args"
exit 7
EOF
  else
    cat > "$script" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" > "$(git rev-parse --path-format=absolute --git-common-dir)/../removed-args"
exec "$(git rev-parse --path-format=absolute --git-common-dir)/../.sassywares/worktree/remove" "$@"
EOF
  fi
  chmod +x "$script"

  {
    printf 'git:\n  repo: origin\n  base_map:\n    "*": main\ncommit:\n  branch: new\nworktrees:\n  enabled: true\n'
    [ "$key" = absent ] || printf '  remove_after_merge: %s\n' "$key"
    printf '  dir: %s/worktrees\n' "$d"
    [ "$mode" = none ] || printf '  remove: scripts/worktrees/remove\n'
  } > "$F_MAIN/.sassywares/config.yaml"

  git_q -C "$F_MAIN" add -A
  git_q -C "$F_MAIN" commit -qm "init"
  git_q -C "$F_MAIN" branch -M main
  git_q -C "$F_MAIN" push -q -u origin main

  ( cd "$F_MAIN" && "./.sassywares/worktree/create" "feat/$name" --from origin/main >/dev/null 2>&1 )
  eval "$( cd "$F_MAIN" && "./.sassywares/worktree/list" --env "feat/$name" 2>/dev/null )"
  F_BRANCH="$WT_BRANCH"
  F_WT="$WT_PATH"
  F_SLUG="$WT_SLUG"
  unset WT_PATH WT_BRANCH WT_SLUG WT_NAMESPACE
}

run_cleanup() { # run_cleanup <cwd> <branch>; sets RC, OUT, ERR
  OUT="$( cd "$1" && "$CLEANUP" "$2" 2>"$TMP/cleanup.err" )"
  RC=$?
  ERR="$(cat "$TMP/cleanup.err")"
}

removed_args() { cat "$F_MAIN/removed-args" 2>/dev/null || true; }

# 1. The opt-in path removes the checkout the run is standing in, through the
#    project's configured script, with the slug and no --force. The branch stays.
mkfixture clean true declared
run_cleanup "$F_WT" "$F_BRANCH"
expect_rc "cleanup removes a merged run's checkout" 0 "$RC"
[ ! -e "$F_WT" ] && pass "the checkout is gone" || fail "the checkout is gone"
git_q -C "$F_MAIN" show-ref --verify --quiet "refs/heads/$F_BRANCH" \
  && pass "the branch survives the removal" || fail "the branch survives the removal"
expect "the project remove script receives the slug" "$F_SLUG" "$(removed_args)"
expect_not_contains "the project remove script never receives --force" "--force" "$(removed_args)"
expect_contains "the result names what was removed" "removed" "$OUT"
expect_contains "the result says the branch stays" "branch" "$OUT"
expect_contains "the result names the main checkout to continue from" "$(cd "$F_MAIN" && pwd -P)" "$OUT"

# 2. The default is off: no removal, and the project script is not called.
mkfixture off false declared
run_cleanup "$F_WT" "$F_BRANCH"
expect_rc "a false key is a no-op" 0 "$RC"
[ -d "$F_WT" ] && pass "a false key leaves the checkout" || fail "a false key leaves the checkout"
[ ! -f "$F_MAIN/removed-args" ] && pass "a false key runs no project script" || fail "a false key runs no project script"
expect_contains "a false key says it is off" "remove_after_merge is off" "$OUT"

# 3. An absent key is the same default, not an invalid value.
mkfixture absent absent declared
run_cleanup "$F_WT" "$F_BRANCH"
expect_rc "an absent key is a no-op" 0 "$RC"
[ -d "$F_WT" ] && pass "an absent key leaves the checkout" || fail "an absent key leaves the checkout"
expect_contains "an absent key says it is off" "remove_after_merge is off" "$OUT"

# 4. The checkout is this run's, not merely the branch's: standing in the main
#    checkout must never delete the managed checkout the branch resolves to.
mkfixture elsewhere true declared
run_cleanup "$F_MAIN" "$F_BRANCH"
expect_rc "a run outside the managed checkout is a no-op" 0 "$RC"
[ -d "$F_WT" ] && pass "the managed checkout is left in place" || fail "the managed checkout is left in place"
[ ! -f "$F_MAIN/removed-args" ] && pass "no remove script ran for another checkout" || fail "no remove script ran for another checkout"
expect_contains "the result names the identity mismatch" "not the checkout this run is standing in" "$OUT"

# 5. The toolbox's own refusal is preserved: a dirty tree is not forced. The
#    project script was still called, so the refusal is the toolbox's, not a
#    silent skip that would look like success.
mkfixture dirty true declared
printf 'local work\n' > "$F_WT/dirt.txt"
run_cleanup "$F_WT" "$F_BRANCH"
expect_rc "a dirty checkout is refused" 1 "$RC"
[ -d "$F_WT" ] && pass "a dirty checkout is left in place" || fail "a dirty checkout is left in place"
expect_contains "the refusal is the toolbox's own reason" "not clean" "$OUT$ERR"
expect "the project remove script gets one slug" "$F_SLUG" "$(removed_args)"
expect_not_contains "a dirty refusal is never retried with --force" "--force" "$(removed_args)"

# 6. A project remove step that fails leaves the checkout and names the failure.
mkfixture fails true fail
run_cleanup "$F_WT" "$F_BRANCH"
expect_rc "a failed project remove step exits with its status" 7 "$RC"
[ -d "$F_WT" ] && pass "a failed removal leaves the checkout" || fail "a failed removal leaves the checkout"
expect_contains "the failure is reported" "failed (exit 7)" "$OUT"
expect_contains "the failure says the branch stays" "branch" "$OUT"

# 7. An invalid value is safe: nothing is removed, and the value is named.
mkfixture invalid maybe declared
run_cleanup "$F_WT" "$F_BRANCH"
expect_rc "an invalid value is reported" 1 "$RC"
[ -d "$F_WT" ] && pass "an invalid value leaves the checkout" || fail "an invalid value leaves the checkout"
expect_contains "an invalid value is named" "not true|false" "$OUT"

# 8. No managed checkout for the head is a no-op, never a guess at another one.
mkfixture nomatch true declared
run_cleanup "$F_WT" "feat/not-here"
expect_rc "a branch with no managed checkout is a no-op" 0 "$RC"
[ -d "$F_WT" ] && pass "an unrelated checkout stays when the head resolves nowhere" || fail "an unrelated checkout stays when the head resolves nowhere"
expect_contains "the no-match result names the branch" "no managed checkout" "$OUT"

# 9. Asking for branch A from branch B's checkout must not remove either one.
mkfixture unrelated true declared
( cd "$F_MAIN" && "./.sassywares/worktree/create" feat/other --from origin/main >/dev/null 2>&1 )
eval "$( cd "$F_MAIN" && "./.sassywares/worktree/list" --env feat/other 2>/dev/null )"
F_OTHER="$WT_PATH"
unset WT_PATH WT_BRANCH WT_SLUG WT_NAMESPACE
run_cleanup "$F_OTHER" "$F_BRANCH"
expect_rc "a different checkout is a no-op" 0 "$RC"
[ -d "$F_WT" ] && pass "the requested branch's checkout stays" || fail "the requested branch's checkout stays"
[ -d "$F_OTHER" ] && pass "the run's own checkout stays" || fail "the run's own checkout stays"
[ ! -f "$F_MAIN/removed-args" ] && pass "no remove script ran from a different checkout" || fail "no remove script ran from a different checkout"

# 10. Without `worktrees.remove`, the built-in remove is used, with the same
#     identity check and no --force. The unused project script stays uncalled.
mkfixture builtin true none
run_cleanup "$F_WT" "$F_BRANCH"
expect_rc "a project with no remove key uses the built-in" 0 "$RC"
[ ! -e "$F_WT" ] && pass "the built-in removes the checkout" || fail "the built-in removes the checkout"
git_q -C "$F_MAIN" show-ref --verify --quiet "refs/heads/$F_BRANCH" \
  && pass "the built-in leaves the branch" || fail "the built-in leaves the branch"
[ ! -f "$F_MAIN/removed-args" ] && pass "the built-in path runs no project script" || fail "the built-in path runs no project script"

# 11. An ambiguous `list --env` is a failure, not a silent "nothing to remove":
#     its diagnostic and status propagate, and no removal is attempted. The slug
#     is the shape two branches can share (`feat/ambiguous` and `feat-ambiguous`).
mkfixture ambiguous true declared
git_q -C "$F_MAIN" worktree add -q --no-track -b feat-ambiguous "$TMP/ambiguous-extra" origin/main
run_cleanup "$F_WT" "$F_SLUG"
expect_rc "an ambiguous lookup fails instead of reporting a no-op" 1 "$RC"
[ -d "$F_WT" ] && pass "an ambiguous lookup leaves the checkout" || fail "an ambiguous lookup leaves the checkout"
[ ! -f "$F_MAIN/removed-args" ] && pass "an ambiguous lookup runs no remove script" || fail "an ambiguous lookup runs no remove script"
expect_contains "the ambiguity diagnostic is propagated" "matches 2 worktrees" "$OUT$ERR"
expect_contains "the ambiguity names the run's branch" "feat/ambiguous" "$OUT$ERR"
expect_contains "the ambiguity names the other match" "feat-ambiguous" "$OUT$ERR"

# 12. The main checkout's config is the one the toolbox reads. A stale copy in
#     the run's checkout cannot turn the opt-in off.
mkfixture configmain true declared
sed 's/^  remove_after_merge: true$/  remove_after_merge: false/' "$F_MAIN/.sassywares/config.yaml" > "$F_WT/.sassywares/config.yaml"
git_q -C "$F_WT" add .sassywares/config.yaml
git_q -C "$F_WT" commit -qm "stale run config"
git_q -C "$F_WT" push -q -u origin "$F_BRANCH"
run_cleanup "$F_WT" "$F_BRANCH"
expect_rc "the main checkout's opt-in wins over a stale run copy" 0 "$RC"
[ ! -e "$F_WT" ] && pass "the main checkout's opt-in removes the checkout" || fail "the main checkout's opt-in removes the checkout"
expect_not_contains "a differing run copy never causes --force" "--force" "$(removed_args)"

# 13. The same source in the other direction: a run checkout cannot enable a
#     removal the main checkout has not opted into.
mkfixture configrun false declared
sed 's/^  remove_after_merge: false$/  remove_after_merge: true/' "$F_MAIN/.sassywares/config.yaml" > "$F_WT/.sassywares/config.yaml"
git_q -C "$F_WT" add .sassywares/config.yaml
git_q -C "$F_WT" commit -qm "branch opt-in"
run_cleanup "$F_WT" "$F_BRANCH"
expect_rc "a run checkout cannot turn on removal by itself" 0 "$RC"
[ -d "$F_WT" ] && pass "the main checkout's off value leaves the checkout" || fail "the main checkout's off value leaves the checkout"
[ ! -f "$F_MAIN/removed-args" ] && pass "the main checkout's off value runs no remove script" || fail "the main checkout's off value runs no remove script"
expect_contains "the result says the main config is off" "remove_after_merge is off" "$OUT"

# 14. delete-branch:on runs at merge time, before this cleanup. gh deletes the
#     remote ref; from a linked worktree it skips deleting the local branch. If a
#     later fetch prunes the local tracking ref, `remove` cannot prove the branch
#     was pushed: that is a safe refusal, and deletion is never a reason to force.
mkfixture deletebranch true declared
git_q -C "$F_WT" push -q -u origin "$F_BRANCH"
git_q -C "$F_REMOTE" update-ref -d "refs/heads/$F_BRANCH"
git_q -C "$F_MAIN" update-ref -d "refs/remotes/origin/$F_BRANCH"
run_cleanup "$F_WT" "$F_BRANCH"
expect_rc "a pruned deleted head is a safe refusal, not a forced removal" 1 "$RC"
[ -d "$F_WT" ] && pass "the checkout stays after the remote branch is gone" || fail "the checkout stays after the remote branch is gone"
expect_contains "the refusal is the unpushed/unknown guard" "cannot tell whether this branch is pushed" "$OUT$ERR"
expect_not_contains "branch deletion never turns into --force" "--force" "$(removed_args)"
expect_contains "the result says the checkout was left" "left in place" "$OUT"

if [ "$fails" -eq 0 ]; then
  printf '\nall worktree cleanup cases passed\n'
  exit 0
fi
printf '\n%s worktree cleanup case(s) failed\n' "$fails"
exit 1
