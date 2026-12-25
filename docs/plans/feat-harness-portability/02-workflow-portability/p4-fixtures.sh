#!/usr/bin/env bash
# P4 disposable fixture probes for the workflow-portability candidate.
# This is offline/fixture evidence. It never calls a model provider with credentials,
# never writes to the real user stores, and removes its own temp tree via an EXIT trap.
set -euo pipefail

EXPECTED_HEAD="${EXPECTED_HEAD:-68b311e7746dd2bacad42a7c4b38344877ba02ac}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT="$(cd "$SCRIPT_DIR/../../../.." && pwd -P)"
REAL_HOME="${HOME:?}"
REAL_PATH="${PATH:?}"
PI_BIN="${PI_BIN:-$REAL_HOME/.pi/agent/bin/pi}"
CLAUDE_BIN="${CLAUDE_BIN:-$(command -v claude)}"
PI_PACKAGE="${PI_PACKAGE:-$REAL_HOME/.pi/agent/install/releases/1.8.0/node_modules/@earendil-works/pi-coding-agent}"
BUN_BIN="${BUN_BIN:-$(command -v bun)}"
NODE_BIN="${NODE_BIN:-$(command -v node)}"

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
pass() { printf 'PASS: %s\n' "$*"; }
sha() { shasum -a 256 "$1" | awk '{print $1}'; }

actual_head="$(git -C "$ROOT" rev-parse HEAD)"
[ "$actual_head" = "$EXPECTED_HEAD" ] || fail "candidate HEAD is $actual_head, expected $EXPECTED_HEAD"
pass "candidate HEAD $actual_head (status: $(git -C "$ROOT" status --short | tr '\n' ';'))"

[ -x "$PI_BIN" ] || fail "Pi binary not found: $PI_BIN"
[ -n "$CLAUDE_BIN" ] && [ -x "$CLAUDE_BIN" ] || fail "Claude binary not found"
[ -d "$PI_PACKAGE" ] || fail "Pi package not found: $PI_PACKAGE"
[ -x "$BUN_BIN" ] || fail "bun not found"
[ -x "$NODE_BIN" ] || fail "node not found"

# Find the newest cached Skills CLI and record both versions available offline.
SKILLS_CLI="${SKILLS_CLI:-}"
if [ -z "$SKILLS_CLI" ]; then
  SKILLS_CLI="$(timeout 15 find "$REAL_HOME/.npm/_npx" -path '*/node_modules/skills/bin/cli.mjs' -type f 2>/dev/null | while IFS= read -r f; do
    pkg="$(dirname "$(dirname "$f")")/package.json"
    v="$(timeout 10 "$NODE_BIN" -p "require('$pkg').version" 2>/dev/null || echo 0)"
    printf '%s\t%s\n' "$v" "$f"
  done | sort -Vr | head -1 | cut -f2)"
fi
[ -n "$SKILLS_CLI" ] && [ -f "$SKILLS_CLI" ] || fail "cached Skills CLI not found"
skills_version() { timeout 10 "$NODE_BIN" -p "require('$(dirname "$(dirname "$1")")/package.json').version"; }
SKILLS_VER="$(skills_version "$SKILLS_CLI")"
[ -n "$SKILLS_VER" ] || fail "could not resolve cached Skills CLI version: $SKILLS_CLI"
CLAUDE_VER="$(timeout 15 "$CLAUDE_BIN" --version 2>&1 | head -1)"
PI_VER="$(timeout 15 "$PI_BIN" --version 2>&1 | head -1)"
printf 'INFO: node=%s bun=%s skills_cli=%s skills=%s pi=%s claude=%s\n' \
  "$(timeout 10 "$NODE_BIN" --version)" "$(timeout 10 "$BUN_BIN" --version)" "$SKILLS_CLI" "$SKILLS_VER" "$PI_VER" "$CLAUDE_VER"

T="$(mktemp -d "${TMPDIR:-/tmp}/p4-workflow-proof.XXXXXX")"
trap 'rm -rf "$T"' EXIT

mkdir -p "$T/tmp"
export TMPDIR="$T/tmp"
export LANG="${LANG:-en_US.UTF-8}"

ROSTER_COUNT="$(wc -l < "$ROOT/skills/sassy-setup/assets/roster" | tr -d ' ')"
[ "$ROSTER_COUNT" = "24" ] || fail "unexpected roster count $ROSTER_COUNT"

make_project() {
  local p="$1"
  mkdir -p "$p/.sassywares"
  : > "$p/.sassywares/consumers"
  printf 'fixture\n' > "$p/README.md"
  git -C "$p" init -q -b feat/p4-fixture
  git -C "$p" config user.name 'Fixture User'
  git -C "$p" config user.email 'fixture@example.invalid'
  git -C "$p" add .
  git -C "$p" commit -qm 'fixture: initial'
}

PROJECT="$T/project"
ORIGIN="$T/origin.git"
make_project "$PROJECT"
git init -q --bare "$ORIGIN"
git -C "$PROJECT" remote add origin "$ORIGIN"
git -C "$PROJECT" push -qu origin feat/p4-fixture
pass "disposable project + throwaway local origin created; consumers empty"

# ---------------------------------------------------------------------------
# 1. Packaging installs: project and user scope, both harnesses, exact candidate.
# ---------------------------------------------------------------------------
run_skills_cli() {
  # Usage: run_skills_cli <home> <cwd> <args...>
  local home="$1" cwd="$2"; shift 2
  (cd "$cwd" && env -i PATH="$REAL_PATH" HOME="$home" TMPDIR="$TMPDIR" LANG="$LANG" \
    TERM=dumb NO_COLOR=1 CI=1 DO_NOT_TRACK=1 \
    "$NODE_BIN" "$SKILLS_CLI" "$@")
}

assert_installed_tree() {
  local base="$1" label="$2"
  local count=0 skill
  while IFS= read -r skill; do
    count=$((count + 1))
    [ -d "$base/$skill" ] || fail "$label missing installed skill $skill"
    diff -qr "$ROOT/skills/$skill" "$base/$skill" >/dev/null \
      || fail "$label installed skill differs from candidate: $skill"
  done < "$ROOT/skills/sassy-setup/assets/roster"
  [ "$count" = "$ROSTER_COUNT" ] || fail "$label expected $ROSTER_COUNT skills, saw $count"
  for role in scout worker reviewer simplifier validator; do
    cmp -s "$ROOT/skills/sassy-setup/assets/roles/$role.md" \
      "$base/sassy-setup/assets/roles/$role.md" \
      || fail "$label role asset differs from candidate: $role.md"
  done
  pass "$label: $count skills + 5 role assets byte-identical to candidate"
}

PROJECT_HOME="$T/home-project"
mkdir -p "$PROJECT_HOME"
run_skills_cli "$PROJECT_HOME" "$PROJECT" add "$ROOT" --skill '*' \
  --agent pi --agent claude-code -y --copy --json > "$T/project-install.json" 2> "$T/project-install.err"
"$NODE_BIN" - "$T/project-install.json" "$ROSTER_COUNT" <<'NODE'
const fs = require('node:fs');
const j = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
if (!Array.isArray(j) || j.length !== Number(process.argv[3])) throw new Error(`expected ${process.argv[3]} entries, got ${j.length}`);
for (const e of j) {
  if (e.status !== 'installed' || e.scope !== 'project' || e.mode !== 'copy') throw new Error(JSON.stringify(e));
  if (!Array.isArray(e.agents) || !e.agents.includes('Pi') || !e.agents.includes('Claude Code')) throw new Error(JSON.stringify(e));
  if (!e.hash || !e.path) throw new Error(JSON.stringify(e));
}
console.log(`PASS: project CLI JSON: ${j.length} installed entries, scope=project, mode=copy, agents=Pi+Claude Code, hashes+paths present`);
NODE
assert_installed_tree "$PROJECT/.agents/skills" "project Pi (.agents/skills)"
assert_installed_tree "$PROJECT/.claude/skills" "project Claude (.claude/skills)"
pass "project install skipped harness wiring: no project .pi/agents or .claude/agents created"
[ ! -e "$PROJECT/.pi/agents" ] && [ ! -e "$PROJECT/.claude/agents" ] || fail "installer created native agent dirs"

USER_HOME="$T/home-user"
mkdir -p "$USER_HOME"
run_skills_cli "$USER_HOME" "$PROJECT" add "$ROOT" --skill '*' \
  -g --agent pi --agent claude-code -y --copy --json > "$T/user-install.json" 2> "$T/user-install.err"
"$NODE_BIN" - "$T/user-install.json" "$ROSTER_COUNT" <<'NODE'
const fs = require('node:fs');
const j = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
if (!Array.isArray(j) || j.length !== Number(process.argv[3])) throw new Error(`expected ${process.argv[3]} entries, got ${j.length}`);
for (const e of j) {
  if (e.status !== 'installed' || e.scope !== 'global' || e.mode !== 'copy') throw new Error(JSON.stringify(e));
  if (!Array.isArray(e.agents) || !e.agents.includes('Pi') || !e.agents.includes('Claude Code')) throw new Error(JSON.stringify(e));
}
console.log(`PASS: user/global CLI JSON: ${j.length} installed entries, scope=global, mode=copy, agents=Pi+Claude Code`);
NODE
assert_installed_tree "$USER_HOME/.agents/skills" "user Pi (~/.agents/skills)"
assert_installed_tree "$USER_HOME/.claude/skills" "user Claude (~/.claude/skills)"
[ ! -e "$USER_HOME/.pi/agent/agents" ] && [ ! -e "$USER_HOME/.claude/agents" ] \
  || fail "user install created native agent dirs"
pass "user install skipped harness wiring: no ~/.pi/agent/agents or ~/.claude/agents created"

# ---------------------------------------------------------------------------
# 2. Native wiring fixture: a handwritten seed/approval protocol stub (not
#    executed suite setup) over exact bundled assets, missing-only, conflicts,
#    same-scope duplicate names, decline, repeat, and native re-resolution.
# ---------------------------------------------------------------------------
hash_tree() {
  local base="$1" out="$2"
  (cd "$base" && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 shasum -a 256) > "$out"
}

# The canonical role asset is already accepted by both formats: both require
# name + description and allow the role body verbatim. No model/provider is set.
# Read-only remains instruction-only because restricting Bash would remove the
# shell capability the canonical roles explicitly require.
pi_agent_dir="$T/pi-user"
pi_project_agents="$PROJECT/.pi/agents"
mkdir -p "$pi_agent_dir/agents" "$pi_project_agents" "$T/home-pi" "$T/home-claude"
cp "$ROOT/skills/sassy-setup/assets/roles/simplifier.md" "$pi_agent_dir/agents/simplifier.md"
mkdir -p "$PROJECT/.claude/agents"
claude_agent_dir="$T/claude-user"
mkdir -p "$claude_agent_dir/agents" "$pi_project_agents" "$PROJECT/.claude/agents"
cp "$ROOT/skills/sassy-setup/assets/roles/simplifier.md" "$claude_agent_dir/agents/simplifier.md"
custom_reviewer_a="$T/custom-reviewer-a.md"
custom_reviewer_b="$T/custom-reviewer-b.md"
custom_scout="$T/custom-scout.md"
printf '%s\n' '---' 'name: reviewer' 'description: custom fixture reviewer A' '---' 'CUSTOM REVIEWER A' > "$custom_reviewer_a"
printf '%s\n' '---' 'name: reviewer' 'description: custom fixture reviewer B' '---' 'CUSTOM REVIEWER B' > "$custom_reviewer_b"
printf '%s\n' '---' 'name: scout' 'description: custom fixture scout' '---' 'CUSTOM SCOUT' > "$custom_scout"
for root in "$pi_project_agents" "$PROJECT/.claude/agents"; do
  cp "$custom_reviewer_a" "$root/reviewer-a.md"
  cp "$custom_reviewer_b" "$root/reviewer-b.md"
  cp "$custom_scout" "$root/scout.md"
done

# Pi discovery helper imports the installed 1.8.0 example implementation directly.
cat > "$T/pi-discover.ts" <<EOF
import { discoverAgents } from "$PI_PACKAGE/examples/extensions/subagent/agents.ts";
const scope = process.argv[2] as "user" | "project" | "both";
const out = discoverAgents("$PROJECT", scope);
console.log(JSON.stringify(out));
EOF

pi_discover() {
  local scope="$1" out="$2"
  (cd "$PROJECT" && env -i PATH="$REAL_PATH" HOME="$T/home-pi" \
    PI_CODING_AGENT_DIR="$pi_agent_dir" TMPDIR="$TMPDIR" LANG="$LANG" \
    timeout 20 "$BUN_BIN" "$T/pi-discover.ts" "$scope" > "$out")
}

pi_summary() {
  local file="$1"
  "$NODE_BIN" - "$file" <<'NODE'
const fs = require('node:fs');
const j = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const rows = j.agents.map(a => ({name: a.name, source: a.source, file: a.filePath.split('/').slice(-1)[0], hash: require('node:crypto').createHash('sha256').update(fs.readFileSync(a.filePath)).digest('hex').slice(0,12)}));
rows.sort((a,b) => a.name.localeCompare(b.name));
console.log(JSON.stringify({projectAgentsDir: j.projectAgentsDir, agents: rows}));
NODE
}

pi_discover both "$T/pi-before.json"
pi_discover user "$T/pi-before-user.json"
pi_summary "$T/pi-before.json" > "$T/pi-before-summary.json"
pi_summary "$T/pi-before-user.json" > "$T/pi-before-user-summary.json"
printf 'INFO: Pi before both: %s\n' "$(cat "$T/pi-before-summary.json")"
printf 'INFO: Pi before user scope: %s\n' "$(cat "$T/pi-before-user-summary.json")"
"$NODE_BIN" - "$T/pi-before-summary.json" "$T/pi-before-user-summary.json" <<'NODE'
const fs = require('node:fs');
const both = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const user = JSON.parse(fs.readFileSync(process.argv[3], 'utf8'));
const names = a => a.agents.map(x => x.name).sort();
if (JSON.stringify(names(both)) !== JSON.stringify(['reviewer','scout','simplifier'])) throw new Error(JSON.stringify(names(both)));
if (JSON.stringify(names(user)) !== JSON.stringify(['simplifier'])) throw new Error(JSON.stringify(names(user)));
const simplifier = both.agents.find(a => a.name === 'simplifier');
if (simplifier.source !== 'user') throw new Error(JSON.stringify(simplifier));
const scout = both.agents.find(a => a.name === 'scout');
if (scout.source !== 'project') throw new Error(JSON.stringify(scout));
console.log('PASS: Pi native discovery before setup: simplifier user canonical; scout project custom; duplicate reviewer files resolved to one project entry; project-only roles hidden under user scope');
NODE

# Claude discovery is observable at init before authentication fails.
claude_agents() {
  local out="$1" err="$2"
  (cd "$PROJECT" && env -i PATH="$REAL_PATH" HOME="$T/home-claude" \
    CLAUDE_CONFIG_DIR="$claude_agent_dir" TMPDIR="$TMPDIR" LANG="$LANG" \
    TERM=dumb NO_COLOR=1 USER=fixture LOGNAME=fixture SHELL=/bin/sh \
    timeout 20 "$CLAUDE_BIN" --no-session-persistence --strict-mcp-config \
      -p --output-format stream-json --verbose \
      'fixture no-auth discovery' </dev/null) > "$out" 2> "$err" || true
}
claude_agents "$T/claude-before.jsonl" "$T/claude-before.err"
"$NODE_BIN" - "$T/claude-before.jsonl" "$T/claude-before.err" <<'NODE'
const fs = require('node:fs');
const text = fs.readFileSync(process.argv[2], 'utf8');
const err = fs.readFileSync(process.argv[3], 'utf8');
const m = text.match(/"agents":\[[^\]]*\]/);
if (!m) throw new Error('no init agents array in Claude output: ' + text.slice(0,500));
const agents = JSON.parse(m[0].slice('"agents":'.length));
const fixtureRoles = ['reviewer','scout','simplifier','validator','worker'];
const counts = Object.fromEntries(fixtureRoles.map(r => [r, agents.filter(a => a === r).length]));
const expected = {reviewer:1, scout:1, simplifier:1, validator:0, worker:0};
if (JSON.stringify(counts) !== JSON.stringify(expected)) throw new Error('fixture role counts before setup: ' + JSON.stringify(counts));
if (!/Not logged in/i.test(text + err)) throw new Error('expected isolated Claude auth failure, got: ' + (text + err).slice(0,500));
console.log('PASS: Claude native discovery before setup: fixture roles ' + JSON.stringify(counts) + '; auth failed closed with Not logged in');
NODE

snapshot_all() {
  (cd "$T" && find project/.pi/agents project/.claude/agents pi-user/agents claude-user/agents \
    -type f -print0 | LC_ALL=C sort -z | xargs -0 shasum -a 256) > "$1"
}
snapshot_all "$T/snap-before.txt"

# Handwritten fixture-side seed/approval protocol stub, NOT executed suite setup.
# It classifies from the actual files and candidate hashes, writes nothing on
# decline/check/repeat, and creates a canonical missing definition only with an
# explicit approval flag. It does not implement native scope precedence: the
# fixture seeds duplicates only within one scope and refuses a role occupied in
# both scopes.
apply_wiring() {
  local harness="$1" mode="$2" project_dir="$3" user_dir="$4"
  local changed=0
  local role src dest name file files count
  local project_files user_files
  for role in scout worker reviewer simplifier validator; do
    src="$ROOT/skills/sassy-setup/assets/roles/$role.md"
    name="$role"
    project_files=()
    user_files=()
    while IFS= read -r file; do
      [ -n "$file" ] || continue
      if [ "$(awk 'NR==1&&$0=="---"{fm=1;next} fm&&$0=="---"{exit} fm&&$0~/^name:[[:space:]]*/{sub(/^name:[[:space:]]*/,""); print; exit}' "$file")" = "$name" ]; then
        project_files+=("$file")
      fi
    done < <(find "$project_dir" -type f -name '*.md' 2>/dev/null | LC_ALL=C sort)
    while IFS= read -r file; do
      [ -n "$file" ] || continue
      if [ "$(awk 'NR==1&&$0=="---"{fm=1;next} fm&&$0=="---"{exit} fm&&$0~/^name:[[:space:]]*/{sub(/^name:[[:space:]]*/,""); print; exit}' "$file")" = "$name" ]; then
        user_files+=("$file")
      fi
    done < <(find "$user_dir" -type f -name '*.md' 2>/dev/null | LC_ALL=C sort)
    if [ "${#project_files[@]}" -gt 0 ] && [ "${#user_files[@]}" -gt 0 ]; then
      printf 'REFUSED[%s] %s=unexpected-cross-scope-fixture-occupancy project=%s user=%s\n' \
        "$harness" "$role" "${project_files[*]}" "${user_files[*]}"
      fail "$harness $role is seeded in both project and user scope; handwritten stub does not model cross-scope precedence"
    fi
    if [ "${#project_files[@]}" -gt 0 ]; then
      files=("${project_files[@]}")
    elif [ "${#user_files[@]}" -gt 0 ]; then
      files=("${user_files[@]}")
    else
      files=()
    fi
    count="${#files[@]}"
    if [ "$count" -gt 1 ]; then
      printf 'CLASSIFY[%s] %s=conflict/ambiguous (%s same-name definitions within one scope: %s)\n' \
        "$harness" "$role" "$count" "${files[*]}"
      continue
    fi
    if [ "$count" -eq 1 ]; then
      if cmp -s "$src" "${files[0]}"; then
        printf 'CLASSIFY[%s] %s=already-present (%s)\n' "$harness" "$role" "${files[0]#$T/}"
      else
        printf 'CLASSIFY[%s] %s=conflict/custom (%s)\n' "$harness" "$role" "${files[0]#$T/}"
      fi
      continue
    fi
    printf 'CLASSIFY[%s] %s=missing/proposed -> %s\n' "$harness" "$role" "${project_dir#$T/}/$role.md"
    if [ "$mode" = "approve" ]; then
      dest="$project_dir/$role.md"
      # Re-inspect just before create; never clobber an existing destination.
      if [ -e "$dest" ] || [ -L "$dest" ]; then
        printf 'BLOCKED[%s] %s destination appeared: %s\n' "$harness" "$role" "$dest"
        continue
      fi
      (set -o noclobber; cat "$src" > "$dest") || { printf 'BLOCKED[%s] %s create failed\n' "$harness" "$role"; continue; }
      cmp -s "$src" "$dest" || fail "$harness $role post-write verification failed"
      changed=$((changed + 1))
      printf 'NEWLY-WIRED[%s] %s -> %s\n' "$harness" "$role" "${dest#$T/}"
    fi
  done
  printf 'WRITE-COUNT[%s] %s=%s\n' "$harness" "$mode" "$changed"
}

# Decline on both: no bytes change.
apply_wiring pi decline "$pi_project_agents" "$pi_agent_dir/agents" > "$T/pi-decline.log"
apply_wiring claude decline "$PROJECT/.claude/agents" "$claude_agent_dir/agents" > "$T/claude-decline.log"
snapshot_all "$T/snap-after-decline.txt"
cmp -s "$T/snap-before.txt" "$T/snap-after-decline.txt" || fail "decline changed fixture bytes"
grep -q 'WRITE-COUNT\[pi\] decline=0' "$T/pi-decline.log" || fail "Pi decline wrote"
grep -q 'WRITE-COUNT\[claude\] decline=0' "$T/claude-decline.log" || fail "Claude decline wrote"
pass "decline: no bytes changed; output: $(tr '\n' '|' < "$T/pi-decline.log")$(tr '\n' '|' < "$T/claude-decline.log")"

# Approved setup adds only worker+validator; ambiguous reviewer and custom scout
# keep every byte; canonical simplifier stays user-scoped.
apply_wiring pi approve "$pi_project_agents" "$pi_agent_dir/agents" > "$T/pi-approve.log"
apply_wiring claude approve "$PROJECT/.claude/agents" "$claude_agent_dir/agents" > "$T/claude-approve.log"
cat "$T/pi-approve.log" "$T/claude-approve.log"
grep -q 'WRITE-COUNT\[pi\] approve=2' "$T/pi-approve.log" || fail "Pi approve count"
grep -q 'WRITE-COUNT\[claude\] approve=2' "$T/claude-approve.log" || fail "Claude approve count"
for root in "$pi_project_agents" "$PROJECT/.claude/agents"; do
  cmp -s "$custom_reviewer_a" "$root/reviewer-a.md" || fail "reviewer-a modified"
  cmp -s "$custom_reviewer_b" "$root/reviewer-b.md" || fail "reviewer-b modified"
  cmp -s "$custom_scout" "$root/scout.md" || fail "scout modified"
  cmp -s "$ROOT/skills/sassy-setup/assets/roles/worker.md" "$root/worker.md" || fail "worker not canonical"
  cmp -s "$ROOT/skills/sassy-setup/assets/roles/validator.md" "$root/validator.md" || fail "validator not canonical"
  [ ! -e "$root/simplifier.md" ] || fail "shadowing simplifier written to project"
done
cmp -s "$ROOT/skills/sassy-setup/assets/roles/simplifier.md" "$pi_agent_dir/agents/simplifier.md" || fail "Pi user simplifier changed"
cmp -s "$ROOT/skills/sassy-setup/assets/roles/simplifier.md" "$claude_agent_dir/agents/simplifier.md" || fail "Claude user simplifier changed"
pass "approve: only genuinely missing worker+validator wired; existing/ambiguous/custom bytes preserved; already-present simplifier not shadowed"

# Repeat and check-only: no bytes change.
snapshot_all "$T/snap-after-approve.txt"
apply_wiring pi repeat "$pi_project_agents" "$pi_agent_dir/agents" > "$T/pi-repeat.log"
apply_wiring claude repeat "$PROJECT/.claude/agents" "$claude_agent_dir/agents" > "$T/claude-repeat.log"
snapshot_all "$T/snap-after-repeat.txt"
cmp -s "$T/snap-after-approve.txt" "$T/snap-after-repeat.txt" || fail "repeat changed bytes"
grep -q 'WRITE-COUNT\[pi\] repeat=0' "$T/pi-repeat.log" || fail "Pi repeat wrote"
grep -q 'WRITE-COUNT\[claude\] repeat=0' "$T/claude-repeat.log" || fail "Claude repeat wrote"
pass "repeat: no bytes changed and no duplicate definitions written"

# Re-resolve after setup through the actual harnesses.
pi_discover both "$T/pi-after.json"
pi_summary "$T/pi-after.json" > "$T/pi-after-summary.json"
printf 'INFO: Pi after both: %s\n' "$(cat "$T/pi-after-summary.json")"
"$NODE_BIN" - "$T/pi-after-summary.json" "$T/pi-after.json" \
  "$ROOT/skills/sassy-setup/assets/roles" "$custom_scout" "$custom_reviewer_a" "$custom_reviewer_b" <<'NODE'
const fs = require('node:fs');
const crypto = require('node:crypto');
const both = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const raw = JSON.parse(fs.readFileSync(process.argv[3], 'utf8'));
const roleDir = process.argv[4];
const scoutSeed = process.argv[5];
const reviewerSeeds = { 'reviewer-a.md': process.argv[6], 'reviewer-b.md': process.argv[7] };
const fileHash = p => crypto.createHash('sha256').update(fs.readFileSync(p)).digest('hex');
const basename = p => p.split('/').slice(-1)[0];
const by = Object.fromEntries(both.agents.map(a => [a.name, a]));
const rawBy = Object.fromEntries(raw.agents.map(a => [a.name, a]));
const names = both.agents.map(a => a.name).sort();
if (JSON.stringify(names) !== JSON.stringify(['reviewer','scout','simplifier','validator','worker'])) throw new Error(JSON.stringify(names));
for (const n of ['validator','worker']) {
  if (by[n].source !== 'project' || rawBy[n].source !== 'project' || fileHash(rawBy[n].filePath) !== fileHash(`${roleDir}/${n}.md`)) throw new Error(JSON.stringify(rawBy[n]));
}
if (by.simplifier.source !== 'user' || rawBy.simplifier.source !== 'user' || fileHash(rawBy.simplifier.filePath) !== fileHash(`${roleDir}/simplifier.md`)) throw new Error(JSON.stringify(rawBy.simplifier));
if (by.scout.source !== 'project' || rawBy.scout.source !== 'project' || basename(rawBy.scout.filePath) !== 'scout.md' || fileHash(rawBy.scout.filePath) !== fileHash(scoutSeed)) throw new Error(JSON.stringify(rawBy.scout));
const reviewerName = basename(rawBy.reviewer.filePath);
if (by.reviewer.source !== 'project' || rawBy.reviewer.source !== 'project' || !Object.hasOwn(reviewerSeeds, reviewerName) || fileHash(rawBy.reviewer.filePath) !== fileHash(reviewerSeeds[reviewerName])) throw new Error(JSON.stringify(rawBy.reviewer));
console.log('PASS: Pi after setup resolves project canonical worker+validator, project custom scout seed, one byte-exact seeded reviewer, and user canonical simplifier');
NODE

claude_agents "$T/claude-after.jsonl" "$T/claude-after.err"
"$NODE_BIN" - "$T/claude-after.jsonl" "$T/claude-after.err" <<'NODE'
const fs = require('node:fs');
const text = fs.readFileSync(process.argv[2], 'utf8');
const err = fs.readFileSync(process.argv[3], 'utf8');
const m = text.match(/"agents":\[[^\]]*\]/);
if (!m) throw new Error('no init agents array after setup: ' + text.slice(0,500));
const agents = JSON.parse(m[0].slice('"agents":'.length));
const fixtureRoles = ['reviewer','scout','simplifier','validator','worker'];
const counts = Object.fromEntries(fixtureRoles.map(r => [r, agents.filter(a => a === r).length]));
const expected = {reviewer:1, scout:1, simplifier:1, validator:1, worker:1};
if (JSON.stringify(counts) !== JSON.stringify(expected)) throw new Error('fixture role counts after setup: ' + JSON.stringify(counts));
if (!/Not logged in/i.test(text + err)) throw new Error('expected isolated Claude auth failure');
console.log('PASS: Claude after setup discovers fixture roles ' + JSON.stringify(counts));
NODE

# Earlier-bundled stale provenance is only claimable if an earlier bundled asset
# exists in candidate HEAD-reachable history. Tags are not inspected. On this
# candidate the roles were added in one HEAD-reachable commit; record absence
# instead of inventing a stale definition.
role_commits="$(git -C "$ROOT" log HEAD --format=%H -- skills/sassy-setup/assets/roles | wc -l | tr -d ' ')"
if [ "$role_commits" = "1" ]; then
  printf 'INFO: stale-bundle fixture not available: candidate HEAD-reachable history has %s commit touching bundled roles; no earlier bundled asset is reachable from HEAD (tags not checked); custom differing content classified conflict, not stale\n' "$role_commits"
else
  fail "bundled role history changed; add a real earlier-asset stale check"
fi

# ---------------------------------------------------------------------------
# 3. Live harness entry points fail closed without credentials.
# ---------------------------------------------------------------------------
mkdir -p "$T/pi-auth" "$T/home-pi-auth" "$T/claude-auth" "$T/home-claude-auth"
set +e
(cd "$PROJECT" && env -i PATH="$REAL_PATH" HOME="$T/home-pi-auth" \
  PI_CODING_AGENT_DIR="$T/pi-auth" PI_CODING_AGENT=true \
  PI_PROVIDER=deepseek PI_MODEL=deepseek-flash \
  TMPDIR="$TMPDIR" LANG="$LANG" TERM=dumb \
  timeout 30 "$PI_BIN" --agent-dir "$T/pi-auth" --no-session --no-extensions \
    --no-skills --no-prompt-templates --provider deepseek --model deepseek-flash \
    -p 'fixture no-auth probe' </dev/null) > "$T/pi-auth.out" 2> "$T/pi-auth.err"
pi_status=$?
set -e
[ "$pi_status" -ne 0 ] || fail "Pi unexpectedly succeeded without credentials"
if ! grep -Eiq 'No API key found|login|API key' "$T/pi-auth.out" "$T/pi-auth.err"; then
  fail "Pi did not report a missing credential: $(cat "$T/pi-auth.out" "$T/pi-auth.err" | head -5)"
fi
pass "Pi live probe blocked closed (exit $pi_status): $(cat "$T/pi-auth.out" "$T/pi-auth.err" | tr '\n' ' ' | head -c 220)"

set +e
(cd "$PROJECT" && env -i PATH="$REAL_PATH" HOME="$T/home-claude-auth" \
  CLAUDE_CONFIG_DIR="$T/claude-auth" TMPDIR="$TMPDIR" LANG="$LANG" \
  TERM=dumb NO_COLOR=1 USER=fixture LOGNAME=fixture SHELL=/bin/sh \
  timeout 30 "$CLAUDE_BIN" --no-session-persistence --strict-mcp-config \
    -p 'fixture no-auth probe' </dev/null) > "$T/claude-auth.out" 2> "$T/claude-auth.err"
claude_status=$?
set -e
[ "$claude_status" -ne 0 ] || fail "Claude unexpectedly succeeded without credentials"
if ! grep -Eiq 'Not logged in|login' "$T/claude-auth.out" "$T/claude-auth.err"; then
  fail "Claude did not report a missing login: $(cat "$T/claude-auth.out" "$T/claude-auth.err" | head -5)"
fi
pass "Claude live probe blocked closed (exit $claude_status): $(cat "$T/claude-auth.out" "$T/claude-auth.err" | tr '\n' ' ' | head -c 220)"

printf '\nTEMP_FIXTURE=%s (EXIT trap removes this tree after exit)\n' "$T"
