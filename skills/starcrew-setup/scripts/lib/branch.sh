# generated_by: starcrew-setup@1.0.0
# lib/branch.sh — the --branch mode: resolve commit.branch into the one
# decision the entry skills make before they start.
# Sourced by detect.sh. Never sets shell options; reads the paths it set.

# --- Branch decision -------------------------------------------------------
# Read-only. Resolves commit.branch into the single decision the entry skills
# (starcrew-work, starcrew-debug) make before they start: cut a branch,
# reuse the one checked out, or commit where you stand.
#
# Every base_map VALUE counts as a base branch, not just the remote default.
# tap2's day-to-day base is `staging`, so comparing only against origin/HEAD
# declared staging "not a base" and let phase work commit onto it.
mode_branch() {
  policy="${POLICY_ARG:-infer}"
  case "$policy" in
    infer|current|new) ;;
    *) echo "unknown --policy: $policy (expected infer, current, or new)" >&2; exit 2 ;;
  esac
  node "$CALLERS" branch "$START" "$SCOPE" "$policy" "$HEAD_ARG" "$NAME_ARG"
  exit $?
}
