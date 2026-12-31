#!/usr/bin/env bash
# macOS, GNU timeout, Node, npm, Git. Pass Pi's absolute dist/cli.js, not a profile or wrapper.
set -euo pipefail
[[ $# = 1 && $1 = /*/dist/cli.js && -f $1 && -x /usr/bin/sandbox-exec ]] || {
  echo 'usage (macOS): bash tests/runtime-pi-rehearsal.sh /absolute/path/to/pi/dist/cli.js' >&2; exit 2;
}
root=$(cd "$(dirname "$0")/.." && pwd -P)
umask 077
base=$(/usr/bin/mktemp -d /private/tmp/runtime-pi.XXXXXXXX)
readonly base
[[ $base =~ ^/private/tmp/runtime-pi\.[a-zA-Z0-9]{8}$ && -d $base && -O $base && ! -L $base &&
   $(cd "$base" && pwd -P) = "$base" && $(/usr/bin/stat -f %Lp "$base") = 700 ]] || exit 2
identity=$(/usr/bin/stat -f '%d:%i' "$base")
readonly identity
cleanup() {
  [[ -d $base && -O $base && ! -L $base && $(/usr/bin/stat -f '%d:%i' "$base") = "$identity" ]] || {
    echo "refusing cleanup of changed fixture: $base" >&2; return 1;
  }
  /bin/rm -rf -- "$base" && [[ ! -e $base && ! -L $base ]] || return 1
  echo "removed: $base"
}
trap cleanup EXIT
echo "fixture: $base"
mkdir "$base/home" "$base/tmp"
# Also confine any temporary file the outer shell uses for its here-document.
export TMPDIR="$base/tmp"
# Do not consume real ancestor layers or make a personal installation discoverable.
for d in /private/tmp /private /; do
  [[ ! -e $d/.sassywares/config.yaml && ! -L $d/.sassywares/config.yaml ]] || exit 2
done
# Keep a host registration beside Node or timeout off the fixture PATH.
mkdir "$base/bin"
for tool in node npm timeout; do ln -s "$(command -v "$tool")" "$base/bin/$tool"; done
path="$base/bin:/usr/bin:/bin"
policy='(version 1) (allow default) (deny network*)
  (deny file-write* (require-not (require-any (subpath (param "FIXTURE")) (subpath "/dev"))))'
/usr/bin/env -i HOME="$base/home" TMPDIR="$TMPDIR" PATH="$path" \
  GIT_ALLOW_PROTOCOL=file GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_TERMINAL_PROMPT=0 \
  npm_config_offline=true npm_config_userconfig=/dev/null npm_config_globalconfig="$base/npmrc" \
  PI="$1" ROOT="$root" FIXTURE="$base" timeout -k 5 150 \
  /usr/bin/sandbox-exec -D "FIXTURE=$base" -p "$policy" /bin/bash -seu -o pipefail <<'HOST'
cd "$TMPDIR"
archive=$(npm pack --silent --offline --ignore-scripts "$ROOT")
initial=$PATH
for mode in copy package; do
  export HOME="$FIXTURE/$mode" PATH="$FIXTURE/$mode/.local/bin:$initial"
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
  # Check every shipped file, including routing blocks and lifecycle templates.
  # Match the executable token, not the Starcrew brand or starcrew-<skill>.
  node --input-type=module - "$suite" "$name" <<'CHECK'
import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';
const [, , suite, name] = process.argv;
const token = new RegExp(`(?<![\\w-])${name}(?![\\w-])`);
const definitions = [];
for (const path of readdirSync(suite, { recursive: true, withFileTypes: true })) {
  if (path.isDirectory()) continue;
  const file = join(path.parentPath, path.name);
  const relative = file.slice(suite.length + 1);
  for (let line of readFileSync(file, 'utf8').split('\n')) {
    if (!token.test(line)) continue;
    if (line === `export const commandName = '${name}';`) definitions.push(relative);
    else {
      // Exempt the specific non-call sites, not their files or entire lines.
      if (relative === 'starcrew-setup/scripts/runtime/trust-store.mjs')
        line = line.replace(`const recordDomain = '${name}';`, '');
      if (relative === 'starcrew-setup/references/upgrade.md')
        line = line.replace('the same `starcrew` command', '').replace('the spelling stays `starcrew`', '');
      if (relative === 'starcrew-setup/references/scaffold-header.md')
        line = line.replace('in a starcrew checkout', '');
      if (relative === 'starcrew-setup/scripts/runtime/install.mjs')
        line = line.replace('(?:sassy|starcrew)-setup', '');
      if (['references/upgrade.md', 'references/scaffold-header.md', 'scripts/runtime/install.mjs',
           'scripts/runtime/upgrade-proof.mjs'].some(path => relative === `starcrew-setup/${path}`))
        line = line.replaceAll('sassywares/starcrew', '');
      assert.doesNotMatch(line, token, `${relative}: ${line}`);
    }
  }
}
assert.deepEqual(definitions, ['starcrew-setup/scripts/runtime/install.mjs']);
CHECK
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
  timeout -k 5 30 node "$PI" --offline --no-extensions --no-tools --no-context-files --no-approve \
    --no-prompt-templates --no-session --no-mcp --no-themes --no-skills --skill "$suite" \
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
trap - EXIT
cleanup
echo 'ok: isolated Pi host rehearsals cleaned up'
