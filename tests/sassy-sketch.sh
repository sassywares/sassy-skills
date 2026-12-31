#!/usr/bin/env bash
# Offline assertions for the starcrew-sketch skill: preview/keep/revise contract,
# frontmatter/shape, self-contained same-format assets, and real keep fixtures
# proving local destination resolution and every refusal boundary. No network,
# no real project writes, bash 3.2.
set -u

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)" || exit 1
SKILL="$REPO/skills/starcrew-sketch"
KEEP="$SKILL/scripts/keep"
BOARDS="board-starter.html sample-components.html sample-auth-flow.html sample-onboarding-layout.html sample-empty-state.html sample-notice-placement.html"
SAMPLES="sample-components.html sample-auth-flow.html sample-onboarding-layout.html sample-empty-state.html sample-notice-placement.html"
DETECT="$REPO/skills/starcrew-setup/scripts/detect.sh"
. "$REPO/tests/runtime-user-fixture.sh" --fixture-only sassy-sketch || exit 1
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; [[ -n "${2:-}" ]] && printf '%s\n' "$2" | sed 's/^/     /'; fails=$((fails + 1)); }
check_needles() {
  local label="$1" text="$2" needle missing=""
  shift 2
  for needle in "$@"; do
    grep -qF -- "$needle" <<< "$text" || missing="$missing $needle"
  done
  if [[ -z "$missing" ]]; then pass "$label"
  else fail "$label" "missing:$missing"; fi
}
board_style() { # first shared <style> block
  awk 'BEGIN{n=0} /<style>/{n++} n==1{print} /<\/style>/{if(n==1) exit}' "$1"
}
extra_style() { # second, sample-only <style> block when present
  awk 'BEGIN{n=0} /<style>/{n++} n==2{print} /<\/style>/{if(n==2) exit}' "$1"
}
script_block() { # first inline <script> block
  awk 'BEGIN{n=0} /<script/{n++} n==1{print} /<\/script>/{if(n==1) exit}' "$1"
}
check_patterns() {
  local label="$1" text="$2" pat missing=""
  shift 2
  for pat in "$@"; do
    grep -Eiq -- "$pat" <<< "$text" || missing="$missing $pat"
  done
  if [[ -z "$missing" ]]; then pass "$label"
  else fail "$label" "missing:$missing"; fi
}
expect_rc() { # <label> <expected> <actual>
  if [[ "$3" == "$2" ]]; then pass "$1"; else fail "$1" "expected rc $2, got $3"; fi
}
init_bare_origin_fixture() { # <project-dir> <bare-dir> <branch>
  local proj="$1" bare="$2" branch="$3"
  git init --bare -q "$bare"
  git init -q "$proj"
  git -C "$proj" config user.email "fixture@example.invalid"
  git -C "$proj" config user.name "Fixture"
  git -C "$proj" remote add origin "$bare"
  git -C "$proj" checkout -q -b "$branch"
}

# (a) required files and frontmatter
missing=""
for f in SKILL.md references/preview.md references/keep.md references/plan-keep.md references/revise.md scripts/keep assets/board-starter.html assets/sample-components.html assets/sample-auth-flow.html assets/sample-onboarding-layout.html assets/sample-empty-state.html assets/sample-notice-placement.html; do
  [[ -f "$SKILL/$f" ]] || missing="$missing $f"
done
[[ -x "$KEEP" ]] || missing="$missing executable-scripts/keep"
if [[ -z "$missing" ]]; then pass "(a) skill files exist"; else fail "(a) skill files exist" "missing:$missing"; fi

skill_md="$SKILL/SKILL.md"
expected_hint='argument-hint: "[brief] [mode:preview|keep|revise] [plan:<path>] [preview:<path> | board:<path>] [name:<file.html>]"'
if head -1 "$skill_md" | grep -qx -- '---' \
   && grep -q '^name: starcrew-sketch$' "$skill_md" \
   && grep -q '^description:' "$skill_md" \
   && [[ "$(grep '^argument-hint:' "$skill_md")" == "$expected_hint" ]] \
   && ! grep -Eq '^name: starcrew-sketch$' "$SKILL/assets/board-starter.html"; then
  pass "(b) SKILL.md frontmatter and exact preview/keep/revise/plan argument hint"
else fail "(b) SKILL.md frontmatter and exact preview/keep/revise/plan argument hint" "$(sed -n '1,14p' "$skill_md")"; fi

# (c) explicit pointers, one dispatch reference per outcome, no scope argument
body="$(cat "$skill_md")"
dispatch_ok=1
while IFS= read -r row; do
  printf '%s\n' "$body" | grep -qxF -- "$row" || dispatch_ok=0
done <<'ROWS'
| `mode:keep` (no plan association) | `references/keep.md` | one new immutable file in the project's standalone sketches folder, or a refusal |
| `mode:keep` with `plan:<path>` or a calling plan | `references/plan-keep.md` | one new immutable file in the actual plan's `sketches/`, its relative link handed to `starcrew-plan`, or a refusal |
| `mode:revise` | `references/revise.md` | one fresh temporary candidate, original untouched, nothing retained |
| `mode:preview` (default) | `references/preview.md` | one current temporary board in scratch, presented for feedback |
ROWS
if [[ "$dispatch_ok" -eq 1 ]] \
   && printf '%s' "$body" | grep -q 'references/preview.md' \
   && printf '%s' "$body" | grep -q 'references/keep.md' \
   && printf '%s' "$body" | grep -q 'references/plan-keep.md' \
   && printf '%s' "$body" | grep -q 'references/revise.md' \
   && printf '%s' "$body" | grep -q 'assets/board-starter.html' \
   && printf '%s' "$body" | grep -q 'assets/sample-components.html' \
   && printf '%s' "$body" | grep -q 'assets/sample-auth-flow.html' \
   && printf '%s' "$body" | grep -q 'assets/sample-onboarding-layout.html' \
   && printf '%s' "$body" | grep -q 'assets/sample-empty-state.html' \
   && printf '%s' "$body" | grep -q 'assets/sample-notice-placement.html' \
   && printf '%s' "$body" | grep -q 'scripts/keep' \
   && ! printf '%s' "$body" | grep -qi 'scope:' \
   && ! printf '%s' "$body" | grep -qi 'argument-hint.*scope'; then
  pass "(c) exact outcome dispatch rows, references, keep script and no scope argument"
else fail "(c) exact outcome dispatch rows, references, keep script and no scope argument" "$body"; fi

# (d) preview reference + shared skill rules own the temp-only, offline,
# display-only preview workflow.
ref="$(cat "$SKILL/references/preview.md")"
check_needles "(d) preview workflow documents temp safety, board content, handoff and tweaks" "$body $ref" \
  '/tmp/sassywares/scratch/' 'symlink' 'umask 077' 'Refuse' 'Never write' 'visual notes' 'not approved requirements' 'Review question' 'Exact proposed copy' 'states and transitions' 'display-only' 'No external resources' 'inline CSS' 'Open the file' 'absolute path' 'Tweaks'

# (d2) new-format grounding, comparison, navigation and provenance rules
check_needles "(d2) shared guidance grounds UI, aligns comparisons, and limits board navigation JS" "$body $ref $(cat "$SKILL/references/revise.md")" \
  'existing consented design' 'sanitized screenshot' 'app components' 'reuse the existing design' \
  'illustrative' 'plausible product UI' 'provenance' 'limits' 'never claiming a pixel match' \
  'priority shell' 'controls' 'visual hierarchy' 'functional states' 'fictional sample data' \
  'sensitive data' 'same stage, surface, frame scale, sample data, and copy' 'unless copy itself is the decision' \
  'side-by-side comparison when legible' 'keyboard-accessible tabs' 'data-narrow' 'explicit surface groups are always tabbed' \
  'data-board-tabs' 'data-tablist' 'role="tablist"' 'role="tab"' 'aria-controls' \
  'readable without JavaScript' 'first-party inline board-navigation script' 'no network, API, or persistence' \
  'no product handlers' 'no framework' 'app change' 'behavior change' 'mockups may run full width' 'readable constrained measure'

# (e) HTML files are self-contained: no external resource dependency or markup.
# First-party inline script is allowed only for board navigation; sample-auth-flow
# stays sequential with no script. Safe inline SVG is allowed.
for name in $BOARDS; do
  f="$SKILL/assets/$name"
  bad=""
  grep -Eiq '<link[^>]+href' "$f" && bad="$bad link"
  grep -Eiq '<(img|iframe|video|audio|source|object|embed)\b' "$f" && bad="$bad media"
  stripped="$(sed -E 's#xmlns(:[a-z]+)?="http://www\.w3\.org/[^"]*"##g; s#xmlns(:[a-z]+)?='"'"'http://www\.w3\.org/[^'"'"']*'"'"'##g' "$f")"
  printf '%s' "$stripped" | grep -Eiq 'https?://' && bad="$bad url"
  grep -Eiq '@import' "$f" && bad="$bad css-import"
  if grep -Eiq 'url\(' "$f"; then
    bad_urls="$(grep -Eio 'url\([^)]*\)' "$f" | grep -Ev '^url\([[:space:]]*["'"'"']?#' || true)"
    [[ -n "$bad_urls" ]] && bad="$bad css-url"
  fi
  grep -Eiq '<script[^>]+src' "$f" && bad="$bad script-src"
  grep -Eiq 'src=' "$f" && bad="$bad src"
  grep -Eiq '<form\b' "$f" && bad="$bad form"
  if grep -Eiq 'href=' "$f"; then
    bad_hrefs="$(grep -Eio 'href=["'"'"'][^"'"'"']*' "$f" | grep -Ev '^href=["'"'"']#' || true)"
    [[ -n "$bad_hrefs" ]] && bad="$bad href"
  fi
  grep -Eiq '[[:space:]]on[a-z]+=' "$f" && bad="$bad inline-handler"
  count="$(grep -c '<script' "$f")"
  if [[ "$name" == "sample-auth-flow.html" ]]; then
    [[ "$count" -eq 0 ]] || bad="$bad unexpected-script"
  else
    [[ "$count" -eq 1 ]] || bad="$bad script-count-$count"
  fi
  if [[ -z "$bad" ]]; then pass "(e) $name is self-contained and display-only"
  else fail "(e) $name is self-contained and display-only" "found:$bad"; fi
done

# (f) starter provides the reusable low-fidelity format, width-aware comparison,
# progressive tab structure and shared navigation script.
starter="$(cat "$SKILL/assets/board-starter.html")"
check_needles "(f) starter carries the reusable board format" "$starter" \
  '<!doctype html>' '<style>' 'class="board"' 'class="board-head"' 'class="badge"' 'class="review"' 'class="limits"' 'class="screen-grid"' 'class="comparison"' 'class="wireframe"' \
  'data-board-tabs' 'data-tablist' 'data-narrow' 'role="tablist"' 'role="tab"' 'aria-controls' \
  'Review question' 'Limits' 'Exact proposed copy' 'States' 'Transitions' 'Temporary preview' \
  'Proposed' 'Out of scope' 'aria-disabled="true"'

# (g) all worked samples use the same HTML format and document the decisions.
for name in $SAMPLES; do
  f="$SKILL/assets/$name"
  s="$(cat "$f")"
  check_needles "(g) $name uses the same board format" "$s" \
    '<!doctype html>' '<style>' 'class="board"' 'class="board-head"' 'class="badge"' 'class="review"' 'class="limits"' 'class="screen-grid"' 'class="wireframe"' \
    'Temporary preview' 'Review question' 'Limits' 'Exact proposed copy' 'States' 'Transitions' 'Proposed' 'Out of scope'
done
for name in sample-components.html sample-onboarding-layout.html sample-empty-state.html sample-notice-placement.html; do
  grep -qE 'class="comparison( |")' "$SKILL/assets/$name" \
    && pass "(g) $name places options in a width-aware comparison" \
    || fail "(g) $name places options in a width-aware comparison"
done

# (g2) starter and all six samples share a byte-identical first inline <style>;
# optional extra CSS stays scoped to its sample; common format classes, vivid
# Sassy chrome and explicit error text remain without freezing visual CSS.
style_ref=""
style_mismatch=""
layout_bad=""
scoped_bad=""
for name in $BOARDS; do
  f="$SKILL/assets/$name"
  style="$(board_style "$f")"
  if [[ -z "$style_ref" ]]; then
    style_ref="$style"
  elif [[ "$style" != "$style_ref" ]]; then
    style_mismatch="$style_mismatch $name"
  fi
  style_count="$(grep -c '<style>' "$f")"
  [[ "$style_count" -ge 1 && "$style_count" -le 2 ]] || layout_bad="$layout_bad $name-style-count-$style_count"
  grep -qE 'class="wireframe( |")' "$f" || layout_bad="$layout_bad $name-missing-wireframe"
  grep -qE 'class="board( |")' "$f" || layout_bad="$layout_bad $name-missing-board"
  grep -qE 'class="board-head( |")' "$f" || layout_bad="$layout_bad $name-missing-board-head"
  grep -qE 'class="review( |")' "$f" || layout_bad="$layout_bad $name-missing-review"
  grep -qE 'class="limits( |")' "$f" || layout_bad="$layout_bad $name-missing-limits"
  grep -qE 'class="screen-grid( |")' "$f" || layout_bad="$layout_bad $name-missing-screen-grid"
  extra="$(extra_style "$f")"
  if [[ -n "$extra" ]]; then
    bad_sel="$(printf '%s\n' "$extra" | awk '
      /^[[:space:]]*\/\*/ { next }
      /^[[:space:]]*@/ { next }
      /^[[:space:]]*}/ { next }
      /\{/ {
        line=$0; sub(/^[[:space:]]+/, "", line); sub(/[[:space:]]*\{.*/, "", line)
        n=split(line, a, ",")
        for (i=1; i<=n; i++) {
          sel=a[i]; sub(/^[[:space:]]+/, "", sel); sub(/[[:space:]]+$/, "", sel)
          if (sel !~ /^\.sample-/) print sel
        }
      }')"
    [[ -n "$bad_sel" ]] && scoped_bad="$scoped_bad $name:$bad_sel"
  fi
done
if [[ -z "$style_mismatch" && -n "$style_ref" ]]; then
  pass "(g2) starter and all six samples share byte-identical shared inline CSS"
else fail "(g2) starter and all six samples share byte-identical shared inline CSS" "differs:$style_mismatch"; fi
if [[ -z "$scoped_bad" ]]; then
  pass "(g2) optional extra sample CSS is scoped to its sample"
else fail "(g2) optional extra sample CSS is scoped to its sample" "$scoped_bad"; fi
check_needles "(g2) shared CSS carries the vivid Sassy chrome and common board format" "$style_ref" \
  '--raspberry' '--blush' '--sunny' '--tomato' '.board' '.board-head' '.review' '.limits' '.screen-grid' '.comparison' '.wireframe'
if [[ -z "$layout_bad" ]]; then
  pass "(g2) all boards keep the common board/head/review/limits/screen-grid/comparison/wireframe format"
else fail "(g2) all boards keep the common board/head/review/limits/screen-grid/comparison/wireframe format" "$layout_bad"; fi
check_patterns "(g2) boards label error states in text, not color alone" "$(cat "$SKILL/assets/sample-auth-flow.html") $(cat "$SKILL/assets/sample-empty-state.html")" \
  'Error|Invalid|couldn' 'State|error'

# (g3) exactly one byte-identical inline board-navigation script in the starter
# and every comparison sample; the sequential auth flow has none. The script
# supports arrow/Home/End keys only and never touches network or persistence.
script_ref=""
script_bad=""
for name in $BOARDS; do
  f="$SKILL/assets/$name"
  count="$(grep -c '<script' "$f")"
  if [[ "$name" == "sample-auth-flow.html" ]]; then
    [[ "$count" -eq 0 ]] || script_bad="$script_bad $name-has-script"
  else
    [[ "$count" -eq 1 ]] || script_bad="$script_bad $name-script-count-$count"
    block="$(script_block "$f")"
    if [[ -z "$script_ref" ]]; then
      script_ref="$block"
    elif [[ "$block" != "$script_ref" ]]; then
      script_bad="$script_bad $name-script-differs"
    fi
  fi
done
if [[ -z "$script_bad" && -n "$script_ref" ]]; then
  pass "(g3) starter and comparison samples share one byte-identical inline board-navigation script; sequential auth flow has none"
else fail "(g3) starter and comparison samples share one byte-identical inline board-navigation script; sequential auth flow has none" "$script_bad"; fi
check_needles "(g3) shared board-navigation script supports arrow, Home and End keys" "$script_ref" \
  'ArrowRight' 'ArrowLeft' 'Home' 'End'
if [[ -n "$script_ref" ]] && ! printf '%s' "$script_ref" | grep -Eiq 'fetch[[:space:]]*\(|XMLHttpRequest|WebSocket|localStorage|sessionStorage|indexedDB|document\.cookie|window\.open|navigator\.|https?://'; then
  pass "(g3) shared board-navigation script makes no network, API, or persistence calls"
else fail "(g3) shared board-navigation script makes no network, API, or persistence calls"; fi

# (g4) tab markup contract: every navigation group wraps [data-board-tabs],
# with a hidden role=tablist, role=tab buttons carrying unique aria-controls
# ids that resolve to panels, and responsive data-narrow groups present.
tabs_bad=""
for name in $BOARDS; do
  f="$SKILL/assets/$name"
  if ! python3 - "$f" "$name" <<'PYTABS'
import re, sys
from html.parser import HTMLParser
path, name = sys.argv[1], sys.argv[2]
text = open(path, encoding='utf-8').read()
class P(HTMLParser):
    def __init__(self):
        super().__init__(); self.els = []
    def handle_starttag(self, tag, attrs):
        self.els.append((tag, dict(attrs)))
p = P(); p.feed(text)
els = p.els
scripted = name != 'sample-auth-flow.html'
groups = [a for _, a in els if 'data-board-tabs' in a or 'data-board-tabs' in [k.lower() for k in a]]
tablists = [a for _, a in els if 'data-tablist' in a or 'data-tablist' in [k.lower() for k in a]]
tabs = [a for _, a in els if a.get('role') == 'tab']
ids = [a.get('id') for _, a in els if a.get('id')]
if len(ids) != len(set(ids)):
    sys.exit('duplicate element ids')
id_map = {a['id']: a for _, a in els if a.get('id')}
if scripted:
    if not groups: sys.exit('missing data-board-tabs')
    if not tablists: sys.exit('missing data-tablist')
    for a in tablists:
        if a.get('role') != 'tablist': sys.exit('data-tablist missing role=tablist')
        if 'hidden' not in a: sys.exit('data-tablist not hidden initially')
    if not tabs: sys.exit('missing role=tab')
    controls = []
    for a in tabs:
        if not (a.get('aria-controls') or '').strip():
            sys.exit('tab missing aria-controls')
        controls.append(a['aria-controls'])
        if a['aria-controls'] not in ids:
            sys.exit('aria-controls target missing')
        if 'hidden' in id_map[a['aria-controls']]:
            sys.exit('controlled panel hidden without JavaScript')
    if len(controls) != len(set(controls)):
        sys.exit('duplicate aria-controls')
if name == 'board-starter.html':
    if not any('data-narrow' in a for _, a in els):
        sys.exit('starter missing data-narrow responsive group')
if name == 'sample-notice-placement.html':
    if len(tabs) < 2:
        sys.exit('notice sample needs multiple surface tabs')
    if not any(re.search(r'fictional|illustrative|provenance', text, re.I) for _ in [0]):
        sys.exit('notice sample missing illustrative/fictional provenance note')
PYTABS
  then tabs_bad="$tabs_bad $name"; fi
done
if [[ -z "$tabs_bad" ]]; then
  pass "(g4) board tab groups use data-board-tabs, hidden tablists, unique aria-controls targets and responsive data-narrow"
else fail "(g4) board tab groups use data-board-tabs, hidden tablists, unique aria-controls targets and responsive data-narrow" "bad:$tabs_bad"; fi

# (h) small-component sample: labelled alternatives, a recommendation, copy,
# consequential states and transitions.
comp="$(cat "$SKILL/assets/sample-components.html")"
check_patterns "(h) small-component sample shows alternatives, a recommendation, copy and states" "$comp" \
  'Alternative A' 'Alternative B' 'recommend' 'invite|send' 'Invalid|Error' 'Sending|Sent|Loading' 'dialog|row'

# (i) auth-flow sample: all three sequential screens, states and transitions,
# grounded display-only UI and an explicit out-of-scope boundary.
auth="$(cat "$SKILL/assets/sample-auth-flow.html")"
check_patterns "(i) auth-flow sample shows sign-in, sign-up, reset, states and transitions" "$auth" \
  'Screen 1' 'Screen 2' 'Screen 3' '(sign in|sign-in)' 'sign up' 'reset' 'Error|Invalid' 'display.only' 'Out of scope'

# (i2) onboarding-layout sample: four placements of the same step at one frame
# scale, actual rail/header/footer placement, no fake nav in D, and one argued
# recommendation.
onb="$(cat "$SKILL/assets/sample-onboarding-layout.html")"
check_patterns "(i2) onboarding sample compares four named layouts with one recommendation" "$onb" \
  'A[^<]{0,20}Left sidebar' 'B[^<]{0,20}Top header' 'C[^<]{0,20}Footer' 'D[^<]{0,20}No separate progress navigation' \
  'recommend' 'States' 'Transitions' 'Flow context'
if [[ "$(grep -c 'class="wireframe' "$SKILL/assets/sample-onboarding-layout.html")" -eq 4 ]]; then
  pass "(i2) onboarding sample keeps the same frame count in every layout variant"
else fail "(i2) onboarding sample keeps the same frame count in every layout variant"; fi
d_panel="$(python3 - "$SKILL/assets/sample-onboarding-layout.html" <<'PYD'
import re, sys
s = open(sys.argv[1], encoding='utf-8').read()
m = re.search(r'D[^<]*No separate progress navigation', s)
if not m: sys.exit(0)
rest = s[m.start():]
end = rest.find('</article>')
if end >= 0: rest = rest[:end+10]
print(rest)
PYD
)"
if [[ -n "$d_panel" ]] && ! printf '%s' "$d_panel" | grep -qE 'onb-rail|onb-topbar|onb-bottom|onb-steps|<nav'; then
  pass "(i2) onboarding D has no separate progress navigation or fake nav"
else fail "(i2) onboarding D has no separate progress navigation or fake nav"; fi

# (i3) empty-state sample: today vs proposed page-level comparison with a
# recommended empty state and distinct loading and load-error states.
emp="$(cat "$SKILL/assets/sample-empty-state.html")"
check_patterns "(i3) empty-state sample compares today vs proposed with empty, loading and load-error states" "$emp" \
  'Today[^<]{0,40}Empty' 'Proposed[^<]{0,50}Empty' 'Loading' 'Load error|load-error|Error' 'recommend' 'Today[^<]{0,30}Proposed|today[^<]{0,30}proposed'
if [[ "$(grep -c 'class="wireframe' "$SKILL/assets/sample-empty-state.html")" -ge 4 ]]; then
  pass "(i3) empty-state sample has a panel for today and each page state"
else fail "(i3) empty-state sample has a panel for today and each page state"; fi

# (i4) notice-placement sample: a fictional multi-surface decision with tabs
# across explicit surfaces and illustrative provenance.
notice="$(cat "$SKILL/assets/sample-notice-placement.html")"
check_patterns "(i4) notice-placement sample shows a fictional multi-surface notice decision" "$notice" \
  'fictional|illustrative|provenance' 'notice|banner|announcement' 'surface' 'recommend|option' 'Limits'

# (j) tweak lifecycle, safe target reservation, escaping and privacy are pinned
# as prose, not by creating executable HTML examples.
check_needles "(j) preview reference keeps one board and allows safe update or a fresh candidate" "$ref" \
  'one current board' 'regular, owned file this run created' 'fresh candidate' 'newly reserved target'
check_needles "(j) shared temp rules refuse symlinked or unowned roots and leaves and reserve new targets" "$body" \
  'symlinked or unowned `/tmp/sassywares`' 'symlinked or unowned `scratch`' 'exclusive create' 'never overwrite' 'symlinked, non-regular, or unowned target leaf'
check_needles "(j) shared board rules require escaped literal copy and privacy" "$body" \
  'Escape every interpolated' 'attribute context' 'literal text or attribute data' 'fictional example copy' 'secrets' 'personal data'

# (k) keep and revise outcome contracts are separate references with the exact
# gates: explicit permission + identified preview; locked board immutable;
# revise only a fresh temporary candidate and never retain automatically.
keepref="$(cat "$SKILL/references/keep.md")"
revref="$(cat "$SKILL/references/revise.md")"
check_needles "(k) keep reference requires identified reviewed preview and explicit permission" "$keepref" \
  'Identified preview' 'Explicit permission' 'Do not infer keep' 'One version only' 'never overwrites an existing file' 'Refuse' 'locked and immutable'
check_needles "(k) keep reference resolves config destination and never creates it earlier" "$keepref" \
  'artifacts.sketches' 'docs/sketches' '--context sketch' 'only this keep write may create it when missing' 'scripts/keep'
check_needles "(k) revise reference keeps original untouched and candidate temporary" "$revref" \
  'identified saved board' 'feedback' 'never edit, overwrite, rename, or remove it' 'byte-for-byte untouched' 'fresh temporary candidate' 'same HTML format' 'Do not keep the candidate automatically' 'Do not write any project file' 'stays temporary' 'new file' 'never overwrite the locked original'
check_needles "(k) SKILL.md fixes immutable boards and no automatic retention" "$body" \
  'never updated, overwritten, renamed, or removed' 'never retain revisions automatically' 'new name' 'new file'

# (l) real keep fixtures. Every fixture lives inside TMP; no real repo or
# consumer is touched.
SRC="$TMP/preview/20261027T101500Z-auth-flow-4f2a.html"
mkdir -p "$TMP/preview"
cp "$SKILL/assets/sample-auth-flow.html" "$SRC"

# Default destination, git toplevel resolution from a nested cwd, no config.
P="$TMP/default-project"
mkdir -p "$P/nested/deep"
git -C "$P" init -q
out="$(cd "$P/nested/deep" && "$KEEP" "$SRC")"; rc=$?
expect_rc "(l) default keep exits 0" 0 "$rc"
if [[ "$out" == "$P/docs/sketches/20261027T101500Z-auth-flow-4f2a.html" ]] \
   && [[ -f "$out" ]] && cmp -s "$SRC" "$out" \
   && [[ -f "$SRC" ]] \
   && ! find "$P/docs/sketches" -name '.sassy-sketch-keep.*' | grep -q .; then
  pass "(l) default keep resolves the git root from a nested cwd and saves an exact copy"
else fail "(l) default keep resolves the git root from a nested cwd and saves an exact copy" "$out"; fi

# Configured destination, nearest config walking up (nested project wins over
# outer config), leading ./ accepted, folder created only on keep.
OUT="$TMP/outer"
mkdir -p "$OUT/.sassywares" "$OUT/inner/.sassywares" "$OUT/inner/a/b"
printf 'artifacts:\n  sketches: outer-boards\n' > "$OUT/.sassywares/config.yaml"
printf 'artifacts:\n  sketches: ./boards/custom-sketches/\n' > "$OUT/inner/.sassywares/config.yaml"
[[ ! -e "$OUT/inner/boards" ]]
out2="$(cd "$OUT/inner/a/b" && "$KEEP" "$SRC")"; rc=$?
expect_rc "(l) configured keep exits 0" 0 "$rc"
if [[ "$out2" == "$OUT/inner/boards/custom-sketches/20261027T101500Z-auth-flow-4f2a.html" ]] \
   && cmp -s "$SRC" "$out2" && [[ ! -e "$OUT/outer-boards" ]]; then
  pass "(l) configured keep uses the nearest artifacts.sketches destination"
else fail "(l) configured keep uses the nearest artifacts.sketches destination" "$out2"; fi
# A second keep keeps a distinct named file and leaves the first untouched.
out3="$(cd "$OUT/inner" && "$KEEP" --name second.html "$SRC")"; rc=$?
if [[ "$rc" -eq 0 && "$out3" == "$OUT/inner/boards/custom-sketches/second.html" ]] \
   && cmp -s "$SRC" "$out3" && cmp -s "$SRC" "$out2"; then
  pass "(l) a second keep writes only its new named file"
else fail "(l) a second keep writes only its new named file" "rc=$rc out=$out3"; fi

# Collision refusal preserves the existing file byte for byte.
cp "$SKILL/assets/sample-components.html" "$OUT/inner/boards/custom-sketches/taken.html"
taken_hash="$(shasum "$OUT/inner/boards/custom-sketches/taken.html")"
"$KEEP" --root "$OUT/inner" --name taken.html "$SRC" >"$TMP/o" 2>"$TMP/e"; rc=$?
expect_rc "(l) collision refuses with exit 3" 3 "$rc"
if [[ "$(shasum "$OUT/inner/boards/custom-sketches/taken.html")" == "$taken_hash" ]] \
   && grep -q 'refusing to overwrite' "$TMP/e"; then
  pass "(l) collision reports refusal and keeps the existing file unchanged"
else fail "(l) collision reports refusal and keeps the existing file unchanged" "$(cat "$TMP/e")"; fi

# Keeping a revised candidate with the locked board's basename refuses; saving
# it under a new name leaves the original byte-for-byte.
REV="$TMP/revised/20261027T101500Z-auth-flow-4f2a.html"
mkdir -p "$TMP/revised"
cp "$SKILL/assets/sample-components.html" "$REV"
locked_hash="$(shasum "$out2")"
"$KEEP" --root "$OUT/inner" "$REV" >"$TMP/o" 2>"$TMP/e"; rc=$?
expect_rc "(l) revised candidate with the locked basename cannot overwrite" 3 "$rc"
if [[ "$(shasum "$out2")" == "$locked_hash" ]]; then pass "(l) locked original stays byte-for-byte"; else fail "(l) locked original stays byte-for-byte"; fi
out4="$(cd "$OUT/inner" && "$KEEP" --name board-v2.html "$REV")"; rc=$?
if [[ "$rc" -eq 0 && "$(shasum "$out2")" == "$locked_hash" ]] \
   && cmp -s "$REV" "$out4"; then
  pass "(l) a separately kept revision writes a new file and keeps the locked original"
else fail "(l) a separately kept revision writes a new file and keeps the locked original" "rc=$rc out=$out4"; fi

# No project writes on preview/revise prose model: a scratch candidate leaves
# the disposable project and locked board hashes unchanged.
P2="$TMP/project2"; mkdir -p "$P2"; printf 'app\n' > "$P2/app.txt"
p2_before="$(cd "$P2" && find . -type f -exec shasum {} \; | sort)"
SW="$TMP/sassywares"
(umask 077; mkdir -p "$SW/scratch")
[[ ! -L "$SW" && -O "$SW" ]] || { fail "(l) temp area safety" "unsafe $SW"; }
candidate="$SW/scratch/20261027T101800Z-auth-flow-revise-9b1c.html"
cp "$SKILL/assets/sample-components.html" "$candidate"
p2_after="$(cd "$P2" && find . -type f -exec shasum {} \; | sort)"
if [[ "$p2_before" == "$p2_after" ]] && [[ -f "$candidate" ]] && ! find "$P2" -name '*.html' | grep -q .; then
  pass "(l) preview/revise scratch candidate leaves a disposable project untouched"
else fail "(l) preview/revise scratch candidate leaves a disposable project untouched"; fi

# (m) refusal boundaries: every case exits 3 and changes no destination.
make_rejects_fixture() { # <name> <config-line or empty>
  local d="$TMP/reject-$1"
  mkdir -p "$d/.sassywares" "$d/src"
  cp "$SKILL/assets/sample-auth-flow.html" "$d/src/board.html"
  if [[ -n "$2" ]]; then printf 'artifacts:\n  sketches: %s\n' "$2" > "$d/.sassywares/config.yaml"; fi
  printf '%s\n' "$d"
}
reject_check() { # <label> <fixture> <expected-substring> [args...]
  local label="$1" d="$2" needle="$3"; shift 3
  "$KEEP" --root "$d" "$@" >"$TMP/o" 2>"$TMP/e"; local rc=$?
  if [[ "$rc" -eq 3 ]] && grep -qF -- "$needle" "$TMP/e"; then pass "$label"; else fail "$label" "rc=$rc stderr=$(cat "$TMP/e")"; fi
}

D1="$(make_rejects_fixture escape '../outside')"
reject_check "(m) escaping ../ destination refused" "$D1" 'artifacts.sketches: expected path' "$D1/src/board.html"
[[ ! -e "$TMP/outside" ]] && pass "(m) escaping destination wrote nothing outside" || fail "(m) escaping destination wrote nothing outside"

D2="$(make_rejects_fixture abs '/tmp/sassy-sketch-abs')"
reject_check "(m) absolute destination refused" "$D2" 'artifacts.sketches: expected path' "$D2/src/board.html"
[[ ! -e /tmp/sassy-sketch-abs ]] && pass "(m) absolute destination wrote nothing" || fail "(m) absolute destination wrote nothing"

D3="$(make_rejects_fixture tilde '~/boards')"
reject_check "(m) tilde destination refused" "$D3" 'artifacts.sketches: expected path' "$D3/src/board.html"
D3B="$(make_rejects_fixture tilde-literal '~boards')"
reject_check "(m) literal leading tilde destination refused" "$D3B" 'artifacts.sketches: expected path' "$D3B/src/board.html"

D4="$(make_rejects_fixture root '.')"
reject_check "(m) root destination refused" "$D4" 'project root' "$D4/src/board.html"

D5="$(make_rejects_fixture dotdot 'docs/../outside')"
reject_check "(m) inner .. destination component refused" "$D5" 'artifacts.sketches: expected path' "$D5/src/board.html"

D6="$(make_rejects_fixture symlink '.sassywares')"
# replace config fixture with a real symlink component destination
mkdir -p "$TMP/reject-symlink/real" "$TMP/reject-symlink/outside"
ln -s "$TMP/reject-symlink/outside" "$TMP/reject-symlink/boards-link"
printf 'artifacts:\n  sketches: boards-link/sub\n' > "$TMP/reject-symlink/.sassywares/config.yaml"
reject_check "(m) destination symlink component refused" "$TMP/reject-symlink" 'is a symlink' "$TMP/reject-symlink/src/board.html"
[[ ! -e "$TMP/reject-symlink/outside/sub" ]] && pass "(m) symlink destination wrote nothing through the link" || fail "(m) symlink destination wrote nothing through the link"

D7="$(make_rejects_fixture existing-file 'docs/sketches')"
mkdir -p "$D7/docs"; printf 'sentinel\n' > "$D7/docs/sketches"
reject_check "(m) existing file where a sketch folder belongs is refused" "$D7" 'not a directory' "$D7/src/board.html"
[[ "$(cat "$D7/docs/sketches")" == sentinel ]] && pass "(m) conflicting file preserved" || fail "(m) conflicting file preserved"

D8="$(make_rejects_fixture symlink-preview 'docs/sketches')"
ln -s "$D8/src/board.html" "$D8/src/link.html"
reject_check "(m) symlinked preview refused" "$D8" 'is a symlink' "$D8/src/link.html"
[[ ! -e "$D8/docs/sketches" ]] && pass "(m) refused preview created no destination folder" || fail "(m) refused preview created no destination folder"

D9="$(make_rejects_fixture non-html 'docs/sketches')"
printf 'plain\n' > "$D9/src/board.txt"
reject_check "(m) non-html preview refused" "$D9" 'is not an .html board' "$D9/src/board.txt"

D10="$(make_rejects_fixture bad-name 'docs/sketches')"
reject_check "(m) traversal destination name refused" "$D10" 'not a plain file name' --name '../evil.html' "$D10/src/board.html"
reject_check "(m) destination name without .html refused" "$D10" 'must end in .html' --name 'board.txt' "$D10/src/board.html"
[[ ! -e "$D10/docs/sketches/evil.html" && ! -e "$D10/evil.html" ]] && pass "(m) refused names wrote nothing" || fail "(m) refused names wrote nothing"

D12="$TMP/reject-empty"
mkdir -p "$D12/.sassywares" "$D12/src"
cp "$SKILL/assets/sample-auth-flow.html" "$D12/src/board.html"
printf 'artifacts:\n  sketches:\n' > "$D12/.sassywares/config.yaml"
reject_check "(m) empty artifacts.sketches refused" "$D12" 'artifacts.sketches: expected path' "$D12/src/board.html"
[[ ! -e "$D12/docs" && ! -e "$D12/sketches" ]] && pass "(m) empty destination created nothing" || fail "(m) empty destination created nothing"

D11="$(make_rejects_fixture symlink-leaf 'docs/sketches')"
mkdir -p "$D11/docs/sketches" "$D11/elsewhere"
printf 'keep\n' > "$D11/elsewhere/board.html"
ln -s "$D11/elsewhere/board.html" "$D11/docs/sketches/board.html"
reject_check "(m) symlink destination leaf refused" "$D11" 'refusing to overwrite' "$D11/src/board.html"
[[ "$(cat "$D11/elsewhere/board.html")" == keep ]] && pass "(m) symlink destination leaf target preserved" || fail "(m) symlink destination leaf target preserved"

# A hard-link failure that is not a collision reports the real ln error rather
# than guessing the destination already exists, and still cleans its temp file.
D13="$(make_rejects_fixture link-failure 'docs/sketches')"
mkdir -p "$TMP/fakebin"
cat > "$TMP/fakebin/ln" <<'EOF'
#!/bin/sh
printf 'simulated hard-link refusal\n' >&2
exit 1
EOF
chmod +x "$TMP/fakebin/ln"
PATH="$TMP/fakebin:$PATH" "$KEEP" --root "$D13" "$D13/src/board.html" >"$TMP/o" 2>"$TMP/e"; rc=$?
if [[ "$rc" -eq 3 ]] && grep -qF 'simulated hard-link refusal' "$TMP/e" \
   && ! grep -q 'already exists' "$TMP/e" \
   && [[ ! -e "$D13/docs/sketches/board.html" ]] \
   && ! find "$D13/docs/sketches" -name '.sassy-sketch-keep.*' | grep -q .; then
  pass "(m) non-collision link failure reports the real error and cleans its temp"
else fail "(m) non-collision link failure reports the real error and cleans its temp" "rc=$rc stderr=$(cat "$TMP/e")"; fi

# (n) setup/check/proposal carry artifacts.sketches and never create the folder.
C="$TMP/config-project"
mkdir -p "$C/.sassywares"
printf 'artifacts:\n  sketches: boards/standalone\n' > "$C/.sassywares/config.yaml"
proposal="$(bash "$DETECT" --root "$C" 2>&1)"; rc=$?
if printf '%s' "$proposal" | grep -qE '^  sketches: ' \
   && [[ "$rc" -eq 0 ]] && [[ ! -e "$C/boards" ]]; then
  pass "(n) proposal carries artifacts.sketches and creates no folder"
else fail "(n) proposal carries artifacts.sketches and creates no folder" "rc=$rc $proposal"; fi
check="$(bash "$DETECT" --root "$C" --check 2>&1)"; rc=$?
if printf '%s' "$check" | grep -qF 'artifacts.sketches: boards/standalone (created on first write)' \
   && [[ ! -e "$C/boards" ]]; then
  pass "(n) check reports artifacts.sketches without creating it"
else fail "(n) check reports artifacts.sketches without creating it" "rc=$rc $check"; fi
bash "$DETECT" --root "$C" --sync --write --no-agents >/dev/null 2>&1
if [[ ! -e "$C/boards" ]] && grep -q 'sketches: boards/standalone' "$C/.sassywares/config.yaml"; then
  pass "(n) setup sync writes config without creating the sketches folder"
else fail "(n) setup sync writes config without creating the sketches folder" "$(cat "$C/.sassywares/config.yaml" 2>/dev/null)"; fi

# Invalid config paths fail closed as drift and stay absent.
C1="$TMP/config-escape"; mkdir -p "$C1/.sassywares"
printf 'artifacts:\n  sketches: ../outside\n' > "$C1/.sassywares/config.yaml"
out="$(bash "$DETECT" --root "$C1" --check 2>&1)"; rc=$?
if [[ "$rc" -ne 0 ]] && printf '%s' "$out" | grep -q 'artifacts.sketches: expected path'; then
  pass "(n) escaping artifacts.sketches is check drift"
else fail "(n) escaping artifacts.sketches is check drift" "rc=$rc $out"; fi
C2="$TMP/config-symlink"; mkdir -p "$C2/.sassywares" "$C2/real" "$C2/out"
ln -s "$C2/out" "$C2/link"
printf 'artifacts:\n  sketches: link/boards\n' > "$C2/.sassywares/config.yaml"
out="$(bash "$DETECT" --root "$C2" --check 2>&1)"; rc=$?
if [[ "$rc" -ne 0 ]] && printf '%s' "$out" | grep -q 'artifacts.sketches.*symlink'; then
  pass "(n) symlinked artifacts.sketches is check drift"
else fail "(n) symlinked artifacts.sketches is check drift" "rc=$rc $out"; fi
C3="$TMP/config-file"; mkdir -p "$C3/.sassywares" "$C3/docs"
printf 'not a dir\n' > "$C3/docs/sketches"
printf 'artifacts:\n  sketches: docs/sketches\n' > "$C3/.sassywares/config.yaml"
out="$(bash "$DETECT" --root "$C3" --check 2>&1)"; rc=$?
if [[ "$rc" -ne 0 ]] && printf '%s' "$out" | grep -q 'artifacts.sketches.*not a directory'; then
  pass "(n) conflicting artifacts.sketches file is check drift"
else fail "(n) conflicting artifacts.sketches file is check drift" "rc=$rc $out"; fi
C4="$TMP/config-tilde"; mkdir -p "$C4/.sassywares"
printf 'artifacts:\n  sketches: ~boards\n' > "$C4/.sassywares/config.yaml"
out="$(bash "$DETECT" --root "$C4" --check 2>&1)"; rc=$?
if [[ "$rc" -ne 0 ]] && printf '%s' "$out" | grep -qF "drift: artifacts.sketches: expected path"; then
  pass "(n) literal leading tilde in artifacts.sketches is check drift"
else fail "(n) literal leading tilde in artifacts.sketches is check drift" "rc=$rc $out"; fi
bash "$DETECT" --root "$C4" --sync --write --no-agents >/dev/null 2>&1
if [[ $? -ne 0 ]] && grep -q 'sketches: ~boards' "$C4/.sassywares/config.yaml"; then
  pass "(n) sync rejects a literal leading tilde like check does"
else fail "(n) sync rejects a literal leading tilde like check does" "$(cat "$C4/.sassywares/config.yaml" 2>/dev/null)"; fi

# Legacy non-sketch destinations keep their old check behavior: an existing
# symlink or non-directory is a note, not newly broadened drift.
CL="$TMP/config-legacy"; mkdir -p "$CL/.sassywares" "$CL/real"
git -C "$CL" init -q
git -C "$CL" remote add origin https://example.invalid/x.git
ln -s "$CL/real" "$CL/plans-link"
printf 'not a dir\n' > "$CL/solutions-file"
printf 'glossary\n' > "$CL/real/glossary.md"
ln -s "$CL/real/glossary.md" "$CL/glossary-link.md"
cat > "$CL/.sassywares/config.yaml" <<'EOF'
git:
  repo: origin
  base_map:
    "*": main
commit:
  branch: current
dogfood:
  enabled: false
artifacts:
  plans: plans-link
  solutions: solutions-file
  concepts: glossary-link.md
EOF
out="$(bash "$DETECT" --root "$CL" --check 2>&1)"; rc=$?
if [[ "$rc" -eq 0 ]] && ! printf '%s' "$out" | grep -q 'drift:' \
   && printf '%s' "$out" | grep -qF 'artifacts.plans: plans-link (exists)' \
   && printf '%s' "$out" | grep -qF 'artifacts.solutions: solutions-file (exists)' \
   && printf '%s' "$out" | grep -qF 'artifacts.concepts: glossary-link.md (exists)'; then
  pass "(n) legacy non-sketch symlink and non-directory destinations stay notes"
else fail "(n) legacy non-sketch symlink and non-directory destinations stay notes" "rc=$rc $out"; fi

# (o) P3 plan-linked routing and plan/revision contracts as text
plan_ref="$(cat "$SKILL/references/plan-keep.md")"
plan_sketches="$(cat "$REPO/skills/starcrew-plan/references/sketches.md")"
plan_format="$(cat "$REPO/skills/starcrew-plan/references/plan-format.md")"
rev_format="$(cat "$REPO/skills/starcrew-plan/references/revision-format.md")"
plan_skill="$(cat "$REPO/skills/starcrew-plan/SKILL.md")"
staging_ref="$(cat "$REPO/skills/starcrew-setup/references/plan-staging.md")"
resolution_ref="$(cat "$REPO/skills/starcrew-setup/references/plan-resolution.md")"
goal_next="$(cat "$REPO/skills/starcrew-goal/references/next.md")"
agents_md="$(cat "$REPO/AGENTS.md")"
user_docs="$(cat "$REPO/README.md" "$REPO/docs/reference.md" "$REPO/docs/configuration.md")"
concepts_md="$(cat "$REPO/docs/concepts.md")"
expected_plan_hint='argument-hint: "[feature description, requirements, or idea to scope] [out:<plan path>] [mode:revise|attach-sketch] [sketch:<relative-link>]"'
if [[ "$(grep '^argument-hint:' "$REPO/skills/starcrew-plan/SKILL.md")" == "$expected_plan_hint" ]]; then
  pass "(o) starcrew-plan argument hint names revise and exact attach-sketch entry"
else fail "(o) starcrew-plan argument hint names revise and exact attach-sketch entry" "$(grep '^argument-hint:' "$REPO/skills/starcrew-plan/SKILL.md")"; fi
check_needles "(o) starcrew-sketch routes plan:<path> and planner association" "$body" \
  'plan:<path>' 'references/plan-keep.md' 'non-resolving or cross-project explicit or calling plan is a stop' 'never a standalone fallback' 'starcrew-sketch` never edits `plan.md`' 'artifacts.sketches' 'mode:attach-sketch' 'mode:revise' 'safe portable filename'
check_needles "(o) plan-keep resolves actual staged/landed/slice plan and hands link to starcrew-plan" "$plan_ref" \
  'plan-resolution.md' 'directory, explicit file, and bare' 'cross-project' 'already-resolved `<plan-dir>/plan.md`' 'non-`plan.md`' 'staged plan' 'landed repo plan' 'goal slice plan' 'sketches/' '--plan' 'v1 flat plan' 'Never fall back' 'relative link' '`starcrew-sketch` never edits `plan.md`' 'normal plan revision' 'old link' 'old requirements' 'original board file remains byte-for-byte' 'never commits, runs QA, or changes app code' '`starcrew-plan <resolved plan.md> mode:attach-sketch sketch:<relative-link>`' 'safe portable Markdown target' 'Never use the first-attachment entry for a later link or real feedback' 'confirmed safe relative link'
check_needles "(o) starcrew-plan owns plan sketch records and preserves exact requirements" "$plan_sketches $plan_format $rev_format $plan_skill" \
  'plan:<path>' 'starcrew-sketch' 'starcrew-plan' '## Sketches' 'reference-only attachment' 'without opening a formal revision' 'no phase/status reset' 'no implementation or QA' 'updated' 'sketches/<file>.html' 'never requirements' 'never build input' 'quotes the old link' 'old requirements' 'plan-only' 'original board remains readable' 'original path' 'v1 flat plan' 'mode:attach-sketch' '`starcrew-plan <resolved plan.md> mode:attach-sketch sketch:<relative-link>`' 'relative-link guard' 'no revision, phase, status, or code change' 'portable slug' '[A-Za-z0-9][A-Za-z0-9_-]*\.html' 'regular HTML file' 'refusal' 'never reused for a later link or real feedback' 'only post-read-back edit outside a revision' 'bypasses no feedback, decision, scope, or requirement change'
check_needles "(o) absolute revision rule names the one narrow sketch exception" "$agents_md $plan_skill $plan_format $rev_format $user_docs" \
  'The one narrow post-read-back append outside a revision is `starcrew-plan mode:attach-sketch`' 'every later link and all real feedback remain revisions and never reuse it' 'After the read-back, the one non-revision append is the first reference-only sketch link through `mode:attach-sketch`' 'the sole non-revision append is the first reference-only sketch attachment through `mode:attach-sketch`' 'only post-read-back edit outside a revision'
check_needles "(o) staging, resolution and goal slices carry plan boards beside the slice plan" "$staging_ref $resolution_ref $goal_next" \
  'sketches/' 'travels with it' 'whole goal directory' 'later slice' 'slice plan path' 'goal folder root' 'standalone `artifacts.sketches`' 'bare inputs' 'cross-project' 'already-resolved `plan.md`' 'non-`plan.md` input' 'prose resolution happens before the call' 'v1 flat plan'
routing_asset="$(cat "$REPO/skills/starcrew-setup/assets/agents-md.md")"
check_needles "(o) shipped routing block is v7" "$routing_asset" \
  '<!-- sassywares:skills v7 -->' '<!-- /sassywares:skills v7 -->'
check_needles "(o) setup docs describe standalone vs plan destinations and v7 block" "$(cat "$REPO/skills/starcrew-setup/references/config.md") $routing_asset $user_docs $concepts_md" \
  'Plan-linked boards ignore this key' '<plan-directory>/sketches/' 'first reference-only attachment' 'normal revision quoting the old' 'mode:attach-sketch' 'safe relative' 'portable slug' 'resolved `plan.md`' 'bare input' 'non-resolving or cross-project'

check_needles "(o) shared board guidance and plan sketch reference keep grounded recognizable UI separate from Sassy chrome" "$body $plan_sketches $user_docs $concepts_md" \
  'existing consented design' 'sanitized screenshot' 'app components' 'reuse the existing design' 'illustrative' 'plausible product UI' 'provenance' 'never claim a pixel match' \
  'priority shell' 'controls' 'visual hierarchy' 'functional states' 'fictional sample data' 'sensitive data' \
  'same stage, surface, frame scale, sample data, and copy' 'side-by-side' 'keyboard-accessible tabs' 'data-narrow' 'explicit surface groups are always tabbed' \
  'data-board-tabs' 'data-tablist' 'role="tablist"' 'role="tab"' 'aria-controls' 'readable without JavaScript' \
  'first-party inline board-navigation script' 'no network, API, or persistence' 'no product handlers' 'no framework' 'behavior change' \
  'board chrome separate from the recognizable app UI' 'vivid Sassy-branded review canvas' 'tomato/peach' 'never rely on color alone'
if printf '%s' "$body $(cat "$REPO/skills/starcrew-plan/references/sketches.md") $user_docs $(cat "$REPO/docs/concepts.md")" | grep -qi 'single centered vertical sequence\|single-column vertical\|neutral, flat app mockups\|flat boxes\|grayscale boxes\|vertical review canvas'; then
  fail "(o) stale narrow/boxes/vertical-only promises are gone from active sketch guidance"
else
  pass "(o) stale narrow/boxes/vertical-only promises are gone from active sketch guidance"
fi

check_needles "(o) sketch guidance maps samples by review use case and treats 2–3 as a usual default, not a cap" "$body $plan_sketches $user_docs $concepts_md $agents_md" \
  'worked samples map to review use cases' 'assets/sample-onboarding-layout.html' 'assets/sample-empty-state.html' 'assets/sample-notice-placement.html' \
  'usual default, not a cap' 'specific additional options' 'notice-placement'

# (p) P3 fixtures: staged plan landing, later goal slice, active first
# attachment, revised board, and refusals. Every fixture is inside TMP with a
# disposable local bare origin.
P3SRC="$TMP/preview/p3-auth-flow.html"
cp "$SKILL/assets/sample-auth-flow.html" "$P3SRC"
P3COMP="$TMP/preview/p3-profile-flow-v2.html"
cp "$SKILL/assets/sample-components.html" "$P3COMP"

# Staged plan: keep saves beside the staged plan and leaves plan.md untouched;
# landing transfers the whole directory into a repo with a local bare origin.
P3HOME="$TMP/p3-home-staged"
STAGED="$P3HOME/.sassywares/plans/shop/feat-auth"
mkdir -p "$STAGED"
cat > "$STAGED/plan.md" <<'EOF'
---
type: feat
status: active
created: 2026-10-27
updated: 2026-10-27
---

# Auth flow

## Decisions
- D1: Use email and password.

## Phase tracking

| Phase | Goal | Status |
|-------|------|--------|
| P1 | Sign in | Pending |

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
EOF
P3PLANHASH="$(shasum "$STAGED/plan.md")"
out="$("$KEEP" --plan "$STAGED/plan.md" --name auth-flow.html "$P3SRC" 2>"$TMP/p3e")"; rc=$?
if [[ "$rc" -eq 0 && "$out" == "$STAGED/sketches/auth-flow.html" ]] \
   && cmp -s "$P3SRC" "$out" \
   && [[ "$(shasum "$STAGED/plan.md")" == "$P3PLANHASH" ]] \
   && [[ ! -e "$STAGED/../docs" ]]; then
  pass "(p) staged plan keep saves under its own sketches/ and leaves plan.md unchanged"
else fail "(p) staged plan keep saves under its own sketches/ and leaves plan.md unchanged" "rc=$rc out=$out err=$(cat "$TMP/p3e")"; fi
P3PROJ="$TMP/p3-repo-staged"
P3BARE="$TMP/p3-origin-staged.git"
init_bare_origin_fixture "$P3PROJ" "$P3BARE" feat/auth
printf 'app\n' > "$P3PROJ/app.txt"
git -C "$P3PROJ" add app.txt && git -C "$P3PROJ" commit -q -m "chore: fixture"
P3HEAD="$(git -C "$P3PROJ" rev-parse HEAD)"
mkdir -p "$P3PROJ/docs/plans"
cp -R "$STAGED" "$P3PROJ/docs/plans/feat-auth"
P3LANDED="$P3PROJ/docs/plans/feat-auth/sketches/auth-flow.html"
if [[ -f "$P3LANDED" ]] && cmp -s "$P3SRC" "$P3LANDED" \
   && [[ "$(git -C "$P3PROJ" rev-parse HEAD)" == "$P3HEAD" ]] \
   && [[ ! -e "$P3PROJ/docs/sketches" ]] \
   && cmp -s "$P3SRC" "$P3PROJ/docs/plans/feat-auth/sketches/auth-flow.html" \
   && [[ "$(cd "$P3PROJ/docs/plans/feat-auth" && test -f sketches/auth-flow.html && echo yes)" == "yes" ]]; then
  pass "(p) staged landing carries the board in the plan directory with no auto commit or standalone copy"
else fail "(p) staged landing carries the board in the plan directory with no auto commit or standalone copy" "landed=$P3LANDED"; fi
# Append the allowed first plan link, commit and push manually to the local bare origin.
python3 - "$P3PROJ/docs/plans/feat-auth/plan.md" <<'PY2'
import sys
from pathlib import Path
p = Path(sys.argv[1]); s = p.read_text()
s = s.replace('## Revisions', '## Sketches\n\n- [Auth flow](sketches/auth-flow.html) — optional visual aid; not requirements.\n\n## Revisions')
p.write_text(s)
PY2
git -C "$P3PROJ" add docs/plans/feat-auth && git -C "$P3PROJ" commit -q -m "docs: record plan sketch link"
git -C "$P3PROJ" push -q -u origin feat/auth
if [[ "$(git --git-dir "$P3BARE" rev-parse refs/heads/feat/auth)" == "$(git -C "$P3PROJ" rev-parse HEAD)" ]] \
   && grep -qF '(sketches/auth-flow.html)' "$P3PROJ/docs/plans/feat-auth/plan.md"; then
  pass "(p) landed plan link is relative and reaches the disposable bare origin"
else fail "(p) landed plan link is relative and reaches the disposable bare origin" "$(cat "$P3PROJ/docs/plans/feat-auth/plan.md")"; fi

# Later goal slice: the board sits beside that slice plan, not at the goal root
# or standalone, and lands with the slice directory.
P3GOAL="$TMP/p3-home-goal/.sassywares/plans/shop/feat-offline"
P3SLICE="$P3GOAL/02-cached-list"
mkdir -p "$P3SLICE"
printf -- '---\ntype: feat\nstatus: active\n---\n# Offline\n' > "$P3GOAL/goal.md"
printf -- '---\ntype: feat\nstatus: active\n---\n# Cached list\n' > "$P3SLICE/plan.md"
P3GHASH="$(shasum "$P3GOAL/goal.md")"
P3SHASH="$(shasum "$P3SLICE/plan.md")"
out="$("$KEEP" --plan "$P3SLICE/plan.md" --name list-state.html "$P3SRC" 2>"$TMP/p3e")"; rc=$?
if [[ "$rc" -eq 0 && "$out" == "$P3SLICE/sketches/list-state.html" ]] \
   && cmp -s "$P3SRC" "$out" \
   && [[ ! -e "$P3GOAL/sketches" ]] \
   && [[ "$(shasum "$P3GOAL/goal.md")" == "$P3GHASH" ]] \
   && [[ "$(shasum "$P3SLICE/plan.md")" == "$P3SHASH" ]]; then
  pass "(p) goal slice keep saves beside its slice plan only"
else fail "(p) goal slice keep saves beside its slice plan only" "rc=$rc out=$out err=$(cat "$TMP/p3e")"; fi
P3GPROJ="$TMP/p3-repo-goal"
P3GBARE="$TMP/p3-origin-goal.git"
init_bare_origin_fixture "$P3GPROJ" "$P3GBARE" feat/offline/02-cached-list
mkdir -p "$P3GPROJ/docs/plans/feat-offline"
cp "$P3GOAL/goal.md" "$P3GPROJ/docs/plans/feat-offline/goal.md"
cp -R "$P3SLICE" "$P3GPROJ/docs/plans/feat-offline/02-cached-list"
if [[ -f "$P3GPROJ/docs/plans/feat-offline/02-cached-list/sketches/list-state.html" ]] \
   && cmp -s "$P3SRC" "$P3GPROJ/docs/plans/feat-offline/02-cached-list/sketches/list-state.html" \
   && [[ ! -e "$P3GPROJ/docs/plans/feat-offline/sketches" ]] \
   && [[ ! -e "$P3GPROJ/docs/sketches" ]]; then
  pass "(p) later goal slice lands its board inside the slice directory only"
else fail "(p) later goal slice lands its board inside the slice directory only" "unexpected sketches location"; fi

# Active plan: first reference-only attachment adds the link with no revision,
# phase reset, or implementation; a revised board is a new immutable file and a
# link advance quotes the old link/requirements in a normal revision record.
P3ACTIVE="$TMP/p3-active"
P3ABARE="$TMP/p3-origin-active.git"
init_bare_origin_fixture "$P3ACTIVE" "$P3ABARE" feat/profile
P3ADIR="$P3ACTIVE/docs/plans/feat-profile"
mkdir -p "$P3ADIR"
cat > "$P3ADIR/plan.md" <<'EOF'
---
type: feat
status: active
created: 2026-10-27
updated: 2026-10-27
---

# Profile flow

## Decisions
- D1: Profile edits save on submit.

## Phase tracking

| Phase | Goal | Status |
|-------|------|--------|
| P1 | Profile form | Pending |

## Phases

### P1 — Profile form

**Review:** logic

**Done when:** Saving keeps the entered name.

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
EOF
git -C "$P3ACTIVE" add docs/plans/feat-profile/plan.md && git -C "$P3ACTIVE" commit -q -m "docs: fixture active plan"
P3AHEAD="$(git -C "$P3ACTIVE" rev-parse HEAD)"
P3AV1HASH="$(shasum "$P3ADIR/plan.md")"
out="$("$KEEP" --plan "$P3ADIR/plan.md" --name profile-flow.html "$P3SRC" 2>"$TMP/p3e")"; rc=$?
P3V1="$P3ADIR/sketches/profile-flow.html"
if [[ "$rc" -eq 0 && "$out" == "$P3V1" ]] && cmp -s "$P3SRC" "$P3V1" \
   && [[ "$(shasum "$P3ADIR/plan.md")" == "$P3AV1HASH" ]] \
   && [[ "$(git -C "$P3ACTIVE" rev-parse HEAD)" == "$P3AHEAD" ]]; then
  pass "(p) active plan keep writes only the locked board and never edits or commits the plan"
else fail "(p) active plan keep writes only the locked board and never edits or commits the plan" "rc=$rc out=$out err=$(cat "$TMP/p3e")"; fi
# Simulate starcrew-plan's named first-attachment append before ## Revisions.
python3 - "$P3ADIR/plan.md" <<'PY2'
import sys
from pathlib import Path
p = Path(sys.argv[1]); s = p.read_text()
s = s.replace('updated: 2026-10-27', 'updated: 2026-10-28', 1)
s = s.replace('## Revisions', '## Sketches\n\n- [Profile flow](sketches/profile-flow.html) — optional visual aid; not requirements.\n\n## Revisions')
p.write_text(s)
PY2
if [[ ! -e "$P3ADIR/revisions" ]] \
   && ! grep -q '^| R[0-9]' "$P3ADIR/plan.md" \
   && grep -qF '| P1 | Profile form | Pending |' "$P3ADIR/plan.md" \
   && grep -qF 'D1: Profile edits save on submit.' "$P3ADIR/plan.md" \
   && grep -qF '(sketches/profile-flow.html)' "$P3ADIR/plan.md"; then
  pass "(p) first reference-only attachment adds only the link with no revision or phase/decision change"
else fail "(p) first reference-only attachment adds only the link with no revision or phase/decision change" "$(cat "$P3ADIR/plan.md")"; fi
# Keep a separately revised candidate beside the plan; original stays byte-for-byte.
out="$("$KEEP" --plan "$P3ADIR/plan.md" --name profile-flow-v2.html "$P3COMP" 2>"$TMP/p3e")"; rc=$?
if [[ "$rc" -eq 0 && "$out" == "$P3ADIR/sketches/profile-flow-v2.html" ]] \
   && cmp -s "$P3COMP" "$out" && cmp -s "$P3SRC" "$P3V1"; then
  pass "(p) revised candidate is a new plan-linked file and the locked original stays byte-for-byte"
else fail "(p) revised candidate is a new plan-linked file and the locked original stays byte-for-byte" "rc=$rc out=$out err=$(cat "$TMP/p3e")"; fi
"$KEEP" --plan "$P3ADIR/plan.md" --name profile-flow.html "$P3COMP" >"$TMP/p3o" 2>"$TMP/p3e"; rc=$?
if [[ "$rc" -eq 3 ]] && grep -q 'refusing to overwrite' "$TMP/p3e" && cmp -s "$P3SRC" "$P3V1"; then
  pass "(p) plan-linked keep refuses to overwrite the original board"
else fail "(p) plan-linked keep refuses to overwrite the original board" "rc=$rc err=$(cat "$TMP/p3e")"; fi
# Normal revision record (simulated writer): quotes old link and old requirement,
# advances the plan link, leaves the old board readable at its original path.
mkdir -p "$P3ADIR/revisions"
cat > "$P3ADIR/revisions/R01-profile-link.md" <<'EOF'
---
artifact: revision
r: 1
date: 2026-10-28
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: [plan]
commit: fixture
---

# R01 — advance the profile board and copy

## Asked

> Use the revised profile board and the new helper copy.

## Items

- **R01.1 — amend · plan.** Replace [Profile flow](sketches/profile-flow.html) with [Profile flow v2](sketches/profile-flow-v2.html); superseded link: `sketches/profile-flow.html`. The plan requirement changes from "Saving keeps the entered name." to "Saving keeps the entered name and shows a confirmation." The original file stays at `sketches/profile-flow.html`.

## Recorded

Replaced the old sketch link and quoted the superseded requirement; the old board remains readable at its original path.
EOF
python3 - "$P3ADIR/plan.md" <<'PY2'
import sys
from pathlib import Path
p = Path(sys.argv[1]); s = p.read_text()
s = s.replace('- [Profile flow](sketches/profile-flow.html) — optional visual aid; not requirements.',
              '- [Profile flow v2](sketches/profile-flow-v2.html) — optional visual aid; not requirements. (R01)')
s = s.replace('Saving keeps the entered name.', 'Saving keeps the entered name and shows a confirmation. (R01)')
p.write_text(s)
PY2
# Keep the index matching the log in the fixture.
printf '| R01 | 2026-10-28 | amend | plan | advance board and copy | applied |\n' >> "$P3ADIR/plan.md"
if grep -qF 'sketches/profile-flow.html' "$P3ADIR/revisions/R01-profile-link.md" \
   && grep -qF 'Saving keeps the entered name.' "$P3ADIR/revisions/R01-profile-link.md" \
   && grep -qF '(sketches/profile-flow-v2.html)' "$P3ADIR/plan.md" \
   && cmp -s "$P3SRC" "$P3V1" && [[ -f "$P3V1" ]]; then
  pass "(p) revised link/requirements quote the old link and requirement while the original stays readable"
else fail "(p) revised link/requirements quote the old link and requirement while the original stays readable" "revision/plan mismatch"; fi

# Refusals: non-resolving explicit plan, non-plan.md directory/file inputs,
# v1 flat plan, unsafe plan-linked filename, and a symlinked sketches component
# all exit 3 with nothing written and no fallback.
P3REF="$TMP/p3-refuse"; mkdir -p "$P3REF"
(cd "$P3REF" && "$KEEP" --plan "$TMP/p3-no-such-plan/plan.md" "$P3SRC" >"$TMP/p3o" 2>"$TMP/p3e"); rc=$?
if [[ "$rc" -eq 3 ]] && grep -q 'does not resolve' "$TMP/p3e" \
   && grep -q 'no fallback to standalone' "$TMP/p3e" \
   && [[ ! -e "$P3REF/docs/sketches" ]]; then
  pass "(p) non-resolving resolved plan.md path refuses with no standalone fallback"
else fail "(p) non-resolving resolved plan.md path refuses with no standalone fallback" "rc=$rc err=$(cat "$TMP/p3e")"; fi

P3NOPLAN="$TMP/p3-noplan"; mkdir -p "$P3NOPLAN/empty-plan"
"$KEEP" --plan "$P3NOPLAN/empty-plan" "$P3SRC" >"$TMP/p3o" 2>"$TMP/p3e"; rc=$?
if [[ "$rc" -eq 3 ]] && grep -q 'not a resolved v2 plan.md' "$TMP/p3e" \
   && grep -q 'no fallback to standalone' "$TMP/p3e" \
   && [[ ! -e "$P3NOPLAN/empty-plan/sketches" ]]; then
  pass "(p) directory input is refused as non-plan.md and creates nothing"
else fail "(p) directory input is refused as non-plan.md and creates nothing" "rc=$rc err=$(cat "$TMP/p3e")"; fi

P3V1DIR="$TMP/p3-v1"; mkdir -p "$P3V1DIR"
printf -- '---\ntype: feat\nstatus: active\n---\n# Old flat plan\n' > "$P3V1DIR/feat-old.md"
P3V1HASH="$(shasum "$P3V1DIR/feat-old.md")"
"$KEEP" --plan "$P3V1DIR/feat-old.md" "$P3SRC" >"$TMP/p3o" 2>"$TMP/p3e"; rc=$?
if [[ "$rc" -eq 3 ]] && grep -q 'not a resolved v2 plan.md' "$TMP/p3e" \
   && [[ "$(shasum "$P3V1DIR/feat-old.md")" == "$P3V1HASH" ]] \
   && [[ ! -e "$P3V1DIR/feat-old" ]] && [[ ! -e "$P3V1DIR/sketches" ]]; then
  pass "(p) v1 flat plan is refused as non-plan.md without migrating or writing"
else fail "(p) v1 flat plan is refused as non-plan.md without migrating or writing" "rc=$rc err=$(cat "$TMP/p3e")"; fi

P3SAFE="$TMP/p3-safe-name"; mkdir -p "$P3SAFE/feat-safe"
printf -- '---\ntype: feat\nstatus: active\n---\n# Safe\n' > "$P3SAFE/feat-safe/plan.md"
"$KEEP" --plan "$P3SAFE/feat-safe/plan.md" --name 'flow draft.html' "$P3SRC" >"$TMP/p3o" 2>"$TMP/p3e"; rc=$?
if [[ "$rc" -eq 3 ]] && grep -q 'safe portable filename' "$TMP/p3e" \
   && [[ ! -e "$P3SAFE/feat-safe/sketches" ]] && [[ ! -e "$P3SAFE/feat-safe/sketches/flow draft.html" ]]; then
  pass "(p) plan-linked keep refuses an unsafe Markdown link filename and creates nothing"
else fail "(p) plan-linked keep refuses an unsafe Markdown link filename and creates nothing" "rc=$rc err=$(cat "$TMP/p3e")"; fi

P3SYM="$TMP/p3-symlink"; mkdir -p "$P3SYM/feat-sym/plan-src" "$P3SYM/feat-sym/sketches" "$P3SYM/outside"
printf -- '---\ntype: feat\nstatus: active\n---\n# Sym\n' > "$P3SYM/feat-sym/plan.md"
rmdir "$P3SYM/feat-sym/sketches"
ln -s "$P3SYM/outside" "$P3SYM/feat-sym/sketches"
"$KEEP" --plan "$P3SYM/feat-sym/plan.md" "$P3SRC" >"$TMP/p3o" 2>"$TMP/p3e"; rc=$?
if [[ "$rc" -eq 3 ]] && grep -q 'symlink' "$TMP/p3e" \
   && [[ ! -e "$P3SYM/outside/p3-auth-flow.html" ]] \
   && [[ ! -e "$P3SYM/outside/auth-flow.html" ]] \
   && [[ -z "$(ls -A "$P3SYM/outside")" ]]; then
  pass "(p) symlinked plan sketches folder refuses and writes nothing through the link"
else fail "(p) symlinked plan sketches folder refuses and writes nothing through the link" "rc=$rc err=$(cat "$TMP/p3e")"; fi

if [[ "$fails" -eq 0 ]]; then
  printf '\nAll starcrew-sketch assertions passed.\n'
else
  printf '\n%d starcrew-sketch assertion(s) failed.\n' "$fails"
  exit 1
fi
