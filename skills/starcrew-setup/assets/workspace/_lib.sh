#!/usr/bin/env bash
# Shared helpers for the workspace git scripts: branches, pull, checkout-bases.
#
# The user runtime supplies the active workspace and effective member policies.
#
# workspace-git-version: 1

set -euo pipefail

WORKSPACE_GIT_VERSION="1"

REMOTE="${WORKSPACE_GIT_REMOTE:-origin}"

log()  { printf '%s\n' "$*"; }
ok()   { printf '  ✓ %s\n' "$*"; }
warn() { printf '  ! %s\n' "$*" >&2; }
die()  { printf '  ✗ %s\n' "$*" >&2; exit 1; }

need_git() {
  command -v git >/dev/null 2>&1 || die "git not found"
  WS_INPUT="$(node "$SCRIPT_DIR/../../scripts/runtime/tools.mjs" workspace "$PWD")" || exit 1
  ROOT="$(awk -F '\t' '$1=="root"{print $2}' <<< "$WS_INPUT")"
  [ -n "$ROOT" ] || die "missing workspace root"
}

workspace_repos() {
  awk -F '\t' '$1=="repo"{print $2 "\t" $3 "\t" $4}' <<< "$WS_INPUT"
}

# Immediate children that are their own git repo but carry no `repos:` entry.
# A drift signal for `branches`: never a base inferred on the project's behalf.
unmapped_repos() {
  local path name mapped
  mapped="$(workspace_repos | cut -f1)"
  for path in "$ROOT"/*/; do
    name="$(basename "$path")"
    [[ "$name" == node_modules || "$name" == .* ]] && continue
    [[ -e "$path/.git" ]] || continue
    if ! printf '%s\n' "$mapped" | grep -Fxq -- "$name"; then
      printf '%s\n' "$name"
    fi
  done
}

repo_has_git() {
  [[ -e "$1/.git" ]]
}

current_branch() {
  git -C "$1" rev-parse --abbrev-ref HEAD 2>/dev/null
}

is_dirty() {
  [[ -n "$(git -C "$1" status --porcelain 2>/dev/null)" ]]
}

short_head() {
  git -C "$1" rev-parse --short HEAD 2>/dev/null
}

# The most useful line of captured git output: its first `error:`/`fatal:` line
# when there is one, else the last non-blank line. Git's advice blocks are noise
# in a one-line warn.
git_err() {
  local line
  line="$(printf '%s\n' "$1" | grep -m1 -E '^(error|fatal):' || true)"
  if [[ -n "$line" ]]; then
    printf '%s\n' "$line"
    return 0
  fi
  printf '%s\n' "$1" | grep -v '^[[:space:]]*$' | tail -n 1
}
