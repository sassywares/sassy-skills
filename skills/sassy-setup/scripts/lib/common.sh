# generated_by: sassy-setup@0.19.10
# lib/common.sh — topology and config helpers, the suite roster predicate, and
# the functions that resolve the paths the proposal and the check read.
# Sourced by detect.sh. Never sets shell options; ROOT, CONFIG, and START are
# the entry point's to set, and this file only reads them.

# Read the suite roster (one name per line) into SUITE_ROSTER, comma-joined.
# Returns non-zero when the file is absent or carries no names, so callers can
# report the sassy-* fallback instead of silently treating it as a full roster.
load_suite_roster() { # <roster-file>
  local file="$1" line
  SUITE_ROSTER=""
  [[ -r "$file" ]] || return 1
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line//[$'\r\t '/]/}"
    [[ -n "$line" ]] && SUITE_ROSTER="${SUITE_ROSTER:+$SUITE_ROSTER,}$line"
  done < "$file"
  [[ -n "$SUITE_ROSTER" ]]
}

is_suite_skill() {
  if [[ -n "$SUITE_ROSTER" ]]; then
    case ",$SUITE_ROSTER," in *",$1,"*) return 0 ;; *) return 1 ;; esac
  fi
  [[ "$1" == sassy-* ]]
}

# One wording for the suite-skill refusal shared by the check, the ticket
# resolver, and ticket-config, so the three never judge or describe an entry
# differently.
ticket_suite_skill_reason() { # <name>
  printf "'%s' is one of our skills — an override names a project skill" "$1"
}

ticket_project_skill_reason() {
  case "$PROJECT_SKILL_KIND" in
    missing|unsafe) printf 'project skill %s' "$PROJECT_SKILL_REASON" ;;
    *) printf '%s' "$PROJECT_SKILL_REASON" ;;
  esac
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

# The one project-extension resolver. It walks from the applicable project
# context (START) up through the configured project/workspace root (ROOT),
# inclusive, and never above it. The nearest eligible .agents/skills/<name>/
# SKILL.md wins. A present but escaping or unreadable candidate stops the walk
# rather than falling through to a parent, another search scope, or "/".
# PROJECT_SKILL_KIND is missing|unsafe|invalid on failure; PROJECT_SKILL_REASON
# names the skill and the boundary for callers that report it.
PROJECT_SKILL_PATH=""
PROJECT_SKILL_KIND=""
PROJECT_SKILL_REASON=""

project_skill_resolve() { # <skill name>
  local name="$1" real_root real_start dir candidate target link parent real_parent
  local hops=0 rel comp probe comp_target comp_link real_comp comp_hops disp missing
  PROJECT_SKILL_PATH=""
  PROJECT_SKILL_KIND=""
  PROJECT_SKILL_REASON=""

  # A safe single path component. Hooks allow the broader name shape (for
  # example tap2_verify); ticket overrides still narrow it to lowercase
  # hyphenated names in their own contract before calling this resolver.
  if [[ ! "$name" =~ ^[A-Za-z0-9._-]+$ ]] || [[ "$name" == "." || "$name" == ".." ]]; then
    PROJECT_SKILL_KIND="invalid"
    PROJECT_SKILL_REASON="skill name '$name' is not a safe single path component (letters, numbers, dots, hyphens, underscores; not '.' or '..')"
    return 1
  fi
  # The suite roster is authoritative: a project may own a skill that merely
  # starts with sassy-, while a roster member is never a project extension.
  if is_suite_skill "$name"; then
    PROJECT_SKILL_KIND="invalid"
    PROJECT_SKILL_REASON="$(ticket_suite_skill_reason "$name")"
    return 1
  fi

  real_root="$(cd "${ROOT:-}" 2>/dev/null && pwd -P)" || {
    PROJECT_SKILL_KIND="unsafe"
    PROJECT_SKILL_REASON="'$name' has no project root boundary to resolve within"
    return 1
  }
  real_start="$(cd "${START:-$ROOT}" 2>/dev/null && pwd -P)" || {
    PROJECT_SKILL_KIND="unsafe"
    PROJECT_SKILL_REASON="'$name' cannot be resolved because project context '${START:-$ROOT}' is not readable"
    return 1
  }
  case "$real_start/" in
    "$real_root"/*) ;;
    *)
      PROJECT_SKILL_KIND="unsafe"
      PROJECT_SKILL_REASON="'$name' cannot be resolved because project context $real_start is outside project root $real_root"
      return 1 ;;
  esac

  dir="$real_start"
  while :; do
    # Inspect each directory component before probing the leaf. An existing
    # malformed, escaping, looping, or unsearchable component stops the walk;
    # it never silently falls through to a parent ancestor. Only a component
    # that is absent at this level lets the nearest-first walk continue.
    if [[ ! -x "$dir" ]]; then
      PROJECT_SKILL_KIND="unsafe"
      PROJECT_SKILL_REASON="'$name' cannot be searched because $dir is not searchable within project root $real_root (searched from $real_start)"
      return 1
    fi
    rel=""
    missing=0
    for comp in .agents skills "$name"; do
      rel="${rel:+$rel/}$comp"
      probe="$dir/$rel"
      if [[ ! -e "$probe" && ! -L "$probe" ]]; then missing=1; break; fi
      comp_target="$probe"
      comp_hops=0
      while [[ -L "$comp_target" ]]; do
        comp_hops=$((comp_hops + 1))
        disp="$rel"
        [[ "$rel" == ".agents/skills/$name" ]] && disp="$disp/SKILL.md"
        if [[ "$comp_hops" -gt 40 ]]; then
          PROJECT_SKILL_KIND="unsafe"
          PROJECT_SKILL_REASON="'$name' at $disp has a symlink loop or too many links (project root $real_root)"
          return 1
        fi
        comp_link="$(readlink "$comp_target")" || {
          PROJECT_SKILL_KIND="unsafe"
          PROJECT_SKILL_REASON="'$name' at $disp has an unreadable symlink (project root $real_root)"
          return 1
        }
        case "$comp_link" in
          /*) comp_target="$comp_link" ;;
          *) comp_target="$(dirname "$comp_target")/$comp_link" ;;
        esac
      done
      disp="$rel"
      [[ "$rel" == ".agents/skills/$name" ]] && disp="$disp/SKILL.md"
      if [[ ! -L "$probe" && ! -d "$probe" ]]; then
        PROJECT_SKILL_KIND="unsafe"
        PROJECT_SKILL_REASON="'$name' at $disp is not a directory within project root $real_root (searched from $real_start)"
        return 1
      fi
      real_comp="$(cd "$comp_target" 2>/dev/null && pwd -P)" || {
        PROJECT_SKILL_KIND="unsafe"
        PROJECT_SKILL_REASON="'$name' at $disp has no readable directory within project root $real_root (searched from $real_start)"
        return 1
      }
      case "$real_comp/" in
        "$real_root"/*) ;;
        *)
          PROJECT_SKILL_KIND="unsafe"
          PROJECT_SKILL_REASON="'$name' at $disp resolves outside project root $real_root (searched from $real_start)"
          return 1 ;;
      esac
      if [[ ! -d "$real_comp" || ! -x "$real_comp" ]]; then
        PROJECT_SKILL_KIND="unsafe"
        PROJECT_SKILL_REASON="'$name' at $disp is not a readable, searchable directory within project root $real_root (searched from $real_start)"
        return 1
      fi
    done
    if [[ "$missing" -eq 1 ]]; then
      [[ "$dir" == "$real_root" ]] && break
      dir="$(dirname "$dir")"
      continue
    fi
    candidate="$dir/.agents/skills/$name/SKILL.md"
    if [[ -e "$candidate" || -L "$candidate" ]]; then
      parent="$(dirname "$candidate")"
      real_parent="$(cd "$parent" 2>/dev/null && pwd -P)" || {
        PROJECT_SKILL_KIND="unsafe"
        PROJECT_SKILL_REASON="'$name' at .agents/skills/$name/SKILL.md has no readable parent folder within project root $real_root (searched from $real_start)"
        return 1
      }
      target="$real_parent/$(basename "$candidate")"
      while [[ -L "$target" ]]; do
        hops=$((hops + 1))
        if [[ "$hops" -gt 40 ]]; then
          PROJECT_SKILL_KIND="unsafe"
          PROJECT_SKILL_REASON="'$name' at .agents/skills/$name/SKILL.md has a symlink loop or too many links (project root $real_root)"
          return 1
        fi
        link="$(readlink "$target")" || {
          PROJECT_SKILL_KIND="unsafe"
          PROJECT_SKILL_REASON="'$name' at .agents/skills/$name/SKILL.md has an unreadable symlink (project root $real_root)"
          return 1
        }
        case "$link" in
          /*) target="$link" ;;
          *) target="$(dirname "$target")/$link" ;;
        esac
      done
      real_parent="$(cd "$(dirname "$target")" 2>/dev/null && pwd -P)" || {
        PROJECT_SKILL_KIND="unsafe"
        PROJECT_SKILL_REASON="'$name' at .agents/skills/$name/SKILL.md has no readable parent folder within project root $real_root (searched from $real_start)"
        return 1
      }
      target="$real_parent/$(basename "$target")"
      case "$target" in
        "$real_root"/*) ;;
        *)
          PROJECT_SKILL_KIND="unsafe"
          PROJECT_SKILL_REASON="'$name' at .agents/skills/$name/SKILL.md resolves outside project root $real_root (searched from $real_start)"
          return 1 ;;
      esac
      if [[ ! -f "$target" || ! -r "$target" ]]; then
        PROJECT_SKILL_KIND="unsafe"
        PROJECT_SKILL_REASON="'$name' at .agents/skills/$name/SKILL.md is not a readable regular file within project root $real_root (searched from $real_start)"
        return 1
      fi
      PROJECT_SKILL_PATH="$candidate"
      return 0
    fi
    [[ "$dir" == "$real_root" ]] && break
    dir="$(dirname "$dir")"
  done

  PROJECT_SKILL_KIND="missing"
  PROJECT_SKILL_REASON="'$name' not found at .agents/skills/$name/SKILL.md within project root $real_root (searched from $real_start)"
  return 1
}

hook_skill_path() { # $1 hook skill name — nearest in-bound .agents/skills/<name>/SKILL.md
  project_skill_resolve "$1" || return 1
  printf '%s' "$PROJECT_SKILL_PATH"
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
    [[ -e "$child/.git" ]] || continue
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
