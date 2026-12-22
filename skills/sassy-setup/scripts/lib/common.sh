# generated_by: sassy-setup@0.18.3
# lib/common.sh — topology and config helpers, the suite roster predicate, and
# the functions that resolve the paths the proposal and the check read.
# Sourced by detect.sh. Never sets shell options; ROOT, CONFIG, and START are
# the entry point's to set, and this file only reads them.

is_suite_skill() {
  if [[ -n "$SUITE_ROSTER" ]]; then
    case ",$SUITE_ROSTER," in *",$1,"*) return 0 ;; *) return 1 ;; esac
  fi
  [[ "$1" == sassy-* ]]
}

config_value() {
  local key="$1" file="${2:-$CONFIG}"
  [[ -f "$file" ]] || return 1
  sed -n "s/^[[:space:]]*${key}:[[:space:]]*//p" "$file" \
    | head -n 1 \
    | sed -E 's/[[:space:]]+#.*$//; s/^["'\'']//; s/["'\'']$//' \
    | grep -v '^$' || return 1
}

block_value() { # $1 block name, $2 key — value only, comments stripped
  sed -n "/^$1:/,/^[a-z]/p" "$CONFIG" \
    | sed -n "s/^[[:space:]]\{1,\}$2:[[:space:]]*//p" \
    | head -n 1 \
    | sed -E 's/[[:space:]]+#.*$//; s/[[:space:]]+$//'
}

# The removed `check:` block, verbatim, and only when it carries an `accept:`
# key. The header may have a trailing comment and the value may be an inline or
# a block list: an older config is compatible whatever shape it was written in.
# Empty output means the key is absent.
legacy_check_block() { # [FILE]
  awk '
    /^[[:space:]]*check:[[:space:]]*(#.*)?$/ { inb = 1; buf = $0 "\n"; found = 0; next }
    inb {
      if ($0 ~ /^[[:space:]]*$/) { inb = 0; next }
      if ($0 ~ /^[^[:space:]]/) { if (found) printf "%s", buf; inb = 0; next }
      buf = buf $0 "\n"
      if ($0 ~ /^[[:space:]]+accept:[[:space:]]*/) found = 1
      next
    }
    END { if (inb && found) printf "%s", buf }
  ' "${1:-$CONFIG}"
}

hook_skill_path() { # $1 hook skill name — nearest .agents/skills/<name>/SKILL.md
  local name="$1" dir="$ROOT"
  while :; do
    if [[ -f "$dir/.agents/skills/$name/SKILL.md" ]]; then
      printf '%s' "$dir/.agents/skills/$name/SKILL.md"
      return 0
    fi
    [[ "$dir" == "/" ]] && return 1
    dir="$(dirname "$dir")"
  done
}

# The flattened-config reader (lib/yaml.sh) joins paths with a unit
# separator, so a key can never be confused for part of its parent.
US=$'\037'

# Base branch for one repo. Empty output means unknown — never guessed.
detect_base() {
  local dir="$1" b
  b="$(git -C "$dir" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||' || true)"
  if [[ -n "$b" ]]; then printf '%s' "$b"; return 0; fi
  if command -v gh >/dev/null 2>&1; then
    b="$(cd "$dir" && gh repo view --json defaultBranchRef -q .defaultBranchRef.name 2>/dev/null || true)"
    if [[ -n "$b" ]]; then printf '%s' "$b"; return 0; fi
  fi
  return 0
}

remote_name() {
  local dir="$1" remotes
  remotes="$(git -C "$dir" remote 2>/dev/null)"
  if printf '%s\n' "$remotes" | grep -qx origin; then printf 'origin'; return 0; fi
  printf '%s\n' "$remotes" | head -n 1
}

# An unmatched glob stays literal when nullglob is off, which the -d guard
# already skips, so the loop needs no shell option of its own.
nested_repos() {
  local child
  for child in "$ROOT"/*/; do
    [[ -d "$child/.git" ]] || continue
    printf '%s\n' "$(basename "$child")"
  done
}

path_exists() { [[ -e "$ROOT/$1" ]]; }

# A configured path that leaves the project is a document written somewhere the
# project does not own, so it fails closed rather than being created.
escapes_root() {
  local p="${1#./}"
  case "$p" in
    ..|../*|*/..|*/../*|*"/../"*) return 0 ;;
  esac
  return 1
}

pick_artifact() {
  local candidate="$1" fallback="$2"
  if path_exists "$candidate"; then printf '%s' "$candidate"; else printf '%s' "$fallback"; fi
}

# The glossary moved under docs/. Prefer the new home, and fall back to a legacy
# root file only when that file already exists — an existing config is never
# migrated, and a project with neither file gets the new default.
pick_concepts() {
  pick_artifact docs/concepts.md "$(pick_artifact CONCEPTS.md docs/concepts.md)"
}

resolve_artifacts() {
  PLANS="$(pick_artifact docs/plans docs/plans)"
  SOLUTIONS="$(pick_artifact docs/solutions docs/solutions)"
  HANDBOOKS="$(pick_artifact docs/handbooks docs/handbooks)"
  SKETCHES="$(pick_artifact docs/sketches docs/sketches)"
  CONCEPTS="$(pick_concepts)"
  STRATEGY="$(pick_artifact docs/strategy.md docs/strategy.md)"
}

# The git defaults the proposal and the check read. Probed once, before either
# caller runs: a check or sync reads the base from the config, so only the
# default print and --branch pay for the network call.
resolve_git_defaults() {
  MIRROR_REMOTE=""
  MIRROR_BRANCH="main"
  REPO_NAME=""
  DEFAULT_BRANCH=""

  case "$TOPOLOGY" in
    repo)
      REPO_NAME="$(remote_name "$ROOT")"
      REPO_NAME="${REPO_NAME:-origin}"
      (( CHECK || SYNC )) || DEFAULT_BRANCH="$(detect_base "$ROOT")"
      ;;
    workspace)
      MIRROR_REMOTE="$(config_value remote 2>/dev/null || true)"
      MIRROR_BRANCH="$(config_value mirror_branch 2>/dev/null || true)"
      MIRROR_BRANCH="${MIRROR_BRANCH:-main}"
      ;;
  esac
}
