#!/usr/bin/env bash
# Exercise the real Pi child-process path using unpacked Skills and Pi Extensions packages.
# macOS sandbox only: network denied; uses a scrubbed environment and disposable configuration.
# It is not a host read sandbox, an authenticated model call, or live QA.
set -euo pipefail
umask 077
[[ "$#" = 3 || "$#" = 4 ]] || { echo "usage: $0 <pi executable> <unpacked skills package> <unpacked Pi extensions package> [Pi SDK node_modules]" >&2; exit 2; }
pi=$1
skills=$(cd "$2" && pwd -P)
extensions=$(cd "$3" && pwd -P)
fixture=$(cd "$(dirname "$0")/fixtures/portability-pi" && pwd -P)
node=$(command -v node)
timer=$(command -v gtimeout || command -v timeout)
[[ "$pi" = /* && -x "$pi" && -x /usr/bin/sandbox-exec ]] || { echo 'Requires an absolute Pi executable and macOS sandbox-exec' >&2; exit 2; }

sw=/tmp/sassywares
scratch="$sw/scratch"
for dir in "$sw" "$scratch"; do [[ ! -L "$dir" ]] || exit 2; done
mkdir -p "$scratch"
for dir in "$sw" "$scratch"; do [[ -d "$dir" && -O "$dir" && ! -L "$dir" ]] || exit 2; done
root=$(cd "$(mktemp -d "$scratch/portability-pi.XXXXXXXX")" && pwd -P)
cleanup() {
  status=$?
  if [[ "$status" != 0 ]]; then
    for log in "$root"/receipts/*.err "$root"/receipts/*.jsonl; do
      [[ ! -f "$log" ]] || { printf '\n%s:\n' "${log##*/}" >&2; tail -c 1800 "$log" >&2; }
    done
  fi
  rm -rf -- "$root"
  exit "$status"
}
trap cleanup EXIT
mkdir -p "$root"/{home,tmp,grounding,expected,receipts,repos}
if [[ "$#" = 4 ]]; then
  modules=$(cd "$4" && pwd -P)
  ln -s "$modules" "$root/node_modules"
  cp "$fixture/exact-model.mjs" "$root/exact-model.mjs"
fi
cd "$root"
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null GIT_OPTIONAL_LOCKS=0
export GIT_AUTHOR_NAME=Fixture GIT_AUTHOR_EMAIL=fixture@example.invalid
export GIT_COMMITTER_NAME=Fixture GIT_COMMITTER_EMAIL=fixture@example.invalid
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR GIT_CONFIG_COUNT GIT_CONFIG_PARAMETERS
roles="$skills/skills/sassy-setup/assets/roles"
for mode in fresh existing; do
  mkdir -p "$root/$mode-agent/"{agents,extensions}
  cp "$fixture/provider.ts" "$root/$mode-agent/extensions/provider.ts"
  git init -qb main --template= "$root/repos/$mode"
  git init --bare -q --template= "$root/repos/$mode.git"
  git -C "$root/repos/$mode" remote add origin "$root/repos/$mode.git"
  printf 'fixture only: review the unchanged example\n' > "$root/repos/$mode/example.txt"
done
fresh="$root/repos/fresh"
existing="$root/repos/existing"
mkdir -p "$fresh/.pi/agents"
for role in scout worker reviewer simplifier validator; do
  cp "$roles/$role.md" "$fresh/.pi/agents/$role.md"
done
# Use the package's actual bodies. The fixture stages the definitions, not Sassy Setup.
for role in scout reviewer; do
  awk 'n >= 2 { print } /^---$/ { n++ }' "$roles/$role.md" > "$root/expected/$role.md"
done
printf '%s\n' '---' 'name: reviewer' 'description: Existing fixture reviewer' 'model: portability-fixture/existing-pin' '---' 'Existing custom reviewer. This body must remain unchanged.' > "$root/existing-agent/agents/reviewer.md"
printf '%s\n' 'Existing custom reviewer. This body must remain unchanged.' > "$root/expected/existing-reviewer.md"
printf '%s\n' 'Existing profiled role. This body must remain unchanged.' > "$root/expected/existing-fixture-profiled.md"
{
  printf '%s\n' '---' 'name: fixture-profiled' 'description: Existing profiled fixture' 'profiles:' \
    '  - name: saved' '    model: portability-fixture/profile-model' '---'
  printf '%s\n' 'Existing profiled role. This body must remain unchanged.'
} > "$root/existing-agent/agents/fixture-profiled.md"
cp -R "$root/existing-agent/agents" "$root/expected/existing-definitions"
# Existing migration fixture receives bundled role assets, not competing native registrations.
mkdir -p "$existing/.agents/skills/sassy-setup/assets/roles"
cp "$roles/"*.md "$existing/.agents/skills/sassy-setup/assets/roles/"
for repo in "$fresh" "$existing"; do
  git -C "$repo" add -- .
  git -C "$repo" commit -qm 'test: seed disposable repo'
  git -C "$repo" push -q origin main
  ref=$(git -C "$repo" rev-parse HEAD)
  git -C "$repo" rev-parse HEAD > "$root/expected/${repo##*/}.head"
  [[ $(git --git-dir="$repo.git" rev-parse refs/heads/main) = "$ref" ]]
  shasum -a 256 "$repo/.git/index" > "$root/expected/${repo##*/}.index"
done
# Mirror the shared grounding directory inside the sandbox. This exercises path
# transport, not Sassy Setup or the host's canonical grounding directory.
key=$(printf '%s' "$fresh" | shasum -a 256 | cut -d ' ' -f 1)
brief="$root/grounding/$key.md"
head=$(git -C "$fresh" rev-parse HEAD)
dirty=$( { git -C "$fresh" status --porcelain; git -C "$fresh" diff; git -C "$fresh" diff --cached; } | shasum -a 256 | cut -d ' ' -f 1)
printf '%s\n' '---' "repo: $fresh" "head: $head" "dirty: $dirty" 'scope: example.txt' 'written: 2026-12-25T00:00:00Z' '---' '' '## Files' 'example.txt:1 — fixture only: review the unchanged example' > "$root/expected/brief.md"

for mode in fresh existing; do
  agent="$root/$mode-agent"
  repo="$root/repos/$mode"
  rules="(version 1) (allow default) (deny network*) (deny file-write*) (allow file-write* (subpath \"$agent\") (subpath \"$root/home\") (subpath \"$root/tmp\") (subpath \"$root/grounding\") (subpath \"$root/receipts\") (literal \"/dev/null\")) (deny file-write* (subpath \"$agent/agents\")) (deny file-write* (subpath \"$agent/extensions\"))"
  (
    cd "$repo"
    run=(env -i HOME="$root/home" TMPDIR="$root/tmp/" PATH="$(dirname "$pi"):$(dirname "$node"):/usr/bin:/bin"
      LANG=en_US.UTF-8 USER=fixture LOGNAME=fixture PI_CODING_AGENT_DIR="$agent"
      PORTABILITY_FIXTURE_ROOT="$root" PORTABILITY_FIXTURE_MODE="$mode" PORTABILITY_FIXTURE_BRIEF="$brief"
      "$timer" --kill-after=3s 40s /usr/bin/sandbox-exec -p "$rules")
    if [[ "$mode" = fresh ]]; then
      pi_version=$("${run[@]}" "$pi" --version)
      printf 'Pi %s · ' "$pi_version"
      "$node" -p '"Skills " + require(process.argv[1]).version + " · Pi Extensions " + require(process.argv[2]).version' "$skills/package.json" "$extensions/package.json"
      if [[ "$#" = 4 ]]; then
        sdk_version=$("$node" -p 'require(process.argv[1]).version' "$modules/@earendil-works/pi-coding-agent/package.json")
        api_version=$("$node" -p 'require(process.argv[1]).version' "$modules/@earendil-works/pi-ai/package.json")
        [[ "$sdk_version" = "$pi_version" && "$api_version" = "$pi_version" ]] || {
          printf 'Pi SDK %s and pi-ai %s must match CLI %s\n' "$sdk_version" "$api_version" "$pi_version" >&2
          exit 2
        }
        "${run[@]}" "$node" "$root/exact-model.mjs"
      fi
    fi
    "${run[@]}" "$pi" --agent-dir "$agent" --offline --no-approve --no-mcp --no-session --no-skills --no-prompt-templates \
      --no-context-files --extension "$extensions/extensions/subagent/index.ts" \
      --model portability-fixture/session-model --thinking off --tools subagent --mode json --print -- 'fixture parent-only context' \
      </dev/null > "$root/receipts/$mode.pi.jsonl" 2> "$root/receipts/$mode.err"
  )
  grep -q 'FIXTURE-PARENT-OK' "$root/receipts/$mode.pi.jsonl"
  shasum -a 256 -c "$root/expected/$mode.index" >/dev/null
  [[ -z $(git -C "$repo" status --porcelain) ]]
  read -r ref < "$root/expected/$mode.head"
  [[ $(git -C "$repo" rev-parse HEAD) = "$ref" && $(git --git-dir="$repo.git" rev-parse refs/heads/main) = "$ref" ]]
done
diff -qr "$root/expected/existing-definitions" "$root/existing-agent/agents"
cmp "$brief" "$root/expected/brief.md"
"$node" "$fixture/verify.mjs" "$root"
