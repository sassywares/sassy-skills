# generated_by: sassy-setup@0.19.14
# lib/branch.sh — the --branch mode: resolve commit.branch into the one
# decision the entry skills make before they start.
# Sourced by detect.sh. Never sets shell options; reads the paths it set.

# --- Branch decision -------------------------------------------------------
# Read-only. Resolves commit.branch into the single decision the entry skills
# (sassy-work, sassy-debug) make before they start: cut a branch,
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
}
