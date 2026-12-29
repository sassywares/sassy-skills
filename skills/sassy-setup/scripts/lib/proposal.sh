# generated_by: sassy-setup@0.19.14
# Local declarations only. Never merge a rendered template into user YAML.
emit_proposal() {
  node "$SCRIPT_DIR/runtime/setup.mjs" init "$START" "$SCOPE" "$SINGLE" "$SETTINGS"
}

setup_inputs() {
  local target mode=sync
  target="$(node "$SCRIPT_DIR/runtime/setup.mjs" target "$START" "$SCOPE")" || exit 1
  IFS=$'\t' read -r ROOT SCOPE TOPOLOGY <<< "$target"
  [[ -n "$ROOT" && -n "$SCOPE" ]] || { echo "incomplete setup runtime" >&2; exit 2; }
  CONFIG="$ROOT/.sassywares/config.yaml"
  (( ! CHECK )) || mode=check
  SETUP_FLAT="$(node "$SCRIPT_DIR/runtime/setup.mjs" "$mode" "$ROOT" "$SCOPE")" || exit 1
  if [[ "$SCOPE" == global || "$SCOPE" == defaults ]]; then
    (( ! AGENTS_ONLY )) || { echo "routing requires a workspace or project" >&2; exit 2; }
    NO_AGENTS=1
  fi
  # Structural checks consume a data stream, never shell assignments.
  yaml_flat() { printf '%s\n' "$SETUP_FLAT"; }
  config_value() { yflat "git${US}$1"; }
  block_value() { yflat "$1${US}$2"; }
}
