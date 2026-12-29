#!/usr/bin/env bash
# Shared helpers for the worktree scripts: create, list, remove.
#
# Delivered alongside those scripts at user scope, so
# every project runs the same mechanics. Three rules worth keeping:
#
#   1. One config source. The worktree home and the on/off switch live under
#      `worktrees:` in .sassywares/config.yaml; a stack's own start and stop steps
#      belong to the project's scripts, not to a key here. Never grow a second
#      source.
#   2. Identity is derived here once — never built by hand downstream.
#   3. The primary owns the pool and cleanup. New branches start at the
#      active checkout's HEAD unless the caller supplies another start point.
#
# worktree-version: 13

set -euo pipefail

# shellcheck disable=SC2034  # read by every script that sources this file
WT_VERSION="13"

log()  { printf '%s\n' "$*"; }
ok()   { printf '  %-9s %s\n' "$1" "$2"; }
warn() { printf '  %-9s %s\n' "!" "$*" >&2; }
die()  { printf '  ✗ %s\n' "$*" >&2; exit 1; }
hint() { printf '  %-9s %s\n' "→" "$*"; }

need_git() {
  command -v git >/dev/null 2>&1 || die "git not found"
  local state active
  state="$(node "$SCRIPT_DIR/../../scripts/runtime/tools.mjs" repo "$PWD" "${0##*/}")" || exit 1
  IFS=$'\t' read -r MAIN WT_ENABLED WT_DIR active <<< "$state"
  [ -n "$MAIN" ] && [ -n "$WT_DIR" ] && [ -n "$active" ] || die "incomplete worktree runtime"
  cd "$active"
}

wt_enabled() { [ "$WT_ENABLED" = true ]; }

# --- identity -------------------------------------------------------------
wt_slug() { printf '%s' "$1" | sed -E 's#[/ ]+#-#g; s#[^A-Za-z0-9._-]#-#g'; }

# A name safe for a database, a compose project, or a simulator: lowercase,
# no slashes, no dots.
wt_namespace() {
  printf '%s-%s' "$(basename "$MAIN")" "$1" \
    | tr '[:upper:]' '[:lower:]' \
    | sed -E 's#[^a-z0-9]+#-#g; s#^-+##; s#-+$##'
}

# wt_print_env PATH BRANCH SLUG — the four `WT_*` lines a caller evaluates. One
# formatter: `create` mints an identity and `list --env` hands one back, so the
# two cannot drift apart. Nothing else goes on stdout when this runs.
wt_print_env() {
  # %q keeps a space in the path or a backtick in the branch from being read as
  # shell syntax when a caller evaluates the block. Simple values are unchanged.
  printf 'WT_PATH=%q\nWT_BRANCH=%q\nWT_SLUG=%q\nWT_NAMESPACE=%q\n' \
    "$1" "$2" "$3" "$(wt_namespace "$3")"
}

# The directory holding every worktree of this repo: one folder per checkout,
# under a home that survives a reboot. A second clone of the same project gets a
# suffixed folder instead of sharing this one.
wt_home() {
  local dir base cand parent owner
  dir="$WT_DIR"
  # Resolve through the parent, so /tmp and /private/tmp never disagree and the
  # paths match what `git worktree list` prints.
  parent="$(dirname "$dir")"
  [ -d "$parent" ] && dir="$(cd "$parent" && pwd -P)/$(basename "$dir")"
  base="$(basename "$MAIN")"
  cand="$dir/$base"
  if [ -f "$cand/.repo" ]; then
    owner="$(cat "$cand/.repo" 2>/dev/null || true)"
    # Only a live checkout squats the plain name; a deleted one is reclaimed, so a
    # finished project does not leave a hash-suffixed home behind forever.
    if [ "$owner" != "$MAIN" ] && [ -n "$owner" ] && [ -d "$owner" ]; then
      cand="$dir/$base-$(printf '%s' "$MAIN" | shasum -a 256 | cut -c1-6)"
    fi
  fi
  printf '%s' "$cand"
}

wt_path() { printf '%s/%s' "$(wt_home)" "$1"; }

# --- display --------------------------------------------------------------
# short_path PATH WIDTH — keep the tail of a long path, because the tail holds the
# slug and the start is always the same worktree home.
short_path() {
  local s="$1" w="$2"
  if [ "${#s}" -gt "$w" ]; then printf '…%s' "${s: -$(( w - 1 ))}"; else printf '%s' "$s"; fi
}

# --- checkouts ------------------------------------------------------------
# Emits one record per worktree: path<TAB>branch.
wt_all() {
  git worktree list --porcelain | awk '
    /^worktree /{ p = $0; sub(/^worktree /, "", p) }
    /^branch /  { b = $0; sub(/^branch refs\/heads\//, "", b); print p "\t" b; p = ""; b = "" }
    /^detached/ { print p "\t(detached)"; p = "" }
  '
}

wt_find() { # $1 slug or branch -> path<TAB>branch, or nothing
  local want="$1" p b
  while IFS=$'\t' read -r p b; do
    [ -n "$p" ] || continue
    if [ "$b" = "$want" ] || [ "$(wt_slug "$b")" = "$want" ]; then
      printf '%s\t%s' "$p" "$b"
      return 0
    fi
  done < <(wt_all)
}

# wt_all proves registration; the pool alone never proves ownership.
wt_managed() {
  [ "$(dirname "$1")" = "$(wt_home)" ] || return 1
  node "$SCRIPT_DIR/../../scripts/runtime/tools.mjs" managed "$1" "$MAIN"
}

wt_require_managed() { # $1 slug or branch -> path<TAB>branch, or die
  local rec
  # `wt_require` dies inside the substitution, where its exit cannot reach us, so
  # a failure has to be carried out by hand or the caller prints a second, wrong
  # message ("not managed here" for a branch that does not exist at all).
  rec="$(wt_require "$1")" || exit 1
  wt_managed "${rec%%$'\t'*}" \
    || die "'$1' is not managed here — it is outside the worktree home, or it was cut before the wiring"
  printf '%s' "$rec"
}

wt_require() { # $1 slug or branch -> path<TAB>branch, or die
  local rec
  rec="$(wt_find "$1")"
  [ -n "$rec" ] || die "no worktree for '$1' (try: list)"
  printf '%s' "$rec"
}

wt_is_main() { [ "$(cd "$1" && pwd -P)" = "$MAIN" ]; }

wt_dirty() { [ -n "$(git -C "$1" status --porcelain 2>/dev/null)" ]; }

# The ref a checkout's branch tracks, or empty. Read-only, and never a guess:
# `create` prints this instead of deciding what a branch should follow.
wt_upstream() {
  git -C "$1" rev-parse --abbrev-ref --symbolic-full-name '@{upstream}' 2>/dev/null || true
}

# Commits that exist only here: ahead of the upstream, or — with none — reachable
# from no remote at all.
wt_unpushed() {
  local p="$1" up n
  up="$(wt_upstream "$p")"
  if [ -n "$up" ]; then
    n="$(git -C "$p" rev-list --count "$up..HEAD" 2>/dev/null || echo unknown)"
  else
    n="$(git -C "$p" rev-list --count HEAD --not --remotes 2>/dev/null || echo unknown)"
  fi
  printf '%s' "${n:-0}"
}

wt_upstream_state() { # merged | gone | unmerged
  local p="$1" up
  up="$(wt_upstream "$p")"
  if [ -z "$up" ]; then
    printf 'gone'
  elif git -C "$p" merge-base --is-ancestor HEAD "$up" 2>/dev/null; then
    printf 'merged'
  else
    printf 'unmerged'
  fi
}
