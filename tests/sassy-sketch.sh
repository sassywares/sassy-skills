#!/usr/bin/env bash
# Offline assertions for the sassy-sketch preview skill: frontmatter/shape,
# arguments, temp-only workflow, self-contained same-format assets, and worked
# samples. Self-contained, offline, bash 3.2.
set -u

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
SKILL="$REPO/skills/sassy-sketch"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/sassy-sketch.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; [[ -n "${2:-}" ]] && printf '%s\n' "$2" | sed 's/^/     /'; fails=$((fails + 1)); }
check_needles() {
  local label="$1" text="$2" needle missing=""
  shift 2
  for needle in "$@"; do
    printf '%s' "$text" | grep -qF -- "$needle" || missing="$missing $needle"
  done
  if [[ -z "$missing" ]]; then pass "$label"
  else fail "$label" "missing:$missing"; fi
}

# (a) required files and frontmatter
missing=""
for f in SKILL.md references/preview.md assets/board-starter.html assets/sample-components.html assets/sample-auth-flow.html; do
  [[ -f "$SKILL/$f" ]] || missing="$missing $f"
done
if [[ -z "$missing" ]]; then pass "(a) skill files exist"; else fail "(a) skill files exist" "missing:$missing"; fi

skill_md="$SKILL/SKILL.md"
if head -1 "$skill_md" | grep -qx -- '---' \
   && grep -q '^name: sassy-sketch$' "$skill_md" \
   && grep -q '^description:' "$skill_md" \
   && grep -q '^argument-hint:.*mode:preview' "$skill_md" \
   && ! grep -Eq '^name: sassy-sketch$' "$SKILL/assets/board-starter.html"; then
  pass "(b) SKILL.md frontmatter and preview argument hint"
else fail "(b) SKILL.md frontmatter and preview argument hint" "$(sed -n '1,14p' "$skill_md")"; fi

# (c) explicit pointers, no scope argument, preview contract is documented
body="$(cat "$skill_md")"
if printf '%s' "$body" | grep -q 'references/preview.md' \
   && printf '%s' "$body" | grep -q 'assets/board-starter.html' \
   && printf '%s' "$body" | grep -q 'assets/sample-components.html' \
   && printf '%s' "$body" | grep -q 'assets/sample-auth-flow.html' \
   && ! printf '%s' "$body" | grep -qi 'scope:' \
   && ! printf '%s' "$body" | grep -qi 'argument-hint.*scope'; then
  pass "(c) explicit pointers and no scope argument"
else fail "(c) explicit pointers and no scope argument" "$body"; fi

# (d) preview reference owns the temp-only, offline, display-only workflow
ref="$(cat "$SKILL/references/preview.md")"
check_needles "(d) preview workflow documents temp safety, board content, handoff and tweaks" "$ref" \
  '/tmp/sassywares/scratch/' 'symlink' 'umask 077' 'Refuse' 'Never write' 'visual notes' 'not approved requirements' 'Review question' 'Exact proposed copy' 'states and transitions' 'display-only' 'No external resources' 'inline CSS' 'Open the file' 'absolute path' 'Tweaks'

# (e) HTML files are self-contained: no external resource dependency or markup.
# The only permitted script-like content is the word "script" in prose; markup
# checks look for actual tags/attributes/imports.
for name in board-starter.html sample-components.html sample-auth-flow.html; do
  f="$SKILL/assets/$name"
  bad=""
  grep -Eiq '<link[^>]+href' "$f" && bad="$bad link"
  grep -Eiq '<script' "$f" && bad="$bad script"
  grep -Eiq '<(img|iframe|video|audio|source|object|embed)\b' "$f" && bad="$bad media"
  grep -Eiq 'https?://|//[a-z0-9]' "$f" && bad="$bad url"
  grep -Eiq '@import|url\(' "$f" && bad="$bad css-url"
  grep -Eiq 'src=' "$f" && bad="$bad src"
  grep -Eiq '<form\b' "$f" && bad="$bad form"
  grep -Eiq 'href=' "$f" && bad="$bad href"
  if [[ -z "$bad" ]]; then pass "(e) $name is self-contained and display-only"
  else fail "(e) $name is self-contained and display-only" "found:$bad"; fi
done

# (f) starter provides the reusable low-fidelity format
starter="$(cat "$SKILL/assets/board-starter.html")"
check_needles "(f) starter carries the reusable board format" "$starter" \
  'sassy-sketch starter v1' '<style>' 'class="board"' 'class="board-head"' 'class="badge"' 'class="review"' 'class="limits"' 'class="screen-grid"' 'class="screen"' 'Exact proposed copy' 'States' 'Transitions' 'Temporary preview — visual notes only, not approved requirements' 'aria-disabled="true"'

# (g) both worked samples use the same HTML format and document the decisions
for name in sample-components.html sample-auth-flow.html; do
  f="$SKILL/assets/$name"
  s="$(cat "$f")"
  check_needles "(g) $name uses the same board format" "$s" \
    '<!doctype html>' '<style>' 'class="board"' 'class="board-head"' 'class="badge"' 'class="review"' 'class="limits"' 'class="screen-grid"' 'class="screen"' 'class="mock-field"' 'class="state"' 'class="transition"' 'Temporary preview — visual notes only, not approved requirements' 'Review question' 'Limits' 'Exact proposed copy' 'States' 'Transitions' 'Proposed' 'Out of scope'
done

# (h) small-component sample: labelled alternatives, a recommendation, copy,
# consequential states and transitions
comp="$(cat "$SKILL/assets/sample-components.html")"
check_needles "(h) small-component sample shows alternatives, copy and states" "$comp" \
  'Alternative A' 'Alternative B' 'recommended' 'Send invite' 'Invalid email' 'Sending' 'Sent' 'Cancel' 'dialog closes'

# (i) auth-flow sample: all three screens, exact copy, consequential states and
# transitions, and an explicit out-of-scope boundary
auth="$(cat "$SKILL/assets/sample-auth-flow.html")"
check_needles "(i) auth-flow sample shows sign-in, sign-up, reset, copy, states and transitions" "$auth" \
  'Screen 1 — Sign in' 'Screen 2 — Sign up' 'Screen 3 — Reset password' 'Create your account' 'Reset your password' 'Send reset link' 'Forgot password?' 'Invalid credentials' 'Email in use' 'Passwords differ' 'Check your email' 'Back to sign in' 'Out of scope' 'display-only'

# (j) tweak lifecycle, safe target reservation, escaping and privacy are pinned
# as prose, not by creating executable HTML examples.
check_needles "(j) SKILL.md keeps one current board and allows safe update or a fresh candidate" "$body" \
  'one current board' 'update that board safely' 'fresh candidate' 'never writes a durable'
check_needles "(j) preview reference keeps one board and allows safe update or a fresh candidate" "$ref" \
  'one current board' 'regular, owned file this run created' 'fresh candidate' 'newly reserved target'
check_needles "(j) preview reference refuses symlinked or unowned roots and leaves and reserves new targets" "$ref" \
  'symlinked or unowned `/tmp/sassywares`' 'symlinked or unowned `scratch`' 'exclusive create' 'never overwrite' 'symlinked, non-regular, or unowned target leaf'
check_needles "(j) preview reference requires escaped literal copy and privacy" "$ref" \
  'Escape every interpolated' 'attribute context' 'literal text or attribute data' 'fictional example copy' 'secrets' 'personal data'

# (k) a preview in a disposable project writes only to the scratch area: model
# the documented flow by copying the starter into a scratch file while hashing
# the project before and after. No skill command writes into the project.
P="$TMP/project"; mkdir -p "$P"
printf 'app\n' > "$P/app.txt"
before="$(cd "$P" && find . -type f -exec shasum {} \; | sort)"
SW="$TMP/sassywares"
(umask 077; mkdir -p "$SW/scratch")
[[ ! -L "$SW" && -O "$SW" ]] || { fail "(k) temp area safety" "unsafe $SW"; }
board="$SW/scratch/20261027T101500Z-auth-flow-test.html"
cp "$SKILL/assets/sample-auth-flow.html" "$board"
after="$(cd "$P" && find . -type f -exec shasum {} \; | sort)"
if [[ "$before" == "$after" ]] && [[ -f "$board" ]] && ! find "$P" -name '*.html' | grep -q .; then
  pass "(k) preview writes only scratch, leaving a disposable project unchanged"
else fail "(k) preview writes only scratch, leaving a disposable project unchanged" "$before"$'\n---\n'"$after"; fi

if [[ "$fails" -eq 0 ]]; then
  printf '\nAll sassy-sketch assertions passed.\n'
else
  printf '\n%d sassy-sketch assertion(s) failed.\n' "$fails"
  exit 1
fi
