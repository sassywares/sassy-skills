# generated_by: starcrew-setup@1.0.0
# Only approved routing changes can write. Existing declarations and comments
# belong to the user; no proposal text or inherited preferences are merged.
mode_sync() {
  if (( ! AGENTS_ONLY )); then
    if (( ! SINGLE )); then cat "$CONFIG"; fi
    echo "sync: $CONFIG is already current — explicit settings preserved" >&2
  fi
  if [[ -L "$ROOT/AGENTS.md" ]] && (( ! NO_AGENTS )); then
    echo "sync: refusing symlinked AGENTS.md" >&2; exit 1
  fi
  # Only the approved routing block is writable.
  if (( NO_AGENTS )); then
    echo "sync: AGENTS.md untouched (--no-agents)" >&2
  elif (( SINGLE )); then agents_md_sync 0; else agents_md_sync 1; fi
  exit $?
}
