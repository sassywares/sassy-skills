#!/usr/bin/env bash
# Shared helpers for selective workspace checkouts.
#
# Installed by sassy-setup under .sassywares/workspace/worktree/. The primary
# workspace remains authoritative: this helper reads its config and stores only
# durable identity, member records, and an approved root-file baseline under
# .sassywares/workspace-worktree/ in each managed workspace.
#
# workspace-worktree-version: 5

set -euo pipefail

# shellcheck disable=SC2034
WW_VERSION="5"
WW_US=$'\037'

ww_fail() { printf '  ✗ %s\n' "$*" >&2; exit 1; }
ww_ok()   { printf '  ✓ %s\n' "$*" >&2; }

ww_flat() {
  awk -v us="$WW_US" '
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
    }' "${1:-$PRIMARY/.sassywares/config.yaml}" 2>/dev/null
}

ww_yget_file() { # <file> <dotted-key>
  ww_flat "$1" | awk -F'\t' -v us="$WW_US" -v k="$2" '
    BEGIN { gsub(/\./, us, k) }
    $1 == k { print $2; exit }
  '
}

ww_yget() { ww_yget_file "$PRIMARY/.sassywares/config.yaml" "$1"; }

ww_cfg() { # <key-under-worktrees> <default>
  local v
  v="$(ww_yget "worktrees.$1" || true)"
  printf '%s' "${v:-$2}"
}

ww_canon_dir() {
  local d="$1"
  [ -d "$d" ] || return 1
  (cd "$d" && pwd -P)
}

ww_find_context() {
  local dir marker cfg
  dir="$(pwd -P)"
  while :; do
    marker="$dir/.sassywares/workspace-worktree/manifest.tsv"
    if [ -f "$marker" ] && [ ! -L "$marker" ]; then
      PRIMARY="$(awk -F'\t' '$1=="primary"{print $2; exit}' "$marker")"
      [ -n "$PRIMARY" ] || ww_fail "managed workspace marker has no primary root: $marker"
      PRIMARY="$(ww_canon_dir "$PRIMARY")" || ww_fail "primary workspace no longer exists: $PRIMARY"
      ROOT="$PRIMARY"
      return 0
    fi
    cfg="$dir/.sassywares/config.yaml"
    if [ -f "$cfg" ] && [ ! -L "$cfg" ]; then
      local repo
      repo="$(ww_yget_file "$cfg" "git.repo" || true)"
      if [ "$repo" = "workspace" ]; then
        PRIMARY="$(cd "$dir" && pwd -P)"
        ROOT="$PRIMARY"
        return 0
      fi
    fi
    [ "$dir" = "/" ] && break
    dir="$(dirname "$dir")"
  done
  ww_fail "not inside a workspace (no git.repo: workspace config found)"
}

ww_check_primary() {
  ww_find_context
  [ -f "$PRIMARY/.sassywares/config.yaml" ] || ww_fail "no config at $PRIMARY/.sassywares/config.yaml"
  [ ! -e "$PRIMARY/.git" ] || ww_fail "$PRIMARY is a git repository, not a workspace"
}

ww_slug() { printf '%s' "$1" | sed -E 's#[/ ]+#-#g; s#[^A-Za-z0-9._-]#-#g'; }

ww_namespace() { # <workspace> <slug>
  printf '%s-%s' "$(basename "$1")" "$2" \
    | tr '[:upper:]' '[:lower:]' \
    | sed -E 's#[^a-z0-9]+#-#g; s#^-+##; s#-+$##'
}

ww_canon_path() { # canonical absolute path, resolving the existing prefix
  local p="$1" probe tail="" parent
  case "$p" in
    "~")   p="$HOME" ;;
    "~/"*) p="$HOME/${p#\~/}" ;;
    /*)    ;;
    *)     p="$PRIMARY/$p" ;;
  esac
  while [ "$p" != "/" ] && [ "${p%/}" != "$p" ]; do p="${p%/}"; done
  probe="$p"
  while [ ! -e "$probe" ] && [ "$probe" != "/" ]; do
    tail="/$(basename "$probe")$tail"
    probe="$(dirname "$probe")"
  done
  if [ -d "$probe" ]; then
    probe="$(cd "$probe" && pwd -P)"
  fi
  if [ "$probe" = "/" ]; then
    printf '/%s' "${tail#/}"
  else
    printf '%s%s' "$probe" "$tail"
  fi
}

ww_paths_overlap() { # <a> <b> — canonical paths overlap either way
  [ "$1" = "$2" ] && return 0
  case "$1" in "$2"/*) return 0 ;; esac
  case "$2" in "$1"/*) return 0 ;; esac
  return 1
}

ww_dir_parent() {
  local dir="$1"
  case "$dir" in
    "~")   dir="$HOME" ;;
    "~/"*) dir="$HOME/${dir#\~/}" ;;
    /*)    ;;
    *)     dir="$PRIMARY/$dir" ;;
  esac
  ww_canon_path "$dir"
}

ww_workspace_home() {
  local dir base cand owner
  dir="$(ww_dir_parent "$(ww_cfg dir "$HOME/.sassywares/worktrees")")"
  base="$(basename "$PRIMARY")"
  cand="$dir/$base"
  if [ -f "$cand/.workspace" ]; then
    owner="$(cat "$cand/.workspace" 2>/dev/null || true)"
    if [ "$owner" != "$PRIMARY" ] && [ -n "$owner" ] && [ -d "$owner" ]; then
      cand="$dir/$base-$(printf '%s' "$PRIMARY" | shasum -a 256 | cut -c1-6)"
    fi
  fi
  printf '%s' "$cand"
}

ww_check_managed_paths() { # <home> <root>
  local primary home root
  primary="$(ww_canon_dir "$PRIMARY")" || ww_fail "primary workspace no longer exists: $PRIMARY"
  home="$(ww_canon_path "$1")"
  root="$(ww_canon_path "$2")"
  if ww_paths_overlap "$home" "$primary"; then
    ww_fail "workspace worktree home '$home' overlaps the primary workspace '$primary' — choose worktrees.dir outside it"
  fi
  if ww_paths_overlap "$root" "$primary"; then
    ww_fail "workspace root '$root' overlaps the primary workspace '$primary' — choose worktrees.dir outside it"
  fi
  case "$root" in
    "$home"/*) ;;
    *) ww_fail "workspace root '$root' is outside its managed home '$home'" ;;
  esac
}

ww_ensure_home() { # <slug>
  local slug="$1" dir home root primary
  dir="$(ww_dir_parent "$(ww_cfg dir "$HOME/.sassywares/worktrees")")"
  primary="$(ww_canon_dir "$PRIMARY")" || ww_fail "primary workspace no longer exists: $PRIMARY"
  [ -L "$dir" ] && ww_fail "worktrees.dir '$dir' is a symlink — refused"
  case "$dir" in
    "$primary"|"$primary"/*) ww_fail "worktrees.dir '$dir' is inside the primary workspace — choose a path outside it" ;;
  esac
  home="$(ww_workspace_home)"
  root="$home/$slug"
  ww_check_managed_paths "$home" "$root"
  [ -L "$home" ] && ww_fail "workspace worktree home '$home' is a symlink — refused"
  mkdir -p "$dir" "$home"
  [ ! -L "$dir" ] || ww_fail "worktrees.dir '$dir' is a symlink — refused"
  [ ! -L "$home" ] || ww_fail "workspace worktree home '$home' is a symlink — refused"
  local tmp="$home/.workspace.tmp.$$"
  printf '%s\n' "$primary" > "$tmp"
  mv "$tmp" "$home/.workspace"
  printf '%s' "$home"
}

# Parse the workspace member map for both setup and the toolbox.
# Each row is name<US>create<US>remove, including empty fields.
ww_member_config() {
  awk -v us="$WW_US" '
    function err(msg) { print "worktrees.repos: " msg > "/dev/stderr"; failed=1; exit 1 }
    function finish() { if (repo!="") print repo us create us remove; repo=create=remove=""; nc=nr=0 }
    function group_error() { print "worktrees.groups must be a map of group: [repo, ...]" > "/dev/stderr"; failed=1; exit 1 }
    {
      line=$0; sub(/#.*/, "", line); sub(/[[:space:]]+$/, "", line)
      if (line=="") next
      if (line ~ /^[^[:space:]]/) {
        if (members) finish()
        wt=(line=="worktrees:"); members=groups=0; top=0; next
      }
      if (!wt) next
      d=match(line, /[^ ]/)-1; body=substr(line,d+1)
      if (body ~ /^\t/) err("indent with spaces")
      if (!top) top=d
      if (d==top) {
        if (members) finish()
        members=groups=0
        if (body=="groups:") groups=1
        else if (body ~ /^groups:/) group_error()
        if (body ~ /^(create|remove):/) {
          key=body; sub(/:.*/, "", key)
          val=body; sub(/^[^:]*: */, "", val)
          if (root_hook[key]++ || val=="" || val ~ /^[\[{]/) {
            print "worktrees." key " must name one relative executable path" > "/dev/stderr"; failed=1; exit 1
          }
        }
        if (body ~ /^repos:/) {
          if (seen++) err("duplicate map")
          if (body=="repos:") { members=1; mi=hi=0 }
          else if (body !~ /^repos: *\{\}$/) err("expected a map of repo names to create/remove scripts or {}")
        }
        if (body ~ /^(copy|start|stop):/) {
          sub(/:.*/, "",body)
          print "worktrees." body " is retired — use workspace create/remove scripts" > "/dev/stderr"; failed=1; exit 1
        }
        next
      }
      if (groups && body !~ /^[A-Za-z0-9._-]+: *\[[^][]*\]$/) group_error()
      if (!members) next
      if (!mi) mi=d
      if (d==mi) {
        finish(); hi=0
        if (body !~ /^[A-Za-z0-9_.-]+:( *\{\})?$/) err("expected a repo name with a script map or {}")
        repo=body; sub(/:.*/, "", repo)
        if (repo=="." || repo==".." || names[repo]++) err("invalid or repeated repo name: " repo)
        empty=(body ~ /\{\}$/)
      } else {
        if (!hi) hi=d
        if (repo=="" || empty || d!=hi || d<=mi || body !~ /^(create|remove): *[^[:space:]]/) err("expected only create/remove paths for " repo)
        val=body; sub(/^[^:]*: */, "", val)
        if (val ~ /^".*"$/) { sub(/^"/,"",val); sub(/"$/,"",val) }
        if (body ~ /^create:/) { if (nc++) err("repeated create for " repo); create=val }
        else { if (nr++) err("repeated remove for " repo); remove=val }
      }
    }
    END { if (!failed) finish() }
  ' "$PRIMARY/.sassywares/config.yaml"
}

ww_hook_path() { # <@root|repo> <create|remove> -> executable or empty
  local scope="$1" op="$2" key val rows row rest base cur part
  if [ "$scope" = "@root" ]; then
    base="$PRIMARY"; key="worktrees.$op"; val="$(ww_yget "$key" || true)"
  else
    ww_repo_known "$scope" || ww_fail "repo '$scope' is not in repos:"
    rows="$(ww_member_config)" || exit 1
    row="$(printf '%s\n' "$rows" | awk -F "$WW_US" -v repo="$scope" '$1==repo{print; exit}')"
    [ -n "$row" ] || ww_fail "repo '$scope' is disabled — not listed in worktrees.repos"
    base="$PRIMARY/$scope"; key="worktrees.repos.$scope.$op"
    rest="${row#*"$WW_US"}"
    if [ "$op" = create ]; then val="${rest%%"$WW_US"*}"; else val="${rest#*"$WW_US"}"; fi
    [ -d "$base" ] && [ ! -L "$base" ] && [ "$(ww_canon_dir "$base")" = "$base" ] \
      || ww_fail "primary repo '$scope' is missing or a symlink"
  fi
  [ -n "$val" ] || return 0
  val="${val#./}"
  case "$val" in ""|/*|~*|*[!A-Za-z0-9_./-]*) ww_fail "$key must name one relative executable path: '$val'" ;; esac
  case "/$val/" in *"/../"*|*"/./"*|*"//"*) ww_fail "$key has an unsafe path: '$val'" ;; esac
  cur="$base"; local IFS=/
  for part in $val; do
    cur="$cur/$part"
    [ ! -L "$cur" ] || ww_fail "$key traverses a symlink: '$cur'"
  done
  [ -f "$cur" ] && [ -x "$cur" ] || ww_fail "$key is missing or not executable: '$cur'"
  printf '%s\n' "$cur"
}

ww_config_validate() { # read-only; no project scripts are executed
  local rows repo name values seen
  rows="$(ww_member_config)" || exit 1
  while IFS="$WW_US" read -r repo _; do
    [ -n "$repo" ] || continue
    ww_hook_path "$repo" create >/dev/null
    ww_hook_path "$repo" remove >/dev/null
  done <<< "$rows"
  ww_hook_path @root create >/dev/null
  ww_hook_path @root remove >/dev/null
  while IFS=$'\t' read -r name values; do
    [ -n "$name" ] || continue
    case "$values" in \[*\]) ;; *) ww_fail "worktrees.groups.$name must use an inline list" ;; esac
    seen=","
    while IFS= read -r repo; do
      [ -n "$repo" ] || continue
      ww_hook_path "$repo" create >/dev/null
      case "$seen" in *",$repo,"*) ww_fail "worktrees.groups.$name lists '$repo' twice" ;; esac
      seen="$seen$repo,"
    done < <(ww_list_items "$values")
  done < <(ww_groups)
}

ww_hook_contract_pinned() { # <root> <branch> <scope> — read-only existing private contract match
  local root="$1" branch="$2" scope="$3" home state base expected create remove
  home="$(ww_workspace_home)"
  [ -d "$home" ] && [ ! -L "$home" ] || return 1
  [ -f "$home/.workspace" ] && [ ! -L "$home/.workspace" ] || return 1
  [ "$(cat "$home/.workspace" 2>/dev/null || true)" = "$PRIMARY" ] || return 1
  home="$(ww_canon_dir "$home")" || return 1
  state="$home/.lifecycle/$(basename "$root")"
  base="$state/$scope/contract"
  [ -d "$state/$scope" ] && [ ! -L "$state/$scope" ] && [ -O "$state/$scope" ] || return 1
  [ -f "$base" ] && [ ! -L "$base" ] && [ -O "$base" ] || return 1
  create="$(ww_hook_path "$scope" create 2>/dev/null)" || return 1
  remove="$(ww_hook_path "$scope" remove 2>/dev/null)" || return 1
  expected="$(printf '%s\n' "$PRIMARY" "$root" "$branch" "$scope" "$create" "$remove" end)"
  [ "$(cat "$base")" = "$expected" ]
}

ww_hook_pair_check() { # <scope> [existing-root existing-branch]
  local scope="$1" existing_root="${2:-}" existing_branch="${3:-}" create remove row key_present key_missing
  if [ "$scope" = "@root" ]; then
    create="$(ww_yget worktrees.create || true)"
    remove="$(ww_yget worktrees.remove || true)"
  else
    row="$(ww_member_config | awk -F "$WW_US" -v repo="$scope" '$1==repo{print; exit}')" || exit 1
    if [ -n "$row" ]; then
      create="${row#*"$WW_US"}"; create="${create%%"$WW_US"*}"
      remove="${row#*"$WW_US"}"; remove="${remove#*"$WW_US"}"
    else
      create=""; remove=""
    fi
  fi
  if [ -n "$create" ] && [ -n "$remove" ]; then return 0; fi
  if [ -z "$create" ] && [ -z "$remove" ]; then return 0; fi
  if [ -n "$existing_root" ] && ww_hook_contract_pinned "$existing_root" "$existing_branch" "$scope"; then return 0; fi
  if [ "$scope" = "@root" ]; then
    if [ -n "$create" ]; then key_present="worktrees.create"; key_missing="worktrees.remove"
    else key_present="worktrees.remove"; key_missing="worktrees.create"; fi
  else
    if [ -n "$create" ]; then key_present="worktrees.repos.$scope.create"; key_missing="worktrees.repos.$scope.remove"
    else key_present="worktrees.repos.$scope.remove"; key_missing="worktrees.repos.$scope.create"; fi
  fi
  ww_fail "$key_present is declared without $key_missing — workspace lifecycle hooks are a create/remove pair for each scope; declare $key_missing (an explicit no-op script is fine) or remove $key_present"
}

ww_hook_pairs_validate() { # [--existing <root> <branch>] [scope ...] — read-only
  local existing_root="" existing_branch="" scope rows repo
  if [ "${1:-}" = "--existing" ]; then
    [ "$#" -ge 3 ] || ww_fail "internal: --existing needs a root and branch"
    existing_root="$2"; existing_branch="$3"; shift 3
  fi
  if [ "$#" -gt 0 ]; then
    for scope in "$@"; do ww_hook_pair_check "$scope" "$existing_root" "$existing_branch"; done
    return 0
  fi
  ww_hook_pair_check @root "$existing_root" "$existing_branch"
  rows="$(ww_member_config)" || exit 1
  while IFS="$WW_US" read -r repo _; do
    [ -n "$repo" ] || continue
    ww_hook_pair_check "$repo" "$existing_root" "$existing_branch"
  done <<< "$rows"
}

ww_hook_state() { # <root> <branch> <scope> [record] — outside the editable checkout
  local root="$1" branch="$2" scope="$3" record="${4:-}" home state expected create remove base
  home="$(ww_verify_managed_home "$(dirname "$root")")" || ww_fail "cannot verify workspace lifecycle home"
  state="$home/.lifecycle/$(basename "$root")"
  base="$state/$scope/contract"
  create="$(ww_hook_path "$scope" create)" || exit 1
  remove="$(ww_hook_path "$scope" remove)" || exit 1
  expected="$(printf '%s\n' "$PRIMARY" "$root" "$branch" "$scope" "$create" "$remove" end)"
  local dir
  for dir in "$home/.lifecycle" "$state" "$state/$scope"; do
    if [ ! -e "$dir" ] && [ ! -L "$dir" ] && [ "$record" = record ]; then
      (umask 077; mkdir "$dir") 2>/dev/null || [ -d "$dir" ] \
        || ww_fail "could not initialize workspace lifecycle state: '$dir'"
    fi
    [ -d "$dir" ] && [ ! -L "$dir" ] && [ -O "$dir" ] \
      || ww_fail "workspace lifecycle state is missing or unsafe: '$dir' — retaining '$root'"
  done
  if [ "$record" = record ] && [ ! -e "$base" ] && [ ! -L "$base" ]; then
    (umask 077; set -C; printf '%s\n' "$expected" > "$base") || ww_fail "could not record workspace lifecycle for '$scope'"
  fi
  [ ! -L "$state/$scope" ] && [ -f "$base" ] && [ ! -L "$base" ] && [ -O "$base" ] || ww_fail "missing workspace lifecycle record for '$scope'"
  [ "$(cat "$base")" = "$expected" ] || ww_fail "workspace lifecycle paths for '$scope' changed — restore the approved paths or recover manually"
  WW_HOOK_CREATE="$create"; WW_HOOK_REMOVE="$remove"; WW_HOOK_STATE="$base"
}

ww_call_hook() { # <op> <root> <branch> <scope> <role> <working> <supporting>
  local op="$1" root="$2" branch="$3" scope="$4" role="$5" working="$6" supporting="$7"
  local path="$root" cwd="$PRIMARY" slug script marker
  slug="$(basename "$root")"
  if [ "$scope" != @root ]; then path="$root/$scope"; cwd="$PRIMARY/$scope"; fi
  if [ "$op" = create ]; then script="$WW_HOOK_CREATE"; else script="$WW_HOOK_REMOVE"; fi
  [ -n "$script" ] || return 0
  marker="$WW_HOOK_STATE.$op-ok"
  if [ -f "$marker" ] && [ ! -L "$marker" ] && [ -O "$marker" ] && [ "$(cat "$marker")" = ok ]; then return 0; fi
  [ ! -e "$marker" ] && [ ! -L "$marker" ] || ww_fail "unsafe lifecycle completion marker for '$scope'"
  if ! (cd "$cwd" && WW_PRIMARY="$PRIMARY" WW_ROOT="$root" WW_BRANCH="$branch" \
      WW_SLUG="$slug" WW_NAMESPACE="$(ww_namespace "$PRIMARY" "$slug")" \
      WW_REPO="$scope" WW_ROLE="$role" WW_WORKING="$working" WW_SUPPORTING="$supporting" \
      WW_PATH="$path" "$script") </dev/null >&2; then
    ww_fail "project-owned $op failed for '$scope' — checkouts and edits retained; retry after correcting the script"
  fi
  (umask 077; set -C; printf 'ok\n' > "$marker") || ww_fail "could not record $op completion for '$scope'"
}

ww_repos() { # name<TAB>base from repos: in primary config
  awk '
    /^[[:space:]]*#/ { next }
    /^repos:[[:space:]]*$/ { in_repos = 1; next }
    !in_repos { next }
    /^[^[:space:]]/ { exit }
    /^[[:space:]]*$/ { next }
    {
      line = $0
      sub(/^[[:space:]]+/, "", line)
      dir = line; sub(/:.*/, "", dir)
      base = line; sub(/^[^:]*:[[:space:]]*/, "", base); sub(/[[:space:]]+#.*$/, "", base)
      if (dir != "" && base != "") printf "%s\t%s\n", dir, base
    }
  ' "$PRIMARY/.sassywares/config.yaml"
}

ww_repo_known() {
  local want="$1" n b
  while IFS=$'\t' read -r n b; do
    [ "$n" = "$want" ] && return 0
  done < <(ww_repos)
  return 1
}

ww_base_map_file() { # <file> <head>
  local file="$1" head="$2"
  [ -f "$file" ] || return 0
  ww_flat "$file" | awk -F'\t' -v us="$WW_US" -v head="$head" '
    $1 ~ ("^git" us "base_map" us) {
      key=$1; sub("^git" us "base_map" us, "", key)
      val=$2
      if (key == head) exact=val
      else if (key == "*") star=val
      else if (key ~ /\*$/) {
        stem=key; sub(/\*$/, "", stem)
        if (index(head, stem) == 1 && length(stem) >= bestlen) { best=val; bestlen=length(stem) }
      }
    }
    END {
      if (exact != "") print exact
      else if (best != "") print best
      else if (star != "") print star
    }'
}

ww_repo_base() { # <repo> <head>
  local repo="$1" head="$2" nested v="" n b
  nested="$PRIMARY/$repo/.sassywares/config.yaml"
  v="$(ww_base_map_file "$nested" "$head" || true)"
  if [ -z "$v" ]; then
    while IFS=$'\t' read -r n b; do
      [ "$n" = "$repo" ] && v="$b"
    done < <(ww_repos)
  fi
  printf '%s' "$v"
}

ww_repo_remote() { # <repo>
  local repo="$1" nested v=""
  nested="$PRIMARY/$repo/.sassywares/config.yaml"
  if [ -f "$nested" ]; then
    v="$(ww_yget_file "$nested" "git.repo" || true)"
  fi
  case "$v" in ""|workspace|none) v=origin ;; esac
  printf '%s' "$v"
}

ww_all_configured_bases() {
  local n b nested
  while IFS=$'\t' read -r n b; do
    [ -n "$b" ] && printf '%s\n' "$b"
  done < <(ww_repos)
  while IFS=$'\t' read -r n b; do
    [ -n "$n" ] || continue
    nested="$PRIMARY/$n/.sassywares/config.yaml"
    [ -f "$nested" ] || continue
    ww_flat "$nested" | awk -F'\t' -v us="$WW_US" '
      {p=split($1,a,us); if (p==3 && a[1]=="git" && a[2]=="base_map" && $2!="") print $2}'
  done < <(ww_repos)
}

ww_fetch_base_sha() { # <repo> <remote> <base>
  local repo="$1" remote="$2" base="$3" ref sha
  ref="refs/heads/$base"
  git -C "$PRIMARY/$repo" remote get-url "$remote" >/dev/null 2>&1     || ww_fail "remote '$remote' is not configured in '$repo'"
  sha="$(git -C "$PRIMARY/$repo" ls-remote --heads "$remote" "$ref" 2>/dev/null | awk -v r="$ref" '$2==r{print $1; exit}')"
  if [ "${#sha}" -ne 40 ]; then
    ww_fail "cannot resolve base '$base' from remote '$remote' in '$repo'"
  fi
  case "$sha" in *[!0-9a-f]*) ww_fail "cannot resolve base '$base' from remote '$remote' in '$repo'" ;; esac
  if ! git -C "$PRIMARY/$repo" cat-file -e "$sha^{commit}" 2>/dev/null; then
    git -C "$PRIMARY/$repo" fetch --quiet --no-tags --no-write-fetch-head --refmap= "$remote" "$ref" 2>/dev/null \
      || ww_fail "cannot resolve base '$base' from remote '$remote' in '$repo'"
  fi
  git -C "$PRIMARY/$repo" cat-file -e "$sha^{commit}" 2>/dev/null \
    || ww_fail "base '$base' from remote '$remote' in '$repo' did not resolve to a commit"
  printf '%s' "$sha"
}

ww_list_items() { # inline [a, b] or scalar
  local v="$1"
  v="${v#[}"; v="${v%]}"
  printf '%s\n' "$v" | tr ',' '\n' | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//; s/^"//; s/"$//' | grep -v '^$' || true
}

ww_groups() {
  ww_flat "$PRIMARY/.sassywares/config.yaml" \
    | awk -F'\t' -v us="$WW_US" '{n=split($1,a,us); if (n==3 && a[1]=="worktrees" && a[2]=="groups") print a[3] "\t" $2}'
}

ww_copy_list() { # read directives from root create without running it
  local script
  script="$(ww_hook_path @root create)" || exit 1
  [ -n "$script" ] || return 0
  awk '/^# sassy-worktree-copy:/ { sub(/^# sassy-worktree-copy:[ ]*/, ""); sub(/[ ]+$/, ""); print }' "$script"
}

ww_unsafe_copy_path() { # <relpath> — prints reason if unsafe, else empty
  local p="$1" seg base
  p="${p#./}"
  [ -n "$p" ] || { printf 'is empty'; return 0; }
  case "$p" in
    /*|~*) printf 'is not relative to the workspace root'; return 0 ;;
    "."|"./"|".sassywares"|".sassywares/"*) printf 'is suite-owned or the root itself'; return 0 ;;
  esac
  case "/$p/" in
    *"/../"*|*"/./"*) printf 'walks outside the workspace'; return 0 ;;
  esac
  local oldIFS="$IFS"; IFS='/'
  for seg in $p; do
    base="$seg"
    case "$base" in
      .git|.gitmodules|.sassywares|node_modules|vendor|dist|build|coverage|target|.cache|.run|tmp|temp|logs|log|secrets|secret|credentials|credential|*.pem|*.key|*.p12|*.pfx|id_rsa*|id_ed25519*|.env|.env.*|*.log|*.sqlite|*.db)
        IFS="$oldIFS"; printf "contains disallowed path component '%s'" "$base"; return 0 ;;
    esac
  done
  IFS="$oldIFS"
  return 1
}

ww_copy_surface() { # canonical approved copy rows: rel<TAB>kind; fails closed on invalid surface
  local copy_list
  copy_list="$(ww_copy_list)" || exit 1
  case "$copy_list" in *$'\t'*|*$'\r'*) ww_fail "root create copy directive contains an unsafe character" ;; esac
  local repo_names rel src cur seg bad prev kind reason
  repo_names="$(ww_repos | cut -f1)"
  COPY_SURFACE_SEEN=""
  while IFS= read -r rel; do
    [ -n "$rel" ] || continue
    while [ "$rel" != "/" ] && [ "${rel%/}" != "$rel" ]; do rel="${rel%/}"; done
    reason="$(ww_unsafe_copy_path "$rel" || true)"
    [ -z "$reason" ] || ww_fail "root create copy entry '$rel' $reason"
    while IFS= read -r repo_name; do
      [ -n "$repo_name" ] || continue
      case "$rel" in
        "$repo_name"|"$repo_name"/*)
          ww_fail "root create copy entry '$rel' is a mapped repo (at or beneath '$repo_name') — repositories are never copied; select it as working or supporting instead" ;;
      esac
    done <<< "$repo_names"
    while IFS= read -r prev; do
      [ -n "$prev" ] || continue
      if [ "$rel" = "$prev" ] || [ "${rel#"$prev"/}" != "$rel" ] || [ "${prev#"$rel"/}" != "$prev" ]; then
        ww_fail "root create copy entries '$prev' and '$rel' overlap — keep only the parent path"
      fi
    done <<< "$COPY_SURFACE_SEEN"
    COPY_SURFACE_SEEN="${COPY_SURFACE_SEEN}${rel}"$'\n'
    src="$PRIMARY/$rel"
    [ ! -L "$src" ] || ww_fail "approved copy path '$rel' is a symlink — refused"
    [ -e "$src" ] || ww_fail "approved copy path '$rel' does not exist in the primary workspace"
    cur="$PRIMARY"
    oldIFS="$IFS"; IFS='/'
    for seg in $rel; do
      [ -n "$seg" ] || { IFS="$oldIFS"; ww_fail "approved copy path '$rel' is empty"; }
      cur="$cur/$seg"
      [ ! -L "$cur" ] || { IFS="$oldIFS"; ww_fail "approved copy path '$rel' traverses a symlink — refused"; }
    done
    IFS="$oldIFS"
    if [ -d "$src" ]; then
      bad="$(find "$src" -type l -print -quit 2>/dev/null || true)"
      [ -z "$bad" ] || ww_fail "approved copy directory '$rel' contains a symlink ($bad) — refused"
      while IFS= read -r f; do
        [ -n "$f" ] || continue
        reason="$(ww_unsafe_copy_path "$rel/$f" || true)"
        [ -z "$reason" ] || ww_fail "approved copy directory '$rel' contains disallowed path '$f' ($reason) — narrow the approved set"
      done < <(cd "$src" && find . -mindepth 1 -print | sed 's#^\./##' | LC_ALL=C sort)
      bad="$(find "$src" ! -type f ! -type d -print -quit 2>/dev/null || true)"
      [ -z "$bad" ] || ww_fail "approved copy directory '$rel' contains an unsupported entry '$bad' — refused"
      kind="dir"
    elif [ -f "$src" ]; then
      kind="file"
    else
      ww_fail "approved copy path '$rel' is not a plain file or directory"
    fi
    printf '%s\t%s\n' "$rel" "$kind"
  done <<< "$copy_list"
}

ww_validate_manifest_copy_surface() { # <manifest> [root] — manifest must match primary-approved surface and safe file rows
  local manifest="$1" expected actual exp_sorted act_sorted dup bad line tag rel sha base_rel
  local ctag crel ckind allowed reason
  expected="$(ww_copy_surface)" || exit 1
  bad="$(awk -F'\t' '$1=="copy" && (NF!=3 || $2=="" || ($3!="file" && $3!="dir")) {print NR; exit}' "$manifest")"
  [ -z "$bad" ] || ww_fail "manifest has a malformed copy row at line $bad — refused"
  dup="$(awk -F'\t' '$1=="copy"{c[$2]++; if (c[$2]>1) {print $2; exit}}' "$manifest")"
  [ -z "$dup" ] || ww_fail "manifest repeats approved copy path '$dup' — refused"
  actual="$(awk -F'\t' '$1=="copy"{print $2 "\t" $3}' "$manifest")"
  exp_sorted="$(printf '%s\n' "$expected" | sed '/^$/d' | LC_ALL=C sort)"
  act_sorted="$(printf '%s\n' "$actual" | sed '/^$/d' | LC_ALL=C sort)"
  if [ "$exp_sorted" != "$act_sorted" ]; then
    ww_fail "manifest copy surface does not match the primary-approved root create copy surface — revalidate/recreate before writing"
  fi
  bad="$(awk -F'\t' '$1=="file" && (NF!=4 || $2=="" || $3=="" || $4=="") {print NR; exit}' "$manifest")"
  [ -z "$bad" ] || ww_fail "manifest has a malformed file row at line $bad — refused"
  dup="$(awk -F'\t' '$1=="file"{c[$2]++; if (c[$2]>1) {print $2; exit}}' "$manifest")"
  [ -z "$dup" ] || ww_fail "manifest repeats file row '$dup' — refused"
  while IFS=$'\t' read -r tag rel sha base_rel; do
    [ "$tag" = "file" ] || continue
    case "$rel" in *$'\t'*|*$'\n'*) ww_fail "manifest file row has an unsafe character — refused" ;; esac
    reason="$(ww_unsafe_copy_path "$rel" || true)"
    [ -z "$reason" ] || ww_fail "manifest file row '$rel' $reason — refused"
    [ "$base_rel" = "$rel" ] || ww_fail "manifest file row '$rel' points at a different baseline path '$base_rel' — refused"
    case "$sha" in *[!0-9a-f]*|"") ww_fail "manifest file row '$rel' has an invalid checksum — refused" ;; esac
    [ "${#sha}" -eq 64 ] || ww_fail "manifest file row '$rel' has an invalid checksum length — refused"
    allowed=0
    while IFS=$'\t' read -r ctag crel ckind; do
      [ "$ctag" = "copy" ] || continue
      if [ "$ckind" = "file" ] && [ "$rel" = "$crel" ]; then allowed=1; break; fi
      if [ "$ckind" = "dir" ]; then
        case "$rel" in "$crel"/*) allowed=1; break ;; esac
      fi
    done < <(awk -F'\t' '$1=="copy"{print $1 "\t" $2 "\t" $3}' "$manifest")
    [ "$allowed" = "1" ] || ww_fail "manifest file row '$rel' is outside the approved root create copy surface — refused"
  done < <(awk -F'\t' '$1=="file"{print $1 "\t" $2 "\t" $3 "\t" $4}' "$manifest")
}

ww_verify_managed_home() { # <home> — verifies a primary-owned managed home, prints canonical path
  local home="$1" canon owner
  [ -d "$home" ] && [ ! -L "$home" ] || ww_fail "managed workspace home is missing or a symlink: $home"
  [ -f "$home/.workspace" ] && [ ! -L "$home/.workspace" ] || ww_fail "managed workspace home marker is missing or a symlink: $home"
  owner="$(cat "$home/.workspace" 2>/dev/null || true)"
  [ "$owner" = "$PRIMARY" ] || ww_fail "managed workspace home '$home' belongs to '$owner', not primary '$PRIMARY'"
  canon="$(ww_canon_dir "$home")" || ww_fail "cannot resolve managed workspace home: $home"
  printf '%s' "$canon"
}

ww_github_slug_from_url() { # <remote-url> -> [host/]owner/name, or fail
  local url="$1" body host path owner name
  case "$url" in
    http://*|https://*) body="${url#*://}"; host="${body%%/*}"; path="${body#*/}" ;;
    ssh://*) body="${url#ssh://}"; body="${body#*@}"; host="${body%%/*}"; path="${body#*/}" ;;
    *://*) return 1 ;;
    *@*:*) body="${url#*@}"; host="${body%%:*}"; path="${body#*:}" ;;
    *) return 1 ;;
  esac
  host="${host%%:*}"
  path="${path#/}"; path="${path%/}"; path="${path%.git}"; path="${path#/}"
  case "$path" in */*) ;; *) return 1 ;; esac
  owner="${path%%/*}"; name="${path#*/}"
  case "$name" in */*|""|"."|"..") return 1 ;; esac
  case "$host:$owner:$name" in *[!A-Za-z0-9._:@/-]*) return 1 ;; esac
  [ -n "$host" ] && [ -n "$owner" ] && [ -n "$name" ] || return 1
  if [ "$host" = "github.com" ]; then
    printf '%s/%s' "$owner" "$name"
  else
    printf '%s/%s/%s' "$host" "$owner" "$name"
  fi
}

ww_repo_slug() { # <repo> — GitHub slug unequivocally resolved from the primary repo remote
  local repo="$1" remote url slug
  remote="$(ww_repo_remote "$repo")"
  url="$(git -C "$PRIMARY/$repo" config --get "remote.$remote.url" 2>/dev/null || true)"
  [ -n "$url" ] || url="$(git -C "$PRIMARY/$repo" remote get-url "$remote" 2>/dev/null || true)"
  [ -n "$url" ] || ww_fail "repo '$repo' has no readable remote '$remote' — cannot resolve its GitHub repository"
  slug="$(ww_github_slug_from_url "$url" || true)"
  [ -n "$slug" ] || ww_fail "remote '$remote' of '$repo' is not a GitHub repository URL — live PR proof is unavailable"
  printf '%s' "$slug"
}

ww_pr_url_slug() { # <pr-url> — prints slug, or fails
  local pr="$1" body host path n
  case "$pr" in
    http://*|https://*) body="${pr#*://}"; host="${body%%/*}"; path="${body#*/}" ;;
    *) return 1 ;;
  esac
  host="${host%%:*}"
  path="${path%%\?*}"; path="${path%%#*}"; path="${path%/}"
  case "$path" in */*/*/*) ;; *) return 1 ;; esac
  n="${path##*/}"
  path="${path%/*}"
  [ "${path##*/}" = "pull" ] || return 1
  path="${path%/*}"
  case "$path" in */*) ;; *) return 1 ;; esac
  case "$n" in ''|*[!0-9]*) return 1 ;; esac
  case "$host:$path:$n" in *[!A-Za-z0-9._:@/-]*) return 1 ;; esac
  if [ "$host" = "github.com" ]; then printf '%s' "$path"; else printf '%s/%s' "$host" "$path"; fi
}

ww_verify_pr_merged() { # <repo> <commit> <branch> <base> <pr-url> — live PR proof against primary repo
  local repo="$1" commit="$2" branch="$3" base="$4" pr="$5"
  local slug pr_slug ref json state oid href bref merged url local_ref
  [ -n "$pr" ] || ww_fail "merged delivery requires a concrete --pr <url>"
  slug="$(ww_repo_slug "$repo")"
  pr_slug="$(ww_pr_url_slug "$pr" || true)"
  [ -n "$pr_slug" ] || ww_fail "--pr must be a GitHub pull request URL, got '$pr'"
  [ "$pr_slug" = "$slug" ] || ww_fail "PR repository '$pr_slug' does not match repo '$repo' resolved to '$slug' — cross-repo proof refused"
  command -v gh >/dev/null 2>&1 || ww_fail "gh is required to verify live merge proof for '$repo'"
  json="$(gh pr view "$pr" --repo "$slug" --json state,headRefOid,headRefName,baseRefName,mergedAt,url --jq '[.state,.headRefOid,.headRefName,.baseRefName,(.mergedAt // ""),.url] | @tsv' 2>/dev/null)" \
    || ww_fail "cannot read live PR '$pr' in '$slug' via gh — refusing unproven merge"
  IFS=$'\t' read -r state oid href bref merged url <<< "$json"
  [ "$state" = "MERGED" ] || ww_fail "PR '$pr' is '${state:-unknown}', not MERGED"
  [ -n "$merged" ] && [ "$merged" != "null" ] || ww_fail "PR '$pr' reports MERGED without mergedAt — refusing unproven merge"
  [ "$oid" = "$commit" ] || ww_fail "PR head '${oid:-missing}' does not match delivered commit '$commit' — stale or advanced PR proof refused"
  [ "$href" = "$branch" ] || ww_fail "PR head branch '${href:-missing}' does not match workspace branch '$branch'"
  [ "$bref" = "$base" ] || ww_fail "PR base '${bref:-missing}' does not match recorded base '$base'"
  [ "$url" = "$pr" ] || ww_fail "PR URL '${url:-missing}' does not match supplied proof '$pr'"
  local_ref="$(git -C "$PRIMARY/$repo" rev-parse --verify "refs/heads/$branch^{commit}" 2>/dev/null || true)"
  [ "$local_ref" = "$commit" ] || ww_fail "local feature branch '$branch' in '$repo' is '${local_ref:-missing}', not delivered commit '$commit' — advanced or missing ref refuses merge proof"
}

ww_manifest_field() { # <manifest> <key>
  awk -F'\t' -v k="$2" '$1==k {print $2; exit}' "$1"
}

ww_manifest_role_list() { # <manifest> <working|supporting>
  awk -F'\t' -v role="$2" '$1=="role" && $2==role {print $3; exit}' "$1"
}

ww_manifest_members() { # <manifest> [role]
  awk -F'\t' -v role="${2:-}" '$1=="member" && (role=="" || $2==role) {print $2 "\t" $3 "\t" $4 "\t" $5 "\t" $6}' "$1"
}

ww_selection_matches() { # <manifest> <working> <supporting> <excluded>
  local m="$1"
  [ "$(ww_manifest_role_list "$m" working)" = "$2" ] \
    && [ "$(ww_manifest_role_list "$m" supporting)" = "$3" ] \
    && [ "$(ww_manifest_field "$m" excluded)" = "$4" ]
}

ww_print_env() { # <root> <branch> <slug> <workspace> <working> <supporting>
  local ns v
  for v in "$1" "$2" "$3" "$4" "$5" "$6"; do
    case "$v" in *$'\n'*|*$'\r'*) ww_fail "workspace identity contains a line break — refused" ;; esac
  done
  ns="$(ww_namespace "$4" "$3")"
  # One raw KEY=value per line. No shell quoting/eval contract: callers parse
  # each line with ${line#*=} and validate the known key names.
  printf 'WT_PATH=%s\nWT_BRANCH=%s\nWT_SLUG=%s\nWT_NAMESPACE=%s\n' "$1" "$2" "$3" "$ns"
  printf 'WW_ROOT=%s\nWW_PATH=%s\nWW_BRANCH=%s\nWW_SLUG=%s\nWW_NAMESPACE=%s\nWW_WORKSPACE=%s\n' \
    "$1" "$1" "$2" "$3" "$ns" "$4"
  printf 'WW_WORKING=%s\nWW_SUPPORTING=%s\n' "$5" "$6"
}

ww_member_registered() { # <repo> <canonical path> -> prints branch or (detached)
  git -C "$PRIMARY/$1" worktree list --porcelain 2>/dev/null | awk -v want="$2" '
    /^worktree /{p=$2}
    /^branch /{b=$2; sub(/^refs\/heads\//,"",b); if (p==want) {print b; found=1}}
    /^detached/{if (p==want) {print "(detached)"; found=1}}
    END {exit found?0:1}
  '
}

ww_common_dir() { # <checkout dir>
  local d="$1" raw
  raw="$(git -C "$d" rev-parse --git-common-dir 2>/dev/null)" || return 1
  case "$raw" in
    /*) ;;
    *) raw="$d/$raw" ;;
  esac
  ww_canon_dir "$raw" 2>/dev/null || return 1
}

ww_verify_identity() { # <root> <manifest> [expected-branch]
  local root="$1" manifest="$2" expected_branch="${3:-}" primary m_branch m_slug home canon_root canon_home
  [ -f "$manifest" ] && [ ! -L "$manifest" ] || ww_fail "managed workspace has no readable manifest: $root"
  [ -f "$root/.sassywares/workspace-worktree/identity" ] && [ ! -L "$root/.sassywares/workspace-worktree/identity" ] \
    || ww_fail "managed workspace identity marker is missing or a symlink: $root"
  [ -d "$root" ] && [ ! -L "$root" ] || ww_fail "managed workspace root is missing or a symlink: $root"
  canon_root="$(ww_canon_dir "$root")" || ww_fail "cannot resolve workspace root"
  home="$(ww_workspace_home)"
  canon_home="$(ww_canon_path "$home")"
  case "$canon_root" in
    "$canon_home"/*) ;;
    *) ww_fail "workspace '$canon_root' is outside this workspace's managed home '$canon_home'" ;;
  esac
  primary="$(ww_manifest_field "$manifest" primary)"
  [ "$primary" = "$PRIMARY" ] || ww_fail "workspace identity belongs to '$primary', not this primary workspace '$PRIMARY'"
  [ "$(cat "$canon_root/.sassywares/workspace-worktree/identity" 2>/dev/null || true)" = "$PRIMARY" ] \
    || ww_fail "managed workspace identity marker does not match the primary workspace"
  [ "$(ww_manifest_field "$manifest" schema)" = 2 ] || ww_fail "workspace lifecycle schema is older or unknown — retain and recover with its original toolbox"
  m_branch="$(ww_manifest_field "$manifest" branch)"
  m_slug="$(ww_manifest_field "$manifest" slug)"
  [ -n "$m_branch" ] && [ -n "$m_slug" ] || ww_fail "managed workspace manifest is incomplete"
  [ "$(basename "$canon_root")" = "$m_slug" ] || ww_fail "managed workspace slug '$m_slug' does not match its root '$canon_root'"
  [ -z "$expected_branch" ] || [ "$m_branch" = "$expected_branch" ] \
    || ww_fail "existing workspace '$canon_root' belongs to a different branch ('$m_branch', not '$expected_branch')"
  case "$(ww_manifest_field "$manifest" kind)" in workspace-worktree) ;; *) ww_fail "managed workspace manifest has an unknown kind" ;; esac
  ROOT="$canon_root"
}

ww_branch_holder() { # <repo> <branch> -> path checked out on branch
  git -C "$PRIMARY/$1" worktree list --porcelain 2>/dev/null \
    | awk -v ref="refs/heads/$2" '/^worktree /{p=$2} $0=="branch " ref {print p; exit}'
}

ww_pending_allows_promotion() { # <manifest> <repo>
  local manifest="$1" repo="$2" op w s j
  j="$(dirname "$manifest")/journal.tsv"
  op="$(awk -F'\t' '$1=="pending"{print $2; exit}' "$manifest")"
  [ -n "$op" ] || return 1
  w="$(awk -F'\t' '$1=="pending"{print $3; exit}' "$manifest")"
  s="$(awk -F'\t' '$1=="pending"{print $4; exit}' "$manifest")"
  case ",$w," in *",$repo,"*) ;; *) return 1 ;; esac
  case ",$s," in *",$repo,"*) return 1 ;; esac
  [ -f "$j" ] && [ ! -L "$j" ] || return 1
  awk -F'\t' -v op="$op" -v repo="$repo" '
    $2==op && $3=="promote" && $4==repo && ($5=="started" || $5=="ok") {found=1}
    END {exit found?0:1}
  ' "$j"
}

ww_verify_member() { # <root> <role> <repo> <path> <branch> <start-sha> [allow-ahead] [allow-promotion]
  local root="$1" role="$2" repo="$3" path="$4" m_branch="$5" start="$6" allow_ahead="${7:-}" allow_promo="${8:-}"
  local canon_root canon_path top common_actual common_expected branch head held primary_repo
  canon_root="$(ww_canon_dir "$root")" || ww_fail "cannot resolve workspace root"
  [ -e "$path" ] && [ ! -L "$path" ] || ww_fail "$repo checkout is missing or a symlink: $path"
  canon_path="$(cd "$path" && pwd -P)" || ww_fail "cannot resolve $repo checkout: $path"
  [ "$canon_path" = "$canon_root/$repo" ] || ww_fail "$repo path '$canon_path' does not match managed root layout '$canon_root/$repo'"
  primary_repo="$PRIMARY/$repo"
  [ -d "$primary_repo" ] || ww_fail "mapped repo '$repo' is missing at $primary_repo"
  common_expected="$(ww_common_dir "$primary_repo")" || ww_fail "cannot resolve git common dir for primary repo '$repo'"
  common_actual="$(ww_common_dir "$canon_path")" || ww_fail "$repo checkout at '$path' is not a git checkout"
  [ "$common_actual" = "$common_expected" ] \
    || ww_fail "$repo checkout at '$path' is not linked to the primary repo (common dir '$common_actual', expected '$common_expected')"
  top="$(git -C "$canon_path" rev-parse --show-toplevel 2>/dev/null)" || ww_fail "$repo checkout at '$path' has no git toplevel"
  top="$(cd "$top" && pwd -P)" || ww_fail "cannot resolve $repo checkout toplevel"
  [ "$top" = "$canon_path" ] || ww_fail "$repo checkout toplevel '$top' does not match '$canon_path'"
  branch="$(ww_member_registered "$repo" "$canon_path" || true)"
  if [ "$role" = "working" ]; then
    [ "$branch" = "$m_branch" ] || ww_fail "$repo is not on the workspace feature branch '$m_branch' (found '${branch:-unregistered}')"
  elif [ "$branch" = "$m_branch" ] && [ "$allow_promo" = "allow-promotion" ]; then
    held="$(ww_branch_holder "$repo" "$m_branch" || true)"
    [ "$held" = "$canon_path" ] \
      || ww_fail "supporting repo '$repo' is on '$m_branch' but that branch is held at '${held:-unknown}', not '$canon_path'"
    head="$(git -C "$canon_path" rev-parse HEAD 2>/dev/null || true)"
    [ -n "$head" ] && [ -n "$start" ] \
      && git -C "$canon_path" merge-base --is-ancestor "$start" "$head" 2>/dev/null \
      || ww_fail "supporting repo '$repo' HEAD '${head:-unknown}' does not descend from its recorded base '$start'"
  else
    [ "$branch" = "(detached)" ] || ww_fail "supporting repo '$repo' must stay detached at its base (found '${branch:-unregistered}')"
    head="$(git -C "$canon_path" rev-parse HEAD 2>/dev/null || true)"
    if [ "$allow_ahead" = "allow-ahead" ] && [ -n "$head" ] && [ -n "$start" ] && [ "$head" != "$start" ]; then
      git -C "$canon_path" merge-base --is-ancestor "$start" "$head" 2>/dev/null \
        || ww_fail "supporting repo '$repo' HEAD '${head:-unknown}' does not descend from its recorded base '$start'"
    else
      [ -n "$start" ] && [ "$head" = "$start" ] \
        || ww_fail "supporting repo '$repo' HEAD '${head:-unknown}' does not match its recorded base '$start'"
    fi
  fi
}

ww_verify_workspace() { # <root> <manifest> [allow-partial] [allow-ahead-repo]
  local root="$1" manifest="$2" allow_partial="${3:-}" allow_ahead_repo="${4:-}" m_branch role repo base start path bsha f relf allow_promo
  ww_verify_identity "$root" "$manifest"
  ww_validate_manifest_copy_surface "$manifest" "$root"
  m_branch="$(ww_manifest_field "$manifest" branch)"
  if [ "$allow_partial" != allow-partial ]; then ww_hook_state "$ROOT" "$m_branch" @root; fi
  if [ "$allow_partial" != "allow-partial" ]; then
    [ "$(ww_manifest_field "$manifest" status)" = "complete" ] || ww_fail "workspace '$(ww_manifest_field "$manifest" slug)' is partial — not ready; retry create with the original approved members"
  fi
  while IFS=$'\t' read -r role repo base start path; do
    [ -n "$repo" ] || continue
    [ "$path" = "$ROOT/$repo" ] || ww_fail "$repo path '$path' does not match managed root layout '$ROOT/$repo'"
    if [ "$allow_partial" != allow-partial ]; then ww_hook_state "$ROOT" "$m_branch" "$repo"; fi
    allow_promo=""
    if [ "$role" = "supporting" ] && ww_pending_allows_promotion "$manifest" "$repo"; then
      allow_promo="allow-promotion"
    fi
    if [ -n "$allow_ahead_repo" ] && case ",$allow_ahead_repo," in *",$repo,"*) true ;; *) false ;; esac; then
      ww_verify_member "$ROOT" "$role" "$repo" "$path" "$m_branch" "$start" allow-ahead "$allow_promo"
    else
      ww_verify_member "$ROOT" "$role" "$repo" "$path" "$m_branch" "$start" "" "$allow_promo"
    fi
  done < <(ww_manifest_members "$manifest")
  while IFS=$'\t' read -r rel sha base_rel; do
    [ -n "$rel" ] || continue
    [ -e "$ROOT/$rel" ] && [ ! -L "$ROOT/$rel" ] || ww_fail "approved root file is missing or a symlink: $rel"
    [ -f "$ROOT/.sassywares/workspace-worktree/baseline/$base_rel" ] && [ ! -L "$ROOT/.sassywares/workspace-worktree/baseline/$base_rel" ] \
      || ww_fail "baseline for approved root file is missing or a symlink: $rel"
    bsha="$(shasum -a 256 "$ROOT/.sassywares/workspace-worktree/baseline/$base_rel" | awk '{print $1}')"
    [ "$bsha" = "$sha" ] || ww_fail "baseline checksum for approved root file '$rel' does not match the manifest"
  done < <(awk -F'\t' '$1=="file"{print $2 "\t" $3 "\t" $4}' "$manifest")
  while IFS= read -r relf; do
    [ -n "$relf" ] || continue
    awk -F'\t' -v f="$relf" '$1=="file" && $4==f {found=1} END{exit found?0:1}' "$manifest" \
      || ww_fail "baseline contains an unrecorded file '$relf' — interrupted or tampered state; no files were removed"
  done < <(cd "$ROOT/.sassywares/workspace-worktree/baseline" 2>/dev/null && find . -type f -print | sed 's#^\./##' | sort || true)
}

ww_workspace_manifests() {
  local home root
  home="$(ww_workspace_home)"
  [ -d "$home" ] || return 0
  for root in "$home"/*/; do
    [ -d "$root" ] || continue
    root="${root%/}"
    [ -L "$root" ] && continue
    [ -f "$root/.sassywares/workspace-worktree/manifest.tsv" ] || continue
    [ -f "$root/.sassywares/workspace-worktree/identity" ] || continue
    [ "$(cat "$root/.sassywares/workspace-worktree/identity" 2>/dev/null || true)" = "$PRIMARY" ] || continue
    printf '%s\n' "$root"
  done
}

ww_workspace_record() { # <root> -> slug<TAB>branch<TAB>status<TAB>working<TAB>supporting
  local root="$1" m="$1/.sassywares/workspace-worktree/manifest.tsv" slug branch status working supporting role repo
  slug="$(ww_manifest_field "$m" slug)"
  branch="$(ww_manifest_field "$m" branch)"
  status="$(ww_manifest_field "$m" status)"
  working=""; supporting=""
  while IFS=$'\t' read -r role repo _b _s _p; do
    if [ "$role" = "working" ]; then working="${working:+$working,}$repo"; elif [ "$role" = "supporting" ]; then supporting="${supporting:+$supporting,}$repo"; fi
  done < <(ww_manifest_members "$m")
  printf '%s\t%s\t%s\t%s\t%s' "$slug" "$branch" "$status" "$working" "$supporting"
}

ww_select_workspaces() { # <slug-or-branch>
  local want="$1" root rec slug branch count=0 found="" names=""
  while IFS= read -r root; do
    [ -n "$root" ] || continue
    rec="$(ww_workspace_record "$root")"
    slug="${rec%%$'\t'*}"; rest="${rec#*$'\t'}"; branch="${rest%%$'\t'*}"
    if [ "$slug" = "$want" ] || [ "$branch" = "$want" ] || [ "$(ww_slug "$branch")" = "$want" ]; then
      count=$((count + 1)); found="$root"; names="${names:+$names, }$(printf '%s' "$rec" | cut -f1-2 | tr '\t' '/')"
    fi
  done < <(ww_workspace_manifests)
  [ "$count" -gt 0 ] || { printf '  ✗ no workspace worktree for %s\n' "$want" >&2; exit 3; }
  [ "$count" -eq 1 ] || ww_fail "'$want' matches $count workspace worktrees ($names) — use the branch or a unique slug"
  printf '%s' "$found"
}

ww_lock_write() { # <lock> <token> <operation>
  local tmp="$1/.owner.$$"
  {
    printf 'sassywares-workspace-lock\tv1\n'
    printf 'token\t%s\n' "$2"
    printf 'pid\t%s\n' "$$"
    printf 'host\t%s\n' "$(hostname 2>/dev/null || uname -n)"
    printf 'operation\t%s\n' "$3"
    printf 'started\t%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  } > "$tmp"
  mv "$tmp" "$1/owner"
}

ww_lock_owner_field() { # <lock> <key>
  awk -F'\t' -v k="$2" '$1==k {print $2; exit}' "$1/owner" 2>/dev/null || true
}

ww_lock_release() { # <lock> <token>
  local lock="$1" token="${2:-}" current
  [ -n "$token" ] || return 1
  [ -n "$lock" ] && [ -d "$lock" ] && [ ! -L "$lock" ] || return 0
  current="$(ww_lock_owner_field "$lock" token)"
  [ "$current" = "$token" ] || return 1
  rm -f "$lock/owner" 2>/dev/null || true
  rmdir "$lock" 2>/dev/null || true
}

ww_lock_reclaim_owned_stale() { # <lock> — serialize reclamation; only a same-host dead owner record
  local lock="$1"
  (
    local guard="$1.reclaim" created=0 magic host pid token safe base stale n
    cleanup_guard() {
      [ "$created" = 1 ] || return 0
      rmdir "$guard" 2>/dev/null || true
    }
    trap cleanup_guard EXIT
    trap 'exit 1' HUP INT TERM
    if ! mkdir "$guard" 2>/dev/null; then exit 1; fi
    created=1
    [ -d "$lock" ] && [ ! -L "$lock" ] || exit 1
    [ -f "$lock/owner" ] && [ ! -L "$lock/owner" ] || exit 1
    magic="$(head -n 1 "$lock/owner" 2>/dev/null || true)"
    [ "$magic" = $'sassywares-workspace-lock\tv1' ] || exit 1
    host="$(ww_lock_owner_field "$lock" host)"
    pid="$(ww_lock_owner_field "$lock" pid)"
    token="$(ww_lock_owner_field "$lock" token)"
    [ -n "$host" ] && [ "$host" = "$(hostname 2>/dev/null || uname -n)" ] || exit 1
    case "$pid" in ''|*[!0-9]*) exit 1 ;; esac
    kill -0 "$pid" 2>/dev/null && exit 1
    [ -n "$token" ] || exit 1
    safe="$(printf '%s' "$token" | tr -c 'A-Za-z0-9._-' '_')"
    [ -n "$safe" ] || safe=token
    base="$lock.stale.$safe.$$"
    stale="$base"
    n=0
    while [ -e "$stale" ] || [ -L "$stale" ]; do
      n=$((n + 1))
      stale="$base.$n"
    done
    mv "$lock" "$stale" 2>/dev/null || exit 1
    printf '  ! moved a stale owned lock to %s\n' "$stale" >&2
    exit 0
  )
}

ww_lock_acquire() { # <home> <slug> [operation] — sets WW_LOCK and WW_LOCK_TOKEN in the caller shell
  local home="$1" slug="$2" op="${3:-workspace-operation}" locks lock token
  locks="$home/.locks"
  lock="$locks/$slug.lock"
  mkdir -p "$locks"
  [ -L "$locks" ] && ww_fail "lock directory is a symlink — refused"
  if ! mkdir "$lock" 2>/dev/null; then
    if ww_lock_reclaim_owned_stale "$lock"; then
      mkdir "$lock" 2>/dev/null || ww_fail "another workspace operation is in progress for '$slug' (lock: $lock) — try again after it finishes"
    else
      ww_fail "another workspace operation is in progress for '$slug' (lock: $lock; owner: $(ww_lock_owner_field "$lock" operation | tr -d '\n') pid $(ww_lock_owner_field "$lock" pid | tr -d '\n')) — try again after it finishes"
    fi
  fi
  token="$$-$(date +%s)-${RANDOM:-0}"
  ww_lock_write "$lock" "$token" "$op"
  WW_LOCK="$lock"
  WW_LOCK_TOKEN="$token"
}

ww_journal() { # <root> <op> <action> <repo> <result> [detail]
  local root="$1" op="$2" action="$3" repo="$4" result="$5" detail="${6:-}" jdir
  jdir="$root/.sassywares/workspace-worktree"
  [ -d "$jdir" ] || return 0
  detail="$(printf '%s' "$detail" | tr '\t\n' '  ')"
  printf '%s\t%s\t%s\t%s\t%s\t%s\n' \
    "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$op" "$action" "$repo" "$result" "$detail" \
    >> "$jdir/journal.tsv"
}
