# generated_by: starcrew-setup@1.0.0
# lib/common.sh — topology and config helpers, the suite roster predicate, and
# the functions that resolve the paths the proposal and the check read.
# Sourced by detect.sh. Never sets shell options; ROOT, CONFIG, and START are
# the entry point's to set, and this file only reads them.

config_value() { yflat "git${US}$1"; }
block_value() { yflat "$1${US}$2"; }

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

# Same bounded, roster-checked snapshot resolution as the pre-action trust scan.
project_skill_resolve() {
  if ! PROJECT_SKILL_PATH="$(node "$CALLERS" skill "$START" "$SCOPE" "$1" 2>&1)"; then
    PROJECT_SKILL_REASON="$PROJECT_SKILL_PATH"
    return 1
  fi
}

# The flattened-config reader (lib/yaml.sh) joins paths with a unit
# separator, so a key can never be confused for part of its parent.
US=$'\037'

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
