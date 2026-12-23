# generated_by: sassy-setup@0.19.0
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

# --- Worktree script path --------------------------------------------------
# One question, one answer: which absolute path does a run execute for
# `worktrees.create` or `worktrees.remove`? A declared path that is gone is a
# degradation, not an error (D3): warn on stderr naming the key and the missing
# file, then hand back the built-in. Never writes, never creates a directory, and
# answers even when the built-in folder has not been installed yet.
mode_worktree_script() {
  case "$WT_SCRIPT" in
    create|remove|start|stop) ;;
    *) echo "unknown --worktree-script: $WT_SCRIPT (expected create, remove, start, or stop)" >&2; exit 2 ;;
  esac
  if [[ ( "$WT_SCRIPT" == "start" || "$WT_SCRIPT" == "stop" ) && "${TOPOLOGY:-}" != "workspace" ]]; then
    echo "--worktree-script $WT_SCRIPT is workspace-only (this folder is '${TOPOLOGY:-unknown}')" >&2
    exit 2
  fi
  [[ -n "$CONFIG" ]] || { echo "no .sassywares/config.yaml found — run sassy-setup" >&2; exit 1; }
  # The config's folder is the project root, not the .sassywares folder holding
  # the file: declared paths are relative to the project, like every other key.
  # A workspace has its own selective-workspace toolbox beside the workspace
  # helpers; a repo keeps the single-repo toolbox.
  if [[ "${TOPOLOGY:-}" == "workspace" ]]; then
    builtin_label=".sassywares/workspace/worktree/$WT_SCRIPT"
  else
    builtin_label=".sassywares/worktree/$WT_SCRIPT"
  fi
  builtin="$ROOT/$builtin_label"
  declared="$(yflat "worktrees${US}${WT_SCRIPT}" 2>/dev/null || true)"
  if [[ -z "$declared" ]]; then
    printf '%s\n' "$builtin"
    exit 0
  fi
  # A wrong shape is the same degradation as a missing file: warn with the reason
  # `--check` gives, then hand back the built-in.
  if reason="$(wt_script_reason "$declared")"; then
    echo "warning: worktrees.$WT_SCRIPT: '$declared' $reason — using the built-in $builtin_label" >&2
    printf '%s\n' "$builtin"
    exit 0
  fi
  declared_path="$ROOT/${declared#./}"
  if [[ -f "$declared_path" && -x "$declared_path" ]]; then
    # Physical path, so the identity a run inherits never disagrees over /tmp.
    printf '%s\n' "$(cd "$(dirname "$declared_path")" && pwd -P)/$(basename "$declared_path")"
    exit 0
  fi
  echo "warning: worktrees.$WT_SCRIPT names '$declared' but $declared_path is missing or not executable — using the built-in $builtin_label" >&2
  printf '%s\n' "$builtin"
  exit 0
}
