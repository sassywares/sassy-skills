# generated_by: sassy-setup@0.19.11
# lib/yaml.sh — the flattened-config readers and the map match both nested
# maps share (git.base_map, hooks.<kind>).
# Sourced by detect.sh. Never sets shell options; reads CONFIG.

# --- config readers -------------------------------------------------------
# The file is flattened to `path<TAB>value` with paths joined by unit separators,
# which is enough to read the two nested maps we own (git.base_map, hooks.pr.*).
# The US constant itself is lib/common.sh's.

yaml_flat() {
  awk -v us="$US" '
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
    # A capture value names the surface, never the thing that takes the picture.
    # Two tiers, because a word can be both a product and an ordinary noun:
    # a capture-product name is rejected anywhere it appears (naming it is naming
    # a tool), while a generic word (`browser`, `driver`, `simulator`) is rejected
    # only when it is the whole value — `the browser` is a tool, but
    # `the browser tab strip settings page` is a surface.
    function norm(low,   v) {
      v = low
      sub(/^(a|an|the)[[:space:]]+/, "", v)
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", v)
      while (v ~ /[[:punct:]]$/) {
        sub(/[[:punct:]]$/, "", v)
        gsub(/[[:space:]]+$/, "", v)
      }
      return v
    }
    function capture_tool(low,   n, words, i, v) {
      n = split(low, words, /[^a-z0-9]+/)
      for (i = 1; i <= n; i++)
        if (words[i] in product) return words[i]
      v = norm(low)
      if (v in generic) return v
      return ""
    }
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
    BEGIN {
      pending = 0; sec = ""; sname = ""; prove = 0; step = ""; incomment = 0
      nunc = 0; noos = 0; subsec = 0
      _n = split("playwright puppeteer selenium cypress appium webdriverio webdriver chromedriver geckodriver browserstack xcuitest maestro detox", _a, " ")
      for (_i = 1; _i <= _n; _i++) product[_a[_i]] = 1
      _n = split("browser driver emulator simulator headless devtools safari chrome chromium chrome-headless firefox webkit mcp", _a, " ")
      for (_i = 1; _i <= _n; _i++) generic[_a[_i]] = 1
      _n = split("tbd todo tba tbc na n/a", _a, " ")
      for (_i = 1; _i <= _n; _i++) placeholder[_a[_i]] = 1
    }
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
      pending = 0; prove = 0; subsec = 0
      sec = $0; sub(/^## +/, "", sec)
      split(sec, parts, /[ \t]+/); sname = parts[1]
      insection[sname] = 1
      next
    }
    # A capture line is resolved per `## ` section, so one under a `### ` subsection
    # is never read. Flag it instead of linting a line no run can act on.
    /^### / { subsec = 1; next }
    /^[0-9]+\. / && index($0, "**Do**") {
      if (pending)
        printf "step %s-%s has no **Expect** line — an unstated check is a suggestion\n", sname, step
      step = $0; sub(/\..*$/, "", step)
      pending = 1; next
    }
    index($0, "**Expect**") { pending = 0; next }
    # Capture is optional and inherited: file level by default, a section value wins.
    # An absent line is legal (capture when the harness can see the surface), `none`
    # is the only refusal, and a refusal without a reason is a guess in the clothes
    # of a verdict. Which tool takes the picture is never the recipe business.
    # Anchored and last among the structural rules: a heading that merely carries
    # the token stays ordinary structural text, and no other check is skipped.
    /^[[:space:]]*\*\*Capture:\*\*/ {
      if (subsec) {
        printf "a **Capture:** line under a \"### \" subsection is never read \342\200\224 put it at file level or inside its \"## \" section\n"
        next
      }
      val = $0; sub(/^[[:space:]]*\*\*Capture:\*\*[[:space:]]*/, "", val)
      low = tolower(val)
      if (val == "")
        printf "a **Capture:** line names the surface to capture (e.g. `the catalog page`) or `none \342\200\224 <reason>`\n"
      else if (low ~ /^none/) {
        rest = substr(low, 5)
        # A reason is words after the refusal: `none`, or a bare dash, is not one.
        if (rest !~ /[[:alnum:]]/)
          printf "**Capture:** none needs a reason \342\200\224 `none \342\200\224 <why this surface cannot be captured>`\n"
      } else {
        v = norm(low)
        if (v !~ /[[:alnum:]]/ || v in placeholder)
          printf "**Capture:** names nothing \342\200\224 say what to capture (e.g. `the catalog page`) or `none \342\200\224 <reason>`\n"
        else {
          t = capture_tool(low)
          if (t != "")
            printf "**Capture:** names a tool (\"%s\"), not a surface \342\200\224 name what to capture instead (e.g. `the catalog page`); the run picks the tool\n", t
        }
      }
      next
    }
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
# head branch, or the goal folder's full name for hooks.goal.
hook_patterns() {
  yaml_flat | awk -F'\t' -v us="$US" -v k="${1:-pr}" '{n=split($1,a,us); if (n==4 && a[1]=="hooks" && a[2]==k) print a[3]}' | sort -u
}

# repo_names — the keys declared under `repos:`, in config order. The one reader
# of the workspace inventory: its callers add the order they need.
repo_names() {
  yaml_flat | awk -F'\t' -v us="$US" '{n=split($1,a,us); if (n==2 && a[1]=="repos") print a[2]}'
}

# hook_points KIND — the single source of point names; empty for an unknown kind.
hook_points() {
  case "$1" in
    pr) printf '%s' "before_create after_create before_merge after_merge" ;;
    push) printf '%s' "after_push" ;;
    work) printf '%s' "before_start" ;;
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
