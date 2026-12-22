#!/usr/bin/env bash
# Offline assertions for the sassy-sketch skill: preview/keep/revise contract,
# frontmatter/shape, self-contained same-format assets, and real keep fixtures
# proving local destination resolution and every refusal boundary. No network,
# no real project writes, bash 3.2.
set -u

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
SKILL="$REPO/skills/sassy-sketch"
KEEP="$SKILL/scripts/keep"
DETECT="$REPO/skills/sassy-setup/scripts/detect.sh"
TMP="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/sassy-sketch.XXXXXX")" && pwd -P)"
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
expect_rc() { # <label> <expected> <actual>
  if [[ "$3" == "$2" ]]; then pass "$1"; else fail "$1" "expected rc $2, got $3"; fi
}

# (a) required files and frontmatter
missing=""
for f in SKILL.md references/preview.md references/keep.md references/revise.md scripts/keep assets/board-starter.html assets/sample-components.html assets/sample-auth-flow.html; do
  [[ -f "$SKILL/$f" ]] || missing="$missing $f"
done
[[ -x "$KEEP" ]] || missing="$missing executable-scripts/keep"
if [[ -z "$missing" ]]; then pass "(a) skill files exist"; else fail "(a) skill files exist" "missing:$missing"; fi

skill_md="$SKILL/SKILL.md"
if head -1 "$skill_md" | grep -qx -- '---' \
   && grep -q '^name: sassy-sketch$' "$skill_md" \
   && grep -q '^description:' "$skill_md" \
   && grep -q '^argument-hint:.*mode:preview' "$skill_md" \
   && grep -qF 'mode:preview|keep|revise' "$skill_md" \
   && ! grep -Eq '^name: sassy-sketch$' "$SKILL/assets/board-starter.html"; then
  pass "(b) SKILL.md frontmatter and preview/keep/revise argument hint"
else fail "(b) SKILL.md frontmatter and preview/keep/revise argument hint" "$(sed -n '1,14p' "$skill_md")"; fi

# (c) explicit pointers, one dispatch reference per outcome, no scope argument
body="$(cat "$skill_md")"
if printf '%s' "$body" | grep -q 'references/preview.md' \
   && printf '%s' "$body" | grep -q 'references/keep.md' \
   && printf '%s' "$body" | grep -q 'references/revise.md' \
   && printf '%s' "$body" | grep -q 'assets/board-starter.html' \
   && printf '%s' "$body" | grep -q 'assets/sample-components.html' \
   && printf '%s' "$body" | grep -q 'assets/sample-auth-flow.html' \
   && printf '%s' "$body" | grep -q 'scripts/keep' \
   && ! printf '%s' "$body" | grep -qi 'scope:' \
   && ! printf '%s' "$body" | grep -qi 'argument-hint.*scope'; then
  pass "(c) explicit outcome references, keep script and no scope argument"
else fail "(c) explicit outcome references, keep script and no scope argument" "$body"; fi

# (d) preview reference + shared skill rules own the temp-only, offline,
# display-only preview workflow.
ref="$(cat "$SKILL/references/preview.md")"
check_needles "(d) preview workflow documents temp safety, board content, handoff and tweaks" "$body $ref" \
  '/tmp/sassywares/scratch/' 'symlink' 'umask 077' 'Refuse' 'Never write' 'visual notes' 'not approved requirements' 'Review question' 'Exact proposed copy' 'states and transitions' 'display-only' 'No external resources' 'inline CSS' 'Open the file' 'absolute path' 'Tweaks'

# (e) HTML files are self-contained: no external resource dependency or markup.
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
  'artifacts.sketches' 'docs/sketches' 'nearest config walking up' 'only this keep write may create it when missing' 'scripts/keep'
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
reject_check "(m) escaping ../ destination refused" "$D1" 'escapes or points at the project root' "$D1/src/board.html"
[[ ! -e "$TMP/outside" ]] && pass "(m) escaping destination wrote nothing outside" || fail "(m) escaping destination wrote nothing outside"

D2="$(make_rejects_fixture abs '/tmp/sassy-sketch-abs')"
reject_check "(m) absolute destination refused" "$D2" 'not relative to the project' "$D2/src/board.html"
[[ ! -e /tmp/sassy-sketch-abs ]] && pass "(m) absolute destination wrote nothing" || fail "(m) absolute destination wrote nothing"

D3="$(make_rejects_fixture tilde '~/boards')"
reject_check "(m) tilde destination refused" "$D3" 'not relative to the project' "$D3/src/board.html"
D3B="$(make_rejects_fixture tilde-literal '~boards')"
reject_check "(m) literal leading tilde destination refused" "$D3B" 'not relative to the project' "$D3B/src/board.html"

D4="$(make_rejects_fixture root '.')"
reject_check "(m) root destination refused" "$D4" 'project root' "$D4/src/board.html"

D5="$(make_rejects_fixture dotdot 'docs/../outside')"
reject_check "(m) inner .. destination component refused" "$D5" 'escapes or points at the project root' "$D5/src/board.html"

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
reject_check "(m) empty artifacts.sketches refused" "$D12" 'artifacts.sketches is empty' "$D12/src/board.html"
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
if [[ "$rc" -ne 0 ]] && printf '%s' "$out" | grep -q 'artifacts.sketches.*walks outside'; then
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
if [[ "$rc" -ne 0 ]] && printf '%s' "$out" | grep -qF "drift: artifacts.sketches '~boards' is not relative to the config"; then
  pass "(n) literal leading tilde in artifacts.sketches is check drift"
else fail "(n) literal leading tilde in artifacts.sketches is check drift" "rc=$rc $out"; fi
bash "$DETECT" --root "$C4" --sync --write --no-agents >/dev/null 2>&1
if grep -q 'sketches: docs/sketches' "$C4/.sassywares/config.yaml" \
   && ! grep -q 'sketches: ~boards' "$C4/.sassywares/config.yaml"; then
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

if [[ "$fails" -eq 0 ]]; then
  printf '\nAll sassy-sketch assertions passed.\n'
else
  printf '\n%d sassy-sketch assertion(s) failed.\n' "$fails"
  exit 1
fi
