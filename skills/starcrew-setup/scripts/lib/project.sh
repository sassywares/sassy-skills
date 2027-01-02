# generated_by: starcrew-setup@1.0.0
# lib/project.sh — the read-only execution lookup for one project-owned skill.
# Sourced by detect.sh. Never sets shell options; uses the shared resolver in
# common.sh so checks, configuration validation, and a run agree on the path.

mode_project_skill() { # <name>
  local name="$1"
  if project_skill_resolve "$name"; then
    printf '%s\n' "$PROJECT_SKILL_PATH"
    exit 0
  fi
  printf 'project skill: %s\n' "$PROJECT_SKILL_REASON" >&2
  exit 3
}
