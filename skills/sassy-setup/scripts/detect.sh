#!/usr/bin/env bash
# generated_by: sassy-setup@0.19.14
# Detect project topology and emit a proposed .sassywares/config.yaml.
#
# Detection is read-only. --sync --write, workflow contexts and an explicit
# terminal trust review have separate, disjoint write boundaries.
#
# Usage:
#   detect.sh [--root DIR] [--init] [--scope global|defaults|workspace|project]
#                                    preview one local file; --init --write
#                                    creates only if missing. --settings JSON
#                                    supplies explicit fresh overrides.
#   detect.sh [--root DIR] --validate-config[=KEY]
#                                    validate DIR/.sassywares/config.yaml only;
#                                    optional dotted declared value, JSON output
#                                    (Node.js 18+, no discovery or permissions)
#   detect.sh [--root DIR] --get KEY[,KEY...] | --explain KEY
#                                    read effective values or their sources (JSON)
#                                    [--scope project|workspace] [--request JSON]
#                                    [--session JSON]; Node.js 18+, no grants
#   detect.sh [--root DIR] --context OPERATION [--run-id ID] [--stats]
#                                    compact JSON decisions for a workflow;
#                                    --scope, --session, --request as above;
#                                    --stats prints reuse counters to stderr
#   detect.sh --complete-context ID   remove this disposable workflow
#   detect.sh [--root DIR] --trust-review [--scope project|workspace]
#                                    review effective permissions (Node.js 18+);
#                                    no action; private records only after an
#                                    explicit response on an interactive terminal
#   detect.sh [--root DIR] --check [--head BRANCH] [--goal FOLDER]
#                                    compare config and user tooling with the
#                                    tree; --head and
#                                    --goal scope the hook/base resolution
#   detect.sh [--root DIR] --branch [--head BRANCH] [--policy P]
#                                    resolve the branch decision for this run
#   detect.sh [--root DIR] --worktree-script MODE
#                                    print the absolute path of the create,
#                                    or remove entry point a run executes
#   detect.sh [--root DIR] --ticket-op OPERATION
#                                    resolve one ticket operation: none,
#                                    generic, a project skill, or a script
#   detect.sh [--root DIR] --project-skill NAME
#                                    print the in-bound project skill path a
#                                    run loads: nearest .agents/skills/NAME/
#                                    SKILL.md from this context through the
#                                    config root, inclusive; exit 3 naming the
#                                    failing name and boundary when missing or
#                                    unsafe
#   detect.sh [--root DIR] --sync [--write] [--agents|--no-agents]
#                                    preserve the local config byte for byte;
#                                    sync approved routing with --write
#                                    --agents syncs only the AGENTS.md block,
#                                    --no-agents only the config
#
# --policy takes infer|current|new: the skill-level token. infer (the default)
# defers to commit.branch in the config, and new is the fallback when the config
# is silent. --branch is read-only; it prints the decision, it never cuts.
# --name BRANCH resolves pr-base for the name a run is about to pick, because a
# new name can match a base_map family (release/*) and retarget the PR.
# --goal FOLDER resolves the goal hooks for one goal folder under --check; --head
# BRANCH resolves the base/hooks for one branch under --check or --branch. The
# folder's full name (`<type>-<slug>`) keys hooks.goal, not a branch, and a bare
# slug does not match.
# --worktree-script MODE returns a guarded user entry, never a project script.
# Run it from the intended target. A declared but broken lifecycle blocks use.
# --ticket-op OPERATION resolves the tickets block the same way, but never
# falls back: none means no tracker is configured, generic means the harness's
# connected tools, and a configured skill|script override must be usable or the
# command exits 3 naming the key. It never executes the target.
# --project-skill NAME answers where a project-owned hook or ticket skill loads.
# The walk starts at this context and stops at the config root, inclusive; it
# never searches above that root or the harness's personal skill scopes. Missing,
# invalid, or escaping candidates exit 3 naming the skill and boundary.
# --sync never backfills an inherited key or rewrites an existing file.
# Only project/workspace routing is eligible; --no-agents never writes it.
set -euo pipefail

ROOT_ARG=""
HEAD_ARG=""
GOAL_ARG=""
POLICY_ARG=""
NAME_ARG=""
WT_SCRIPT=""
TICKET_OP=""
PROJECT_SKILL=""
CHECK=0
BRANCH=0
SYNC=0
INIT=0
SETTINGS=""
SINGLE=0
AGENTS_ONLY=0
NO_AGENTS=0
VALIDATE=0
VALIDATE_KEY=""
LEGACY_ARGS=0
QUERY=""
QUERY_KEY=""
SCOPE=""
REQUEST=""
SESSION=""
RUN_ID=""
STATS=""

while (( $# )); do
  case "$1" in
    --root|--root=*|--validate-config|--validate-config=*|--get|--explain|--scope|--request|--session|--trust-review|--context|--run-id|--complete-context|--stats) ;;
    *) LEGACY_ARGS=1 ;;
  esac
  case "$1" in
    --trust-review)
      [[ -z "$QUERY" ]] || { echo "repeated or conflicting runtime option: $1" >&2; exit 2; }
      QUERY=trust-review ;;
    --stats)
      [[ -z "$STATS" ]] || { echo "repeated --stats" >&2; exit 2; }
      STATS=1 ;;
    --get|--explain|--scope|--request|--session|--context|--run-id|--complete-context)
      opt="$1"
      shift
      [[ -n "${1:-}" && "$1" != --* ]] || { echo "missing value after $opt" >&2; exit 2; }
      case "$opt" in
        --run-id) [[ -z "$RUN_ID" ]] && RUN_ID="$1" ;;
        --get|--explain|--context|--complete-context) [[ -z "$QUERY" ]] && { QUERY="${opt#--}"; QUERY_KEY="$1"; } ;;
        --scope)   [[ -z "$SCOPE" ]] && SCOPE="$1" ;;
        --request) [[ -z "$REQUEST" ]] && REQUEST="$1" ;;
        --session) [[ -z "$SESSION" ]] && SESSION="$1" ;;
      esac || { echo "repeated or conflicting runtime option: $opt" >&2; exit 2; } ;;
    --validate-config|--validate-config=*)
      (( ! VALIDATE )) && [[ "$1" != --validate-config= ]] \
        || { echo "use --validate-config once, optionally with =KEY" >&2; exit 2; }
      VALIDATE=1
      if [[ "$1" == *=* ]]; then VALIDATE_KEY="${1#*=}"; fi ;;
    --root)   shift; [[ $# -ge 1 ]] || { echo "missing DIR after --root" >&2; exit 2; }; ROOT_ARG="$1" ;;
    --root=*) ROOT_ARG="${1#*=}" ;;
    --head)   shift; [[ $# -ge 1 ]] || { echo "missing BRANCH after --head" >&2; exit 2; }; HEAD_ARG="$1" ;;
    --head=*) HEAD_ARG="${1#*=}" ;;
    --goal)   shift; [[ $# -ge 1 ]] || { echo "missing FOLDER after --goal" >&2; exit 2; }; GOAL_ARG="$1" ;;
    --goal=*) GOAL_ARG="${1#*=}" ;;
    --policy) shift; [[ $# -ge 1 ]] || { echo "missing POLICY after --policy" >&2; exit 2; }; POLICY_ARG="$1" ;;
    --policy=*) POLICY_ARG="${1#*=}" ;;
    --name)   shift; [[ $# -ge 1 ]] || { echo "missing BRANCH after --name" >&2; exit 2; }; NAME_ARG="$1" ;;
    --name=*) NAME_ARG="${1#*=}" ;;
    --worktree-script)   shift; [[ $# -ge 1 ]] || { echo "missing MODE after --worktree-script" >&2; exit 2; }; WT_SCRIPT="$1" ;;
    --worktree-script=*) WT_SCRIPT="${1#*=}" ;;
    --ticket-op)   shift; [[ $# -ge 1 ]] || { echo "missing OPERATION after --ticket-op" >&2; exit 2; }; TICKET_OP="$1" ;;
    --ticket-op=*) TICKET_OP="${1#*=}" ;;
    --project-skill)   shift; [[ $# -ge 1 ]] || { echo "missing NAME after --project-skill" >&2; exit 2; }; PROJECT_SKILL="$1" ;;
    --project-skill=*) PROJECT_SKILL="${1#*=}" ;;
    --branch) BRANCH=1 ;;
    --check)  CHECK=1 ;;
    --init) INIT=1 ;;
    --settings) shift; [[ -n "${1:-}" && -z "$SETTINGS" ]] || { echo "expected --settings JSON once" >&2; exit 2; }; SETTINGS="$1" ;;
    --sync)   SYNC=1 ;;
    --write)  SINGLE=1 ;;
    --agents)    AGENTS_ONLY=1 ;;
    --no-agents) NO_AGENTS=1 ;;
    -h|--help) sed -n '2,/^set -euo pipefail/p' "${BASH_SOURCE[0]}" | sed '$d' | sed 's|^# \{0,1\}||'; exit 0 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
  shift
done

START="${ROOT_ARG:-$PWD}"
[[ -d "$START" ]] || { echo "not a directory: $START" >&2; exit 2; }
# --branch prints a decision; --check validates a config. One at a time, or the
# second is silently ignored.
(( BRANCH && CHECK )) && { echo "--branch and --check are separate modes; run them one at a time" >&2; exit 2; }
# --sync computes the proposal too, so the default print, --check, and --branch
# would each silently drop it.
(( ! SYNC )) || (( ! CHECK && ! BRANCH )) \
  || { echo "--sync is a mode of its own; run it apart from --check and --branch" >&2; exit 2; }
(( ! INIT )) || { (( ! BRANCH && ! CHECK && ! SYNC && ! VALIDATE )) && [[ -z "$WT_SCRIPT$TICKET_OP$PROJECT_SKILL$QUERY" ]]; } \
  || { echo "--init is a separate mode" >&2; exit 2; }
[[ -z "$SETTINGS" ]] || (( INIT )) || { echo "--settings requires --init" >&2; exit 2; }
(( ! SINGLE || SYNC || INIT )) || { echo "--write requires --sync or --init" >&2; exit 2; }
# --agents and --no-agents name opposite halves of --sync: together they
# contradict, and alone they would print the proposal and drop themselves.
(( ! AGENTS_ONLY || ! NO_AGENTS )) \
  || { echo "--agents and --no-agents are separate scopes; pick one" >&2; exit 2; }
(( ! AGENTS_ONLY && ! NO_AGENTS )) || (( SYNC )) \
  || { echo "--agents and --no-agents are read with --sync; run them together" >&2; exit 2; }
# --goal resolves hooks inside --check. Anywhere else the flag would print the
# proposal and drop itself silently.
(( CHECK )) || [[ -z "$GOAL_ARG" ]] || { echo "--goal is read with --check; run them together" >&2; exit 2; }
# --head is read by --check and by --branch; standalone it would print the
# proposal and drop itself silently.
(( CHECK || BRANCH )) || [[ -z "$HEAD_ARG" ]] || { echo "--head is read with --check or --branch; run them together" >&2; exit 2; }
# --worktree-script prints one path and returns before either mode, so without
# this guard `--check --worktree-script create` would silently skip the check.
[[ -z "$WT_SCRIPT" ]] || (( ! CHECK && ! BRANCH && ! SYNC )) \
  || { echo "--worktree-script is a mode of its own; run it apart from --check, --branch, and --sync" >&2; exit 2; }
# --ticket-op is the same shape: it answers one question and returns.
[[ -z "$TICKET_OP" ]] || { (( ! CHECK && ! BRANCH && ! SYNC )) && [[ -z "$WT_SCRIPT" && -z "$PROJECT_SKILL" ]]; } \
  || { echo "--ticket-op is a mode of its own; run it apart from --check, --branch, --sync, --worktree-script, and --project-skill" >&2; exit 2; }
# --project-skill is the same shape: one read-only path answer and return.
[[ -z "$PROJECT_SKILL" ]] || { (( ! CHECK && ! BRANCH && ! SYNC )) && [[ -z "$WT_SCRIPT" && -z "$TICKET_OP" ]]; } \
  || { echo "--project-skill is a mode of its own; run it apart from --check, --branch, --sync, --worktree-script, and --ticket-op" >&2; exit 2; }
# Absolute, or the walk-up loop below re-reads "." forever.
START="$(cd "$START" && pwd -P)"

SELF="${BASH_SOURCE[0]}"
# The script file is resolved first, so lib/ is found through either a
# skill-directory link or a direct file symlink.
SCRIPT_DIR="$(
  _self="$SELF"
  while [[ -L "$_self" ]]; do
    _dir="$(cd -P "$(dirname "$_self")" && pwd)"
    _self="$(readlink "$_self")"
    [[ "$_self" == /* ]] || _self="$_dir/$_self"
  done
  cd -P "$(dirname "$_self")" && pwd
)"
case "$SCRIPT_DIR" in
  "$HOME"/.agents/skills/sassy-setup/scripts|"$HOME"/.claude/skills/sassy-setup/scripts) ;;
  */.agents/skills/*|*/.claude/skills/*)
    echo "unsupported project suite copy; use the user installation" >&2
    exit 2 ;;
esac
load() {
  local f="$SCRIPT_DIR/lib/$1" fn="$2"
  [[ -r "$f" ]] || { echo "detect.sh: missing module $f — the sassy-setup skill is incomplete; reinstall it" >&2; exit 2; }
  bash -n "$f" 2>/dev/null \
    || { echo "detect.sh: broken module $f — syntax error; the sassy-setup skill is incomplete; reinstall it" >&2; exit 2; }
  # shellcheck source=/dev/null
  . "$f"
  declare -F "$fn" >/dev/null \
    || { echo "detect.sh: incomplete module $f — missing $fn; the sassy-setup skill is incomplete; reinstall it" >&2; exit 2; }
}

# Runtime queries never fall through to legacy discovery or any write mode.
if [[ -n "$QUERY$REQUEST$SESSION$RUN_ID$STATS" ]]; then
  if [[ "$QUERY" == context || "$QUERY" == complete-context ]]; then
    (( ! LEGACY_ARGS && ! VALIDATE )) && { [[ "$QUERY" == context ]] || [[ -z "$SCOPE$REQUEST$SESSION$RUN_ID$STATS" ]]; } \
      || { echo "run workflow queries separately from other modes" >&2; exit 2; }
    load runtime.sh mode_runtime
    mode_runtime "$QUERY" "$START" "$QUERY_KEY" "${SCOPE:-project}" "$REQUEST" "$SESSION" "$RUN_ID" "$STATS"
    exit 0
  fi
  [[ -z "$RUN_ID$STATS" ]] || { echo "--run-id and --stats require --context" >&2; exit 2; }
  if [[ "$QUERY" == trust-review ]]; then
    (( ! LEGACY_ARGS && ! VALIDATE )) && [[ -z "$REQUEST$SESSION" ]] \
      || { echo "--trust-review accepts only --root and --scope" >&2; exit 2; }
    load runtime.sh mode_runtime
    mode_runtime trust-review "$START" "${SCOPE:-project}"
    exit 0
  fi
  (( ! LEGACY_ARGS && ! VALIDATE )) && [[ -n "$QUERY" ]] \
    || { echo "use --get or --explain separately from other modes" >&2; exit 2; }
  load runtime.sh mode_runtime
  mode_runtime "$QUERY" "$START" "$QUERY_KEY" "${SCOPE:-project}" "$REQUEST" "$SESSION"
  exit 0
fi
if [[ -n "$SCOPE" ]] && { (( BRANCH || VALIDATE )) || [[ -n "$PROJECT_SKILL$TICKET_OP$WT_SCRIPT" ]]; }; then
  echo "invalid mode with --scope" >&2; exit 2
fi
# Single-file validation must not probe ancestors, Git or the legacy parser.
if (( VALIDATE )); then
  (( ! LEGACY_ARGS )) || { echo "--validate-config accepts only --root DIR" >&2; exit 2; }
  load runtime.sh mode_runtime
  mode_runtime validate "$START/.sassywares/config.yaml" "$VALIDATE_KEY"
  exit 0
fi

SKILL_DIR="$(cd "$SCRIPT_DIR/.." && pwd -P)"

# The suite roster ships with sassy-setup (assets/roster, one skill name per
# line). Only these names are "ours"; a project skill that merely starts with
# `sassy-` is the project's. Never derived from sibling folders: in project scope
# those are the project's own skills. Empty/missing falls back to the prefix.
SUITE_ROSTER=""
if [[ -s "$SKILL_DIR/assets/roster" ]]; then
  while IFS= read -r _n || [[ -n "$_n" ]]; do
    _n="${_n//[$'\r\t ']/}"
    [[ -n "$_n" ]] && SUITE_ROSTER="${SUITE_ROSTER:+$SUITE_ROSTER,}$_n"
  done < "$SKILL_DIR/assets/roster"
fi
ASSET_SNAPSHOT="$SKILL_DIR/assets/snapshot"
ASSET_WORKSPACE="$SKILL_DIR/assets/workspace"
ASSET_WORKTREE="$SKILL_DIR/assets/worktree"
ASSET_WORKSPACE_WORKTREE="$SKILL_DIR/assets/workspace-worktree"

# Only the remaining legacy ticket, extension and branch modes use this walk.
if (( BRANCH )) || [[ -n "$PROJECT_SKILL$TICKET_OP" ]]; then
CONFIG=""
probe="$START"
while :; do
  if [[ -f "$probe/.sassywares/config.yaml" ]]; then CONFIG="$probe/.sassywares/config.yaml"; break; fi
  [[ "$probe" == "/" ]] && break
  probe="$(dirname "$probe")"
done

# A --check run validates the config against the tree the CONFIG describes, which
# is not the git toplevel when you are standing inside one of its nested repos.
if [[ -n "$CONFIG" ]]; then
  ROOT="${CONFIG%/.sassywares/config.yaml}"
  if git -C "$ROOT" rev-parse --show-toplevel >/dev/null 2>&1; then
    TOPOLOGY="repo"
  else
    TOPOLOGY="workspace"
    shopt -s nullglob
    NESTED_FOUND=0
    for child in "$ROOT"/*/; do
      [[ -e "$child/.git" ]] && { NESTED_FOUND=1; break; }
    done
    shopt -u nullglob
    [[ "$NESTED_FOUND" -eq 1 ]] || TOPOLOGY="none"
  fi
# Topology root: the git toplevel when inside a work tree, else the start dir.
elif TOPLEVEL="$(git -C "$START" rev-parse --show-toplevel 2>/dev/null)"; then
  ROOT="$TOPLEVEL"
  TOPOLOGY="repo"
else
  ROOT="$(cd "$START" && pwd -P)"
  TOPOLOGY="workspace"
  # No nested repos below means there is nothing for a workspace to hold.
  shopt -s nullglob
  NESTED_FOUND=0
  for child in "$ROOT"/*/; do
    if [[ -e "$child/.git" ]]; then NESTED_FOUND=1; break; fi
  done
  shopt -u nullglob
  [[ "$NESTED_FOUND" -eq 1 ]] || TOPOLOGY="none"
fi
fi

# --- Modules ---------------------------------------------------------------
# One file per mode, under lib/. detect.sh owns the shell options, the argument
# parsing, and the bootstrap paths; a lib defines functions and reads those
# paths, never recomputes them, and never sets a shell option.


load common.sh is_suite_skill
load yaml.sh yaml_flat
load worktree.sh mode_worktree_script
load ticket.sh mode_ticket_op
load project.sh mode_project_skill
load agents-md.sh agents_md_sync
load proposal.sh emit_proposal
load check.sh mode_check
load branch.sh mode_branch
load sync.sh mode_sync

# --- Dispatch ---------------------------------------------------------------
# One order, and it is load-bearing: --worktree-script answers and returns
# before any mode, then exactly one of --check, --branch, --sync runs, and the
# proposal is the fall-through default.
if [[ -n "$PROJECT_SKILL" ]]; then mode_project_skill "$PROJECT_SKILL"; fi
if [[ -n "$TICKET_OP" ]]; then mode_ticket_op "$TICKET_OP"; fi

if (( ! BRANCH )); then
  if [[ -n "$WT_SCRIPT" ]]; then mode_worktree_script; fi
  if (( ! CHECK && ! SYNC )); then emit_proposal; exit 0; fi
  setup_inputs
fi
resolve_artifacts
resolve_git_defaults

if (( CHECK )); then mode_check; fi
if (( BRANCH )); then mode_branch; fi
if (( SYNC )); then mode_sync; fi
