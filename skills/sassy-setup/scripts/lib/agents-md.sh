# generated_by: sassy-setup@0.19.13
# lib/agents-md.sh — the AGENTS.md routing block and the template merge.
# Sourced by detect.sh. Never sets shell options; reads the paths it set. The
# merge starts from emit_proposal (lib/proposal.sh) from inside a function body,
# so it runs after every module is loaded.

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

# Each scanner distinguishes a clean scan with no match (exit 0, empty output)
# from a read failure (nonzero). grep exits 1 for no match and 2 for an error;
# sed exits nonzero only for an error. Never pipe the scanner into head/cut:
# pipefail would lose the difference, or a partial output would hide the error.
agents_md_open_no() {
  local out rc
  if out="$(grep -n -E "$AGENTS_OPEN_RE" "$1" 2>/dev/null)"; then rc=0; else rc=$?; fi
  (( rc == 1 )) && return 0
  (( rc == 0 )) || return 1
  out="${out%%$'\n'*}"
  printf '%s' "${out%%:*}"
}
agents_md_close_no() {
  local out rc
  if out="$(grep -n -E "$AGENTS_CLOSE_RE" "$1" 2>/dev/null)"; then rc=0; else rc=$?; fi
  (( rc == 1 )) && return 0
  (( rc == 0 )) || return 1
  out="${out%%$'\n'*}"
  printf '%s' "${out%%:*}"
}
agents_md_version() {
  local out rc
  if out="$(sed -n 's/^<!-- sassywares:skills v\([0-9][0-9]*\) -->$/\1/p' "$1" 2>/dev/null)"; then rc=0; else rc=$?; fi
  (( rc == 0 )) || return 1
  printf '%s' "${out%%$'\n'*}"
}
agents_md_shipped_version() { agents_md_version "$AGENTS_ASSET"; }
agents_md_close_version() {
  local out rc
  if out="$(sed -n 's/^<!-- \/sassywares:skills v\([0-9][0-9]*\) -->$/\1/p' "$1" 2>/dev/null)"; then rc=0; else rc=$?; fi
  (( rc == 0 )) || return 1
  printf '%s' "${out%%$'\n'*}"
}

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
  local strategy concepts plans sketches solutions handbooks
  strategy="$(agents_md_artifact strategy "$STRATEGY")"
  concepts="$(agents_md_artifact concepts "$CONCEPTS")"
  plans="$(agents_md_artifact plans "$PLANS")"
  sketches="$(agents_md_artifact sketches "$SKETCHES")"
  solutions="$(agents_md_artifact solutions "$SOLUTIONS")"
  handbooks="$(agents_md_artifact handbooks "$HANDBOOKS")"
  # Values go through the environment, not -v: awk's -v interprets escape
  # sequences, so a configured path with a backslash would lose it.
  SASSY_AGENTS_STRATEGY="$strategy" SASSY_AGENTS_CONCEPTS="$concepts" \
  SASSY_AGENTS_PLANS="$plans" SASSY_AGENTS_SKETCHES="$sketches" \
  SASSY_AGENTS_SOLUTIONS="$solutions" \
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
      sketches = ENVIRON["SASSY_AGENTS_SKETCHES"]
      solutions = ENVIRON["SASSY_AGENTS_SOLUTIONS"]
      handbooks = ENVIRON["SASSY_AGENTS_HANDBOOKS"]
    }
    $0 ~ openre { f = 1 }
    f {
      line = $0
      line = put(line, "{{artifacts.strategy}}", strategy)
      line = put(line, "{{artifacts.concepts}}", concepts)
      line = put(line, "{{artifacts.plans}}", plans)
      line = put(line, "{{artifacts.sketches}}", sketches)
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
# create | append | replace | current | newer | unterminated | mismatch | unreadable | compare-error
agents_md_plan() {
  local target="$ROOT/AGENTS.md" open_no close_no v cv shipped actual expected
  if ! shipped="$(agents_md_shipped_version)"; then
    if [[ -e "$AGENTS_ASSET" ]]; then printf 'compare-error'; else printf 'unreadable'; fi
    return
  fi
  [[ -n "$shipped" ]] || { printf 'unreadable'; return; }
  [[ -f "$target" ]] || { printf 'create'; return; }
  if ! open_no="$(agents_md_open_no "$target")"; then printf 'compare-error'; return; fi
  [[ -n "$open_no" ]] || { printf 'append'; return; }
  if ! close_no="$(agents_md_close_no "$target")"; then printf 'compare-error'; return; fi
  if [[ -z "$close_no" ]] || (( close_no < open_no )); then printf 'unterminated'; return; fi
  if ! v="$(agents_md_version "$target")"; then printf 'compare-error'; return; fi
  if ! cv="$(agents_md_close_version "$target")"; then printf 'compare-error'; return; fi
  [[ -n "$v" && "$v" == "$cv" ]] || { printf 'mismatch'; return; }
  if (( 10#$v < 10#$shipped )); then printf 'replace'; return; fi
  if (( 10#$v > 10#$shipped )); then printf 'newer'; return; fi
  # Compare the extracted text in memory. Reopening /dev/fd for process
  # substitution can be denied even when both source files are readable.
  # Both readers emit a newline-terminated marker block; only its final
  # newline is stripped, equally on both sides, by command substitution.
  if ! actual="$(agents_md_block "$target")" || ! expected="$(agents_md_render)" ||
     [[ -z "$actual" || -z "$expected" ]]; then
    printf 'compare-error'
  elif [ "$actual" = "$expected" ]; then
    printf 'current'
  else
    printf 'replace'
  fi
}

# agents_md_write ACTION RENDERED — the block is the only region touched. The
# file is replaced through a temp in the project root, so a failure never leaves
# a half-written AGENTS.md.
agents_md_write() {
  local action="$1" rendered="$2" target="$ROOT/AGENTS.md" tmp mode rendered_file last
  case "$target" in "$ROOT"/*) ;; *) echo "sync: refusing to write outside the project root: $target" >&2; return 1 ;; esac
  tmp="$(mktemp "$ROOT/.AGENTS.md.XXXXXX")" || return 1
  case "$action" in
    create)
      printf '%s\n' "$rendered" > "$tmp"
      ;;
    append)
      # Never ignore a failed copy: conditional errexit leaves it running with a
      # partial temp and the install would replace the project's file.
      if ! cat "$target" > "$tmp"; then rm -f "$tmp"; return 1; fi
      # Every byte the file already carried is kept; only a separator is added.
      if ! last="$(tail -c 1 "$target")"; then rm -f "$tmp"; return 1; fi
      if [[ -n "$last" ]]; then
        if ! printf '\n' >> "$tmp"; then rm -f "$tmp"; return 1; fi
      fi
      if ! printf '\n%s\n' "$rendered" >> "$tmp"; then rm -f "$tmp"; return 1; fi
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
  local dry="$1" action shipped v rendered
  action="$(agents_md_plan)"
  if ! shipped="$(agents_md_shipped_version)"; then shipped=""; fi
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
      if ! rendered="$(agents_md_render)" || [[ -z "$rendered" ]]; then
        echo "sync: could not render the routing block — AGENTS.md untouched" >&2
        return 1
      fi
      agents_md_write "$action" "$rendered" || { echo "sync: could not write AGENTS.md" >&2; return 1; }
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
    compare-error)
      echo "sync: could not compare the AGENTS.md routing block — AGENTS.md untouched" >&2
      return 1
      ;;
    *)
      echo "sync: no routing-block asset found — AGENTS.md untouched" >&2
      ;;
  esac
  return 0
}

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
  local path="$1" v="$2" key kind rest pat point entry name op
  key="${path//$US/.}"
  case "$key" in
    artifacts.plans|artifacts.solutions|artifacts.handbooks|artifacts.sketches|artifacts.concepts|artifacts.strategy)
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
    knowledge.write|pr.babysit|pr.merge|pr.delete_branch|dogfood.enabled|worktrees.enabled|worktrees.prune)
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
    dogfood.timeout|dogfood.keep)
      [[ "$v" =~ ^[1-9][0-9]*$ ]] ;;
    dogfood.recipe|dogfood.reports)
      case "$v" in ""|/*|~*|.|./) return 1 ;; esac
      escapes_root "$v" && return 1
      return 0 ;;
    dogfood.recipes.*)
      # Workspace only, like repos: a repo config keeps the single `recipe:`.
      # A value is a path inside the project or `false`; the repo-key membership
      # rule is context, not value, so the sync keeps a key only --check judges.
      [[ "$TOPOLOGY" != "repo" ]] || return 1
      case "$v" in
        false) return 0 ;;
        ""|true|yes|no|on|off|/*|~*|.|./) return 1 ;;
      esac
      escapes_root "$v" && return 1
      return 0 ;;
    worktrees.dir)
      [[ -n "$v" ]] ;;
    check.accept)
      # Removed from the schema. A value that was valid when the key existed, or
      # any shape that somehow reached the file, is kept byte for byte by the
      # merge: --check reports the key as a nonblocking cleanup action and never
      # as drift, so the sync must not silently delete the owner's line for them.
      return 0 ;;
    worktrees.create|worktrees.remove)
      ! wt_script_reason "$v" >/dev/null ;;
    worktrees.repos)
      [[ "$TOPOLOGY" == "workspace" && "$v" == "{}" ]] ;;
    worktrees.repos.*)
      [[ "$TOPOLOGY" == "workspace" ]] || return 1
      local member="${key#worktrees.repos.}"
      if [[ "$v" != "{}" ]]; then
        case "$member" in *.create|*.remove) member="${member%.*}" ;; *) return 1 ;; esac
        wt_script_reason "$v" >/dev/null && return 1
      fi
      repo_names | grep -Fxq -- "$member" ;;
    worktrees.groups|worktrees.groups.*)
      [[ "$TOPOLOGY" == "workspace" ]] || return 1
      [[ "$key" != "worktrees.groups" ]] || return 1
      case "$v" in \[*\]) ;; *) return 1 ;; esac
      while IFS= read -r entry; do
        [[ -n "$entry" ]] || continue
        repo_names | grep -Fxq -- "$entry" || return 1
      done < <(list_items "$v")
      return 0 ;;
    tickets.tracker)
      [[ -n "$v" ]] || return 1
      case "$v" in \[*|\{*) return 1 ;; esac
      return 0 ;;
    tickets.operations)
      return 1 ;;
    tickets.operations.*)
      op="${key#tickets.operations.}"
      case " $(ticket_operations) " in *" $op "*) ;; *) return 1 ;; esac
      [[ -z "$(ticket_override_reason "$v")" ]] ;;
    tickets|tickets.*)
      return 1 ;;
    hooks.*)
      kind="${key#hooks.}"; kind="${kind%%.*}"
      case "$kind" in pr|push|work|goal) ;; *) return 1 ;; esac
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
# Keep an existing hooks or tickets block verbatim. The merge must never drop
# an unresolved entry (including one whose skill is visible only from a nested
# context the current sync does not stand in) or turn an operation generic.
function emit_cblock(top,   j) {
  for (j = cbs[top]; j <= cbe[top]; j++) {
    if (ckind[j] == "key") { outfk(crawl[j], cdepth[j], cpath[j]); emitted[cpath[j]] = 1 }
    else if (ckind[j] == "leaf") { outfl(crawl[j], cdepth[j], cpath[j]); emitted[cpath[j]] = 1 }
    else outf(crawl[j])
  }
  cdone[top] = 1
}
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
  # Locate existing active hooks/tickets blocks once, so the merge can carry
  # them over verbatim wherever the proposal puts its corresponding section.
  for (i = 1; i <= cn; i++) {
    if ((ckind[i] == "key" || ckind[i] == "leaf") && cdepth[i] == 0 && (cpath[i] == "hooks" || cpath[i] == "tickets")) {
      top = cpath[i]
      if (ckind[i] == "leaf") { cbs[top] = i; cbe[top] = i; hascb[top] = 1; continue }
      e = i
      for (j = i + 1; j <= cn; j++) {
        if (ckind[j] == "key" || ckind[j] == "leaf") {
          if (cdepth[j] <= cdepth[i]) break
          e = j
        } else if (ckind[j] == "comment" && crawl[j] ~ /^#[ \t]*---/) {
          break
        } else {
          e = j
        }
      }
      cbs[top] = i; cbe[top] = e; hascb[top] = 1
    }
  }
  i = 1
  while (i <= pn) {
    if (pkind[i] == "blank" || pkind[i] == "comment") { outf(praw[i]); i++; continue }
    if ((pkind[i] == "key" || pkind[i] == "example_key") && pdepth[i] == 0 \
        && (ppath[i] in hascb) && !(ppath[i] in cdone)) {
      emit_cblock(ppath[i])
      j = i + 1
      while (j <= pn) {
        if (pkind[j] == "key" && pdepth[j] == 0) break
        if (pkind[j] == "comment" && praw[j] ~ /^#[ \t]*---/) break
        j++
      }
      i = j; continue
    }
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
  local prop acc legacy
  prop="$(mktemp "${TMPDIR:-/tmp}/sassy-sync-proposal.XXXXXX")"
  acc="$(mktemp "${TMPDIR:-/tmp}/sassy-sync-accepted.XXXXXX")"
  emit_proposal > "$prop"
  # The template no longer carries a check: block, so the merge would drop one
  # an older setup wrote. Carry it over verbatim: the proposal gets the block
  # the file already has, never one of its own, and the owner deletes it.
  legacy="$(legacy_check_block "$CONFIG")"
  if [[ -n "$legacy" ]]; then printf '\n%s' "$legacy" >> "$prop"; fi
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
    # A preserved unresolved hooks/tickets line is byte-identical; it is not
    # a replacement, even though --check still reports its drift.
    merged_raw="$(printf '%s\n' "$merged" | leaf_lines /dev/stdin \
      | awk -F'\t' -v p="$p" '$1 == p { print $2; exit }')"
    [[ "$merged_raw" == "$raw" ]] && continue
    replaced="${replaced:+$replaced, }${p//$US/.}"
  done < <(leaf_lines "$CONFIG")
  if [[ -z "$added" && -z "$replaced" ]]; then printf 'refresh the comments'; return; fi
  out=""
  [[ -n "$added" ]] && out="add $added"
  [[ -n "$replaced" ]] && out="${out:+$out; }replace $replaced (not valid today)"
  printf '%s and refresh the comments' "$out"
}
