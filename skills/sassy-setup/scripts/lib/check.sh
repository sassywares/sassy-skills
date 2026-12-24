# generated_by: sassy-setup@0.19.0
# lib/check.sh — the --check mode: validate the config against the tree.
# Sourced by detect.sh. Never sets shell options; reads the paths it set.

mode_check() {
  drift=0
  note() { printf '%s\n' "$*"; }
  bad()  { printf '  drift: %s\n' "$*"; drift=1; }

  # The third class (D1): a finding one command closes. It is never drift — an
  # action never touches the exit status (D6) — it only ends up in the verdict
  # line (D5). Labels are the closed set in references/check.md and are held
  # pipe-joined, so a label may contain a space (`concepts path`).
  action_labels=""   # emitted, unique, order first raised
  action_count=0     # emitted occurrences, so one label twice is two actions
  _list_has() { # <pipe-list> <label> — an empty label is never a member
    [[ -n "$2" ]] || return 1
    case "|$1|" in *"|$2|"*) return 0 ;; esac
    return 1
  }
  _label_add() { # <var-name> <label> — no-op when already present
    local _list="${!1}" _lbl="$2"
    _list_has "$_list" "$_lbl" && return 0
    if [[ -n "$_list" ]]; then printf -v "$1" '%s|%s' "$_list" "$_lbl"
    else printf -v "$1" '%s' "$_lbl"; fi
  }
  # The one helper a finding calls. An unlabelled finding is still an action:
  # it is counted and named under `node`, so a printed action and the verdict
  # that counts it always agree (D15). Every finding is reported on every run:
  # there is no per-project suppression, and declining one is never a failure.
  act() { # <label> <message>
    local _lbl="$1"
    [[ -n "$_lbl" ]] || _lbl="node"
    note "  action: $_lbl — $2"
    _label_add action_labels "$_lbl"
    action_count=$((action_count + 1))
  }
  _labels_display() { printf '%s' "${1//|/, }"; }
  # The one command every finding that closes through a sync names, so the text
  # a user is told to run cannot drift between findings.
  sync_cmd="bash $SELF --root $ROOT --sync --write"

  # The one fact the check needs from a document's frontmatter (D9): the first
  # `---` block's `status:` value, nothing else. The suite has no frontmatter
  # reader because a strategy's status is the only key worth reading here.
  # A closed fence is required: without one, a `status:` in the body or in a
  # fenced example is not this document's status. CRLF, a BOM, leading blank
  # lines, quotes, a trailing comment, and a final line with no newline are all
  # the same document as the plain form.
  _frontmatter_status() { # <file>
    local file="$1" line status="" in_block=0 closed=0 first=1 value
    [[ -f "$file" ]] || return 0
    while IFS= read -r line || [[ -n "$line" ]]; do
      line="${line%$'\r'}"
      if (( first )); then
        line="${line#$'\xef\xbb\xbf'}"
        first=0
      fi
      if (( ! in_block )); then
        [[ -z "${line//[[:space:]]/}" ]] && continue
        [[ "$line" == "---" ]] || return 0
        in_block=1
        continue
      fi
      if [[ "$line" == "---" ]]; then
        closed=1
        break
      fi
      case "$line" in
        status:*)
          value="${line#status:}"
          value="$(printf '%s' "$value" | sed -e 's/[[:space:]]#.*$//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
          case "$value" in
            \"*\") value="${value#\"}"; value="${value%\"}" ;;
            \'*\') value="${value#\'}"; value="${value%\'}" ;;
          esac
          value="$(printf '%s' "$value" | tr '[:upper:]' '[:lower:]')"
          [[ -n "$status" ]] || status="$value"
          ;;
      esac
    done < "$file"
    (( closed )) || return 0
    printf '%s' "$status"
  }

  # A run directory is named YYYYMMDD-HHMMSS: fixed-width, so a lexical sort is
  # chronological. Older runs may carry a legacy `-<label>` suffix; its first 15
  # characters are still the clock id, so the same sort holds and it counts as one
  # run. A new run never writes a label. The reports root holds runs directly
  # (reports/<run-id>); once a workspace run files per repo (reports/<repo>/<run-id>)
  # the level below the root is a bucket, told apart from a run by its name alone.
  # Counting per bucket is the rule either way, so the nesting is a new writer, not
  # a new count.
  is_run_id() {
    local n="$1"
    [[ "$n" =~ ^[0-9]{8}-[0-9]{6}(-[A-Za-z0-9][A-Za-z0-9._-]*)?$ ]]
  }
  dogfood_run_counts() { # <reports-root> -> "<bucket>\t<count>", one per bucket
    local root="$1" d c n cn
    [[ -d "$root" ]] || return 0
    # A `*/` glob only matches directories, and an unmatched one stays literal
    # and fails is_run_id, so neither loop needs a guard of its own.
    for d in "$root"/*/; do
      n="$(basename "$d")"
      if is_run_id "$n"; then
        # `.` is the flat root bucket: a leading empty field would be swallowed
        # by `read`'s IFS whitespace handling, and a sentinel keeps the two
        # layouts on one code path.
        printf '.\t%s\n' "$n"
      else
        for c in "$d"*/; do
          cn="$(basename "$c")"
          is_run_id "$cn" && printf '%s\t%s\n' "$n" "$cn"
        done
      fi
    done | awk -F'\t' '{seen[$1]++} END {for (b in seen) printf "%s\t%d\n", b, seen[b]}' | sort
  }

  # A node checker prints `<drift|note>\t<message>` lines and exits 0; an action
  # is `<action>\t<label>\t<message>`, so the kind it classifies with is never
  # dropped as unknown. The caller owns the verdict, so its exit status is a
  # finding too. Silencing a crash into zero output would read as "nothing to
  # report", which is the one thing a verifier must never mean. On failure the
  # first output line names the crash.
  check_with_node() { # <script> <missing-node note> [args...]
    local script="$1" missing="$2" out first kind rest al am line
    shift 2
    if ! command -v node >/dev/null 2>&1; then
      note "  $missing"
      return 0
    fi
    if out="$(node "$script" "$@" 2>&1)"; then
      while IFS= read -r line; do
        kind="${line%%$'\t'*}"
        rest="${line#*$'\t'}"
        [[ "$line" == *$'\t'* ]] || rest=""
        case "$kind" in
          drift) bad "$rest" ;;
          note)  note "  $rest" ;;
          action)
            al="${rest%%$'\t'*}"; am="${rest#*$'\t'}"
            act "$al" "$am" ;;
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

  # check.accept was removed. An older config may still carry it, and that must
  # not break the run: it is never drift, it is reported as one action that
  # names the deletion, and --sync leaves it byte for byte until its owner does
  # it. There is no suppression left to replace it — every finding is reported
  # on every run.
  if [[ -n "$(legacy_check_block "$CONFIG")" ]]; then
    act "check.accept" "check.accept is gone — findings are reported on every run as nonblocking actions, and nothing accepts one. Delete the 'check:' block from .sassywares/config.yaml"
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
      artifacts.plans|artifacts.solutions|artifacts.handbooks|artifacts.sketches|artifacts.concepts|artifacts.strategy) ;;
      knowledge.read|knowledge.write) ;;
      git.repo|git.remote|git.mirror_branch) ;;
      git.default_branch) ;;                    # has its own message below
      git.base_map.*) ;;
      repos.*) ;;
      commit.branch) ;;
      check.accept) ;;                           # removed key, reported above
      pr.babysit|pr.merge|pr.delete_branch) ;;
      dogfood.enabled|dogfood.recipe|dogfood.reports|dogfood.timeout|dogfood.keep) ;;
      dogfood.recipes|dogfood.recipes.*) ;;      # the map's shape is checked below
      worktrees.enabled|worktrees.prune|worktrees.dir) ;;
      worktrees.groups|worktrees.groups.*|worktrees.copy) ;;
      worktrees.create|worktrees.remove|worktrees.start|worktrees.stop)
        # A single path, no arguments: the script is the lifecycle, so a command
        # line here would define a second place it lives.
        case "$kvalue" in
          \[*|\{*)
            if [[ "$TOPOLOGY" == "workspace" || "$key" == "worktrees.start" || "$key" == "worktrees.stop" ]]; then
              sample="scripts/workspace-worktrees/${key##*.}"
            else
              sample="scripts/worktrees/${key##*.}"
            fi
            bad "$key is a list or block — write one path: $key: $sample" ;;
        esac ;;
      tickets.tracker) ;;                      # shape validated below
      tickets.operations) ;;                   # a map, validated below
      tickets.operations.*) ;;                 # entries validated below
      tickets)
        bad "tickets must be a block with tracker: and operations: — a scalar here configures nothing" ;;
      tickets.*)
        bad "unknown key '$key' under tickets — use tracker or operations.<$(ticket_operations | tr ' ' '|')>" ;;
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
    done < <(repo_names | sort -u)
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
  for kind in pr push work goal; do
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
  # points, hooks.push and hooks.work one each, hooks.goal two; any other point name is a step that
  # never fires. hooks.worktree is reported where the accepted keys are, once.
  while IFS=$'\t' read -r depth hpath; do
    [[ -n "$depth" ]] || continue
    kind="${hpath#hooks$US}"; kind="${kind%%$US*}"
    case "$kind" in
      pr|push|work|goal) ;;
      worktree) continue ;;
      *) bad "hooks kind '$kind' is not one of pr|push|work|goal"; continue ;;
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
    for kind in pr push work; do
      for point in $(hook_points "$kind"); do
        resolved="$(hooks_for_head_point "$HEAD_ARG" "$point" "$kind")"
        note "  head '$HEAD_ARG' → $point: $( [[ -n "$resolved" ]] && printf '%s' "$resolved" || printf 'none' )"
      done
    done
  fi

  # Goal hooks are keyed by the goal folder's full name, not a branch, so they resolve on their own.
  if [[ -n "$GOAL_ARG" ]]; then
    for point in $(hook_points goal); do
      resolved="$(hooks_for_head_point "$GOAL_ARG" "$point" goal)"
      note "  goal '$GOAL_ARG' → $point: $( [[ -n "$resolved" ]] && printf '%s' "$resolved" || printf 'none' )"
    done
  fi

  # artifacts is the one block that fails closed everywhere it is read, so a
  # bad value here is drift, not a note: a typo must not write docs outside the
  # project. Existence is not drift — the directory is created on first write.
  # The keep boundary adds symlink and non-directory checks for sketches only;
  # existing legacy artwork/config destinations keep their old check behavior.
  artifact_symlink() { # <relative path> — any existing component is a symlink
    local rest="$1" cur="$ROOT" part
    while [ -n "$rest" ]; do
      case "$rest" in
        */*) part="${rest%%/*}"; rest="${rest#*/}" ;;
        *) part="$rest"; rest="" ;;
      esac
      cur="$cur/$part"
      [ -L "$cur" ] && return 0
      [ -e "$cur" ] || return 1
    done
    return 1
  }
  for key in plans solutions handbooks sketches concepts strategy; do
    val="$(block_value artifacts "$key" || true)"
    [[ -n "$val" ]] || continue
    case "$val" in
      /*|~*) bad "artifacts.$key '$val' is not relative to the config" ;;
      .|./) bad "artifacts.$key is the project root itself" ;;
      *)
        if escapes_root "$val"; then
          bad "artifacts.$key '$val' walks outside the project"
        elif [[ "$key" == sketches ]] && artifact_symlink "${val#./}"; then
          bad "artifacts.$key '$val' passes through a symlink — refused"
        elif [[ "$val" == */ ]] && [[ "$key" == concepts || "$key" == strategy ]]; then
          bad "artifacts.$key '$val' is a directory — $key is one file (default docs/$key.md)"
        elif path_exists "$val"; then
          if [[ "$key" == sketches && ! -d "$ROOT/$val" ]]; then
            bad "artifacts.$key '$val' exists and is not a directory"
          else
            note "  artifacts.$key: $val (exists)"
          fi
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

  # The one legacy row (D8): the suite wrote CONCEPTS.md at the root before it
  # moved the default under docs/. Moving the file alone would leave
  # knowledge.read pointing at a path that no longer exists, so the action
  # carries the move and both config lines. A root STRATEGY.md is not legacy:
  # only its status is reported below.
  concepts_val="$(block_value artifacts concepts || true)"
  [[ -n "$concepts_val" ]] || concepts_val="$CONCEPTS"
  concepts_val="${concepts_val#./}"
  if [[ "$concepts_val" == "CONCEPTS.md" && -f "$ROOT/CONCEPTS.md" ]]; then
    concepts_readv="$(yflat "knowledge${US}read" || true)"
    concepts_read_names_old=0
    while IFS= read -r concepts_kpath; do
      [[ -n "$concepts_kpath" ]] || continue
      concepts_kpath="${concepts_kpath#./}"
      [[ "$concepts_kpath" == "CONCEPTS.md" ]] && concepts_read_names_old=1
    done < <(list_items "$concepts_readv")
    if (( concepts_read_names_old )); then
      concepts_knowledge="point the knowledge.read entry that names CONCEPTS.md at docs/concepts.md — moving the glossary alone leaves knowledge.read pointing at a file that no longer exists"
    else
      concepts_knowledge="if knowledge.read names CONCEPTS.md anywhere, add docs/concepts.md there — moving the glossary alone leaves knowledge.read pointing at a file that no longer exists"
    fi
    if [[ -e "$ROOT/docs/concepts.md" ]]; then
      act "concepts path" "CONCEPTS.md is the old glossary path — the glossary lives at docs/concepts.md now. docs/concepts.md already exists, so the destination is taken — merge the two by hand, then set 'artifacts.concepts: docs/concepts.md' and $concepts_knowledge"
    else
      if [[ "$TOPOLOGY" == "repo" ]] && git -C "$ROOT" ls-files --error-unmatch -- CONCEPTS.md >/dev/null 2>&1; then
        concepts_move="mkdir -p docs && git mv CONCEPTS.md docs/concepts.md"
      else
        concepts_move="mkdir -p docs && mv CONCEPTS.md docs/concepts.md"
      fi
      act "concepts path" "CONCEPTS.md is the old glossary path — the glossary lives at docs/concepts.md now. Move it: $concepts_move, then set 'artifacts.concepts: docs/concepts.md' and $concepts_knowledge"
    fi
  fi

  # A present strategy with no status, or a draft, is an unfinished document:
  # sassy-strategy closes it. A missing file stays the note the artifacts pass
  # already prints, because nothing has been started. The status is read from
  # the file itself (D9), never inferred, and only from the configured path.
  strategy_val="$(block_value artifacts strategy || true)"
  [[ -n "$strategy_val" ]] || strategy_val="$STRATEGY"
  strategy_norm="${strategy_val#./}"
  if [[ -f "$ROOT/STRATEGY.md" && "$strategy_norm" != "STRATEGY.md" ]]; then
    note "  strategy location: STRATEGY.md is at the root, but artifacts.strategy names '$strategy_val' — both paths are named here, and only '$strategy_val' is read"
  fi
  if [[ -f "$ROOT/$strategy_val" ]]; then
    case "$(_frontmatter_status "$ROOT/$strategy_val")" in
      draft) act "strategy" "the strategy at '$strategy_val' is a draft — sassy-strategy closes it" ;;
      "")    act "strategy" "the strategy at '$strategy_val' has no status — sassy-strategy closes it" ;;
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

  # Worktrees: two switches, one mechanical setting, and the project's own
  # lifecycle scripts. Creating, addressing, and refusing all belong to the
  # scripts, so this validates only what a run reads.
  wt_on="$(block_value worktrees enabled || true)"
  case "$wt_on" in
    "") ;;
    true|false) note "  worktrees.enabled: $wt_on" ;;
    *) bad "worktrees.enabled '$wt_on' must be true|false" ;;
  esac

  wt_cleanup="$(block_value worktrees prune || true)"
  case "$wt_cleanup" in
    "") ;;
    true|false) note "  worktrees.prune: $wt_cleanup" ;;
    *) bad "worktrees.prune '$wt_cleanup' must be true|false" ;;
  esac
  if [[ "$wt_cleanup" == "true" && "$wt_on" != "true" ]]; then
    note "  worktrees.prune with worktrees.enabled: false — no run takes a checkout, so nothing is cleaned up"
  fi

  # Dependency groups and approved root-file copies are workspace-only. A repo
  # has no workspace-level repository selection to group or copy from.
  wt_groups_declared=0
  if yaml_flat "$CONFIG" 2>/dev/null | grep -q "^worktrees${US}groups${US}"; then
    wt_groups_declared=1
  fi
  wt_groups_scalar="$(yflat "worktrees${US}groups" 2>/dev/null || true)"
  wt_copy_raw="$(yflat "worktrees${US}copy" 2>/dev/null || true)"
  wt_shape_bad="$(awk '
    /^worktrees:[[:space:]]*(#.*)?$/ { in_wt=1; sec=""; next }
    in_wt && /^[^[:space:]]/ { in_wt=0; sec="" }
    in_wt {
      line=$0; sub(/#.*/, "", line)
      if (line ~ /^[[:space:]]*$/) next
      if (line ~ /^[[:space:]]+groups:[[:space:]]*$/) { sec="groups"; next }
      if (line ~ /^[[:space:]]+copy:/) {
        sec="copy"
        if (line ~ /^[[:space:]]+copy:[[:space:]]*$/) next
        if (line !~ /^[[:space:]]+copy:[[:space:]]*\[.*\][[:space:]]*$/ && !copy_bad) {
          print "worktrees.copy must be an inline list of root paths — write copy: [AGENTS.md, docs/plans]"; copy_bad=1
        }
        next
      }
      if (line ~ /^[[:space:]]+[A-Za-z_][A-Za-z0-9_.-]*:/) { sec="" }
      if (sec=="groups") {
        if (line ~ /^[[:space:]]*-/ && !groups_bad) { print "worktrees.groups must be a map of group: [repo, ...], not a block list"; groups_bad=1; next }
        if (line ~ /^[[:space:]]+[A-Za-z0-9._-]+:[[:space:]]*$/ && !groups_bad) { print "worktrees.groups must use inline lists — write <group>: [repo1, repo2]"; groups_bad=1; next }
        if (line ~ /^[[:space:]]+[A-Za-z0-9._-]+:/ && line !~ /^[[:space:]]+[A-Za-z0-9._-]+:[[:space:]]*\[.*\][[:space:]]*$/ && !groups_bad) { print "worktrees.groups must use inline lists — write <group>: [repo1, repo2]"; groups_bad=1; next }
      } else if (sec=="copy") {
        if (!copy_bad) { print "worktrees.copy must be an inline list of root paths — write copy: [AGENTS.md, docs/plans]"; copy_bad=1 }
      }
    }' "$CONFIG" 2>/dev/null || true)"
  if [[ "$TOPOLOGY" != "workspace" ]]; then
    (( wt_groups_declared )) || [[ -n "$wt_groups_scalar" ]] \
      && bad "worktrees.groups is workspace-only — this folder is '$TOPOLOGY'"
    [[ -z "$wt_copy_raw" ]] || bad "worktrees.copy is workspace-only — this folder is '$TOPOLOGY'"
  else
    while IFS= read -r shape_line; do
      [[ -n "$shape_line" ]] && bad "$shape_line"
    done <<< "$wt_shape_bad"
    [[ -z "$wt_groups_scalar" ]] || bad "worktrees.groups must be a map of group: [repo, ...], not a scalar"
    while IFS=$'\t' read -r gpath gval; do
      [[ -n "$gpath" ]] || continue
      gname="${gpath##*$US}"
      case "$gname" in
        ""|*[!A-Za-z0-9._-]*) bad "worktrees.groups group name '$gname' must be a simple name"; continue ;;
      esac
      case "$gval" in
        \[*\]) ;;
        *) bad "worktrees.groups.$gname must be an inline list of repos — write $gname: [repo1, repo2]"; continue ;;
      esac
      seen_groups=","
      while IFS= read -r gr; do
        [[ -n "$gr" ]] || continue
        if ! repo_names | grep -Fxq -- "$gr"; then
          bad "worktrees.groups.$gname names repo '$gr', which is not in repos:"
        fi
        case "$seen_groups" in *",$gr,"*) bad "worktrees.groups.$gname lists '$gr' twice" ;; esac
        seen_groups="$seen_groups$gr,"
      done < <(list_items "$gval")
    done < <(yaml_flat "$CONFIG" | awk -F'\t' -v us="$US" '{n=split($1,a,us); if (n==3 && a[1]=="worktrees" && a[2]=="groups") print $1 "\t" $2}')
    if [[ -n "$wt_copy_raw" ]]; then
      copy_seen=""
      while IFS= read -r cpath; do
        [[ -n "$cpath" ]] || continue
        while [[ "$cpath" != "/" && "${cpath%/}" != "$cpath" ]]; do cpath="${cpath%/}"; done
        cpath="${cpath#./}"
        reason_copy=""
        case "$cpath" in
          ""|.|.sassywares|.sassywares/*) reason_copy="is suite-owned or the root itself" ;;
          /*|~*) reason_copy="is not relative to the workspace root" ;;
        esac
        if [[ -z "$reason_copy" ]] && escapes_root "$cpath"; then reason_copy="walks outside the workspace"; fi
        if [[ -z "$reason_copy" ]]; then
          while IFS= read -r rname; do
            [[ -n "$rname" ]] || continue
            case "$cpath" in
              "$rname"|"$rname"/*)
                reason_copy="is a mapped repo (at or beneath '$rname') — repositories are never copied; select it as working or supporting instead" ;;
            esac
            [[ -z "$reason_copy" ]] || break
          done < <(repo_names)
        fi
        if [[ -z "$reason_copy" ]]; then
          while IFS= read -r prev_copy; do
            [[ -n "$prev_copy" ]] || continue
            if [[ "$cpath" == "$prev_copy" || "${cpath#"$prev_copy"/}" != "$cpath" || "${prev_copy#"$cpath"/}" != "$prev_copy" ]]; then
              reason_copy="overlaps worktrees.copy entry '$prev_copy' — keep only the parent path"
              break
            fi
          done <<< "$copy_seen"
        fi
        copy_seen="${copy_seen}${cpath}"$'\n'
        if [[ -z "$reason_copy" ]]; then
          old_ifs="$IFS"; IFS='/'
          for seg in $cpath; do
            case "$seg" in
              .git|.gitmodules|node_modules|vendor|dist|build|coverage|target|.cache|.run|tmp|temp|logs|log|secrets|secret|credentials|credential|*.pem|*.key|*.p12|*.pfx|id_rsa*|id_ed25519*|.env|.env.*|*.log|*.sqlite|*.db)
                reason_copy="contains disallowed secret/runtime/generated component '$seg'" ;;
            esac
            [[ -z "$reason_copy" ]] || break
          done
          IFS="$old_ifs"
        fi
        if [[ -z "$reason_copy" ]]; then
          cur="$ROOT"
          old_ifs="$IFS"; IFS='/'
          for seg in $cpath; do
            cur="$cur/$seg"
            if [[ -L "$cur" ]]; then reason_copy="traverses a symlink"; break; fi
          done
          IFS="$old_ifs"
        fi
        if [[ -z "$reason_copy" && ! -e "$ROOT/$cpath" ]]; then reason_copy="does not exist"; fi
        if [[ -z "$reason_copy" && -d "$ROOT/$cpath" ]]; then
          if [[ -n "$(find "$ROOT/$cpath" -type l -print -quit 2>/dev/null || true)" ]]; then
            reason_copy="contains a symlink"
          elif [[ -n "$(find "$ROOT/$cpath" \( -name .git -o -name .gitmodules -o -name node_modules -o -name vendor -o -name dist -o -name build -o -name coverage -o -name target -o -name .cache -o -name .run -o -name tmp -o -name temp -o -name logs -o -name log -o -name secrets -o -name secret -o -name credentials -o -name credential -o -name '*.pem' -o -name '*.key' -o -name '*.p12' -o -name '*.pfx' -o -name 'id_rsa*' -o -name 'id_ed25519*' -o -name '.env' -o -name '.env.*' -o -name '*.log' -o -name '*.sqlite' -o -name '*.db' \) -print -quit 2>/dev/null || true)" ]]; then
            reason_copy="contains a disallowed secret/runtime/generated or repository path"
          elif [[ -n "$(find "$ROOT/$cpath" ! -type f ! -type d -print -quit 2>/dev/null || true)" ]]; then
            reason_copy="contains an unsupported entry (not a plain file or directory)"
          fi
        fi
        if [[ -n "$reason_copy" ]]; then
          bad "worktrees.copy entry '$cpath' $reason_copy"
        else
          note "  worktrees.copy: $cpath (approved root path)"
        fi
      done < <(list_items "$wt_copy_raw")
    fi
  fi

  # worktrees.create/remove name the project's own lifecycle scripts. A declared
  # path that is missing or not executable degrades to the built-in with a
  # warning at run time (D3), so it is an action here, never drift.
  if [[ "$TOPOLOGY" == "workspace" ]]; then
    wt_folder_label=".sassywares/workspace/worktree"
  else
    wt_folder_label=".sassywares/worktree"
  fi
  for mode in create remove start stop; do
    declared="$(yflat "worktrees${US}${mode}" 2>/dev/null || true)"
    [[ -n "$declared" ]] || continue
    if [[ ( "$mode" == "start" || "$mode" == "stop" ) && "$TOPOLOGY" != "workspace" ]]; then
      bad "worktrees.$mode is workspace-only — this folder is '$TOPOLOGY'"
      continue
    fi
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
      act "worktree-script" "worktrees.$mode '${declared#./}' is missing or not executable — the built-in $wt_folder_label/$mode is used instead. Fix: recreate '${declared#./}', or remove the 'worktrees.$mode' key"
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
  wwt_lib="$ROOT/.sassywares/workspace/worktree/_lib.sh"
  verify_workspace_worktree_set() {
    check_with_node "$SKILL_DIR/scripts/workspace-worktree-check.mjs" \
      "node not found — .sassywares/workspace/worktree is unverified (the skills CLI needs node)" \
      --installed "$ROOT/.sassywares/workspace/worktree" \
      --shipped "$ASSET_WORKSPACE_WORKTREE"
    for helper in create list resume expand start stop reconcile deliver remove; do
      [[ -x "$ROOT/.sassywares/workspace/worktree/$helper" ]] \
        || bad "missing or not executable: .sassywares/workspace/worktree/$helper"
    done
  }

  if [[ "$wt_on" == "true" ]]; then
    if [[ "$TOPOLOGY" == "workspace" ]]; then
      note "  worktrees: selective workspace checkouts use confirmed working/supporting repos and each repo's resolved base"
      wt_canon_path() {
        local p="$1" probe tail=""
        case "$p" in
          "~") p="$HOME" ;;
          "~/"*) p="$HOME/${p#\~/}" ;;
          /*) ;;
          *) p="$ROOT/$p" ;;
        esac
        while [[ "$p" != "/" && "${p%/}" != "$p" ]]; do p="${p%/}"; done
        probe="$p"
        while [[ ! -e "$probe" && "$probe" != "/" ]]; do tail="/$(basename "$probe")$tail"; probe="$(dirname "$probe")"; done
        [[ -d "$probe" ]] && probe="$(cd "$probe" && pwd -P)"
        [[ "$probe" == "/" ]] && printf '/%s' "${tail#/}" || printf '%s%s' "$probe" "$tail"
      }
      wt_dir_raw="$(yflat "worktrees${US}dir" 2>/dev/null || true)"
      wt_dir_raw="${wt_dir_raw:-$HOME/.sassywares/worktrees}"
      wt_dir="$(wt_canon_path "$wt_dir_raw")"
      wt_primary="$(cd "$ROOT" && pwd -P)"
      wt_home="$wt_dir/$(basename "$wt_primary")"
      if [[ -f "$wt_home/.workspace" ]]; then
        wt_owner="$(cat "$wt_home/.workspace" 2>/dev/null || true)"
        if [[ "$wt_owner" != "$wt_primary" && -n "$wt_owner" && -d "$wt_owner" ]]; then
          wt_home="$wt_dir/$(basename "$wt_primary")-$(printf '%s' "$wt_primary" | shasum -a 256 | cut -c1-6)"
        fi
      fi
      wt_home="$(wt_canon_path "$wt_home")"
      if [[ "$wt_dir" == "$wt_primary" || "$wt_dir" == "$wt_primary"/* ]]; then
        bad "worktrees.dir '$wt_dir' is inside the primary workspace '$wt_primary' — choose a path outside it"
      elif [[ "$wt_home" == "$wt_primary" || "$wt_home" == "$wt_primary"/* || "$wt_primary" == "$wt_home" || "$wt_primary" == "$wt_home"/* ]]; then
        bad "workspace worktree home '$wt_home' overlaps the primary workspace '$wt_primary' — choose worktrees.dir outside it"
      fi
      if [[ -z "$(yflat "worktrees${US}create" 2>/dev/null || true)" && -z "$(yflat "worktrees${US}remove" 2>/dev/null || true)" && -z "$(yflat "worktrees${US}start" 2>/dev/null || true)" && -z "$(yflat "worktrees${US}stop" 2>/dev/null || true)" ]]; then
        note "  worktrees: no create/remove/start/stop declared — the built-in .sassywares/workspace/worktree scripts are the fallback"
      fi
      if [[ "$(yflat "commit${US}branch" 2>/dev/null || true)" == "current" ]]; then
        note "  worktrees.enabled with commit.branch: current — a run never cuts a branch, so no run offers a checkout"
      fi
      if [[ -f "$wwt_lib" ]]; then
        verify_workspace_worktree_set
      else
        bad "worktrees.enabled but .sassywares/workspace/worktree/_lib.sh is missing — re-run setup"
      fi
    elif [[ "$TOPOLOGY" == "repo" ]]; then
      note "  worktrees: a checkout is addressed by the project's own stack, and two checkouts running the same app collide"
      if [[ -z "$(yflat "worktrees${US}create" 2>/dev/null || true)" && -z "$(yflat "worktrees${US}remove" 2>/dev/null || true)" ]]; then
        note "  worktrees: no create/remove declared — the built-in .sassywares/worktree/create and .sassywares/worktree/remove scripts are the fallback"
      fi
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
    else
      bad "worktrees.enabled needs a repo or workspace — this folder is '$TOPOLOGY', and a checkout needs git"
    fi
  fi

  # The switch is off, but the tooling is installed: still suite-owned, still
  # read-only, so still compared. Nothing here needs a repo or an enabled switch.
  if [[ "$wt_on" != "true" && "$TOPOLOGY" != "workspace" && -f "$wt_lib" ]]; then
    verify_worktree_set
  fi
  if [[ "$wt_on" != "true" && "$TOPOLOGY" == "workspace" && -f "$wwt_lib" ]]; then
    verify_workspace_worktree_set
  fi

  # Tickets: one optional tracker and per-operation overrides. A tracker without
  # operations uses the harness's connected tools; operations without a tracker
  # would never be offered, so the pair is required. Unlike worktrees.* there is
  # no built-in to fall back to (D18), so an unusable override is drift.
  tk_tracker="$(block_value tickets tracker || true)"
  tk_flat="$(yaml_flat "$CONFIG")"
  tk_ops=0
  printf '%s\n' "$tk_flat" | grep -q "^tickets${US}operations${US}" && tk_ops=1
  if printf '%s\n' "$tk_flat" | ticket_operations_scalar; then
    bad "tickets.operations must be a map of per-operation overrides, not a scalar"
    tk_ops=1
  fi
  if [[ -n "$tk_tracker" ]]; then
    case "$tk_tracker" in
      \[*|\{*) bad "tickets.tracker '$tk_tracker' must be the tracker's name, not a list or block" ;;
      *) note "  tickets.tracker: $tk_tracker" ;;
    esac
  else
    # Discovery, never a gate: ticket work is optional, so an unconfigured
    # project gets the route to set up the tracker it already uses and no
    # finding. It prints with drift and actions too — a note is not conditional
    # on a clean run — and it names no product (D5, D30, D36).
    note "  ticket/issue tracking: not configured — optional, and ticket-less work is unchanged; sassy-ticket sets it up for the tracker you already use, after showing the config change"
    if (( tk_ops )); then
      bad "tickets.operations is configured but tickets.tracker is missing — name the tracker so a run knows it can offer existing/create/skip"
    fi
  fi
  if (( tk_ops )) && [[ -n "$tk_tracker" ]]; then
    while IFS=$'\t' read -r tk_path tk_entry; do
      [[ -n "$tk_path" ]] || continue
      tk_op="${tk_path##*$US}"
      if ! ticket_operation_known "$tk_op"; then
        bad "tickets.operations.$tk_op is not one of: $(ticket_operations)"; continue
      fi
      if tk_reason="$(ticket_override_reason "$tk_entry")" && [[ -n "$tk_reason" ]]; then
        bad "tickets.operations.$tk_op: $tk_reason — fix the override or remove the key; a run never falls back to generic tools"
      else
        case "$tk_entry" in
          skill:*) note "  tickets.operations.$tk_op: skill ${tk_entry#skill:}" ;;
          script:*) note "  tickets.operations.$tk_op: script ${tk_entry#script:}" ;;
        esac
      fi
    done < <(printf '%s\n' "$tk_flat" | awk -F'\t' -v us="$US" '{n=split($1,a,us); if (n==3 && a[1]=="tickets" && a[2]=="operations") print $1 "\t" $2}')
  fi
  # A nested override is not a value the merge can keep, and the resolver must
  # stop rather than read the empty path as "no override" and use generic tools.
  while IFS=$'\t' read -r tk_path tk_entry; do
    [[ -n "$tk_path" ]] || continue
    bad "tickets.operations is malformed at '${tk_path//$US/.}' — each operation is one flat override (skill:<name> [args] or script:<path>), not a nested block; a run never falls back to generic tools"
  done < <(printf '%s\n' "$tk_flat" | ticket_operations_nested_paths)

  # Dogfood is a pointer and a switch, never commands: the recipe holds the
  # procedure and its `Prove it:` step is the verdict. Everything below is
  # structural. A check run never runs the product — a validator that boots an
  # app is a validator nobody runs.
  # The recipe is the project's own document, so it lives in docs/ with the other
  # documents the project edits; .sassywares/ is suite-owned state and never holds
  # project-editable content.
  dg_recipe_default="docs/dogfood.md"
  dg_recipe_legacy=".sassywares/dogfood/recipe.md"
  dg_enabled="$(block_value dogfood enabled || true)"
  dg_recipe="$(block_value dogfood recipe || true)"
  # The repos a workspace inventories — the key set `dogfood.recipes` is keyed by.
  dg_repo_set=" $(repo_names | tr '\n' ' ')"
  # Whether the workspace has already declared the per-repo map. Read here, before
  # any path check, because a leftover legacy file is judged by it: once the map is
  # written the split is user-directed and under way, which is D18's own
  # intermediate state, not a migration that has not started.
  dg_map_declared=0
  if yaml_flat "$CONFIG" 2>/dev/null | grep -q "^dogfood${US}recipes${US}"; then
    dg_map_declared=1
  fi

  # The shape tail both path checks share: relative to the config, never the
  # root itself, never outside the project. One line on stdout, or nothing.
  dg_path_tail() { # <label> <value>
    local label="$1" v="$2"
    case "$v" in
      /*|~*) printf "%s '%s' is not relative to the config\n" "$label" "$v"; return 0 ;;
      .|./) printf '%s is the project root itself\n' "$label"; return 0 ;;
    esac
    escapes_root "$v" && printf "%s '%s' walks outside the project\n" "$label" "$v"
    return 0
  }
  # A recipe file that exists: its structural lint, its secret-shaped scan, and
  # the path note. The map's values and the single recipe differ only by label.
  dg_recipe_file() { # <path> <label>
    local path="$1" label="$2" msg line0
    while IFS= read -r msg; do
      [[ -n "$msg" ]] || continue
      bad "$label $msg"
    done < <(recipe_lint "$ROOT/$path")
    while IFS= read -r line0; do
      [[ -n "$line0" ]] || continue
      bad "$label has a secret-shaped string at line $line0 — env var names only, never a value"
    done < <(grep -nE 'sk-[A-Za-z0-9_-]{16,}|ghp_[A-Za-z0-9]{20,}|AKIA[0-9A-Z]{16}|xox[baprs]-[A-Za-z0-9-]{10,}' "$ROOT/$path" 2>/dev/null | cut -d: -f1)
    note "  $label: $path"
  }

  # The map a workspace must write, built once from repos: so both the combined
  # `recipe:` stop and the pre-P1 legacy-file stop name the same files.
  dg_split_map=""
  dg_split_repos=""
  if [[ "$configured_repo" == "workspace" ]]; then
    for r in $dg_repo_set; do
      dg_split_map="$dg_split_map${dg_split_map:+, }$r: docs/dogfood/$r.md"
      dg_split_repos="$dg_split_repos${dg_split_repos:+, }$r"
    done
    if [[ -z "$dg_split_map" ]]; then
      dg_split_map="<repo>: docs/dogfood/<repo>.md"
      dg_split_repos="<repo>"
    fi
  fi
  dg_split=0
  if [[ "$configured_repo" == "workspace" && -n "$dg_recipe" ]]; then
    # D14/D18: a workspace declares one recipe per repo, keyed by `repos:`, so an
    # agent dogfooding one repo never has to read every other repo's procedure.
    # One combined recipe is the shape the rule replaces, and it is a stop rather
    # than a working fallback — that fallback is how a combined recipe sat in a
    # workspace for a week. The project owns the file, so the finding names the
    # split and the map to write, in prose: a printed `cp` can target its own
    # source (`recipe: docs/dogfood/fe.md`) or overwrite a file the user already
    # finished, and an `rm` would delete a project-owned document. The suite
    # never moves or deletes it.
    dg_split="dogfood.recipe is '$dg_recipe', one combined procedure — a workspace declares one recipe per repo, at docs/dogfood/<repo>.md, as a 'recipes:' map under dogfood: keyed by repos:. Dogfooding is stopped until it is split: create one file per repo ($dg_split_repos) under docs/dogfood/ and carry over only that repo's sections; '$dg_recipe' stays where it is until you decide every section is distributed, and no command here copies or deletes it. Then replace 'recipe: $dg_recipe' with 'recipes:' in .sassywares/config.yaml — $dg_split_map"
    if [[ "$dg_enabled" == "true" ]]; then
      bad "$dg_split"
    else
      note "  $dg_split"
    fi
    # The single-recipe path below is a repo-topology form: nothing else here
    # lints the combined file or claims the per-repo map is missing — the split
    # already says what to write, and nine "no entry for" notes under it would
    # bury the one finding that matters.
    dg_recipe=""
    dg_split=1
  elif [[ "$dg_recipe" == "$dg_recipe_legacy" ]] || { [[ -z "$dg_recipe" ]] && [[ -f "$ROOT/$dg_recipe_legacy" ]]; }; then
    # A recipe still at the old path is a migration, and the project owns the file:
    # the suite never moves it. In a repo topology the finding is the exact move; in
    # a workspace that move would put the combined procedure at the single-repo path,
    # which is the shape P4 replaces — so the workspace form names the per-repo split
    # and prints no command at all, because nothing here copies or deletes a
    # project-owned document. With dogfood on it is a hard stop — a run would keep
    # reading a file the rule no longer calls the recipe, and a planner would write
    # Auto rows against it — while a disabled block is only told, because nothing
    # reads the file and refusing a project that never dogfoods would fail its own
    # close-out selfcheck.
    if [[ "$configured_repo" == "workspace" ]]; then
      dg_legacy_split="the recipe is a project document now, and a workspace keeps one recipe per repo at docs/dogfood/<repo>.md, declared as a 'recipes:' map under dogfood: keyed by repos:. Dogfooding is stopped until it is split: create one file per repo ($dg_split_repos) under docs/dogfood/ and carry over only that repo's sections — you decide which sections belong to which repo; '$dg_recipe_legacy' stays where it is until you decide every section is distributed, and no command here copies or deletes it. Then write 'recipes:' in .sassywares/config.yaml — $dg_split_map"
      # Two states, never one: with no map yet this is the migration stop, but with
      # `recipes:` already written the split is under way and a leftover file is the
      # same note the default path gets — a stop here could only be cleared by
      # deleting a project-owned file the message tells the reader to keep, so a
      # close-out would be impossible mid-migration.
      if (( dg_map_declared )); then
        note "  dogfood.recipe is still '$dg_recipe_legacy' beside the 'recipes:' map — the split may not be finished. Keep it until every section is distributed, then delete it yourself: it is no longer the recipe, and nothing here reads or deletes it."
      elif [[ "$dg_enabled" == "true" ]]; then
        bad "dogfood.recipe is still '$dg_recipe_legacy' — $dg_legacy_split"
      else
        act "dogfood.recipe path" "dogfood.recipe is at the old path '$dg_recipe_legacy' — $dg_legacy_split. dogfood.enabled is false, so nothing reads it; it is split before dogfood is turned on."
      fi
      # Like the combined-recipe stop above: the split already says what to write,
      # so the per-repo missing-entry notes stay out of its way.
      dg_split=1
    else
      dg_move="mkdir -p docs && git mv $dg_recipe_legacy $dg_recipe_default"
      if [[ "$dg_enabled" == "true" ]]; then
        bad "dogfood.recipe is still '$dg_recipe_legacy' — the recipe is a project document now, at '$dg_recipe_default'. Dogfooding is stopped until it moves: $dg_move, then set 'recipe: $dg_recipe_default' under dogfood: in .sassywares/config.yaml"
      else
        act "dogfood.recipe path" "dogfood.recipe is at the old path '$dg_recipe_legacy' — the recipe lives at '$dg_recipe_default' now. dogfood.enabled is false, so nothing reads it; it moves before dogfood is turned on: $dg_move, then set 'recipe: $dg_recipe_default' under dogfood: in .sassywares/config.yaml"
      fi
    fi
    # The old file is not the recipe any more, so nothing below lints it or claims
    # the configured path is a missing recipe: there is exactly one thing to do.
    dg_recipe=""
  elif [[ "$configured_repo" != "workspace" && -z "$dg_recipe" ]] && { [[ "$dg_enabled" == "true" ]] || [[ -f "$ROOT/$dg_recipe_default" ]]; }; then
    # The default path applies even when the key is absent: the scripts use it, so
    # --check must lint what they will actually read. Only for a project that has
    # dogfood on, or a recipe already sitting at the default, to avoid noise.
    dg_recipe="$dg_recipe_default"
  fi
  # Only an explicit key is judged here. An omitted key stays unjudged, as it
  # always was: the default is not assumed, because setup may not have run and
  # --check must not invent drift for a path nobody configured. The limitation
  # is documented in references/dogfood.md.
  dg_reports="$(block_value dogfood reports || true)"
  dg_timeout="$(block_value dogfood timeout || true)"
  dg_keep_raw="$(block_value dogfood keep || true)"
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
    dg_tail="$(dg_path_tail "dogfood.$dkey" "$dpath")"
    [[ -n "$dg_tail" ]] && bad "$dg_tail"
  done
  # One recipe per repo, in one map at the root: never a per-repo config, and
  # never a second place the dogfood keys live. A value is a path inside the
  # project (the same shape recipe and reports are held to) or `false`, which
  # records a repo that is deliberately not dogfooded — turning a repo off by
  # deleting its entry would erase the only record of what dogfooding it means.
  # A key outside `repos:` is a hard error (it names no repo), while a repo
  # absent from the map is only named: most repos in a workspace are never
  # dogfooded, and that is a decision, not drift.
  dg_recipes_root="$(yflat "dogfood${US}recipes" 2>/dev/null || true)"
  dg_recipes_declared=0
  dg_mapped=" "
  # The repos a green run can prune: those whose entry is a procedure.
  dg_live=" "
  if [[ "$configured_repo" != "workspace" ]]; then
    # The map is workspace-only. In a repo config it is a dead block, and a
    # reader would trust it over the single `recipe:` that actually applies.
    if [[ -n "$dg_recipes_root" ]] || yaml_flat "$CONFIG" | grep -q "^dogfood${US}recipes${US}"; then
      bad "dogfood.recipes is workspace-only — git.repo is '${configured_repo:-unset}', so a repo declares one 'recipe:'"
    fi
  elif [[ -n "$dg_recipes_root" ]]; then
    bad "dogfood.recipes '$dg_recipes_root' is one value — write a map keyed by repo: recipes: with '<repo>: docs/dogfood/<repo>.md' per repo, or '<repo>: false' for a repo that is deliberately not dogfooded"
  else
    while IFS=$'\t' read -r rpath rval; do
      [[ -n "$rpath" ]] || continue
      dg_recipes_declared=1
      rkey="${rpath#dogfood${US}recipes${US}}"
      # Mapped is recorded before the value is judged: a block or a malformed
      # value still names the repo, so the one mistake is one finding and the
      # missing-entry note does not tell the reader to add what they just wrote.
      dg_mapped="$dg_mapped${rkey%%$US*} "
      # Recorded before the value is fully judged, like `mapped`: a malformed path
      # is drift on its own line, and silence here would hide an over-quota bucket
      # behind a finding about the same entry.
      case "$rval" in
        false|true|yes|no|on|off|"") ;;
        *) dg_live="$dg_live${rkey%%$US*} " ;;
      esac
      if [[ "$rkey" == *"$US"* ]]; then
        bad "dogfood.recipes.${rkey//$US/.} is a nested block — each repo maps to one file: '${rkey%%$US*}: docs/dogfood/${rkey%%$US*}.md', or false"
        continue
      fi
      case "$dg_repo_set" in
        *" $rkey "*) ;;
        *) bad "dogfood.recipes.$rkey is not a repo — repos: does not list '$rkey', and the map is keyed by the repo folder"; continue ;;
      esac
      # Shape first, and independently of `enabled`: an absolute path, a list,
      # or an empty value is malformed whether dogfood runs or not. Only a
      # missing file is a state a disabled block may leave for the first run.
      case "$rval" in
        false) note "  dogfood.recipes.$rkey: false (deliberately not dogfooded)" ;;
        true|yes|no|on|off) bad "dogfood.recipes.$rkey '$rval' must be a path or false, never on/off" ;;
        "") bad "dogfood.recipes.$rkey '$rval' must be a path or false, never empty — a repo maps to docs/dogfood/$rkey.md, or false when it is deliberately not dogfooded" ;;
        \[* ) bad "dogfood.recipes.$rkey '$rval' must be a path or false, never a list — a repo maps to one file: docs/dogfood/$rkey.md" ;;
        /*|~*|.|./)
           bad "$(dg_path_tail "dogfood.recipes.$rkey" "$rval")" ;;
        *) if escapes_root "$rval"; then
             bad "$(dg_path_tail "dogfood.recipes.$rkey" "$rval")"
           elif [[ "$rval" != "docs/dogfood/$rkey.md" ]]; then
             bad "dogfood.recipes.$rkey '$rval' is not this repo's recipe — a workspace keeps each repo's procedure at 'docs/dogfood/$rkey.md'; move it there and set '$rkey: docs/dogfood/$rkey.md'"
           elif [[ ! -f "$ROOT/$rval" ]]; then
             if [[ "$dg_enabled" == "true" ]]; then
               bad "dogfood.recipes.$rkey '$rval' does not exist — run sassy-dogfood mode:discover"
             else
               note "  dogfood.recipes.$rkey: $rval (written by the first sassy-dogfood run)"
             fi
           else
             dg_recipe_file "$rval" "dogfood.recipes.$rkey"
           fi ;;
      esac
    done < <(yaml_flat "$CONFIG" \
               | awk -F'\t' -v us="$US" '{n=split($1,a,us); if (n>=3 && a[1]=="dogfood" && a[2]=="recipes") print $1 "\t" $2}')

    # A repo with no recipe needs none — most are never dogfooded — so an
    # omission is a note, never drift. `false` is the entry that says the
    # decision was made, which is why a repo that carries one is not named.
    if (( dg_recipes_declared )) || [[ "$dg_split" -eq 0 && "$dg_enabled" == "true" ]]; then
      for rname in $dg_repo_set; do
        case "$dg_mapped" in *" $rname "*) continue ;; esac
        note "  dogfood.recipes has no entry for '$rname' — it is not dogfooded; add '$rname: docs/dogfood/$rname.md' under recipes:, or '$rname: false' if that is deliberate"
      done
    fi
  fi

  # A half-migrated workspace: the map exists but the combined file the split
  # replaces is still on disk, so the split may not have finished. One note and
  # the reader decides — the check never deletes a project-owned document.
  if [[ "$configured_repo" == "workspace" ]] && (( dg_recipes_declared )) && [[ -f "$ROOT/$dg_recipe_default" ]]; then
    note "  docs/dogfood.md still exists beside the 'recipes:' map — the split may not be finished; keep it until every section is distributed, then delete it yourself"
  fi

  if [[ -n "$dg_timeout" ]]; then
    case "$dg_timeout" in
      *[!0-9]*) bad "dogfood.timeout '$dg_timeout' is not a positive integer" ;;
      0) bad "dogfood.timeout is 0 — a procedure that can never finish" ;;
      *) note "  dogfood.timeout: ${dg_timeout}s" ;;
    esac
  fi
  # Retention is a cap on run history, so zero is not a value: a run would prune
  # every report it just wrote, including the one on disk. One predicate, shared
  # with the sync's leaf_ok, because `*[!0-9]*` would accept `010` and `(( ))`
  # would then read it as octal.
  dg_keep="${dg_keep_raw:-10}"
  dg_keep_ok=1
  if [[ "$dg_keep" =~ ^[1-9][0-9]*$ ]]; then
    [[ -z "$dg_keep_raw" ]] || note "  dogfood.keep: $dg_keep runs"
  else
    bad "dogfood.keep '$dg_keep' is not an integer >= 1"
    dg_keep_ok=0
  fi

  # Run history is not config drift: an over-quota reports directory is a note and
  # the check still exits 0. Failing it would let a week of runs block a close-out,
  # and the next green run is what prunes — this check only listens and reports.
  if (( dg_keep_ok )); then
    while IFS=$'\t' read -r dg_bucket dg_count; do
      [[ -n "$dg_count" ]] || continue
      (( dg_count > dg_keep )) || continue
      # A bucket under a repo this workspace does not dogfood is frozen history:
      # no run will ever prune it, so counting it would be one permanent note on
      # every check. The prune there is the user's, by hand.
      #
      # `.` is the flat-root sentinel, so it and an empty bucket name the root
      # reports path, not a repo below it — and in a workspace that legacy flat
      # bucket is a half-migrated layout to move into `reports/<repo>/`, not a
      # bucket any run maintains, so it stays loud instead of being skipped with
      # a repo that is not dogfooded.
      dg_suffix=""
      [[ -z "$dg_bucket" || "$dg_bucket" == "." ]] || dg_suffix="/$dg_bucket"
      if [[ "$configured_repo" == "workspace" && -n "$dg_suffix" ]]; then
        case "$dg_live" in *" $dg_bucket "*) ;; *) continue ;; esac
      fi
      note "  dogfood.reports${dg_suffix} holds $dg_count runs — more than dogfood.keep ($dg_keep); a completed green run prunes the oldest, or prune by hand"
    done < <(dogfood_run_counts "$ROOT/${dg_reports:-.sassywares/dogfood/reports}")
  fi

  # Reports are logs and screenshots. A project that drops the ignore line
  # commits them, and nobody notices until the history is heavy. Probed with a
  # child path: `/reports/` names a directory, so git only matches it when the
  # probe goes through the directory — and the directory may not exist yet.
  # Only an explicit key is judged, and only once a run could actually write
  # there: with dogfood off and no reports directory, setup has not been asked
  # to scaffold one yet, so silence is right — turning dogfood on later raises
  # the drift then, when a run could create reports. An omitted key stays
  # silent even if `enabled` is true: that is a documented limitation, not a
  # clean bill, and setup writes the default line on every repo run instead.
  if [[ "$TOPOLOGY" == "repo" && -n "$dg_reports" ]] \
     && { [[ "$dg_enabled" == "true" ]] || [[ -e "$ROOT/$dg_reports" ]]; }; then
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

  if [[ "$TOPOLOGY" == "repo" && -d "$ROOT/.sassywares/tickets/sessions" ]]; then
    if git -C "$ROOT" check-ignore -q -- ".sassywares/tickets/sessions/observations.jsonl" 2>/dev/null; then
      note "  .sassywares/tickets/sessions is gitignored"
    else
      bad ".sassywares/tickets/sessions is not gitignored — ticket observations must never be committed"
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
      dg_recipe_file "$dg_recipe" dogfood.recipe
    fi
  fi

  # Hooks that cannot fire are an action, not drift: the config is legal, the
  # step just never runs. hooks.push needs `current` in a single remote repo.
  if [[ "$val" == "current" ]]; then
    if hooks_declared pr; then
      act "hooks" "hooks.pr entries are declared but commit.branch is current — no PR, so they never run. Fix: install the skill each dead hooks.pr.<pattern>.<point> entry names, or remove the entry"
    fi
    if hooks_declared push && [[ "$configured_repo" == "workspace" || "$configured_repo" == "none" ]]; then
      act "hooks" "hooks.push entries are declared but git.repo is '$configured_repo' — they never run. Fix: install the skill each dead hooks.push.<pattern>.<point> entry names, or remove the entry"
    fi
  elif hooks_declared push; then
    act "hooks" "hooks.push entries are declared but commit.branch is not current — they never run. Fix: install the skill each dead hooks.push.<pattern>.<point> entry names, or remove the entry"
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
      act "lock" "skills-lock.json is not tracked yet — the setup commit carries it. Fix: git add skills-lock.json"
    fi
    if [[ -e "$ROOT/.claude/skills" ]] && ! git -C "$ROOT" check-ignore -q -- .claude/skills 2>/dev/null; then
      note "  .claude/skills is not gitignored — install-time links may get committed"
    fi
  fi

  # A config can match the tree and still be behind the template: whole blocks,
  # comment layers, and examples a later version added are missing, so the next
  # reader gets a thinner file than the one sassy-setup documents. It is an
  # action, never drift — every value the file declares is valid — and the sync
  # only adds what is missing, so this is the one passing check worth reading.
  template=""
  if template="$(merged_config)"; then
    if [[ "$template" != "$(cat "$CONFIG")" ]]; then
      act "template" "--sync --write would $(sync_phrase "$template") (values the check accepts stay) — run: $sync_cmd"
    fi
  fi

  # The routing block: AGENTS.md is what an agent reads before any skill is
  # invoked. A missing or stale block is an action, never drift — the config is
  # complete without it, and --sync --write is the updater.
  shipped_agents="$(agents_md_shipped_version)"
  case "$(agents_md_plan)" in
    create)
      act "agents-md" "AGENTS.md is missing — --sync --write would create it with routing block v${shipped_agents}" ;;
    append)
      act "agents-md" "AGENTS.md has no routing block — --sync --write would append v${shipped_agents}" ;;
    replace)
      agents_v="$(agents_md_version "$ROOT/AGENTS.md")"
      if [[ "$agents_v" == "$shipped_agents" ]]; then
        act "agents-md" "routing block v${agents_v} differs from this skill's copy — --sync --write replaces it in place"
      else
        act "agents-md" "routing block is v${agents_v}, this skill ships v${shipped_agents} — --sync --write replaces it in place"
      fi ;;
    current)
      note "  agents-md: routing block v${shipped_agents}" ;;
    newer)
      note "  agents-md: routing block is v$(agents_md_version "$ROOT/AGENTS.md"), newer than this skill ships (v${shipped_agents}) — left alone" ;;
    unterminated)
      act "agents-md" "AGENTS.md has an opening sassywares:skills marker with no matching closing marker — delete both markers, then run: $sync_cmd" ;;
    mismatch)
      act "agents-md" "AGENTS.md routing block markers disagree on the version — delete both markers, then run: $sync_cmd" ;;
    *)
      note "  agents-md: routing-block asset not found — AGENTS.md unchecked" ;;
  esac

  if (( drift )); then exit 1; fi

  # One verdict line ends every non-drift run (D5): the class first, so a caller
  # can prefix-match, and every finding by name, so a summariser that quotes the
  # last line has quoted them all. Drift prints none, keeping the old wording and
  # exit 1. Actions-pending stays exit 0 (D6).
  _n="$action_count"
  _verdict="verdict: clean — config matches the tree"
  if (( _n > 0 )); then
    _word="actions"; (( _n == 1 )) && _word="action"
    _verdict="verdict: ${_n} ${_word}, not drift — config matches the tree: $(_labels_display "$action_labels")"
  fi
  note "$_verdict"
  exit 0
}
