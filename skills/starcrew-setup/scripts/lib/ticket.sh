# generated_by: starcrew-setup@1.0.0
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
  local reason
  if ! reason="$(node "$CALLERS" adapter "$START" "$SCOPE" "$1" 2>&1)"; then
    printf '%s' "${reason:-adapter unavailable}"
  fi
}

# --ticket-op OP — resolve one operation for the run. Prints exactly one line:
#   none                                  no tracker configured; do not offer
#   generic<TAB><tracker>                 use the harness's connected tools
#   skill<TAB><tracker><TAB><name><TAB><args…>
#   script<TAB><tracker><TAB><absolute path>
# Exit 2 for an unknown operation, 3 for a configured override that cannot be
# used. It never writes and never runs the target.
mode_ticket_op() {
  ticket_operation_known "$1" \
    || { echo "unknown ticket operation '$1' — use one of: $(ticket_operations)" >&2; exit 2; }
  node "$CALLERS" ticket "$START" "$SCOPE" "$1"
  exit $?
}
