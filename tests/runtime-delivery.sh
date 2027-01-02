#!/usr/bin/env bash
# Offline copy + actual archive. No registry lookup, setup, installation or network remote.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
TMP=$(mktemp -d "${TMPDIR:-/tmp}/sassy-runtime.XXXXXXXX")
trap 'rm -rf "$TMP"' EXIT
TMP=$(cd "$TMP" && pwd -P)
export HOME="$TMP/home" GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
export npm_config_offline=true npm_config_userconfig=/dev/null npm_config_cache="$TMP/cache"
unset NODE_PATH NODE_OPTIONS CDPATH
COPY="$HOME/.agents/skills/starcrew-setup"
PACKAGE="$HOME/.local/lib/node_modules/@sassywares/starcrew"
PKG="$PACKAGE/skills/starcrew-setup"
PROJECT="$TMP/test repo"
CONFIG="$PROJECT/.sassywares/config.yaml"
mkdir -p "$HOME/.agents/skills" "$PROJECT/.sassywares" "$TMP/tools" "$TMP/old"
cp -R "$ROOT/skills/starcrew-setup" "$COPY"
(cd "$ROOT" && npm pack --silent --offline --ignore-scripts --pack-destination "$TMP" >"$TMP/archive-name")
mkdir -p "$PACKAGE"
tar -xzf "$TMP/$(<"$TMP/archive-name")" --strip-components=1 -C "$PACKAGE"
# The user archive is the complete suite and its manifest, not repo tooling.
for entry in "$PACKAGE"/* "$PACKAGE"/.[!.]*; do
  [[ -e "$entry" || -L "$entry" ]] || continue
  case "${entry##*/}" in
    skills|package.json|LICENSE|README.md) ;;
    *) echo "unexpected archive entry: $entry" >&2; exit 1 ;;
  esac
done
diff -r "$ROOT/skills" "$PACKAGE/skills"
cmp "$ROOT/README.md" "$PACKAGE/README.md"
status=0
grep -riF 'sassy-runtime-dev' "$PACKAGE" || status=$?
[[ $status == 1 ]] || { echo 'provisional name in archive or scan failed' >&2; exit 1; }
# The archive ships the first run. The linked guides live on GitHub, not in npm.
for page in terminal reference configuration contributing legacy-agents skills/README skills/overview workflows/first-look \
  workflows/plan-and-deliver workflows/coordinate-an-initiative workflows/investigate-a-bug \
  workflows/review-changes workflows/resume-work; do
  grep -Fq "](https://github.com/sassywares/starcrew/blob/main/docs/$page.md" "$PACKAGE/README.md"
  test -s "$ROOT/docs/$page.md"
done
grep -Fq 'starcrew config explain worktrees.enabled' "$ROOT/docs/terminal.md"
grep -Fq 'starcrew --root /path/to/workspace workspace branches' "$ROOT/docs/terminal.md"
# Keep the selected Node and Git, but not a maintainer's CLI on PATH.
mkdir -p "$TMP/bin"
for tool in node git python3; do ln -s "$(command -v "$tool")" "$TMP/bin/$tool"; done
export PATH="$HOME/.local/bin:$TMP/bin:/usr/bin:/bin"
cd "$PROJECT"
git init -q --bare -b main "$TMP/origin.git"
git init -q -b main
git remote add origin "$TMP/origin.git"
git -c user.name=Test -c user.email=test@example.invalid commit -qm initial --allow-empty
git update-ref refs/remotes/origin/main HEAD
git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main

fail() { echo "runtime delivery: $*" >&2; exit 1; }
run() { bash "$DETECT" --root . "$@"; }
reject() {
  local expected=$1 message=$2 status=0
  shift 2
  cp "$CONFIG" "$TMP/before"
  run "$@" >"$TMP/out" 2>"$TMP/err" || status=$?
  [[ $status == "$expected" && ! -s "$TMP/out" ]] && grep -Fiq -- "$message" "$TMP/err" ||
    fail "$*: wanted exit $expected and '$message'; got $status: $(<"$TMP/err")"
  cmp "$TMP/before" "$CONFIG"
}

# Same package bytes, but a dependency of a project under HOME is not a user install.
dependency="$HOME/project/node_modules/@sassywares/starcrew"
mkdir -p "$(dirname "$dependency")"
cp -R "$PACKAGE" "$dependency"
if node "$dependency/skills/starcrew-setup/scripts/bootstrap.mjs" install project-tool >"$TMP/out" 2>"$TMP/err"; then
  fail 'project dependency registered a user command'
fi
grep -q 'not a project copy' "$TMP/err"
[[ ! -e "$HOME/.local/bin" ]] || fail 'rejected installation touched the command directory'

# No Node or legacy probe (git, awk) in this path, only the bridge bootstrap.
for tool in bash dirname; do ln -s "$(command -v "$tool")" "$TMP/tools/$tool"; done
printf '#!/bin/sh\necho v16.0.0\n' >"$TMP/old/node"
chmod +x "$TMP/old/node"
for skill in "$COPY" "$PKG"; do
  DETECT="$skill/scripts/detect.sh"
  [[ ! -e "$HOME/.local/bin" || -z "$(ls -A "$HOME/.local/bin")" ]] || fail 'unexpected automatic registration'
  # Exercise both collision guards without invoking a command found on PATH.
  bootstrap="$skill/scripts/bootstrap.mjs"
  mkdir -p "$HOME/.local/bin"
  target="$HOME/.local/bin/starcrew"
  printf 'occupied\n' > "$target"
  if node "$bootstrap" install >"$TMP/out" 2>"$TMP/err"; then fail 'overwrote occupied name'; fi
  grep -Fq "command collision: $target" "$TMP/err"
  [[ $(<"$target") == occupied && ! -L "$target" ]] || fail 'changed occupied name'
  collision="$TMP/tools/${target##*/}"
  mv "$target" "$collision"
  chmod +x "$collision"
  if PATH="$TMP/tools:$PATH" node "$bootstrap" install >"$TMP/out" 2>"$TMP/err"; then fail 'shadowed PATH command'; fi
  grep -Fq "command collision on PATH: $collision" "$TMP/err"
  [[ ! -e "$target" && ! -L "$target" ]] || fail 'collision left a registration'
  [[ $(<"$collision") == occupied && ! -L "$collision" ]] || fail 'changed competing PATH command'
  rm "$collision"
  cmd="$(node "$bootstrap" install)"
  [[ "$cmd" == "$target" && -x "$cmd" ]] || fail 'bootstrap did not create the user command'
  (cd "$TMP" && "$cmd" --help) | grep -Fq 'Usage: starcrew '
  # Update the user installation in place. The link must pick up the new bytes.
  cp "$skill/scripts/command.mjs" "$TMP/updated"
  printf '\nconsole.log("fixture update");\n' >> "$TMP/updated"
  mv "$TMP/updated" "$skill/scripts/command.mjs"
  [[ "$(node "$bootstrap" install)" == "$cmd" ]] || fail 'non-idempotent update'
  (cd "$TMP" && "$cmd" --help) | grep -Fq 'fixture update'
  cp "$ROOT/skills/starcrew-setup/scripts/command.mjs" "$skill/scripts/command.mjs"
  if [[ "$skill" == "$COPY" ]]; then
    if node "$PKG/scripts/bootstrap.mjs" install competing >"$TMP/out" 2>&1; then fail 'second user install shadowed the first'; fi
    [[ ! -L "$HOME/.local/bin/competing" ]] || fail 'competing command left behind'
  fi
  for file in vendor/LICENSE vendor/yaml.mjs cli.mjs schema.mjs config.mjs discovery.mjs resolve.mjs \
      checkout.mjs context.mjs run-store.mjs trust.mjs actions.mjs callers.mjs branch.mjs identity.mjs; do
    cmp "$ROOT/skills/starcrew-setup/scripts/runtime/$file" "$skill/scripts/runtime/$file"
  done
  run >"$TMP/proposal"
  "$cmd" config init --scope project >"$TMP/preview"
  [[ ! -e "$CONFIG" ]] || fail 'preview wrote project config'
  "$cmd" config init --scope project --write >"$TMP/write"
  cmp "$TMP/preview" "$CONFIG"
  # Setup must not rename saved plan/goal references or their revision history.
  history=docs/plans/feat-team/01-login
  mkdir -p "$history/revisions"
  printf '%s\n' '---' 'status: active' '---' 'Use sassy-goal to resume.' > "$history/../goal.md"
  printf '%s\n' '---' 'status: active' '---' 'Started with sassy-plan; continue with sassy-work.' > "$history/plan.md"
  printf '%s\n' '---' 'status: applied' '---' 'Asked: use sassy-plan' > "$history/revisions/R01-note.md"
  cp -R docs/plans "$TMP/records"
  "$cmd" config sync --write >"$TMP/sync"
  diff -r "$TMP/records" docs/plans
  rm -r "$TMP/records" docs/plans
  rmdir docs
  grep -Fq 'starcrew-setup' AGENTS.md
  # The suite title and exact skill names are legitimate, not CLI invocations.
  python3 - "$skill/assets/roster" "${cmd##*/}" <<'PY'
import pathlib, re, sys
routing = pathlib.Path('AGENTS.md').read_text()
for name in sorted(pathlib.Path(sys.argv[1]).read_text().split(), key=len, reverse=True):
    routing = re.sub(r'(?<![\w-])' + re.escape(name) + r'(?![\w-])', '', routing)
if sys.argv[2] in routing:
    raise SystemExit('routing embeds the registration')
PY
  cp AGENTS.md "$TMP/routing"
  "$cmd" config check >"$TMP/default-check"
  grep -Fq "user CLI: $cmd" "$TMP/default-check"
  python3 "$ROOT/tests/runtime-cli.py" "$cmd" installed
  node "$bootstrap" remove
  [[ ! -e "$cmd" && ! -L "$cmd" ]] || fail 'default registration survived removal'
  cmd="$(node "$bootstrap" install fixture-alt)"
  [[ "$cmd" == "$HOME/.local/bin/fixture-alt" ]] || fail 'alternate name was ignored'
  "$cmd" --help | grep -Fq 'Usage: fixture-alt '
  "$cmd" config check >"$TMP/alternate-check"
  grep -Fq "user CLI: $cmd" "$TMP/alternate-check"
  python3 "$ROOT/tests/runtime-cli.py" "$cmd" renamed
  "$cmd" config sync --write >"$TMP/sync"
  cmp "$TMP/routing" AGENTS.md
  cmp "$TMP/preview" "$CONFIG"
  rm AGENTS.md
  cp "$TMP/proposal" "$CONFIG"
  run --check --head topic --goal feat-runtime >"$TMP/check"
  grep -q '^verdict:' "$TMP/check"
  [[ $(run --validate-config) == '{"valid":true}' ]]
  # Compatibility readouts use the same effective settings.
  printf 'git:\n  repo: origin\n  base_map:\n    "*": main\n' >> "$CONFIG"
  run --branch --head main --policy infer --name topic >"$TMP/branch"
  grep -qx 'pr-base: main' "$TMP/branch"
  [[ $(run --ticket-op read) == none ]]
  [[ $(run --worktree-script create) == "$skill/scripts/worktree-create" ]]
  "$cmd" config get git.repo | grep -q '"git.repo":"origin"'
  cp "$CONFIG" "$TMP/proposal"
  reject 3 'not found' --project-skill missing
  run --sync --no-agents >"$TMP/sync"
  cmp "$TMP/proposal" "$CONFIG"
  rm "$CONFIG"
  printf '%s\n' '"pr": {"merge": false} # comment' 'knowledge:' '  read:' '    - "a#b"' '    - docs' \
    'hooks: {pr: {"*": {after_merge: [test-hook]}}}' >"$CONFIG"
  [[ $(run --validate-config=pr.merge) == '{"valid":true,"value":false}' ]]
  [[ $(run --get pr.merge) == *'"values":{"pr.merge":false}'* ]]
  [[ $(run --explain pr.merge) == *'"source":{"kind":"project"'* ]]
  [[ $(run --validate-config=knowledge.read) == '{"valid":true,"value":["a#b","docs"]}' ]]
  [[ $(run '--validate-config=hooks.pr.*.after_merge') == '{"valid":true,"value":["test-hook"]}' ]]
  reject 1 'not declared' --validate-config=pr.babysit
  reject 2 'only --root' --validate-config --sync --write
  reject 2 'only --root' --branch --validate-config
  reject 2 'only --root' --validate-config --ticket-op read
  reject 2 'only --root' --validate-config --check
  PATH="$TMP/tools" run --validate-config >"$TMP/out" 2>"$TMP/err" && fail 'accepted absent Node' || status=$?
  [[ $status == 2 && ! -s "$TMP/out" ]] && grep -q 'Node.js 18' "$TMP/err" || fail 'missing Node diagnostic'
  PATH="$TMP/old:$PATH" reject 2 'Node.js 18' --validate-config
  PATH="$TMP/old:$PATH" reject 2 'Node.js 18' --get pr.merge
  printf 'pr:\n  merge: false\n  "merge": true\n' >"$CONFIG"
  reject 1 'line 3, column 3: duplicate' --validate-config
  printf 'pr: {merge: !reset true}\n' >"$CONFIG"
  reject 1 'tag' --validate-config
  printf 'pr: {merge: "false"}\n' >"$CONFIG"
  reject 1 'pr.merge: expected boolean' --validate-config
  printf 'pr: {merge: false}\n' >"$CONFIG"
  # This directory has a configured parent; single-file mode must not use it.
  mkdir -p sub
  (cd sub && reject 1 'config.yaml' --validate-config)
  [[ ! -e sub/.sassywares ]]
  for module in cli config; do
    file="$skill/scripts/runtime/$module.mjs"
    mv "$file" "$TMP/original"
    if [[ $module == cli ]]; then
      head -n 1 "$TMP/original" >"$file"
      [[ -s "$file" ]]
    else
      printf 'export function parseConfig() {}\n' >"$file"
    fi
    reject 2 'reinstall starcrew-setup' --validate-config
    mv "$TMP/original" "$file"
  done
  for module in discovery resolve checkout context run-store; do
    file="$skill/scripts/runtime/$module.mjs"
    mv "$file" "$TMP/original"
    reject 2 'reinstall starcrew-setup' --explain pr.merge
    mv "$TMP/original" "$file"
  done
  node "$bootstrap" remove fixture-alt
  [[ ! -L "$cmd" && ! -e "$cmd" ]] || fail 'bootstrap removal left a command'
  rm "$skill/scripts/runtime/vendor/yaml.mjs"
  reject 2 'reinstall starcrew-setup' --validate-config
  rm "$skill/scripts/runtime/cli.mjs"
  reject 2 'missing runtime' --validate-config
  rm "$skill/scripts/lib/runtime.sh"
  reject 2 'runtime.sh' --validate-config
  # Compatibility modes also fail closed on a missing bridge.
  reject 2 'runtime.sh' --ticket-op read
  rm "$CONFIG"
done
[[ -z $(git status --porcelain) ]] || fail 'unexpected project changes'
echo 'ok: isolated skill copy, npm archive, legacy modes, strict input and missing prerequisites'
