#!/usr/bin/env bash
# Offline: real registered CLI and Git checkouts, synthetic prompt only. No answers or grants.
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd -P)
TMP=$(mktemp -d "${TMPDIR:-/tmp}/lifecycle-callers.XXXXXXXX")
trap 'rm -rf "$TMP"' EXIT
TMP=$(cd "$TMP" && pwd -P)
. "$REPO/tests/runtime-user-fixture.sh"
export GIT_ALLOW_PROTOCOL=file GIT_TERMINAL_PROMPT=0
unset STARCREW_NO_TERMINAL_REVIEW
cp -R "$REPO/skills/starcrew-babysit" "$HOME/.agents/skills/"
cleanup="$HOME/.agents/skills/starcrew-babysit/scripts/cleanup-worktree"

# Assert the actual outer recipes, not just the policy in harness.md.
refs="$REPO/skills/starcrew-worktree/references"
recipe() {
  local text
  text=$(awk '/\\$/{sub(/\\$/, ""); printf "%s", $0; next} {print}' "$1" | tr -s ' ')
  [[ $text == *"STARCREW_NO_TERMINAL_REVIEW=1 $2 </dev/null"* ]] || {
    echo "missing protected recipe: $1: $2" >&2; exit 1;
  }
}
recipe "$refs/create.md" '<CLI> --root <project> worktree create <branch> --from <start-point>'
recipe "$refs/remove.md" '<CLI> --root <project> worktree remove <slug|branch>'
recipe "$refs/remove.md" '<CLI> --root <primary-workspace> workspace remove <slug|branch> [--apply]'
recipe "$refs/workspace.md" '<CLI> workspace create <branch> [--working repo,repo] [--supporting repo,repo] [--group name] [--exclude repo,repo]'
recipe "$refs/workspace.md" '<CLI> workspace expand <slug|branch> --promote repo,repo --add-working repo,repo'
recipe "$refs/workspace.md" '<CLI> workspace remove <slug|branch>'
recipe "$REPO/skills/starcrew-setup/references/worktree.md" '"$SASSY_CLI" workspace create feat/catalog --working api,web --supporting infra --exclude docs'
for doc in "$REPO/skills/starcrew-babysit/SKILL.md" "$REPO/skills/starcrew-setup/references/worktree.md"; do
  recipe "$doc" '<starcrew-babysit skill>/scripts/cleanup-worktree <head> --pr <url> --head <observed-pr-head-sha> --hooks ok'
done

# A picker spy in this private copy observes even attempts with redirected stdin.
# No actual terminal or human selection is used. Record the child process's
# suppression and fd 0 separately so a lost redirect cannot pass by accident.
runtime=$(cd "$SETUP/scripts/runtime" && pwd -P)
[[ $runtime == "$TMP/"* && ! -L "$runtime/terminal-review.mjs" ]]
export TRACE="$TMP/trace"
rm "$runtime/terminal-review.mjs"
printf '%s\n' '
import { appendFileSync, fstatSync, statSync } from "node:fs";
export function reviewDisplay() { return null; }
export function terminalReview() { throw Error("synthetic terminal prompt"); }
const fd = fstatSync(0);
const dev = statSync("/dev/null");
appendFileSync(process.env.TRACE, `${process.env.STARCREW_NO_TERMINAL_REVIEW} ${fd.isCharacterDevice() && fd.rdev === dev.rdev} ${process.argv.slice(2).join(" ")}\n`);
' > "$runtime/terminal-review.mjs"

cd "$TMP"
repo="$TMP/standalone"
ws="$TMP/ws"
for project in "$repo" "$ws/api"; do
  git init -q -b main "$project"
  git init -q --bare -b main "$project.git"
  git -C "$project" remote add origin "$project.git"
  git -C "$project" commit -qm init --allow-empty
  git -C "$project" push -qu origin main
  git -C "$project" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
done
mkdir -p "$repo/.sassywares" "$ws/.sassywares"
printf '#!/bin/sh\ntouch "$SASSY_ROOT/ran"\n' > "$repo/teardown"
chmod +x "$repo/teardown"
printf 'worktrees: {enabled: true, prune: true, remove: teardown, dir: "%s/pool"}\n' "$TMP" > "$repo/.sassywares/config.yaml"
printf 'scope: workspace\ngit: {repo: workspace, remote: "%s/mirror.git"}\nrepos: {api: main}\nworktrees: {enabled: true, prune: true, repos: {api: {}}, dir: "%s/pool"}\n' "$TMP" "$TMP" > "$ws/.sassywares/config.yaml"
agent() { STARCREW_NO_TERMINAL_REVIEW=1 "$@" </dev/null; }
blocked() {
  local reason=$1; shift
  : > "$TRACE"
  if "$@" > "$TMP/out" 2>&1 || ! grep -Fq "$reason" "$TMP/out"; then
    printf 'expected refusal: %s\n' "$reason" >&2
    cat "$TMP/out" >&2; exit 1
  fi
}
protected() {
  grep -Eq "^1 true .*${1}" "$TRACE"
  if grep -q 'synthetic terminal prompt' "$TMP/out"; then exit 1; fi
}
agent "$CLI" --root "$repo" worktree create feat/topic --from origin/main > "$TMP/id"
linked=$(awk -F= '$1=="WT_PATH" {print $2}' "$TMP/id")
[[ -f "$linked/.git" ]]
blocked 'worktrees.remove: needs-review; action withheld' agent "$CLI" --root "$repo" worktree remove feat/topic
protected 'worktree remove'
( cd "$linked"
  blocked 'worktrees.prune: needs-review; action withheld' agent "$cleanup" feat/topic
  protected 'prune-repo'
  # The post-merge script itself also closes the route with another input fd.
  blocked 'worktrees.prune: needs-review; action withheld' "$cleanup" feat/topic < "$TMP/id"
  protected 'prune-repo'
)
[[ -f "$linked/.git" && ! -e "$repo/ran" ]]
echo 'ok: guarded teardown and nested cleanup -> prune-repo withheld'

agent "$CLI" --root "$ws" workspace create feat/group --working api > "$TMP/group"
group=$(awk -F= '$1=="WW_PATH" {print $2}' "$TMP/group")
[[ -f "$group/api/.git" ]]
"$CLI" --root "$ws" workspace deliver feat/group --repo api --outcome unchanged
blocked 'worktrees.prune: needs-review; action withheld' agent "$CLI" --root "$ws" workspace remove feat/group --auto --apply
protected 'auto-remove'
[[ -f "$group/api/.git" ]]
echo 'ok: workspace auto-remove reached the protected prune check and retained the group'

# Direct control: same installation, same missing grants, no suppression leaked.
blocked 'synthetic terminal prompt' "$CLI" --root "$repo" worktree remove feat/topic
blocked 'synthetic terminal prompt' "$CLI" --root "$ws" workspace remove feat/group --auto --apply
[[ -f "$linked/.git" && -f "$group/api/.git" && ! -e "$repo/ran" ]]
echo 'ok: independent CLI still requests review; the synthetic picker never answers'
