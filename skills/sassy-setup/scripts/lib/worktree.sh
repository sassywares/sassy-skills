# generated_by: sassy-setup@0.19.14
# lib/worktree.sh — the --worktree-script mode and its value predicate.
# Sourced by detect.sh. Never sets shell options; reads the paths it set.

# wt_script_reason VALUE — succeeds with the reason when a `worktrees.create|remove`
# value has the wrong shape, fails when it is usable. One path, relative to the
# project, no arguments: the script is the lifecycle, so a command line here would
# define a second place it lives. `--check` and `--worktree-script` share this one
# predicate, so a value cannot pass one mode and fail the other over the same
# question.
wt_script_reason() {
  local v="$1"
  case "$v" in
    *[[:space:]]*) printf 'takes one path, no arguments — move the arguments into the script'; return 0 ;;
    /*|~*)         printf 'is not a path relative to the project root'; return 0 ;;
  esac
  escapes_root "$v" && { printf 'walks outside the project'; return 0; }
  return 1
}

# Only return a suite-owned dispatcher. It rechecks permission at execution.
mode_worktree_script() {
  case "$WT_SCRIPT" in create|remove) ;; *) echo "expected create or remove" >&2; exit 2 ;; esac
  node "$SCRIPT_DIR/runtime/entry.mjs" "$START" "$WT_SCRIPT"
  exit $?
}
