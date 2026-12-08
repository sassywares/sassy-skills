# generated_by: sassy-setup@0.17.5
# lib/ticket.sh — the optional ticket tracker and its per-operation overrides.
# Sourced by detect.sh. Never sets shell options; reads CONFIG, ROOT, and the
# bootstrap paths it set.
#
# An override is one entry: `skill:<project-skill> [args…]` or
# `script:<relative-path>`. The prefix is not decoration: it decides whether a
# run loads a skill or executes a file, and neither is ever shell-evaluated.
# A configured override is authoritative, so a target that is missing or
# unusable is drift in --check and a stop in --ticket-op — there is no built-in
# to fall back to.

ticket_operations() { printf '%s' "read search create comment upload"; }

# Operation membership has one answer, shared by --check and --ticket-op.
ticket_operation_known() { # <operation>
  case " $(ticket_operations) " in *" $1 "*) return 0 ;; esac
  return 1
}

# The two malformed shapes a flat operations map can take, read from yaml_flat
# on stdin: the map replaced by a scalar, and an override nested below its
# operation. One reader for both callers, so a shape that stops a run is also
# drift the check reports.
ticket_operations_scalar() {
  awk -F'\t' -v p="tickets${US}operations" '$1 == p { found = 1; exit } END { exit !found }'
}
ticket_operations_nested_paths() {
  awk -F'\t' -v us="$US" '{
    n = split($1, a, us)
    if (n > 3 && a[1] == "tickets" && a[2] == "operations") print $1 "\t" $2
  }'
}

# The reason an override entry cannot be used, or empty when it can. One
# predicate for --check and --ticket-op, so the two never disagree.
ticket_override_reason() { # <entry>
  local entry="$1" rest name path target link real_root real_dir
  # The entry is written verbatim into one line of YAML, so anything that would
  # start a comment, break the line, or split the value is unusable — the same
  # rule the config writer applies before it merges a change.
  case "$entry" in
    *'#'*) printf 'entry cannot contain a comment marker (#)'; return 0 ;;
    *$'\t'*) printf 'entry cannot contain a tab'; return 0 ;;
    *$'\n'*|*$'\r'*) printf 'entry cannot contain a line break'; return 0 ;;
  esac
  case "$entry" in
    skill:*)
      rest="${entry#skill:}"
      name="${rest%% *}"
      [[ -n "$name" ]] || { printf 'names no skill after skill:'; return 0; }
      [[ "$name" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]] \
        || { printf "skill name '%s' is not lowercase letters, numbers, and hyphens" "$name"; return 0; }
      is_suite_skill "$name" \
        && { printf "'%s' is one of our skills — an override names a project skill" "$name"; return 0; }
      hook_skill_path "$name" >/dev/null 2>&1 \
        || { printf "project skill '%s' not found at .agents/skills/%s/SKILL.md" "$name" "$name"; return 0; }
      return 0 ;;
    script:*)
      path="${entry#script:}"
      [[ -n "$path" ]] || { printf 'names no path after script:'; return 0; }
      case "$path" in
        *" "*) printf 'script entry is one path with no arguments'; return 0 ;;
        /*|~*|.|./) printf "script path '%s' must be relative to the project" "$path"; return 0 ;;
      esac
      escapes_root "$path" && { printf "script path '%s' walks outside the project" "$path"; return 0; }
      if [[ ! -f "$ROOT/${path#./}" ]]; then
        printf "script '%s' is missing" "${path#./}"; return 0
      fi
      if [[ ! -x "$ROOT/${path#./}" ]]; then
        printf "script '%s' is not executable" "${path#./}"; return 0
      fi
      # A symlink inside the project can still point outside it. Resolve both
      # sides so the check and the resolver judge the file a run would execute.
      real_root="$(cd "$ROOT" && pwd -P)"
      target="$ROOT/${path#./}"
      while [[ -L "$target" ]]; do
        link="$(readlink "$target")"
        case "$link" in
          /*) target="$link" ;;
          *) target="$(dirname "$target")/$link" ;;
        esac
      done
      real_dir="$(cd "$(dirname "$target")" 2>/dev/null && pwd -P)" || {
        printf "script '%s' has no readable parent folder" "${path#./}"; return 0;
      }
      case "$real_dir/" in
        "$real_root"/*) ;;
        *) printf "script '%s' resolves outside the project" "${path#./}"; return 0 ;;
      esac
      return 0 ;;
    "")
      printf 'no override is configured'; return 0 ;;
    *)
      printf "entry '%s' must start with skill: or script:" "$entry"; return 0 ;;
  esac
}

# --ticket-op OP — resolve one operation for the run. Prints exactly one line:
#   none                                  no tracker configured; do not offer
#   generic<TAB><tracker>                 use the harness's connected tools
#   skill<TAB><tracker><TAB><name><TAB><args…>
#   script<TAB><tracker><TAB><absolute path>
# Exit 2 for an unknown operation, 3 for a configured override that cannot be
# used. It never writes and never runs the target.
mode_ticket_op() {
  local op="$1" tracker entry reason name args flat
  ticket_operation_known "$op" \
    || { echo "unknown ticket operation '$op' — use one of: $(ticket_operations)" >&2; exit 2; }
  [[ -f "$CONFIG" ]] || { printf 'none\n'; exit 0; }
  # Shape first: a malformed operations map is a broken config whether or not a
  # tracker is present, and must never be read as "no override" and sent to the
  # connected tools.
  flat="$(yaml_flat "$CONFIG")"
  if printf '%s\n' "$flat" | ticket_operations_scalar; then
    echo "tickets.operations must be a map of per-operation overrides, not a scalar — fix the config; a run never falls back to generic tools" >&2
    exit 3
  fi
  if printf '%s\n' "$flat" | ticket_operations_nested_paths \
       | awk -F'\t' -v us="$US" -v op="$op" '{ n=split($1, a, us); if (a[3] == op) { found = 1; exit } } END { exit !found }'; then
    echo "tickets.operations.$op must be one flat override (skill:<name> [args] or script:<path>), not a nested block — fix the config; a run never falls back to generic tools" >&2
    exit 3
  fi
  tracker="$(block_value tickets tracker || true)"
  [[ -n "$tracker" ]] || { printf 'none\n'; exit 0; }
  entry="$(printf '%s\n' "$flat" | awk -F'\t' -v p="tickets${US}operations${US}${op}" '$1 == p { print $2; exit }')"
  [[ -n "$entry" ]] || { printf 'generic\t%s\n' "$tracker"; exit 0; }
  reason="$(ticket_override_reason "$entry")"
  if [[ -n "$reason" ]]; then
    echo "tickets.operations.$op: $reason — fix the override or remove the key; a run never falls back to generic tools" >&2
    exit 3
  fi
  case "$entry" in
    skill:*)
      args="${entry#skill:}"
      name="${args%% *}"
      args="${args#"$name"}"
      args="${args# }"
      printf 'skill\t%s\t%s\t%s\n' "$tracker" "$name" "$args"
      ;;
    script:*)
      printf 'script\t%s\t%s\n' "$tracker" "$ROOT/${entry#script:}"
      ;;
  esac
  exit 0
}
