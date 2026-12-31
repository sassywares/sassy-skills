#!/usr/bin/env bash
# macOS, GNU timeout, Node, npm, Git. Pass Pi's absolute dist/cli.js, not a profile or wrapper.
set -euo pipefail
[[ $# = 1 && $1 = /* && -f $1 && -x /usr/bin/sandbox-exec ]] || {
  echo 'usage (macOS): bash tests/runtime-pi-rehearsal.sh /absolute/path/to/pi/dist/cli.js' >&2; exit 2;
}
root=$(cd "$(dirname "$0")/.." && pwd -P)
base=$(mktemp -d /private/tmp/runtime-pi.XXXXXXXX)
trap 'rm -rf "$base"' EXIT
# Do not consume real ancestor layers or make a personal installation discoverable.
for d in /private/tmp /private /; do
  [[ ! -e $d/.sassywares/config.yaml && ! -L $d/.sassywares/config.yaml ]] || exit 2
done
# Keep a host registration beside Node or timeout off the fixture PATH.
mkdir "$base/bin"
for tool in node npm timeout; do ln -s "$(command -v "$tool")" "$base/bin/$tool"; done
path="$base/bin:/usr/bin:/bin"
policy='(version 1) (allow default) (deny network*) (deny file-write* (subpath "/Users") (subpath "/private/tmp/sassywares"))'
timeout -k 5 115 /usr/bin/sandbox-exec -p "$policy" env -i HOME="$base" TMPDIR="$base" PATH="$path" \
  GIT_ALLOW_PROTOCOL=file GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 npm_config_offline=true \
  npm_config_userconfig=/dev/null PI="$1" ROOT="$root" /bin/bash -seu <<'HOST'
cd "$TMPDIR"
archive=$(npm pack --silent --offline --ignore-scripts "$ROOT")
initial=$PATH
for mode in copy package; do
  export HOME="$TMPDIR/$mode" PATH="$TMPDIR/$mode/.local/bin:$initial"
  mkdir -p "$HOME/group/repo/.sassywares" "$HOME/group/.sassywares" "$HOME/.sassywares" "$HOME/.agents"
  cd "$HOME"
  echo '# untouched' > .zshrc
  if [[ $mode = copy ]]; then
    cp -R "$ROOT/skills" .agents/
    suite="$HOME/.agents/skills"
  else
    npm install --silent --offline --ignore-scripts --global --prefix "$HOME/.local" "$TMPDIR/$archive"
    suite="$HOME/.local/lib/node_modules/@sassywares/starcrew/skills"
  fi
  export SCRIPTS="$suite/starcrew-setup/scripts"
  cli=$(node "$SCRIPTS/bootstrap.mjs" install)
  test "$cli" = "$HOME/.local/bin/starcrew"
  name=$(basename "$cli")
  test "$(type -ap "$name")" = "$cli"
  "$name" --help | grep -F "Usage: $name "
  # Keep the public spelling out of callers, routing blocks and lifecycle templates.
  matches=$(grep -rilF "$name" "$suite")
  test "$matches" = "$SCRIPTS/runtime/install.mjs"
  # Simulate a damaged update and restore the saved working entry, not an actual previous release.
  cp "$SCRIPTS/command.mjs" previous
  printf '#!/bin/sh\nexit 42\n' > "$SCRIPTS/command.mjs"
  rc=0; "$cli" --help || rc=$?; test "$rc" = 42
  cp previous "$SCRIPTS/command.mjs"
  "$cli" --help | grep -F "Usage: $name "
  printf 'tickets: {tracker: unrelated}\n' > .sassywares/config.yaml
  printf 'scope: defaults\nartifacts: {plans: plans}\ncommit: {branch: current}\n' > group/.sassywares/config.yaml
  git init -q -b feature group/other
  cd group/repo
  git init -q -b feature
  git init --bare -q -b main "$HOME/bare.git"
  git remote add origin "$HOME/bare.git"
  printf 'worktrees: {enabled: false}\n' > .sassywares/config.yaml
  git -c user.name=Fixture -c user.email=fixture@example.invalid commit --allow-empty -qm fixture
  "$name" config explain worktrees.enabled
  "$name" worktree list
  # Redirect only the run store before context calls. Never sweep the real shared runtime.
  node --input-type=module -e 'import fs from "node:fs";
    const file = process.env.SCRIPTS + "/runtime/run-store.mjs";
    const text = fs.readFileSync(file,"utf8");
    if (!text.includes("/tmp")) throw Error("store not isolated");
    fs.writeFileSync(file, text.replaceAll("/tmp",process.env.HOME));'
  echo "$mode:"
  timeout 30 node "$PI" --offline --no-extensions --no-tools --no-context-files --no-approve \
    --no-prompt-templates --no-session --no-mcp --skill "$suite" \
    --extension "$ROOT/tests/fixtures/runtime-pi-rehearsal.mjs" --mode rpc </dev/null
  test -s "$HOME/receipt"
  while IFS= read -r row; do printf '%s\n' "$row"; done < "$HOME/receipt"
  refs=$(git --git-dir="$HOME/bare.git" for-each-ref) || exit 1
  test -z "$refs"
  test -d "$HOME/sassywares/runtime"
  entries=$(ls -A "$HOME/sassywares/runtime") || exit 1
  test -z "$entries"
  node "$SCRIPTS/bootstrap.mjs" remove; test ! -L "$cli"
  test "$(node "$SCRIPTS/bootstrap.mjs" install fixture-alt)" = "$HOME/.local/bin/fixture-alt"
  fixture-alt --help | grep 'Usage: fixture-alt '
  node "$SCRIPTS/bootstrap.mjs" remove fixture-alt
  test "$(< "$HOME/.zshrc")" = '# untouched'
  if [[ $mode = package ]]; then
    npm uninstall --silent --offline --ignore-scripts --global --prefix "$HOME/.local" @sassywares/starcrew
  else
    rm -rf "$suite"
  fi
  test ! -e "$suite"
  test "$(< .sassywares/config.yaml)" = 'worktrees: {enabled: false}'
done
HOST
rm -rf "$base"
test ! -e "$base"
echo 'ok: isolated Pi host rehearsals cleaned up'
