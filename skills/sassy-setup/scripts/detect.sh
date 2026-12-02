#!/usr/bin/env bash
# generated_by: sassy-setup@0.17.0
# Detect project topology and emit a proposed .sassywares/config.yaml.
#
# Read-only. Writes nothing. sassy-setup runs this, asks the few questions the
# detection cannot answer, then writes the file itself.
#
# Usage:
#   detect.sh [--root DIR]            print a proposed config to stdout
#   detect.sh [--head BRANCH]         resolve the base and hooks for one head
#   detect.sh --check [--goal SLUG]   resolve the goal hooks for one goal slug
#   detect.sh --branch [--policy P]   resolve the branch decision for this run
#   detect.sh [--root DIR] --check    compare the existing config, and the
#                                    vendored pin, to reality
#   detect.sh [--root DIR] --worktree-script MODE
#                                    print the absolute path of the create or
#                                    remove script a run executes
#   detect.sh [--root DIR] --sync [--write] [--agents|--no-agents]
#                                    merge the existing config onto the template
#                                    and print it (or write it with --write)
#                                    --agents syncs only the AGENTS.md block,
#                                    --no-agents only the config
#
# --policy takes infer|current|new: the skill-level token. infer (the default)
# defers to commit.branch in the config, and new is the fallback when the config
# is silent. --branch is read-only; it prints the decision, it never cuts.
# --name BRANCH resolves pr-base for the name a run is about to pick, because a
# new name can match a base_map family (release/*) and retarget the PR.
# --goal SLUG resolves the goal hooks for one goal slug, the same way --head does
# for a branch; the slug keys hooks.goal, not a branch.
# --worktree-script MODE asks one question: which path does a run execute? The
# config's worktrees.create|remove when it names an executable file, else the
# built-in .sassywares/worktree/<mode>. A declared path that is gone warns on
# stderr and falls back; an absent key falls back silently. It never writes and
# never creates a directory, so it answers even before setup has installed one.
# --sync is the one mode that writes. It starts from the same proposal the
# default mode prints, then keeps every line the current file declares and
# --check accepts — value and same-line trailing comment, byte for byte — and
# takes every block, key, comment layer, and example the file lacks from the
# proposal. A malformed value is not accepted, so it comes from the proposal,
# exactly as --check judges it. A dry run prints the merged file and writes
# nothing.
# --sync owns two files: the config merge and the AGENTS.md routing block.
# --agents scopes it to the block, --no-agents to the config, so a run that
# declined one of the two diffs can fix the other with the same command. With
# neither flag it does both, exactly as before.
set -euo pipefail

ROOT_ARG=""
HEAD_ARG=""
GOAL_ARG=""
POLICY_ARG=""
NAME_ARG=""
WT_SCRIPT=""
CHECK=0
BRANCH=0
SYNC=0
SINGLE=0
AGENTS_ONLY=0
NO_AGENTS=0

while (( $# )); do
  case "$1" in
    --root)   shift; [[ $# -ge 1 ]] || { echo "missing DIR after --root" >&2; exit 2; }; ROOT_ARG="$1" ;;
    --root=*) ROOT_ARG="${1#*=}" ;;
    --head)   shift; [[ $# -ge 1 ]] || { echo "missing BRANCH after --head" >&2; exit 2; }; HEAD_ARG="$1" ;;
    --head=*) HEAD_ARG="${1#*=}" ;;
    --goal)   shift; [[ $# -ge 1 ]] || { echo "missing SLUG after --goal" >&2; exit 2; }; GOAL_ARG="$1" ;;
    --goal=*) GOAL_ARG="${1#*=}" ;;
    --policy) shift; [[ $# -ge 1 ]] || { echo "missing POLICY after --policy" >&2; exit 2; }; POLICY_ARG="$1" ;;
    --policy=*) POLICY_ARG="${1#*=}" ;;
    --name)   shift; [[ $# -ge 1 ]] || { echo "missing BRANCH after --name" >&2; exit 2; }; NAME_ARG="$1" ;;
    --name=*) NAME_ARG="${1#*=}" ;;
    --worktree-script)   shift; [[ $# -ge 1 ]] || { echo "missing MODE after --worktree-script" >&2; exit 2; }; WT_SCRIPT="$1" ;;
    --worktree-script=*) WT_SCRIPT="${1#*=}" ;;
    --branch) BRANCH=1 ;;
    --check)  CHECK=1 ;;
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
# --write is read by --sync. Alone it would print the proposal and drop itself.
(( ! SINGLE )) || (( SYNC )) \
  || { echo "--write is read with --sync; run them together" >&2; exit 2; }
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
# Absolute, or the walk-up loop below re-reads "." forever.
START="$(cd "$START" && pwd -P)"

SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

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
is_suite_skill() {
  if [[ -n "$SUITE_ROSTER" ]]; then
    case ",$SUITE_ROSTER," in *",$1,"*) return 0 ;; *) return 1 ;; esac
  fi
  [[ "$1" == sassy-* ]]
}
ASSET_SNAPSHOT="$SKILL_DIR/assets/snapshot"
ASSET_WORKSPACE="$SKILL_DIR/assets/workspace"
ASSET_WORKTREE="$SKILL_DIR/assets/worktree"

# The nearest config wins, walking up. Report where it is if one exists.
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
      [[ -d "$child/.git" ]] && { NESTED_FOUND=1; break; }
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
    if [[ -d "$child/.git" ]]; then NESTED_FOUND=1; break; fi
  done
  shopt -u nullglob
  [[ "$NESTED_FOUND" -eq 1 ]] || TOPOLOGY="none"
fi

config_value() {
  local key="$1" file="${2:-$CONFIG}"
  [[ -f "$file" ]] || return 1
  sed -n "s/^[[:space:]]*${key}:[[:space:]]*//p" "$file" \
    | head -n 1 \
    | sed -E 's/[[:space:]]+#.*$//; s/^["'\'']//; s/["'\'']$//' \
    | grep -v '^$' || return 1
}

block_value() { # $1 block name, $2 key — value only, comments stripped
  sed -n "/^$1:/,/^[a-z]/p" "$CONFIG" \
    | sed -n "s/^[[:space:]]\{1,\}$2:[[:space:]]*//p" \
    | head -n 1 \
    | sed -E 's/[[:space:]]+#.*$//; s/[[:space:]]+$//'
}

# Base branch for one repo. Empty output means unknown — never guessed.
hook_skill_path() { # $1 hook skill name — nearest .agents/skills/<name>/SKILL.md
  local name="$1" dir="$ROOT"
  while :; do
    if [[ -f "$dir/.agents/skills/$name/SKILL.md" ]]; then
      printf '%s' "$dir/.agents/skills/$name/SKILL.md"
      return 0
    fi
    [[ "$dir" == "/" ]] && return 1
    dir="$(dirname "$dir")"
  done
}

# --- config readers -------------------------------------------------------
# The file is flattened to `path<TAB>value` with paths joined by unit separators,
# which is enough to read the two nested maps we own (git.base_map, hooks.pr.*).
US=$'\037'

yaml_flat() {
  awk -v us="$(printf '\037')" '
    function ind(s,  m) { m = match(s, /^ */); return m ? RLENGTH : 0 }
    {
      line = $0; sub(/#.*$/, "", line)
      if (line ~ /^[[:space:]]*$/) next
      d = ind(line)
      body = line; sub(/^[[:space:]]*/, "", body); sub(/[[:space:]]+$/, "", body)
      if (body ~ /:$/) {
        key = body; sub(/:$/, "", key); gsub(/"/, "", key)
        while (sp > 0 && sd[sp] >= d) sp--
        sd[++sp] = d; sk[sp] = key
        next
      }
      if (body !~ /:/) next
      key = body; sub(/:.*/, "", key); gsub(/"/, "", key)
      val = body; sub(/^[^:]*:[[:space:]]*/, "", val); gsub(/^"|"$/, "", val)
      path = ""
      for (i = 1; i <= sp; i++) if (sd[i] < d) path = path (path == "" ? "" : us) sk[i]
      print path (path == "" ? "" : us) key "\t" val
    }' "${1:-$CONFIG}"
}

yflat() { yaml_flat "$CONFIG" | awk -F'\t' -v p="$1" '$1 == p { print $2; exit }'; }

# yflat_in FILE PATH — the same reader against another config file.
yflat_in() { yaml_flat "$1" | awk -F'\t' -v p="$2" '$1 == p { print $2; exit }'; }

list_items() {
  printf '%s' "$1" | sed -e 's/^\[//' -e 's/\]$//' | tr ',' '\n' \
    | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//; s/^"//; s/"$//' | grep -v '^$' || true
}

# recipe_lint FILE — structural lint for a dogfood procedure. Prints one message
# per breach; the caller turns each into a drift line. Nothing is executed: a
# check run validates the shape of a procedure, it never runs the product.
recipe_lint() {
  awk '
    function inventory(rest, kind,   n, parts, i, name) {
      n = split(rest, parts, ",")
      for (i = 1; i <= n; i++) {
        name = parts[i]
        sub(/^[[:space:]]+/, "", name)
        sub(/[[:space:]\(].*$/, "", name)
        if (name == "") continue
        if (kind == "unc") unc[++nunc] = name
        else oos[++noos] = name
      }
    }
    BEGIN { pending = 0; sec = ""; sname = ""; prove = 0; step = ""; incomment = 0; nunc = 0; noos = 0 }
    index($0, "<!--") { incomment = 1 }
    incomment {
      if (index($0, "-->")) incomment = 0
      next
    }
    # The two inventories are file level: names of surfaces, not a surface. Inside a
    # section they are a mistake — a section states its own answer with **Prove it:**.
    index($0, "**Uncovered:**") || index($0, "**Out of scope:**") {
      if (sec != "") {
        printf "\"**Uncovered:**\" and \"**Out of scope:**\" are file level only — section \"%s\" states its own answer with **Prove it:** none\n", sname
        next
      }
      line = $0
      if (index($0, "**Uncovered:**")) { sub(/^\*\*Uncovered:\*\*[[:space:]]*/, "", line); inventory(line, "unc") }
      else                            { sub(/^\*\*Out of scope:\*\*[[:space:]]*/, "", line); inventory(line, "oos") }
      next
    }
    index($0, "**Prove it:**") {
      prove = 1
      val = $0; sub(/^.*\*\*Prove it:\*\*[[:space:]]*/, "", val)
      low = tolower(val)
      if (sname != "") pval[sname] = low
      if (low !~ /^none/ && low !~ /^step[[:space:]]+[0-9]/)
        printf "a **Prove it:** line must name a step (`step 3`) or say `none` — got \"%s\"\n", val
      next
    }
    /^## / {
      if (sec != "" && !prove)
        printf "section \"%s\" has no **Prove it:** line — it has no verdict\n", sname
      if (pending)
        printf "step %s-%s has no **Expect** line — an unstated check is a suggestion\n", sname, step
      pending = 0; prove = 0
      sec = $0; sub(/^## +/, "", sec)
      split(sec, parts, /[ \t]+/); sname = parts[1]
      insection[sname] = 1
      next
    }
    /^[0-9]+\. / && index($0, "**Do**") {
      if (pending)
        printf "step %s-%s has no **Expect** line — an unstated check is a suggestion\n", sname, step
      step = $0; sub(/\..*$/, "", step)
      pending = 1; next
    }
    index($0, "**Expect**") { pending = 0; next }
    END {
      if (pending)
        printf "step %s-%s has no **Expect** line — an unstated check is a suggestion\n", sname, step
      if (sec != "" && !prove)
        printf "section \"%s\" has no **Prove it:** line — it has no verdict\n", sname
      if (sec == "")
        printf "has no \"## <section>\" heading — there is nothing to prove\n"
      # The inventory and the sections must agree, or the gap list lies.
      for (i = 1; i <= nunc; i++) {
        n = unc[i]
        if (!(n in insection))
          printf "**Uncovered:** names \"%s\" but there is no \"## %s\" section — an uncovered surface gets a section saying **Prove it:** none\n", n, n
        else if (pval[n] !~ /^none/)
          printf "**Uncovered:** names \"%s\" but its section has a verdict — uncovered means **Prove it:** none\n", n
      }
      for (i = 1; i <= noos; i++) {
        n = oos[i]
        if (n in insection)
          printf "\"%s\" is listed **Out of scope:** but gets a \"## %s\" section — out of scope means no section\n", n, n
      }
    }
  ' "$1"
}

# map_match SECTION HEAD — exact key, then the longest matching family, then "*".
# base_map uses it, and hooks use the same rule, so "which pattern applies" has
# exactly one answer in the whole config.
map_match() {
  local section="$1" head="$2" pat stem best="" bestlen=0 v
  v="$(yflat "git${US}${section}${US}${head}")"
  [[ -n "$v" ]] && { printf '%s' "$v"; return; }
  while IFS= read -r pat; do
    case "$pat" in *"*") ;; *) continue ;; esac
    [[ "$pat" == "*" ]] && continue
    stem="${pat%\*}"
    if [[ "$head" == "$stem"* ]] && (( ${#stem} > bestlen )); then
      best="$pat"; bestlen=${#stem}
    fi
  done < <(yaml_flat "$CONFIG" | awk -F'\t' -v us="$US" -v sec="$section" \
             '{n=split($1,a,us); if (n==3 && a[1]=="git" && a[2]==sec) print a[3]}' | sort -u)
  if [[ -n "$best" ]]; then
    v="$(yflat "git${US}${section}${US}${best}")"
    [[ -n "$v" ]] && { printf '%s' "$v"; return; }
  fi
  yflat "git${US}${section}${US}*"
}

base_for_head() { map_match base_map "$1"; }

# hook_patterns [KIND] — the keys declared under hooks.<kind> (pr by default): a
# head branch, or a goal slug for hooks.goal.
hook_patterns() {
  yaml_flat | awk -F'\t' -v us="$US" -v k="${1:-pr}" '{n=split($1,a,us); if (n==4 && a[1]=="hooks" && a[2]==k) print a[3]}' | sort -u
}

# hook_points KIND — the single source of point names; empty for an unknown kind.
hook_points() {
  case "$1" in
    pr) printf '%s' "before_create after_create before_merge after_merge" ;;
    push) printf '%s' "after_push" ;;
    goal) printf '%s' "before_slice after_close" ;;
  esac
}

# hooks_declared KIND — succeeds when hooks.<kind> names at least one skill.
hooks_declared() {
  local kind="$1" pat point
  while IFS= read -r pat; do
    for point in $(hook_points "$kind"); do
      [[ -n "$(list_items "$(yflat "hooks${US}${kind}${US}${pat}${US}${point}")")" ]] && return 0
    done
  done < <(hook_patterns "$kind")
  return 1
}

# hooks_for_head_point HEAD POINT [KIND] — exact head, then the longest matching
# family, then "*". A pattern that declares no entry for this point inherits.
hooks_for_head_point() {
  local head="$1" point="$2" kind="${3:-pr}" pat stem best="" bestlen=0 v
  v="$(yflat "hooks${US}${kind}${US}${head}${US}${point}")"
  [[ -n "$v" ]] && { printf '%s' "$v"; return; }
  while IFS= read -r pat; do
    case "$pat" in *"*") ;; *) continue ;; esac
    [[ "$pat" == "*" ]] && continue
    stem="${pat%\*}"
    if [[ "$head" == "$stem"* ]] && (( ${#stem} > bestlen )); then
      best="$pat"; bestlen=${#stem}
    fi
  done < <(hook_patterns "$kind")
  if [[ -n "$best" ]]; then
    v="$(yflat "hooks${US}${kind}${US}${best}${US}${point}")"
    [[ -n "$v" ]] && { printf '%s' "$v"; return; }
  fi
  printf '%s' "$(yflat "hooks${US}${kind}${US}*${US}${point}")"
}

detect_base() {
  local dir="$1" b
  b="$(git -C "$dir" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||' || true)"
  if [[ -n "$b" ]]; then printf '%s' "$b"; return 0; fi
  if command -v gh >/dev/null 2>&1; then
    b="$(cd "$dir" && gh repo view --json defaultBranchRef -q .defaultBranchRef.name 2>/dev/null || true)"
    if [[ -n "$b" ]]; then printf '%s' "$b"; return 0; fi
  fi
  return 0
}

remote_name() {
  local dir="$1" remotes
  remotes="$(git -C "$dir" remote 2>/dev/null)"
  if printf '%s\n' "$remotes" | grep -qx origin; then printf 'origin'; return 0; fi
  printf '%s\n' "$remotes" | head -n 1
}

nested_repos() {
  shopt -s nullglob
  local child
  for child in "$ROOT"/*/; do
    [[ -d "$child/.git" ]] || continue
    printf '%s\n' "$(basename "$child")"
  done
  shopt -u nullglob
}

path_exists() { [[ -e "$ROOT/$1" ]]; }

# A configured path that leaves the project is a document written somewhere the
# project does not own, so it fails closed rather than being created.
escapes_root() {
  local p="${1#./}"
  case "$p" in
    ..|../*|*/..|*/../*|*"/../"*) return 0 ;;
  esac
  return 1
}

pick_artifact() {
  local candidate="$1" fallback="$2"
  if path_exists "$candidate"; then printf '%s' "$candidate"; else printf '%s' "$fallback"; fi
}

# The glossary moved under docs/. Prefer the new home, and fall back to a legacy
# root file only when that file already exists — an existing config is never
# migrated, and a project with neither file gets the new default.
pick_concepts() {
  pick_artifact docs/concepts.md "$(pick_artifact CONCEPTS.md docs/concepts.md)"
}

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
if [[ -n "$WT_SCRIPT" ]]; then
  case "$WT_SCRIPT" in
    create|remove) ;;
    *) echo "unknown --worktree-script: $WT_SCRIPT (expected create or remove)" >&2; exit 2 ;;
  esac
  [[ -n "$CONFIG" ]] || { echo "no .sassywares/config.yaml found — run sassy-setup" >&2; exit 1; }
  # The config's folder is the project root, not the .sassywares folder holding
  # the file: declared paths are relative to the project, like every other key.
  builtin="$ROOT/.sassywares/worktree/$WT_SCRIPT"
  declared="$(yflat "worktrees${US}${WT_SCRIPT}" 2>/dev/null || true)"
  if [[ -z "$declared" ]]; then
    printf '%s\n' "$builtin"
    exit 0
  fi
  # A wrong shape is the same degradation as a missing file: warn with the reason
  # `--check` gives, then hand back the built-in.
  if reason="$(wt_script_reason "$declared")"; then
    echo "warning: worktrees.$WT_SCRIPT: '$declared' $reason — using the built-in .sassywares/worktree/$WT_SCRIPT" >&2
    printf '%s\n' "$builtin"
    exit 0
  fi
  declared_path="$ROOT/${declared#./}"
  if [[ -f "$declared_path" && -x "$declared_path" ]]; then
    # Physical path, so the identity a run inherits never disagrees over /tmp.
    printf '%s\n' "$(cd "$(dirname "$declared_path")" && pwd -P)/$(basename "$declared_path")"
    exit 0
  fi
  echo "warning: worktrees.$WT_SCRIPT names '$declared' but $declared_path is missing or not executable — using the built-in .sassywares/worktree/$WT_SCRIPT" >&2
  printf '%s\n' "$builtin"
  exit 0
fi

PLANS="$(pick_artifact docs/plans docs/plans)"
SOLUTIONS="$(pick_artifact docs/solutions docs/solutions)"
HANDBOOKS="$(pick_artifact docs/handbooks docs/handbooks)"
CONCEPTS="$(pick_concepts)"
STRATEGY="$(pick_artifact docs/strategy.md docs/strategy.md)"

# --- AGENTS.md routing block ----------------------------------------------
# One shipped file, assets/agents-md.md, used two ways: the whole file when the
# project has none, and the marked block appended to an existing one. The
# version lives in the markers, so a later shipped version can replace an older
# block by exact marker match. Placeholders are rendered from the resolved
# artifacts.* paths, never hardcoded here.
AGENTS_ASSET="$SKILL_DIR/assets/agents-md.md"
# The marker grammar in one place, valid as grep ERE, sed BRE, and awk ERE.
AGENTS_OPEN_RE='^<!-- sassywares:skills v[0-9][0-9]* -->$'
AGENTS_CLOSE_RE='^<!-- /sassywares:skills v[0-9][0-9]* -->$'

agents_md_open_no() { grep -n -E "$AGENTS_OPEN_RE" "$1" 2>/dev/null | head -n 1 | cut -d: -f1; }
agents_md_close_no() { grep -n -E "$AGENTS_CLOSE_RE" "$1" 2>/dev/null | head -n 1 | cut -d: -f1; }
agents_md_version() { sed -n 's/^<!-- sassywares:skills v\([0-9][0-9]*\) -->$/\1/p' "$1" 2>/dev/null | head -n 1; }
agents_md_shipped_version() { agents_md_version "$AGENTS_ASSET"; }
agents_md_close_version() { sed -n 's/^<!-- \/sassywares:skills v\([0-9][0-9]*\) -->$/\1/p' "$1" 2>/dev/null | head -n 1; }

# agents_md_artifact KEY DEFAULT — the configured path, else the default this
# detector already resolved. Relative to the project root, like every artifact.
agents_md_artifact() {
  local v
  v="$(block_value artifacts "$1" 2>/dev/null || true)"
  [[ -n "$v" ]] || v="$2"
  printf '%s' "${v#./}"
}

# The shipped block, rendered, on stdout.
agents_md_render() {
  local strategy concepts plans solutions handbooks
  strategy="$(agents_md_artifact strategy "$STRATEGY")"
  concepts="$(agents_md_artifact concepts "$CONCEPTS")"
  plans="$(agents_md_artifact plans "$PLANS")"
  solutions="$(agents_md_artifact solutions "$SOLUTIONS")"
  handbooks="$(agents_md_artifact handbooks "$HANDBOOKS")"
  # Values go through the environment, not -v: awk's -v interprets escape
  # sequences, so a configured path with a backslash would lose it.
  SASSY_AGENTS_STRATEGY="$strategy" SASSY_AGENTS_CONCEPTS="$concepts" \
  SASSY_AGENTS_PLANS="$plans" SASSY_AGENTS_SOLUTIONS="$solutions" \
  SASSY_AGENTS_HANDBOOKS="$handbooks" \
  awk -v openre="$AGENTS_OPEN_RE" -v closere="$AGENTS_CLOSE_RE" '
    # Splice a value literally: no regex replacement, so an & or a backslash in
    # a configured path survives. Scanning resumes past the inserted value, so a
    # value that itself contains the placeholder cannot loop.
    function put(line, ph, val,  i, from) {
      from = 1
      while ((i = index(substr(line, from), ph)) > 0) {
        i = from + i - 1
        line = substr(line, 1, i-1) val substr(line, i+length(ph))
        from = i + length(val)
      }
      return line
    }
    BEGIN {
      strategy = ENVIRON["SASSY_AGENTS_STRATEGY"]
      concepts = ENVIRON["SASSY_AGENTS_CONCEPTS"]
      plans = ENVIRON["SASSY_AGENTS_PLANS"]
      solutions = ENVIRON["SASSY_AGENTS_SOLUTIONS"]
      handbooks = ENVIRON["SASSY_AGENTS_HANDBOOKS"]
    }
    $0 ~ openre { f = 1 }
    f {
      line = $0
      line = put(line, "{{artifacts.strategy}}", strategy)
      line = put(line, "{{artifacts.concepts}}", concepts)
      line = put(line, "{{artifacts.plans}}", plans)
      line = put(line, "{{artifacts.solutions}}", solutions)
      line = put(line, "{{artifacts.handbooks}}", handbooks)
      print line
    }
    f && $0 ~ closere { exit }' "$AGENTS_ASSET"
}

# agents_md_block FILE — the block exactly as it sits in FILE, on stdout.
agents_md_block() {
  awk -v openre="$AGENTS_OPEN_RE" -v closere="$AGENTS_CLOSE_RE" '
       $0 ~ openre { f = 1 }
       f { print }
       f && $0 ~ closere { exit }' "$1"
}

# agents_md_plan — what --sync --write would do to AGENTS.md:
# create | append | replace | current | newer | unterminated | mismatch | unreadable
agents_md_plan() {
  local target="$ROOT/AGENTS.md" open_no close_no v cv shipped
  shipped="$(agents_md_shipped_version)"
  [[ -n "$shipped" ]] || { printf 'unreadable'; return; }
  [[ -f "$target" ]] || { printf 'create'; return; }
  open_no="$(agents_md_open_no "$target")"
  [[ -n "$open_no" ]] || { printf 'append'; return; }
  close_no="$(agents_md_close_no "$target")"
  if [[ -z "$close_no" ]] || (( close_no < open_no )); then printf 'unterminated'; return; fi
  v="$(agents_md_version "$target")"
  cv="$(agents_md_close_version "$target")"
  [[ -n "$v" && "$v" == "$cv" ]] || { printf 'mismatch'; return; }
  if (( 10#$v < 10#$shipped )); then printf 'replace'; return; fi
  if (( 10#$v > 10#$shipped )); then printf 'newer'; return; fi
  if diff -q <(agents_md_block "$target") <(agents_md_render) >/dev/null 2>&1; then
    printf 'current'
  else
    printf 'replace'
  fi
}

# agents_md_write ACTION RENDERED — the block is the only region touched. The
# file is replaced through a temp in the project root, so a failure never leaves
# a half-written AGENTS.md.
agents_md_write() {
  local action="$1" rendered="$2" target="$ROOT/AGENTS.md" tmp mode rendered_file
  case "$target" in "$ROOT"/*) ;; *) echo "sync: refusing to write outside the project root: $target" >&2; return 1 ;; esac
  tmp="$(mktemp "$ROOT/.AGENTS.md.XXXXXX")" || return 1
  case "$action" in
    create)
      printf '%s\n' "$rendered" > "$tmp"
      ;;
    append)
      cat "$target" > "$tmp"
      # Every byte the file already carried is kept; only a separator is added.
      if [[ -n "$(tail -c 1 "$target")" ]]; then printf '\n' >> "$tmp"; fi
      printf '\n%s\n' "$rendered" >> "$tmp"
      ;;
    replace)
      # The rendered block is passed as a file, not -v: awk's -v would try to
      # interpret the block's newlines and backslashes as escapes.
      rendered_file="$(mktemp "${TMPDIR:-/tmp}/sassy-agents-block.XXXXXX")" || { rm -f "$tmp"; return 1; }
      printf '%s\n' "$rendered" > "$rendered_file"
      if ! awk -v openre="$AGENTS_OPEN_RE" -v closere="$AGENTS_CLOSE_RE" -v replf="$rendered_file" '
        FILENAME == replf { a[++n] = $0; next }
        $0 ~ openre { for (i = 1; i <= n; i++) print a[i]; skip = 1; next }
        skip && $0 ~ closere { skip = 0; next }
        !skip { print }
      ' "$rendered_file" "$target" > "$tmp"; then
        rm -f "$tmp" "$rendered_file"; return 1
      fi
      rm -f "$rendered_file"
      ;;
    *) rm -f "$tmp"; return 1 ;;
  esac
  if [[ -f "$target" ]]; then
    mode="$(stat -f '%Lp' "$target" 2>/dev/null || stat -c '%a' "$target" 2>/dev/null || true)"
    [[ -z "$mode" ]] || chmod "$mode" "$tmp" 2>/dev/null || true
  fi
  mv "$tmp" "$target"
}

# agents_md_sync DRY — create, append, or replace the block; a second run is a
# no-op that says so. DRY 1 only reports what a write would do.
agents_md_sync() {
  local dry="$1" action shipped v
  action="$(agents_md_plan)"
  shipped="$(agents_md_shipped_version)"
  case "$action" in
    create|append|replace)
      if (( dry )); then
        case "$action" in
          create)  echo "sync: AGENTS.md would be created with routing block v${shipped} — nothing written; rerun with --sync --write" >&2 ;;
          append)  echo "sync: AGENTS.md would get routing block v${shipped} appended — nothing written; rerun with --sync --write" >&2 ;;
          replace) echo "sync: AGENTS.md routing block would be replaced with v${shipped} — nothing written; rerun with --sync --write" >&2 ;;
        esac
        return 0
      fi
      agents_md_write "$action" "$(agents_md_render)" || { echo "sync: could not write AGENTS.md" >&2; return 1; }
      case "$action" in
        create)  echo "sync: wrote AGENTS.md (routing block v${shipped} created)" >&2 ;;
        append)  echo "sync: wrote AGENTS.md (routing block v${shipped} appended)" >&2 ;;
        replace) echo "sync: wrote AGENTS.md (routing block replaced with v${shipped})" >&2 ;;
      esac
      ;;
    current)
      echo "sync: AGENTS.md is already current" >&2
      ;;
    newer)
      v="$(agents_md_version "$ROOT/AGENTS.md")"
      echo "sync: AGENTS.md routing block is v${v}, newer than this skill ships (v${shipped}) — left alone" >&2
      ;;
    unterminated)
      echo "sync: AGENTS.md has an opening sassywares:skills marker with no matching closing marker — fix it by hand, nothing written" >&2
      ;;
    mismatch)
      echo "sync: AGENTS.md routing block markers disagree on the version — fix it by hand, nothing written" >&2
      ;;
    *)
      echo "sync: no routing-block asset found — AGENTS.md untouched" >&2
      ;;
  esac
  return 0
}

MIRROR_REMOTE=""
MIRROR_BRANCH="main"
REPO_NAME=""
DEFAULT_BRANCH=""

case "$TOPOLOGY" in
  repo)
    REPO_NAME="$(remote_name "$ROOT")"
    REPO_NAME="${REPO_NAME:-origin}"
    # A check or sync run reads the base from the config; probing costs a
    # network call. A sync keeps the file's base when it has a valid one and
    # leaves the placeholder when it does not, for a human to confirm.
    (( CHECK || SYNC )) || DEFAULT_BRANCH="$(detect_base "$ROOT")"
    ;;
  workspace)
    MIRROR_REMOTE="$(config_value remote 2>/dev/null || true)"
    MIRROR_BRANCH="$(config_value mirror_branch 2>/dev/null || true)"
    MIRROR_BRANCH="${MIRROR_BRANCH:-main}"
    ;;
esac

# --- Template merge -------------------------------------------------------
# --sync starts from the proposal the default mode prints (emit_proposal) and
# merges the existing file onto it: a leaf the file declares and this check
# accepts keeps its line — value and same-line trailing comment — exactly as
# written, and every block, key, comment layer, and example the file lacks comes
# from the proposal. A value --check reports as drift is not accepted, so it is
# replaced by the proposal's, the same judgement --check makes.
#
# "Value --check accepts" is one predicate, leaf_ok, over the schema in
# references/config.md. It deliberately validates only the value, never its
# context: a `worktrees.enabled: true` with no tooling installed is a valid value
# in a wrong state, so the sync keeps it and the check keeps reporting it.
leaf_ok() { # PATH VALUE — PATH joined with US, value comment- and quote-stripped
  local path="$1" v="$2" key kind rest pat point entry name
  key="${path//$US/.}"
  case "$key" in
    artifacts.plans|artifacts.solutions|artifacts.handbooks|artifacts.concepts|artifacts.strategy)
      case "$v" in ""|/*|~*|.|./) return 1 ;; esac
      escapes_root "$v" && return 1
      case "$key" in
        artifacts.concepts|artifacts.strategy) [[ "$v" == */ ]] && return 1 ;;
      esac
      return 0 ;;
    knowledge.read)
      case "$v" in \[*\]) ;; *) return 1 ;; esac
      while IFS= read -r entry; do
        [[ -n "$entry" ]] || continue
        case "$entry" in /*|~*) return 1 ;; esac
        escapes_root "$entry" && return 1
      done < <(list_items "$v")
      return 0 ;;
    knowledge.write|pr.babysit|pr.merge|pr.delete_branch|dogfood.enabled|worktrees.enabled)
      [[ "$v" == "true" || "$v" == "false" ]] ;;
    git.repo)
      if [[ "$TOPOLOGY" == "repo" ]]; then
        case "$v" in ""|workspace|none) return 1 ;; esac
        git -C "$ROOT" remote 2>/dev/null | grep -qx "$v"
      else
        [[ "$v" == "workspace" || "$v" == "none" ]]
      fi ;;
    git.remote|git.mirror_branch)
      [[ "$TOPOLOGY" != "repo" && -n "$v" ]] ;;
    git.base_map.*)
      pat="${key#git.base_map.}"
      case "$pat" in
        *"*") [[ "$pat" == "*" || ( -n "${pat%\*}" && "${pat%\*}" != *"*" ) ]] || return 1 ;;
      esac
      return 0 ;;
    repos.*)
      [[ "$TOPOLOGY" != "repo" ]] ;;
    commit.branch)
      [[ "$v" == "current" || "$v" == "new" ]] ;;
    dogfood.timeout)
      [[ "$v" =~ ^[1-9][0-9]*$ ]] ;;
    dogfood.recipe|dogfood.reports)
      case "$v" in ""|/*|~*|.|./) return 1 ;; esac
      escapes_root "$v" && return 1
      return 0 ;;
    worktrees.dir)
      [[ -n "$v" ]] ;;
    worktrees.create|worktrees.remove)
      ! wt_script_reason "$v" >/dev/null ;;
    hooks.*)
      kind="${key#hooks.}"; kind="${kind%%.*}"
      case "$kind" in pr|push|goal) ;; *) return 1 ;; esac
      rest="${key#hooks.}"; rest="${rest#*.}"
      point="${rest##*.}"
      pat="${rest%.*}"
      case " $(hook_points "$kind") " in *" $point "*) ;; *) return 1 ;; esac
      case "$pat" in
        *"*") [[ "$pat" == "*" || ( -n "${pat%\*}" && "${pat%\*}" != *"*" ) ]] || return 1 ;;
      esac
      while IFS= read -r entry; do
        [[ -n "$entry" ]] || continue
        name="${entry%% *}"
        is_suite_skill "$name" && return 1
        hook_skill_path "$name" >/dev/null 2>&1 || return 1
      done < <(list_items "$v")
      return 0 ;;
    *)
      return 1 ;;
  esac
}

# One parser, two readers: the flat path stack is the same shape yaml_flat
# builds, so a line can be matched to the current file and to the proposal.
LEAF_AWK='function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
function ind(s,   m) { m = match(s, /^ */); return m ? RLENGTH : 0 }
{
  raw = $0
  body0 = trim(raw)
  if (body0 == "" || substr(body0, 1, 1) == "#") next
  line = raw; sub(/#.*$/, "", line)
  d = ind(line); body = trim(line)
  if (body ~ /:$/) {
    k = body; sub(/:$/, "", k); gsub(/"/, "", k)
    while (sp > 0 && sd[sp] >= d) sp--
    sd[++sp] = d; sk[sp] = k
    next
  }
  k = body; sub(/:.*/, "", k); gsub(/"/, "", k)
  while (sp > 0 && sd[sp] >= d) sp--
  p = ""
  for (i = 1; i <= sp; i++) p = p (p == "" ? "" : us) sk[i]
  print p (p == "" ? "" : us) k "\t" raw
}'

# The merge. Records are `kind <TAB> depth <TAB> path <TAB> raw`; a commented
# example is a record too, with the depth its `#` markers would have if removed
# (the hash characters themselves add no depth, the spaces after them do), so
# `# push:` under `hooks:` is known to be the posited `hooks.push` block. When the
# file declares a valid leaf under such an example, the example is replaced by
# the file's own active block, verbatim — the one case where a commented example
# in the proposal is not an example for this project.
MERGE_AWK='function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
function ind(s,   m) { m = match(s, /^ */); return m ? RLENGTH : 0 }
function joinall(   p, i) { p = ""; for (i = 1; i <= sp; i++) p = p (p == "" ? "" : us) sk[i]; return p }
function dopop(d) { while (sp > 0 && sd[sp] >= d) sp-- }
function outf(r,   p) { o++; oraw[o] = r; okind[o] = ""; opath[o] = p }
function outfk(r, d, p) { o++; oraw[o] = r; okind[o] = "key"; odepth[o] = d; opath[o] = p }
function outfl(r, d, p) { o++; oraw[o] = r; okind[o] = "leaf"; odepth[o] = d; opath[o] = p }
function under_accepted(P,   a) {
  for (a = 1; a <= na; a++) if (index(aorder[a], P us) == 1) return 1
  return 0
}
function emit_acc(P, d) { o++; oraw[o] = acc[P]; okind[o] = "leaf"; odepth[o] = d; opath[o] = P; emitted[P] = 1 }
function emit_block(P,   i, j, e, a) {
  b0 = 0
  for (i = 1; i <= cn; i++) if (ckind[i] == "key" && cpath[i] == P) { b0 = i; break }
  if (b0 == 0) { warn[++nw] = P; return }
  e = b0
  for (j = b0 + 1; j <= cn; j++) {
    if (ckind[j] == "blank") continue
    if (cdepth[j] > cdepth[b0]) { e = j; continue }
    break
  }
  for (j = b0; j <= e; j++) {
    if (ckind[j] == "key") outfk(crawl[j], cdepth[j], cpath[j])
    else if (ckind[j] == "leaf") outfl(crawl[j], cdepth[j], cpath[j])
    else outf(crawl[j])
  }
  for (a = 1; a <= na; a++) if (index(aorder[a], P us) == 1) emitted[aorder[a]] = 1
  emitted[P] = 1
}
BEGIN { cn = 0; pn = 0; na = 0; sp = 0; o = 0; nw = 0 }
FILENAME == accf {
  if ($2 != "") { acc[$1] = $2; aorder[++na] = $1 }
  next
}
FILENAME == curf {
  raw = $0
  body0 = trim(raw)
  if (body0 == "") { ckind[++cn] = "blank"; crawl[cn] = raw; next }
  if (substr(body0, 1, 1) == "#") { ckind[++cn] = "comment"; crawl[cn] = raw; next }
  line = raw; sub(/#.*$/, "", line)
  d = ind(line); body = trim(line)
  if (body ~ /:$/) {
    k = body; sub(/:$/, "", k); gsub(/"/, "", k)
    dopop(d); sd[++sp] = d; sk[sp] = k
    ckind[++cn] = "key"; cdepth[cn] = d; cpath[cn] = joinall(); crawl[cn] = raw
  } else {
    k = body; sub(/:.*/, "", k); gsub(/"/, "", k)
    dopop(d); p = joinall()
    ckind[++cn] = "leaf"; cdepth[cn] = d; cpath[cn] = p (p == "" ? "" : us) k; crawl[cn] = raw
  }
  next
}
FILENAME == propf {
  raw = $0
  body0 = trim(raw)
  if (body0 == "") { pkind[++pn] = "blank"; pdepth[pn] = 0; ppath[pn] = ""; praw[pn] = raw; next }
  if (substr(body0, 1, 1) == "#") {
    rest = body0
    while (substr(rest, 1, 1) == "#") rest = substr(rest, 2)
    m = match(rest, /^ */); spc = m ? RLENGTH : 0
    rest = substr(rest, spc + 1)
    # A commented example sits at its `#` column, and its content starts two
    # columns later ("# "); the spaces after the marker encode the depth of a
    # child, so subtracting the marker leaves the line the example stands for.
    ed = ind(raw) + (spc > 0 ? spc - 1 : 0)
    if (rest ~ /^[^ \t:]+:/) {
      k = rest; sub(/:.*/, "", k); gsub(/"/, "", k)
      v = rest; sub(/^[^:]*:/, "", v); sub(/#.*/, "", v); v = trim(v)
      dopop(ed)
      if (v == "") {
        sd[++sp] = ed; sk[sp] = k
        pkind[++pn] = "example_key"; pdepth[pn] = ed; ppath[pn] = joinall(); praw[pn] = raw
      } else {
        p = joinall()
        pkind[++pn] = "example_leaf"; pdepth[pn] = ed
        ppath[pn] = p (p == "" ? "" : us) k; praw[pn] = raw
      }
    } else {
      pkind[++pn] = "comment"; pdepth[pn] = 0; ppath[pn] = ""; praw[pn] = raw
    }
    next
  }
  line = raw; sub(/#.*$/, "", line)
  d = ind(line); body = trim(line)
  if (body ~ /:$/) {
    k = body; sub(/:$/, "", k); gsub(/"/, "", k)
    dopop(d); sd[++sp] = d; sk[sp] = k
    pkind[++pn] = "key"; pdepth[pn] = d; ppath[pn] = joinall(); praw[pn] = raw
  } else {
    k = body; sub(/:.*/, "", k); gsub(/"/, "", k)
    dopop(d); p = joinall()
    pkind[++pn] = "leaf"; pdepth[pn] = d
    ppath[pn] = p (p == "" ? "" : us) k; praw[pn] = raw
  }
  next
}
END {
  i = 1
  while (i <= pn) {
    if (pkind[i] == "blank" || pkind[i] == "comment") { outf(praw[i]); i++; continue }
    if (pkind[i] == "example_key") {
      j = i + 1
      while (j <= pn && (pkind[j] == "example_key" || pkind[j] == "example_leaf") && pdepth[j] > pdepth[i]) j++
      if (under_accepted(ppath[i])) {
        emit_block(ppath[i])
      } else {
        for (m = i; m < j; m++) outf(praw[m])
      }
      i = j; continue
    }
    if (pkind[i] == "example_leaf") {
      if (ppath[i] in acc) emit_acc(ppath[i], pdepth[i]); else outf(praw[i])
      i++; continue
    }
    if (pkind[i] == "leaf") {
      if (ppath[i] in acc) emit_acc(ppath[i], pdepth[i]); else outfl(praw[i], pdepth[i], ppath[i])
      i++; continue
    }
    outfk(praw[i], pdepth[i], ppath[i])
    i++
  }
  # An accepted leaf the proposal has no slot for — an extra base_map rung, a
  # hand-written head — is inserted under its own block, after the last line
  # of that block. Dropping it would be the one thing the sync must never do:
  # change a value the check accepts.
  for (a = 1; a <= na; a++) {
    P = aorder[a]
    if (P in emitted) continue
    par = P; sub(us "[^" us "]*$", "", par)
    if (par == P) { warn[++nw] = P; continue }
    b0 = 0; bd = -1
    for (m = 1; m <= o; m++) if (okind[m] == "key" && opath[m] == par) { b0 = m; bd = odepth[m] }
    if (b0 == 0) { warn[++nw] = P; continue }
    last = b0
    for (m = b0 + 1; m <= o; m++) {
      if (okind[m] == "blank") continue
      if (odepth[m] <= bd) break
      last = m
    }
    insn[last]++
    insraw[last, insn[last]] = acc[P]
  }
  for (m = 1; m <= o; m++) {
    print oraw[m]
    for (q = 1; q <= insn[m]; q++) print insraw[m, q]
  }
  for (m = 1; m <= nw; m++) print "sync: no slot for " warn[m] > "/dev/stderr"
}'

leaf_lines() { # FILE -> `path<TAB>raw line` for every active leaf
  awk -v us="$US" "$LEAF_AWK" "$1"
}

accepted_table() { # -> `path<TAB>raw line` for every leaf --check accepts today
  local path raw value
  leaf_lines "$CONFIG" | while IFS=$'\t' read -r path raw; do
    [[ -n "$path" ]] || continue
    value="$(printf '%s' "$raw" \
      | sed -E 's/^[[:space:]]*[^:]*:[[:space:]]*//; s/[[:space:]]+#.*$//; s/[[:space:]]+$//')"
    value="${value#\"}"; value="${value%\"}"
    if leaf_ok "$path" "$value"; then printf '%s\t%s\n' "$path" "$raw"; fi
  done
}

merged_config() { # the current file merged onto the proposal, on stdout
  local prop acc
  prop="$(mktemp "${TMPDIR:-/tmp}/sassy-sync-proposal.XXXXXX")"
  acc="$(mktemp "${TMPDIR:-/tmp}/sassy-sync-accepted.XXXXXX")"
  emit_proposal > "$prop"
  accepted_table > "$acc"
  awk -F'\t' -v us="$US" -v accf="$acc" -v curf="$CONFIG" -v propf="$prop" \
    "$MERGE_AWK" "$acc" "$CONFIG" "$prop"
  rm -f "$prop" "$acc"
}

sync_phrase() { # MERGED -> what --sync --write would do, for the check's note
  local merged="$1" cur_paths merged_paths acc_paths added="" replaced="" p raw out
  cur_paths="$(leaf_lines "$CONFIG" | cut -f1)"
  merged_paths="$(printf '%s\n' "$merged" | leaf_lines /dev/stdin | cut -f1)"
  acc_paths="$(accepted_table | cut -f1)"
  added="$(comm -13 <(printf '%s\n' "$cur_paths" | sort -u) <(printf '%s\n' "$merged_paths" | sort -u) 2>/dev/null \
    | cut -d"$US" -f1 | sort -u | grep -v '^$' | paste -sd, - | sed 's/,/, /g' || true)"
  while IFS=$'\t' read -r p raw; do
    [[ -n "$p" ]] || continue
    grep -qxF "$p" <<< "$acc_paths" && continue
    grep -qxF "$p" <<< "$merged_paths" || continue
    replaced="${replaced:+$replaced, }${p//$US/.}"
  done < <(leaf_lines "$CONFIG")
  if [[ -z "$added" && -z "$replaced" ]]; then printf 'refresh the comments'; return; fi
  out=""
  [[ -n "$added" ]] && out="add $added"
  [[ -n "$replaced" ]] && out="${out:+$out; }replace $replaced (not valid today)"
  printf '%s and refresh the comments' "$out"
}

# --- Emit a proposal -------------------------------------------------------
# One function, two callers: the default mode prints it, and --sync/--check
# merge onto it. Everything it reads (PLANS, REPO_NAME, TOPOLOGY, DEFAULT_BRANCH,
# MIRROR_*) is computed above, before either caller runs.
emit_proposal() {
# Every key carries its meaning and its allowed values. The file is the
# documentation a teammate reads, so the comments are part of the output, not
# decoration to be stripped.

# kv KEY VALUE WIDTH COMMENT [INDENT] — prints "key: value" padded so comments
# align. WIDTH 0 means no padding.
kv() {
  local indent="${5:-  }" line
  line="$indent$1: $2"
  if [[ -n "${4:-}" && "${3:-0}" != "0" ]]; then
    printf '%-*s%s\n' "$3" "$line" "$4"
  elif [[ -n "${4:-}" ]]; then
    printf '%s  %s\n' "$line" "$4"
  else
    printf '%s\n' "$line"
  fi
}

cat <<EOF
# Sassy Skills project config — written by sassy-setup.
# Every key is optional: delete a line to fall back to the documented default.
# Guide: https://github.com/sassywares/sassy-skills/blob/main/skills/sassy-setup/references/config.md

# --- Artifacts ------------------------------------------------------------
# Where sassy writes its documents. Paths are relative to this file's folder.
artifacts:
EOF
kv plans "$PLANS" 34 '# sassy-plan writes plans here'
kv solutions "$SOLUTIONS" 34 '# sassy-compound writes learnings here'
kv handbooks "$HANDBOOKS" 34 '# sassy-docs writes handbooks here'
kv concepts "$CONCEPTS" 34 '# the glossary sassy-compound maintains (a file)'
kv strategy "$STRATEGY" 34 '# the direction sassy-strategy writes (a file)'
cat <<EOF

# --- Knowledge ------------------------------------------------------------
# read: folders and files searched for prior learnings before planning or
#       debugging. Any paths; one that does not exist is skipped, not fatal.
# write: true | false — false means this project takes no learnings.
knowledge:
EOF
kv read "[$SOLUTIONS, $CONCEPTS]" 0
kv write true 34 '# true | false'

case "$TOPOLOGY" in
  repo)
    cat <<EOF

# --- Git ------------------------------------------------------------------
# repo: a remote name (this folder is the repo) | workspace (repos live below,
#       this folder is not a repo) | none (no git anywhere here).
# base_map: the base for a HEAD branch, so a PR targets the right rung.
#   "*" is ordinary work; add a rung for a branch that releases elsewhere.
git:
EOF
    kv repo "$REPO_NAME" 0
    printf '  base_map:\n'
    if [[ -n "$DEFAULT_BRANCH" ]]; then
      printf '    "*": %s   # probed — confirm this is where ordinary work branches from\n' "$DEFAULT_BRANCH"
    else
      printf '    "*": %s   # base for ordinary work; never guessed\n' "<confirm by hand>"
    fi
    printf '    # staging: main    # uncomment when a branch releases somewhere else\n'
    printf '    # release/*: main  # a family of heads, longest prefix wins\n'
    cat <<'EOF'
  # remote: owner/backup   # workspace only: the snapshot mirror
  # mirror_branch: main    # workspace only: the mirror's branch

# workspace only: each nested repo folder -> the base its PRs target
# repos:
#   fe: dev
EOF
    ;;
  workspace)
    cat <<EOF

# --- Git ------------------------------------------------------------------
# repo: workspace means repos live below and this folder is not a repo.
# remote: the snapshot mirror (GitHub owner/name or URL), required here.
# mirror_branch: the branch the mirror pushes to. Not a PR base — nested repos
#   carry their own, and a workspace has no branches of its own.
git:
EOF
    kv repo workspace 0
    kv remote "${MIRROR_REMOTE:-<set the snapshot mirror, owner/name or URL>}" 0
    kv mirror_branch "$MIRROR_BRANCH" 0
    cat <<'EOF'

# --- Repos ----------------------------------------------------------------
# Every nested repo -> the base its PRs target. A touched repo missing here is
# a question, never a default.
repos:
EOF
    any=0
    while IFS= read -r name; do
      [[ -n "$name" ]] || continue
      base="$(detect_base "$ROOT/$name")"
      if [[ -n "$base" ]]; then
        kv "$name" "$base" 34 '# probed — confirm the PR base'
      else
        kv "$name" "<confirm>" 34 '# base unknown; confirm by hand'
      fi
      any=1
    done < <(nested_repos)
    (( any )) || printf '  # no nested repos found\n'
    ;;
  *)
    cat <<EOF

# --- Git ------------------------------------------------------------------
# repo: none means this folder is deliberately outside git: commit, PR, and
#       babysit refuse here, and work still leaves its changes on disk.
git:
EOF
    kv repo none 0
    ;;
esac

cat <<'EOF'

# --- Commit ---------------------------------------------------------------
# current: commit on the checked-out branch, even on a base branch, then push
#          it to its upstream. No PR: pr.* and hooks.pr are ignored; hooks.push runs.
# new: never commit on a base branch — sassy-work and sassy-debug
#      cut a branch at the start of the run and stay on it.
commit:
EOF
kv branch new 34 '# current | new'
cat <<'EOF'

# --- Pull requests --------------------------------------------------------
pr:
EOF
kv babysit true 24 '# true | false — babysit the PR this run opened'
kv merge false 24 '# true = merge every babysat PR here'
kv delete_branch false 24 '# true | false — delete the head branch once merged'
cat <<'EOF'

# --- Hooks ----------------------------------------------------------------
# Project steps injected into the PR pipeline, after a push under
# commit.branch: current, across a worktree's life, or around a goal. Keyed by
# the branch — the branch the PR comes from, never the one it targets — or by the
# goal slug for hooks.goal. `"*"` is the default; a name overrides per point, and
# `release/*` matches a family. Each entry is `<skill> <args…>`, resolved at
# .agents/skills/<name>/SKILL.md; args are passed to the skill verbatim. Declared
# order, one worker each, missing skill fails closed.
hooks:
  pr:
    "*":
EOF
kv before_create '[]' 30 '# after the commit, before the PR opens' '      '
kv after_create '[]' 30 '# the PR was just created' '      '
kv before_merge '[]' 30 '# this run is about to merge' '      '
kv after_merge '[]' 30 '# this run observed the merge' '      '
cat <<'EOF'
    # staging:            # per-point override for one head branch
    #   before_create: []
    # release/*:          # a family of heads
    #   after_merge: [notify mode:auto]
  goal:                 # keyed by the goal slug (the folder under artifacts.plans)
    "*":
EOF
kv before_slice '[]' 30 '# sassy-goal mode:next: after the previous slice merges' '      '
kv after_close '[]' 30 '# sassy-goal mode:close: after the status is persisted' '      '
cat <<'EOF'
    # migration-v2:       # one goal, by slug
    #   before_slice: [db-migrate mode:auto]
  # push:                 # commit.branch: current only; keyed by the pushed branch
  #   "*":
  #     after_push: []
EOF
cat <<'EOF'

# --- Worktrees ------------------------------------------------------------
# Parallel work in one repo: a checkout per branch, each with its own derived
# namespace, so two runs never fight over one working tree. enabled: true lets a
# run offer one instead of working here — the run asks, and stays here unless the
# answer is yes. It needs commit.branch: new, because `current` never cuts a
# branch. The built-in scripts in .sassywares/worktree/ own the git mechanics;
# create: and remove: name this project's own scripts, which wrap them for
# whatever a checkout needs and are what a run executes. Nothing else reads
# these values.
#
# Repo topology only: a workspace root has no repo to cut a checkout from, and a
# `none` folder has no git at all. A checkout is addressed by the project's own
# stack, not by the suite: a port is the project's business, and this block
# carries no range.
worktrees:
EOF
kv enabled false 34 '# true = a run may offer its own checkout'
kv dir '~/.sassywares/worktrees' 34 '# parent of the per-repo folder; ~ is allowed'
cat <<'EOF'
  # create: scripts/worktrees/create   # this project's own; runs before and after git
  # remove: scripts/worktrees/remove   # this project's own; stop, then dispose
EOF
cat <<'EOF'

# --- Dogfood --------------------------------------------------------------
# Agent QA: a stored procedure that proves a change works in the running
# product. This block only points at it — commands live in the recipe, because
# a copy here would duplicate the manifest and could not express step order.
# The recipe ends each section in a `Prove it:` step whose exit code is the
# verdict. enabled: true lets a plan write Mode: Auto QA rows, but only for a
# section that actually has one.
dogfood:
EOF
kv enabled false 42 '# true = plan writes Auto QA rows; false = all Manual'
kv recipe .sassywares/dogfood/recipe.md 42 '# the procedure; sassy-dogfood writes it'
kv reports .sassywares/dogfood/reports 42 '# run output; must stay gitignored'
kv timeout 900 42 '# seconds for the whole procedure'
}

if (( CHECK )); then
  drift=0
  note() { printf '%s\n' "$*"; }
  bad()  { printf '  drift: %s\n' "$*"; drift=1; }

  # A node checker prints `<drift|note>\t<message>` lines and exits 0; the caller
  # owns the verdict, so its exit status is a finding too. Silencing a crash into
  # zero output would read as "nothing to report", which is the one thing a
  # verifier must never mean. On failure the first output line names the crash.
  check_with_node() { # <script> <missing-node note> [args...]
    local script="$1" missing="$2" out first kind msg
    shift 2
    if ! command -v node >/dev/null 2>&1; then
      note "  $missing"
      return 0
    fi
    if out="$(node "$script" "$@" 2>&1)"; then
      while IFS=$'\t' read -r kind msg; do
        case "$kind" in
          drift) bad "$msg" ;;
          note)  note "  $msg" ;;
        esac
      done <<< "$out"
    else
      first="$(printf '%s\n' "$out" | head -n 1)"
      bad "$(basename "$script") failed — ${first:-it exited non-zero with no output}"
    fi
    return 0
  }

  note "root: ${ROOT}"
  note "config: ${CONFIG:-none found (walking up from $START)}"

  if [[ -z "$CONFIG" ]]; then
    bad "no .sassywares/config.yaml found — run sassy-setup"
    exit 1
  fi

  configured_repo="$(config_value repo 2>/dev/null || true)"
  if [[ -z "$configured_repo" ]]; then
    bad "git.repo is unset"
  elif [[ "$TOPOLOGY" == "repo" ]]; then
    # The tree is a repo: the configured value must name one of its remotes.
    case "$configured_repo" in
      workspace|none) bad "git.repo is '$configured_repo' but this folder is a git repo" ;;
      *) git -C "$ROOT" remote 2>/dev/null | grep -qx "$configured_repo" \
           || bad "git.repo '$configured_repo' is not a remote of this repo" ;;
    esac
  else
    # Not a repo: `workspace` and `none` are both legal, and which one is a
    # human policy call the tree cannot verify.
    case "$configured_repo" in
      workspace|none) note "  not a repo; '$configured_repo' accepted" ;;
      *) bad "git.repo is '$configured_repo' but this folder is not a git repo" ;;
    esac
  fi

  # A typo'd key is the quietest failure in the file: it parses, it is ignored,
  # and the run silently falls back to a default the project never chose. The
  # whitelist is the schema in references/config.md; every key there has a
  # validator of its own below, so anything landing here is unknown.
  lost_hooks_reported=0
  while IFS=$'\t' read -r kpath kvalue; do
    [[ -n "$kpath" ]] || continue
    key="${kpath//$US/.}"
    case "$key" in
      artifacts.plans|artifacts.solutions|artifacts.handbooks|artifacts.concepts|artifacts.strategy) ;;
      knowledge.read|knowledge.write) ;;
      git.repo|git.remote|git.mirror_branch) ;;
      git.default_branch) ;;                    # has its own message below
      git.base_map.*) ;;
      repos.*) ;;
      commit.branch) ;;
      pr.babysit|pr.merge|pr.delete_branch) ;;
      dogfood.enabled|dogfood.recipe|dogfood.reports|dogfood.timeout) ;;
      worktrees.enabled|worktrees.dir) ;;
      worktrees.create|worktrees.remove)
        # A single path, no arguments: the script is the lifecycle, so a command
        # line here would define a second place it lives.
        case "$kvalue" in
          \[*|\{*) bad "$key is a list or block — write one path: $key: scripts/worktrees/${key##*.}" ;;
        esac ;;
      up|down)
        # Removed with the project-script lifecycle (D3/D11): a run stops and
        # starts through the project's own create/remove, not a key. A soft
        # warning would let a project believe its stack still stops.
        bad "$key is gone — the lifecycle moved into worktrees.create and worktrees.remove. Delete the '$key:' line from .sassywares/config.yaml" ;;
      hooks.worktree|hooks.worktree.*)
        # Same migration: what a worktree needed to prepare or tear down is now
        # inside the project's scripts, which the suite runs instead. One block
        # is one fix, so report it once however many points it lists.
        if (( ! lost_hooks_reported )); then
          bad "hooks.worktree is gone — the lifecycle moved into worktrees.create and worktrees.remove, and those scripts replace it. Delete the 'worktree:' block under hooks in .sassywares/config.yaml"
          lost_hooks_reported=1
        fi ;;
      worktrees.ports)
        # Deleted from the schema. The one line that fixes it is the line itself.
        bad "worktrees.ports is gone — delete the 'ports:' line under worktrees in .sassywares/config.yaml" ;;
      hooks.*) ;;                               # shape checked with the hooks
      *) bad "unknown key '$key' — it is ignored, so the run uses the default" ;;
    esac
  done < <(yaml_flat "$CONFIG")

  if [[ -n "$(yflat "git${US}default_branch")" ]]; then
    if [[ "$TOPOLOGY" == "workspace" ]]; then
      bad "git.default_branch is gone — the mirror's branch is git.mirror_branch"
    else
      bad "git.default_branch is gone — use git.base_map with a \"*\" entry"
    fi
  fi

  if [[ "$TOPOLOGY" == "repo" ]]; then
    if [[ -n "$(yflat "git${US}remote")" ]]; then
      bad "git.remote is workspace-only — a repo config names its remote in git.repo"
    fi
    if [[ -n "$(yflat "git${US}mirror_branch")" ]]; then
      bad "git.mirror_branch is workspace-only — a repo routes branches in git.base_map"
    fi
    if [[ -z "$(yflat "git${US}base_map${US}*")" ]]; then
      bad "git.base_map has no \"*\" entry — it is the base for ordinary work"
    else
      while IFS= read -r pat; do
        [[ -n "$pat" ]] || continue
        case "$pat" in
          "*") ;;
          *"*") [[ "${pat%\*}" != *"*" ]] || bad "base_map key '$pat': only one trailing * is allowed" ;;
        esac
      done < <(yaml_flat "$CONFIG" | awk -F'\t' -v us="$US" '{n=split($1,a,us); if (n==3 && a[1]=="git" && a[2]=="base_map") print a[3]}' | sort -u)
      head_ref="${HEAD_ARG:-$(git -C "$ROOT" branch --show-current 2>/dev/null || true)}"
      if [[ -n "$head_ref" ]]; then
        # the --head readout below prints this line; avoid printing it twice
        [[ -n "$HEAD_ARG" ]] || note "  base for '${head_ref}': $(base_for_head "$head_ref")"
        cur="$head_ref"; hops=0
        while [[ -n "$cur" ]] && (( hops < 8 )); do
          next="$(yflat "git${US}base_map${US}${cur}")"
          [[ -z "$next" ]] && break
          cur="$next"; hops=$((hops + 1))
          if [[ "$cur" == "$head_ref" ]]; then
            bad "git.base_map cycles through '$head_ref'"; break
          fi
        done
      else
        note "  detached HEAD — pass --head <branch> to see the resolved base"
      fi
    fi
  fi

  # `repos` is the workspace inventory. In a repo config it is a dead map, and
  # a reader would trust it over the base_map that actually applies.
  if [[ "$configured_repo" != "workspace" ]]; then
    while IFS= read -r rname; do
      [[ -n "$rname" ]] || continue
      bad "repos.$rname is workspace-only — git.repo is '${configured_repo:-unset}'"
    done < <(yaml_flat "$CONFIG" \
               | awk -F'\t' -v us="$US" '{n=split($1,a,us); if (n>=2 && a[1]=="repos") print a[2]}' \
               | sort -u)
  fi

  if [[ "$TOPOLOGY" == "workspace" ]]; then
    [[ -n "$MIRROR_REMOTE" ]] || bad "git.remote is required when git.repo is workspace"
    installed="$ROOT/.sassywares/workspace/snapshot"
    if [[ -x "$installed" ]]; then
      installed_v="$(sed -n 's/^# snapshot-version: //p' "$installed" | head -n 1)"
      asset_v="$(sed -n 's/^# snapshot-version: //p' "$ASSET_SNAPSHOT" | head -n 1)"
      if [[ -z "$installed_v" ]]; then
        bad "installed .sassywares/workspace/snapshot has no version line"
      elif [[ "$installed_v" != "$asset_v" ]]; then
        bad "installed snapshot is v${installed_v}, this skill ships v${asset_v} — re-run setup"
      else
        note "  snapshot v${installed_v}"
      fi
    else
      bad "missing .sassywares/workspace/snapshot"
    fi

    # The git helpers are optional as a set, but a half-installed or stale set is
    # drift: they read `repos:` from this config, so a version skew means the
    # project is running a reader written for a different map.
    installed_lib="$ROOT/.sassywares/workspace/_lib.sh"
    if [[ -f "$installed_lib" ]]; then
      lib_v="$(sed -n 's/^# workspace-git-version: //p' "$installed_lib" | head -n 1)"
      asset_lib_v="$(sed -n 's/^# workspace-git-version: //p' "$ASSET_WORKSPACE/_lib.sh" | head -n 1)"
      lib_var="$(sed -n 's/^WORKSPACE_GIT_VERSION="\(.*\)"/\1/p' "$installed_lib" | head -n 1)"
      if [[ -n "$lib_var" && -n "$lib_v" && "$lib_var" != "$lib_v" ]]; then
        bad ".sassywares/workspace/_lib.sh header says v${lib_v} but the script reports v${lib_var} — the file was half-bumped"
      fi
      if [[ -z "$lib_v" ]]; then
        bad "installed .sassywares/workspace/_lib.sh has no workspace-git-version line"
      elif [[ -n "$asset_lib_v" && "$lib_v" != "$asset_lib_v" ]]; then
        bad "installed workspace git helpers are v${lib_v}, this skill ships v${asset_lib_v} — re-run setup"
      else
        note "  workspace-git v${lib_v}"
      fi
      for helper in branches pull checkout-bases; do
        if [[ ! -x "$ROOT/.sassywares/workspace/$helper" ]]; then
          bad "missing or not executable: .sassywares/workspace/$helper"
        fi
      done
    else
      note "  no workspace git helpers installed (optional)"
    fi

    # Aliases are optional: the scripts are run by path, and a project that wired
    # only the ones its runner needs is not drifting. Reported, never failed.
    # The manifest is never enumerated here — sassy-overview's identify.sh names
    # the stack and the file that declares it (D20).
    manifest=""
    identify="$SKILL_DIR/../sassy-overview/scripts/identify.sh"
    if [[ -f "$identify" ]]; then
      stack_line="$(bash "$identify" --root "$ROOT" --key stack 2>/dev/null || true)"
      while IFS=$'\t' read -r _key stack_val stack_src; do
        # Only a named-scripts manifest has an alias slot; anything else is
        # simply not wired, and that is complete.
        case "$stack_val" in
          node|php|deno) if [[ "$stack_src" != "-" ]]; then manifest="$stack_src"; fi ;;
        esac
      done <<< "$stack_line"
    else
      note "  sassy-overview is not installed — workspace aliases unchecked"
    fi
    if [[ -n "$manifest" ]]; then
      missing_aliases=()
      missing_list=""
      for script in branches pull checkout-bases snapshot; do
        if ! grep -q "\"workspace:${script}\"" "$ROOT/$manifest"; then
          missing_aliases+=("$script")
          missing_list+="${missing_list:+, }workspace:${script}"
        fi
      done
      if [[ ${#missing_aliases[@]} -eq 0 ]]; then
        note "  workspace:* aliases in ${manifest}"
      elif [[ ${#missing_aliases[@]} -lt 4 ]]; then
        note "  aliases: ${missing_list} not wired in ${manifest} (optional — the scripts run by path)"
      else
        note "  no workspace:* aliases in ${manifest} (optional)"
      fi
    fi
    while IFS= read -r name; do
      [[ -n "$name" ]] || continue
      base="$(detect_base "$ROOT/$name")"
      listed="$(block_value repos "$name" || true)"
      # A nested repo's own config is authoritative; `repos` is the inventory and
      # the fallback for repos that have none.
      nested="$ROOT/$name/.sassywares/config.yaml"
      nested_base=""
      [[ -f "$nested" ]] && nested_base="$(yflat_in "$nested" "git${US}base_map${US}*")"

      if [[ -n "$nested_base" ]]; then
        if [[ -n "$listed" && "$listed" != "$nested_base" ]]; then
          bad "repos.$name is '$listed' but $name/.sassywares/config.yaml maps \"*\" to '$nested_base' — the nested config wins; fix or drop the repos entry"
        elif [[ -z "$listed" ]]; then
          note "  $name: base '$nested_base' from its own config (no repos entry needed)"
        else
          note "  $name: base '$nested_base' (agrees with its own config)"
        fi
      elif [[ -z "$listed" ]]; then
        bad "repos has no entry for '$name' and $name carries no config (remote default: ${base:-unknown})"
      elif [[ -n "$base" && "$listed" != "$base" ]]; then
        note "  repos.$name '$listed' overrides the remote default '$base' — expected for an integration branch"
      fi
    done < <(nested_repos)
  fi

  # Hooks: head-scoped, so `staging` means "the PR is from staging".
  if [[ -n "$(yflat "hooks${US}pr${US}before_create")" ]]; then
    bad "hooks.pr.<point> is now nested by head branch — write hooks.pr.\"*\".<point>"
  fi
  for kind in pr push goal; do
    while IFS= read -r pat; do
      [[ -n "$pat" ]] || continue
      case "$pat" in
        "*") ;;
        *"*") [[ "${pat%\*}" != *"*" ]] || bad "hook pattern '$pat': only one trailing * is allowed" ;;
      esac
      for point in $(hook_points "$kind"); do
        val="$(yflat "hooks${US}${kind}${US}${pat}${US}${point}")"
        [[ -n "$val" ]] || continue
        while IFS= read -r entry; do
          [[ -n "$entry" ]] || continue
          name="${entry%% *}"
          if is_suite_skill "$name"; then
            bad "hooks.$kind.$pat.$point: '$name' is one of our skills — hooks are project skills only"
          else
            hook_skill_path "$name" >/dev/null 2>&1 \
              || bad "hooks.$kind.$pat.$point: '$name' not found at .agents/skills/$name/SKILL.md"
          fi
        done < <(list_items "$val")
      done
    done < <(hook_patterns "$kind")
  done

  # `hooks.<kind>.<head-or-slug>.<point>` is the only shape. hooks.pr has four
  # points, hooks.push one, hooks.goal two; any other point name is a step that
  # never fires. hooks.worktree is reported where the accepted keys are, once.
  while IFS=$'\t' read -r depth hpath; do
    [[ -n "$depth" ]] || continue
    kind="${hpath#hooks$US}"; kind="${kind%%$US*}"
    case "$kind" in
      pr|push|goal) ;;
      worktree) continue ;;
      *) bad "hooks kind '$kind' is not one of pr|push|goal"; continue ;;
    esac
    if [[ "$depth" != "4" ]]; then
      bad "hooks entry '${hpath//$US/.}' is not key -> point -> list"
      continue
    fi
    point="${hpath##*$US}"
    points="$(hook_points "$kind")"
    case " $points " in
      *" $point "*) ;;
      *) bad "hooks.$kind point '$point' is not one of ${points// /|}" ;;
    esac
  done < <(yaml_flat "$CONFIG" \
             | awk -F'\t' -v us="$US" '{n=split($1,a,us); if (n>=2 && a[1]=="hooks") print n "\t" $1}')

  # Resolve for one head, so nobody has to merge maps in their head.
  if [[ -n "$HEAD_ARG" ]]; then
    if [[ "$TOPOLOGY" == "repo" ]]; then
      note "  base for '$HEAD_ARG': $(base_for_head "$HEAD_ARG")"
    fi
    for kind in pr push; do
      for point in $(hook_points "$kind"); do
        resolved="$(hooks_for_head_point "$HEAD_ARG" "$point" "$kind")"
        note "  head '$HEAD_ARG' → $point: $( [[ -n "$resolved" ]] && printf '%s' "$resolved" || printf 'none' )"
      done
    done
  fi

  # Goal hooks are keyed by goal slug, not a branch, so they resolve on their own.
  if [[ -n "$GOAL_ARG" ]]; then
    for point in $(hook_points goal); do
      resolved="$(hooks_for_head_point "$GOAL_ARG" "$point" goal)"
      note "  goal '$GOAL_ARG' → $point: $( [[ -n "$resolved" ]] && printf '%s' "$resolved" || printf 'none' )"
    done
  fi

  # artifacts is the one block that fails closed everywhere it is read, so a
  # bad value here is drift, not a note: a typo must not write docs outside the
  # project. Existence is not drift — the directory is created on first write.
  for key in plans solutions handbooks concepts strategy; do
    val="$(block_value artifacts "$key" || true)"
    [[ -n "$val" ]] || continue
    case "$val" in
      /*|~*) bad "artifacts.$key '$val' is not relative to the config" ;;
      .|./) bad "artifacts.$key is the project root itself" ;;
      *)
        if escapes_root "$val"; then
          bad "artifacts.$key '$val' walks outside the project"
        elif [[ "$val" == */ ]] && [[ "$key" == concepts || "$key" == strategy ]]; then
          bad "artifacts.$key '$val' is a directory — $key is one file (default docs/$key.md)"
        elif path_exists "$val"; then
          note "  artifacts.$key: $val (exists)"
        else
          note "  artifacts.$key: $val (created on first write)"
        fi
        ;;
    esac
  done

  # knowledge.read fails soft at read time by design, which is exactly why a
  # broken value has to be visible here: nothing else will ever complain.
  while IFS= read -r kline; do
    [[ -n "$kline" ]] || continue
    bad "knowledge.read must be an inline list — write read: [docs/solutions, docs/concepts.md]"
  done < <(sed -n '/^knowledge:/,/^[a-z]/p' "$CONFIG" | grep -E '^[[:space:]]*-[[:space:]]' || true)
  readv="$(yflat "knowledge${US}read" || true)"
  while IFS= read -r kpath; do
    [[ -n "$kpath" ]] || continue
    case "$kpath" in
      /*|~*) bad "knowledge.read '$kpath' is not a path relative to the config" ;;
      *) if escapes_root "$kpath"; then
           bad "knowledge.read '$kpath' walks outside the project"
         elif ! path_exists "$kpath"; then
           note "  knowledge.read '$kpath' does not exist — skipped, not fatal"
         fi ;;
    esac
  done < <(list_items "$readv")
  val="$(yflat "knowledge${US}write" || true)"
  if [[ -n "$val" ]]; then
    case "$val" in
      true|false) note "  knowledge.write: $val" ;;
      *) bad "knowledge.write '$val' must be true|false" ;;
    esac
  fi

  # pr.* answers a policy question, so a value that is neither boolean is a
  # policy nobody decided. Bare on/off are YAML 1.1 booleans and parse
  # inconsistently across readers.
  for key in babysit merge delete_branch; do
    val="$(block_value pr "$key" || true)"
    [[ -n "$val" ]] || continue
    case "$val" in
      true|false) note "  pr.$key: $val" ;;
      *) bad "pr.$key '$val' must be true|false, never on/off" ;;
    esac
  done

  # commit.branch steers whether a run may touch a base branch, so an invalid
  # value is reported rather than silently ignored.
  val="$(yflat "commit${US}branch" 2>/dev/null || true)"
  if [[ -n "$val" ]]; then
    case "$val" in
      current|new) note "  commit.branch: $val" ;;
      *) bad "commit.branch '$val' is not current|new" ;;
    esac
  fi

  # Worktrees: a switch, one mechanical setting, and the project's own lifecycle
  # scripts. Creating, addressing, and refusing all belong to the scripts, so this
  # validates only what a run reads.
  wt_on="$(block_value worktrees enabled || true)"
  case "$wt_on" in
    "") ;;
    true|false) note "  worktrees.enabled: $wt_on" ;;
    *) bad "worktrees.enabled '$wt_on' must be true|false" ;;
  esac

  # worktrees.create/remove name the project's own lifecycle scripts. A declared
  # path that is missing or not executable degrades to the built-in with a
  # warning at run time (D3), so it is a note here, never drift.
  for mode in create remove; do
    declared="$(yflat "worktrees${US}${mode}" 2>/dev/null || true)"
    [[ -n "$declared" ]] || continue
    if reason="$(wt_script_reason "$declared")"; then
      bad "worktrees.$mode: '$declared' $reason"
    elif [[ -f "$ROOT/${declared#./}" && -x "$ROOT/${declared#./}" ]]; then
      note "  worktrees.$mode: ${declared#./}"
      # A declared script is the project's file, so its contents are never drift.
      # Without the header the run cannot tell whether it honors the WT_* contract.
      if ! grep -q '^# sassywares:scaffold' "$ROOT/${declared#./}" 2>/dev/null; then
        note "  worktrees.$mode: ${declared#./} carries no sassywares:scaffold header — the run cannot tell whether it prints the WT_* block"
      fi
    else
      note "  worktrees.$mode '${declared#./}' is missing or not executable — the built-in .sassywares/worktree/$mode is used instead"
    fi
  done

  # The mechanics are suite-owned and read-only (D4/D5), so `--check` proves the
  # installed set byte for byte against the folder this skill ships, using the
  # skills-lock folder hash. A version header cannot: it is hand-maintained, so
  # an edited byte and an unbumped asset both still read as current. Run whenever
  # the set is installed — a project that flipped the switch off still carries
  # files it may not edit — and keep the missing set a switch-on finding.
  wt_lib="$ROOT/.sassywares/worktree/_lib.sh"
  verify_worktree_set() {
    check_with_node "$SKILL_DIR/scripts/worktree-check.mjs" \
      "node not found — .sassywares/worktree is unverified (the skills CLI needs node)" \
      --installed "$ROOT/.sassywares/worktree" \
      --shipped "$ASSET_WORKTREE"
    for helper in create list remove; do
      [[ -x "$ROOT/.sassywares/worktree/$helper" ]] \
        || bad "missing or not executable: .sassywares/worktree/$helper"
    done
  }

  if [[ "$wt_on" == "true" ]]; then
    if [[ "$TOPOLOGY" != "repo" ]]; then
      bad "worktrees.enabled needs a repo — this folder is '$TOPOLOGY', and a checkout needs git"
    else
      note "  worktrees: a checkout is addressed by the project's own stack, and two checkouts running the same app collide"
      if [[ "$(yflat "commit${US}branch" 2>/dev/null || true)" == "current" ]]; then
        note "  worktrees.enabled with commit.branch: current — a run never cuts a branch, so no run offers a checkout"
      fi

      if [[ -f "$wt_lib" ]]; then
        verify_worktree_set
      else
        bad "worktrees.enabled but .sassywares/worktree/_lib.sh is missing — re-run setup"
      fi

      # A checkout must live outside the working tree — inside it, `git clean
      # -xdf` deletes uncommitted work and every scanner that ignores .gitignore
      # crawls a second copy of the source. And a worktree parked on a configured
      # base is a run that will commit onto a shared branch unobserved.
      root_real="$(cd "$ROOT" && pwd -P)"
      BASE_VALUES="$(yaml_flat "$CONFIG" \
        | awk -F'\t' -v us="$US" '{n=split($1,a,us); if (n==3 && a[1]=="git" && a[2]=="base_map") print $2}' \
        | tr '\n' ' ')"
      wt_paths=()
      while IFS=$'\t' read -r wpath wbranch; do
        [[ -n "$wpath" ]] || continue
        wt_paths+=("$wpath")
        [[ "$wpath" == "$root_real" ]] && continue          # the main checkout
        case "$wpath" in
          "$root_real"/*) bad "worktree '$wpath' is inside the working tree — move worktrees.dir outside it" ;;
        esac
        case " $BASE_VALUES " in
          *" $wbranch "*) bad "a worktree holds '$wbranch', which base_map names as a base" ;;
        esac
      done < <(git -C "$ROOT" worktree list --porcelain 2>/dev/null \
                 | awk '/^worktree /{p=$2} /^branch /{b=$2; sub(/^refs\/heads\//,"",b); print p "\t" b; p=""} /^detached/{print p "\t(detached)"; p=""}')

      # A registration whose folder is gone is a ghost `list` still believes in.
      while IFS= read -r ghost; do
        [[ -n "$ghost" ]] || continue
        bad "worktree '$ghost' is prunable — the folder is gone; run: git worktree prune"
      done < <(git -C "$ROOT" worktree list --porcelain 2>/dev/null \
                 | awk '/^worktree /{p=$2} /^prunable /{print p; p=""}')
    fi
  fi

  # The switch is off, but the tooling is installed: still suite-owned, still
  # read-only, so still compared. Nothing here needs a repo or an enabled switch.
  if [[ "$wt_on" != "true" && -f "$wt_lib" ]]; then
    verify_worktree_set
  fi

  # Dogfood is a pointer and a switch, never commands: the recipe holds the
  # procedure and its `Prove it:` step is the verdict. Everything below is
  # structural. A check run never runs the product — a validator that boots an
  # app is a validator nobody runs.
  dg_enabled="$(block_value dogfood enabled || true)"
  dg_recipe="$(block_value dogfood recipe || true)"
  # The default path applies even when the key is absent: the scripts use it, so
  # --check must lint what they will actually read. Only for a project that has
  # dogfood on, or a recipe already sitting at the default, to avoid noise.
  if [[ -z "$dg_recipe" ]] && { [[ "$dg_enabled" == "true" ]] || [[ -f "$ROOT/.sassywares/dogfood/recipe.md" ]]; }; then
    dg_recipe=".sassywares/dogfood/recipe.md"
  fi
  dg_reports="$(block_value dogfood reports || true)"
  dg_timeout="$(block_value dogfood timeout || true)"
  case "$dg_enabled" in
    "") ;;
    true|false) note "  dogfood.enabled: $dg_enabled" ;;
    *) bad "dogfood.enabled '$dg_enabled' must be true|false" ;;
  esac
  for dkey in recipe reports; do
    case "$dkey" in
      recipe) dpath="$dg_recipe" ;;
      *) dpath="$dg_reports" ;;
    esac
    [[ -n "$dpath" ]] || continue
    case "$dpath" in
      /*|~*) bad "dogfood.$dkey '$dpath' is not relative to the config" ;;
      .|./) bad "dogfood.$dkey is the project root itself" ;;
      *) escapes_root "$dpath" && bad "dogfood.$dkey '$dpath' walks outside the project" ;;
    esac
  done
  if [[ -n "$dg_timeout" ]]; then
    case "$dg_timeout" in
      *[!0-9]*) bad "dogfood.timeout '$dg_timeout' is not a positive integer" ;;
      0) bad "dogfood.timeout is 0 — a procedure that can never finish" ;;
      *) note "  dogfood.timeout: ${dg_timeout}s" ;;
    esac
  fi

  # Reports are logs and screenshots. A project that drops the ignore line
  # commits them, and nobody notices until the history is heavy. Probed with a
  # child path: `/reports/` names a directory, so git only matches it when the
  # probe goes through the directory — and the directory may not exist yet.
  if [[ "$TOPOLOGY" == "repo" && -n "$dg_reports" ]]; then
    if git -C "$ROOT" check-ignore -q -- "$dg_reports/run.log" 2>/dev/null; then
      note "  dogfood.reports is gitignored"
    else
      bad "dogfood.reports '$dg_reports' is not gitignored — a run's logs and screenshots would be committed"
    fi
  fi

  # A committed session is a credential leak, not merely a heavy history. Only
  # checked once the folder exists, so a project that never uses one is silent.
  if [[ "$TOPOLOGY" == "repo" && -d "$ROOT/.sassywares/session" ]]; then
    if git -C "$ROOT" check-ignore -q -- ".sassywares/session/probe" 2>/dev/null; then
      note "  .sassywares/session is gitignored"
    else
      bad ".sassywares/session is not gitignored — a session artifact must never be committed"
    fi
  fi

  if [[ -n "$dg_recipe" ]]; then
    if [[ ! -f "$ROOT/$dg_recipe" ]]; then
      if [[ "$dg_enabled" == "true" ]]; then
        # Enabled with no procedure is the one state that lies: a planner would
        # write Auto rows against a check that does not exist.
        bad "dogfood.recipe '$dg_recipe' does not exist — run sassy-dogfood mode:discover"
      else
        note "  dogfood.recipe: $dg_recipe (written by the first sassy-dogfood run)"
      fi
    else
      while IFS= read -r msg; do
        [[ -n "$msg" ]] || continue
        bad "dogfood.recipe $msg"
      done < <(recipe_lint "$ROOT/$dg_recipe")
      while IFS= read -r line0; do
        [[ -n "$line0" ]] || continue
        bad "dogfood.recipe has a secret-shaped string at line $line0 — env var names only, never a value"
      done < <(grep -nE 'sk-[A-Za-z0-9_-]{16,}|ghp_[A-Za-z0-9]{20,}|AKIA[0-9A-Z]{16}|xox[baprs]-[A-Za-z0-9-]{10,}' "$ROOT/$dg_recipe" 2>/dev/null | cut -d: -f1)
      note "  dogfood.recipe: $dg_recipe"
    fi
  fi

  # Hooks that cannot fire are a note, not drift: the config is legal, the step
  # just never runs. hooks.push needs `current` in a single remote repo.
  if [[ "$val" == "current" ]]; then
    if hooks_declared pr; then
      note "  hooks.pr entries are declared but commit.branch is current — no PR, so they never run"
    fi
    if hooks_declared push && [[ "$configured_repo" == "workspace" || "$configured_repo" == "none" ]]; then
      note "  hooks.push entries are declared but git.repo is '$configured_repo' — they never run"
    fi
  elif hooks_declared push; then
    note "  hooks.push entries are declared but commit.branch is not current — they never run"
  fi

  # The pin. A config can match the tree perfectly while the vendored suite is
  # stale, edited, or half-installed, and every skill downstream then runs
  # something other than what the lock says. Offline, no network.
  [[ -n "$SUITE_ROSTER" ]] || note "  suite roster not found — falling back to the sassy-* name prefix"
  check_with_node "$SKILL_DIR/scripts/lockcheck.mjs" \
    "node not found — the vendored pin is unverified (the skills CLI needs node)" \
    --root "$ROOT" --roster "$SUITE_ROSTER"

  if [[ "$TOPOLOGY" == "repo" ]]; then
    # Tracked, not merely present: a clone has to get the pin without a network
    # call, so an untracked lock is a setup that does not travel.
    # Only a project-scope install has a lock; a user-scope one has nothing here.
    if [[ -n "$(git -C "$ROOT" ls-files -- skills-lock.json 2>/dev/null)" ]]; then
      note "  skills-lock.json is tracked"
    elif [[ -f "$ROOT/skills-lock.json" ]]; then
      note "  skills-lock.json is not tracked yet — the setup commit carries it"
    fi
    if [[ -e "$ROOT/.claude/skills" ]] && ! git -C "$ROOT" check-ignore -q -- .claude/skills 2>/dev/null; then
      note "  .claude/skills is not gitignored — install-time links may get committed"
    fi
  fi

  # A config can match the tree and still be behind the template: whole blocks,
  # comment layers, and examples a later version added are missing, so the next
  # reader gets a thinner file than the one sassy-setup documents. It is a note,
  # never drift — every value the file declares is valid — and the sync only adds
  # what is missing, so this is the one passing check worth reading.
  template=""
  if template="$(merged_config)"; then
    if [[ "$template" != "$(cat "$CONFIG")" ]]; then
      note "  template: --sync --write would $(sync_phrase "$template") (values the check accepts stay) — run: bash ${BASH_SOURCE[0]} --root $ROOT --sync --write"
    fi
  fi

  # The routing block: AGENTS.md is what an agent reads before any skill is
  # invoked. A missing or stale block is a note, never drift — the config is
  # complete without it, and --sync --write is the updater.
  shipped_agents="$(agents_md_shipped_version)"
  case "$(agents_md_plan)" in
    create)
      note "  agents-md: AGENTS.md is missing — --sync --write would create it with routing block v${shipped_agents}" ;;
    append)
      note "  agents-md: AGENTS.md has no routing block — --sync --write would append v${shipped_agents}" ;;
    replace)
      agents_v="$(agents_md_version "$ROOT/AGENTS.md")"
      if [[ "$agents_v" == "$shipped_agents" ]]; then
        note "  agents-md: routing block v${agents_v} differs from this skill's copy — --sync --write replaces it in place"
      else
        note "  agents-md: routing block is v${agents_v}, this skill ships v${shipped_agents} — --sync --write replaces it in place"
      fi ;;
    current)
      note "  agents-md: routing block v${shipped_agents}" ;;
    newer)
      note "  agents-md: routing block is v$(agents_md_version "$ROOT/AGENTS.md"), newer than this skill ships (v${shipped_agents}) — left alone" ;;
    unterminated)
      note "  agents-md: AGENTS.md has an opening sassywares:skills marker with no matching closing marker — fix it by hand" ;;
    mismatch)
      note "  agents-md: AGENTS.md routing block markers disagree on the version — fix it by hand" ;;
    *)
      note "  agents-md: routing-block asset not found — AGENTS.md unchecked" ;;
  esac

  if (( drift )); then exit 1; fi
  note "  config matches the tree"
  exit 0
fi

# --- Branch decision -------------------------------------------------------
# Read-only. Resolves commit.branch into the single decision the entry skills
# (sassy-work, sassy-debug) make before they start: cut a branch,
# reuse the one checked out, or commit where you stand.
#
# Every base_map VALUE counts as a base branch, not just the remote default.
# tap2's day-to-day base is `staging`, so comparing only against origin/HEAD
# declared staging "not a base" and let phase work commit onto it.
if (( BRANCH )); then
  policy="${POLICY_ARG:-infer}"
  case "$policy" in
    infer|current|new) ;;
    *) echo "unknown --policy: $policy (expected infer, current, or new)" >&2; exit 2 ;;
  esac
  configured="$(yflat "commit${US}branch" 2>/dev/null || true)"
  note=""
  if [[ -n "$configured" && "$configured" != "current" && "$configured" != "new" ]]; then
    # A soft config error must not become a silently wrong branch decision.
    note="commit.branch '$configured' is not current|new; using new"
    configured=""
  fi
  if [[ "$policy" == "infer" ]]; then
    policy="${configured:-new}"
  fi

  # base_heads_in DIR — every branch DIR's config treats as a base: each
  # base_map value, the repos[<dir>] rung, and the remote default. A workspace
  # has no base_map of its own, so repos[] is what names its bases; reading
  # base_map alone reported every nested repo as on-branch and let runs commit
  # onto staging, which is the bug this whole mode exists to stop.
  base_heads_in() {
    local dir="$1" r v out=""
    if [[ -f "$dir/.sassywares/config.yaml" ]]; then
      out="$(yaml_flat "$dir/.sassywares/config.yaml" 2>/dev/null | awk -F'\t' -v us="$US" \
        '{n=split($1,a,us); if (n==3 && a[1]=="git" && a[2]=="base_map") print $2}' | sort -u || true)"
    fi
    v="$(yflat "repos${US}$(basename "$dir")" 2>/dev/null || true)"
    [[ -n "$v" ]] && out="$out"$'\n'"$v"
    r="$(remote_name "$dir")"
    if [[ -n "$r" ]]; then
      v="$(git -C "$dir" symbolic-ref --short "refs/remotes/$r/HEAD" 2>/dev/null | sed "s|^$r/||" || true)"
      [[ -n "$v" ]] && out="$out"$'\n'"$v"
    fi
    out="$(printf '%s\n' "$out" | grep -v '^$' | sort -u || true)"
    # Probing through gh costs a network call, so only when nothing else said.
    [[ -n "$out" ]] || out="$(detect_base "$dir" 2>/dev/null || true)"
    printf '%s\n' "$out" | grep -v '^$' || true
  }

  # in_base_heads DIR BRANCH — membership without a pipe: `… | grep -q` trips
  # pipefail, because grep exits on the first match and SIGPIPEs the producer,
  # so a branch that IS a base reported as if it were not.
  in_base_heads() {
    local dir="$1" want="$2" b
    while IFS= read -r b; do
      [[ "$b" == "$want" ]] && return 0
    done < <(base_heads_in "$dir")
    return 1
  }

  # repo_base DIR — the base a PR from DIR targets, for a brand-new branch name.
  repo_base() {
    local dir="$1" v="" r
    if [[ -f "$dir/.sassywares/config.yaml" ]]; then
      v="$(yflat_in "$dir/.sassywares/config.yaml" "git${US}base_map${US}*" 2>/dev/null || true)"
    fi
    [[ -n "$v" ]] || v="$(yflat "repos${US}$(basename "$dir")" 2>/dev/null || true)"
    if [[ -z "$v" ]]; then
      v="$(detect_base "$dir" 2>/dev/null || true)"
      [[ -n "$v" ]] && printf '%s' "$v" && return 0
    fi
    printf '%s' "$v"
  }

  # classify DIR [HEAD] — on-base, on-branch, detached, or unknown.
  classify() {
    local dir="$1" h="$2"
    if [[ -z "$h" ]]; then printf 'detached'; return 0; fi
    if in_base_heads "$dir" "$h"; then printf 'on-base'; else printf 'on-branch'; fi
  }

  # start_point DIR HEAD — the upstream ref a new branch is cut from. Prints
  # "none" when there is no upstream ref: cutting from local HEAD would carry
  # commits stranded on the base, which is the failure this prevents.
  start_point() {
    local dir="$1" h="$2" r
    r="$(remote_name "$dir")"
    if [[ -n "$r" && -n "$h" ]] && git -C "$dir" rev-parse --verify --quiet "refs/remotes/$r/$h" >/dev/null 2>&1; then
      printf '%s/%s' "$r" "$h"
    else
      printf 'none'
    fi
  }

  # unpublished DIR HEAD — commits on the local base that are not upstream.
  # Unknown on error, never 0: an unreadable count must not read as "clean".
  unpublished() {
    local dir="$1" h="$2" r n
    r="$(remote_name "$dir")"
    [[ -n "$r" && -n "$h" ]] || { printf 'unknown'; return 0; }
    git -C "$dir" rev-parse --verify --quiet "refs/remotes/$r/$h" >/dev/null 2>&1 || { printf 'unknown'; return 0; }
    n="$(git -C "$dir" rev-list --count "$r/$h..$h" 2>/dev/null || true)"
    [[ -n "$n" ]] && printf '%s' "$n" || printf 'unknown'
  }

  # decide STATE POLICY START UNPUBLISHED — the action, fail closed.
  decide() {
    local st="$1" pol="$2" start="$3" unp="$4"
    case "$st:$pol" in
      on-branch:*)     printf 'reuse'; return 0 ;;
      on-base:new)     ;;
      on-base:current) printf 'commit-here'; return 0 ;;
      detached:new)    ;;
      *)               printf 'refuse'; return 0 ;;
    esac
    # Cutting needs a known-clean upstream base.
    [[ "$start" == "none" ]] && { printf 'refuse'; return 0; }
    [[ "$unp" == "0" ]] || { printf 'stop-and-ask'; return 0; }
    printf 'create'
  }

  repo_value="$(yflat "git${US}repo" 2>/dev/null || true)"

  [[ -n "$note" ]] && printf 'note: %s\n' "$note"
  printf 'topology: %s\n' "$TOPOLOGY"
  printf 'config: %s\n' "${CONFIG:-none}"
  printf 'configured: %s\n' "${configured:-none}"
  printf 'policy: %s\n' "$policy"

  if [[ "$TOPOLOGY" == "none" || "$repo_value" == "none" ]]; then
    if [[ "$repo_value" == "none" ]]; then
      printf 'state: no-git\naction: refuse\nreason: git.repo is none\n'
    else
      printf 'state: no-git\naction: refuse\nreason: not a git work tree\n'
    fi
    exit 0
  fi

  if [[ "$TOPOLOGY" == "workspace" ]]; then
    # One policy for the whole run, resolved per repo: a run cannot follow two
    # branch policies, so a nested repo that disagrees is reported as drift.
    while IFS= read -r dir; do
      [[ -n "$dir" ]] || continue
      d="$ROOT/$dir"
      h="$(git -C "$d" branch --show-current 2>/dev/null || true)"
      st="$(classify "$d" "$h")"
      sp="$(start_point "$d" "$h")"
      base="$(repo_base "$d")"
      if [[ "$st" == "on-base" ]]; then unp="$(unpublished "$d" "$h")"; else unp=n/a; fi
      printf 'repo %s: head=%s state=%s base=%s start-point=%s unpublished=%s action=%s\n' \
        "$dir" "${h:-none}" "$st" "${base:-none}" "$sp" "$unp" "$(decide "$st" "$policy" "$sp" "$unp")"
      own=""
      if [[ -f "$d/.sassywares/config.yaml" ]]; then
        own="$(yflat_in "$d/.sassywares/config.yaml" "commit${US}branch" 2>/dev/null || true)"
      fi
      [[ -n "$own" && "$own" != "$policy" ]] && printf 'drift %s: commit.branch=%s\n' "$dir" "$own"
    done < <(nested_repos)
    exit 0
  fi

  head="${HEAD_ARG:-$(git -C "$ROOT" branch --show-current 2>/dev/null || true)}"
  actual="$(git -C "$ROOT" branch --show-current 2>/dev/null || true)"
  [[ -n "$HEAD_ARG" && "$HEAD_ARG" != "$actual" ]] && printf 'checked-out: %s\n' "${actual:-none}"
  printf 'head: %s\n' "${head:-none}"

  state="$(classify "$ROOT" "$head")"
  printf 'state: %s\n' "$state"
  start="$(start_point "$ROOT" "$head")"
  unp=n/a
  [[ "$state" == "on-base" ]] && unp="$(unpublished "$ROOT" "$head")"
  printf 'action: %s\n' "$(decide "$state" "$policy" "$start" "$unp")"
  printf 'start-point: %s\n' "$start"
  printf 'unpublished: %s\n' "$unp"

  # pr-base is provisional for a branch that does not exist yet: the name the
  # skill picks can match a base_map family (release/*, hotfix/*) and retarget
  # the PR. Pass --name once the name is known to get the final answer.
  pr_src=config
  if [[ -n "$NAME_ARG" ]]; then
    pr_base="$(base_for_head "$NAME_ARG" 2>/dev/null || true)"
  elif [[ "$state" == "on-base" || "$state" == "detached" ]]; then
    pr_base="$(repo_base "$ROOT")"
  else
    pr_base="$(base_for_head "$head" 2>/dev/null || true)"
  fi
  if [[ -z "$pr_base" ]]; then
    pr_base="$(detect_base "$ROOT" 2>/dev/null || true)"
    pr_src=probed
  fi
  [[ -n "$pr_base" ]] || pr_src=unknown
  printf 'pr-base: %s\n' "$pr_base"
  printf 'pr-base-source: %s\n' "$pr_src"
  printf 'pr-base-final: %s\n' "$( [[ -n "$NAME_ARG" ]] && printf yes || printf no )"
  exit 0
fi

# --- Template sync ---------------------------------------------------------
# The one mode that writes. It computes the same proposal the default mode
# prints, merges the current file onto it (see --sync at the top), and either
# prints the result (dry run, the default) or writes it with --write. The file is
# left untouched when the merge is identical, so a second run is a no-op that
# says so.
if (( SYNC )); then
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
fi

emit_proposal

