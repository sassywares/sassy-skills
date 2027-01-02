# generated_by: starcrew-setup@1.0.0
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
  SETUP_FLAT="$(node "$SCRIPT_DIR/runtime/setup.mjs" "$mode" "$ROOT" "$SCOPE" "$START")" || exit 1
  if [[ "$SCOPE" == global || "$SCOPE" == defaults ]]; then
    (( ! AGENTS_ONLY )) || { echo "routing requires a workspace or project" >&2; exit 2; }
    NO_AGENTS=1
  fi
  MIRROR_REMOTE="$(config_value remote)"
  PLANS="$(block_value artifacts plans)"
  SOLUTIONS="$(block_value artifacts solutions)"
  HANDBOOKS="$(block_value artifacts handbooks)"
  SKETCHES="$(block_value artifacts sketches)"
  CONCEPTS="$(block_value artifacts concepts)"
  STRATEGY="$(block_value artifacts strategy)"
}
