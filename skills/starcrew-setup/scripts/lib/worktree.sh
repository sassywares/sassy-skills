# generated_by: starcrew-setup@1.0.0
# lib/worktree.sh — the --worktree-script mode and its value predicate.
# Sourced by detect.sh. Never sets shell options; reads the paths it set.

# Inspect the same executable, containment and links as the runtime.
wt_script_reason() {
  local reason
  if ! reason="$(node "$CALLERS" lifecycle "$START" "$SCOPE" "$1" 2>&1)"; then
    printf '%s' "${reason:-lifecycle target unavailable}; no fallback"
    return 0
  fi
  return 1
}

# Only return a suite-owned dispatcher. It rechecks permission at execution.
mode_worktree_script() {
  case "$WT_SCRIPT" in create|remove) ;; *) echo "expected create or remove" >&2; exit 2 ;; esac
  node "$SCRIPT_DIR/runtime/entry.mjs" "$START" "$WT_SCRIPT" "$SCOPE"
  exit $?
}
