# generated_by: sassy-setup@0.19.11
# lib/sync.sh — the --sync mode: merge the config and the AGENTS.md block.
# Sourced by detect.sh. Never sets shell options; reads the paths it set.

# --- Template sync ---------------------------------------------------------
# The one mode that writes. It computes the same proposal the default mode
# prints, merges the current file onto it (see --sync at the top), and either
# prints the result (dry run, the default) or writes it with --write. The file is
# left untouched when the merge is identical, so a second run is a no-op that
# says so.
mode_sync() {
  [[ -n "$CONFIG" ]] || { echo "no .sassywares/config.yaml found — run sassy-setup" >&2; exit 1; }
  # --agents scopes the run to AGENTS.md: the config merge is skipped, not printed.
  if (( ! AGENTS_ONLY )); then
    merged="$(merged_config)"
    current="$(cat "$CONFIG")"
    if [[ "$merged" == "$current" ]]; then
      (( SINGLE )) || printf '%s\n' "$merged"
      echo "sync: $CONFIG is already current" >&2
    else
      before="$(mktemp "${TMPDIR:-/tmp}/sassy-sync-before.XXXXXX")"
      after="$(mktemp "${TMPDIR:-/tmp}/sassy-sync-after.XXXXXX")"
      printf '%s\n' "$current" > "$before"
      printf '%s\n' "$merged" > "$after"
      changed="$(diff -u "$before" "$after" 2>/dev/null | awk '/^\+[^+]|^-[^-]/{n++} END{print n+0}' || true)"
      rm -f "$before" "$after"
      if (( SINGLE )); then
        printf '%s\n' "$merged" > "$CONFIG"
        echo "sync: wrote $CONFIG ($changed line(s) changed)" >&2
      else
        printf '%s\n' "$merged"
        echo "sync: $CONFIG would change ($changed line(s)) — nothing written; rerun with --sync --write" >&2
      fi
    fi
  fi
  # AGENTS.md is the second thing --sync owns. Its block is independent of the
  # config merge, so a run whose config is already current still refreshes it,
  # and an untouched project is a no-op that says so.
  if (( NO_AGENTS )); then
    echo "sync: AGENTS.md untouched (--no-agents)" >&2
  elif (( SINGLE )); then agents_md_sync 0; else agents_md_sync 1; fi
  exit $?
}
