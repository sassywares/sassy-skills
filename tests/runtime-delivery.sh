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
COPY="$HOME/.agents/skills/sassy-setup"
PKG="$TMP/package/skills/sassy-setup"
PROJECT="$TMP/test repo"
CONFIG="$PROJECT/.sassywares/config.yaml"
mkdir -p "$HOME/.agents/skills" "$PROJECT/.sassywares" "$TMP/tools" "$TMP/old"
cp -R "$ROOT/skills/sassy-setup" "$COPY"
(cd "$ROOT" && npm pack --silent --offline --ignore-scripts --pack-destination "$TMP" >"$TMP/archive-name")
tar -xzf "$TMP/$(<"$TMP/archive-name")" -C "$TMP"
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

# No Node or legacy probe (git, awk) in this path, only the bridge bootstrap.
for tool in bash dirname; do ln -s "$(command -v "$tool")" "$TMP/tools/$tool"; done
printf '#!/bin/sh\necho v16.0.0\n' >"$TMP/old/node"
chmod +x "$TMP/old/node"
for skill in "$COPY" "$PKG"; do
  DETECT="$skill/scripts/detect.sh"
  for file in vendor/LICENSE vendor/yaml.mjs cli.mjs schema.mjs config.mjs discovery.mjs resolve.mjs \
      checkout.mjs context.mjs run-store.mjs trust.mjs; do
    cmp "$ROOT/skills/sassy-setup/scripts/runtime/$file" "$skill/scripts/runtime/$file"
  done
  run >"$TMP/proposal"
  cp "$TMP/proposal" "$CONFIG"
  run --check --head topic --goal feat-runtime >"$TMP/check"
  grep -q '^verdict:' "$TMP/check"
  [[ $(run --validate-config) == '{"valid":true}' ]]
  run --branch --head main --policy infer --name topic >"$TMP/branch"
  grep -qx 'pr-base: main' "$TMP/branch"
  [[ $(run --ticket-op read) == none ]]
  [[ $(run --worktree-script create) == "$PROJECT/.sassywares/worktree/create" ]]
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
    reject 2 'reinstall sassy-setup' --validate-config
    mv "$TMP/original" "$file"
  done
  for module in discovery resolve checkout context run-store; do
    file="$skill/scripts/runtime/$module.mjs"
    mv "$file" "$TMP/original"
    reject 2 'reinstall sassy-setup' --explain pr.merge
    mv "$TMP/original" "$file"
  done
  rm "$skill/scripts/runtime/vendor/yaml.mjs"
  reject 2 'reinstall sassy-setup' --validate-config
  rm "$skill/scripts/runtime/cli.mjs"
  reject 2 'missing runtime' --validate-config
  rm "$skill/scripts/lib/runtime.sh"
  reject 2 'runtime.sh' --validate-config
  # P1 must not force legacy modes to use the new runtime.
  [[ $(run --ticket-op read) == none ]]
  rm "$CONFIG"
done
[[ -z $(git status --porcelain) ]] || fail 'unexpected project changes'
echo 'ok: isolated skill copy, npm archive, legacy modes, strict input and missing prerequisites'
