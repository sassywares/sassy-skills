# generated_by: sassy-setup@0.19.16
# lib/agents-md.sh — approved routing block updates only.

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
