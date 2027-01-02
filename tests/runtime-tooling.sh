#!/usr/bin/env bash
# One isolated user installation, multiple standalone targets. No real remotes.
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd -P)
TMP=$(mktemp -d "${TMPDIR:-/tmp}/suite-tools.XXXXXXXX")
trap 'rm -rf "$TMP"' EXIT
. "$REPO/tests/runtime-user-fixture.sh"
export PATH="$HOME/.local/bin:$PATH" GIT_TERMINAL_PROMPT=0
cd "$TMP"
reject() { if "$@" >"$TMP/out" 2>"$TMP/err"; then echo "unexpected success: $*" >&2; exit 1; fi; }
bootstrap() { node "$SETUP/scripts/bootstrap.mjs" "$@"; }
absent() {
  local status=0
  grep -Eq "$1" "$2" || status=$?
  if [[ $status != 1 ]]; then echo "expected no match for $1 in $2 (grep: $status)" >&2; exit 1; fi
}
[[ $(command -v fixture-tool) == "$CLI" ]]
printf 'do not change\n' > "$HOME/.profile"
bootstrap remove fixture-tool
printf 'someone else\n' > "$CLI"
reject bootstrap install fixture-tool
reject bootstrap remove fixture-tool
[[ $(<"$CLI") == 'someone else' ]]
mv "$CLI" "$TMP/not-ours"
ln -s /nonexistent "$CLI"
reject bootstrap install fixture-tool
[[ $(readlink "$CLI") == /nonexistent ]]
rm "$CLI"
reject bootstrap install git
reject bootstrap install ../outside
bootstrap install fixture-tool
reject bootstrap install another-name
[[ $(<"$HOME/.profile") == 'do not change' && ! -e "$HOME/.zshrc" && ! -e "$HOME/.bashrc" ]]

setup() {
  local scope=$1 root=$2 config="$2/.sassywares/config.yaml"; shift 2
  mkdir -p "$root"
  "$CLI" --root "$root" config init --scope "$scope" "$@" > "$TMP/preview"
  [[ ! -e "$config" && ! -e "$root/AGENTS.md" ]]
  "$CLI" --root "$root" config init --scope "$scope" "$@" --write > "$TMP/written"
  cmp "$TMP/preview" "$config"; cmp "$TMP/preview" "$TMP/written"
  "$CLI" --root "$root" config init --scope "$scope" --write > "$TMP/repeated"
  cmp "$TMP/preview" "$TMP/repeated"
  "$CLI" --root "$root" config sync --scope "$scope" --no-agents --write
  "$CLI" --root "$root" config check --scope "$scope" > "$TMP/check"
  grep -q '^verdict:' "$TMP/check"
  cmp "$TMP/preview" "$config"
  [[ ! -e "$root/AGENTS.md" && ! -e "$root/.sassywares/worktree" && ! -e "$root/.sassywares/workspace" ]]
}
org="$TMP/organization"; ws="$org/ws"; repo="$ws/api"; plain="$org/notes"
invalid_scope() {
  local scope=$1 root=$2 settings=$3 key=$4
  mkdir -p "$root"
  reject "$CLI" --root "$root" config init --scope "$scope" --settings "$settings"
  grep -Fq "$key" "$TMP/err"
  [[ ! -s "$TMP/out" && ! -e "$root/.sassywares" ]]
  reject "$CLI" --root "$root" config init --scope "$scope" --settings "$settings" --write
  grep -Fq "$key" "$TMP/err"
  [[ ! -s "$TMP/out" && ! -e "$root/.sassywares" ]]
}
invalid_scope global "$HOME" '{"git":{"repo":"origin"}}' git.repo
invalid_scope defaults "$org" '{"worktrees":{"groups":{"app":["api"]}}}' worktrees.groups
invalid_scope project "$plain" '{"git":{"remote":"elsewhere"}}' git.remote
invalid_scope project "$plain" '{"git":{"mirror_branch":"main"}}' git.mirror_branch
invalid_scope project "$plain" '{"worktrees":{"repos":{"api":{}}}}' worktrees.repos
invalid_scope project "$plain" '{"dogfood":{"recipes":{"api":false}}}' dogfood.recipes
invalid_scope workspace "$ws" '{"git":{"remote":"mirror"},"repos":{"api":"main"},"dogfood":{"recipe":"docs/qa"}}' dogfood.recipe
setup global "$HOME" --settings '{"pr":{"babysit":false}}'
setup defaults "$org" --settings '{"artifacts":{"plans":"planning"},"worktrees":{"dir":"~/.sassywares/checkouts"}}'
setup project "$plain"
git init -q --bare -b main "$TMP/api.git"
git init -q -b main "$repo"
git -C "$repo" remote add origin "$TMP/api.git"
git -C "$repo" commit -qm init --allow-empty
git -C "$repo" push -qu origin main
git -C "$repo" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
git init -q --bare -b main "$TMP/mirror.git"
setup workspace "$ws" --settings "{\"git\":{\"remote\":\"$TMP/mirror.git\"},\"repos\":{\"api\":\"main\"},\"worktrees\":{\"enabled\":true,\"repos\":{\"api\":{}}}}"
setup project "$repo" --settings '{"pr":{"babysit":false}}'
absent 'planning|checkouts|enabled' "$repo/.sassywares/config.yaml"
absent '^pr:' "$plain/.sassywares/config.yaml"
printf 'scope: global\npr: {babysit: true}\n' > "$HOME/.sassywares/config.yaml"
"$CLI" --root "$plain" config get pr.babysit | grep -q '"pr.babysit":true'
"$CLI" --root "$repo" config get pr.babysit | grep -q '"pr.babysit":false'
"$CLI" --root "$repo" config get artifacts.plans | grep -Fq "$repo/planning"
mkdir -p "$repo/.agents/skills/local"
printf 'custom\n' > "$repo/.agents/skills/local/SKILL.md"
printf '{"skills":{"local":{}}}\n' > "$repo/skills-lock.json"
printf '# keep me\n' >> "$repo/.sassywares/config.yaml"
cp "$repo/.sassywares/config.yaml" "$TMP/before"
"$CLI" --root "$repo" config sync --write --no-agents
cmp "$TMP/before" "$repo/.sassywares/config.yaml"
[[ $(<"$repo/skills-lock.json") == '{"skills":{"local":{}}}' && $(<"$repo/.agents/skills/local/SKILL.md") == custom ]]
cp -R "$SETUP" "$repo/.agents/skills/starcrew-setup"
reject node "$repo/.agents/skills/starcrew-setup/scripts/bootstrap.mjs" install shadow
grep -q 'not a project copy' "$TMP/err"
"$CLI" --root "$repo" config check > "$TMP/legacy"
grep -q 'legacy project suite:' "$TMP/legacy"
[[ -d "$repo/.agents/skills/starcrew-setup" ]]
reject bash "$repo/.agents/skills/starcrew-setup/scripts/detect.sh" --root "$repo" --check
grep -q 'unsupported project suite copy' "$TMP/err"
reject "$CLI" --root "$repo" config init --scope defaults --write
cmp "$TMP/before" "$repo/.sassywares/config.yaml"
mkdir "$TMP/other"
reject "$CLI" --root "$TMP/other" config init --write
reject "$CLI" --root "$TMP/other" config init --scope workspace --write
[[ ! -e "$TMP/other/.sassywares" ]]
mkdir "$TMP/unsafe"
ln -s "$TMP/other" "$TMP/unsafe/.sassywares"
reject "$CLI" --root "$TMP/unsafe" config init --scope project --write
[[ ! -e "$TMP/other/config.yaml" ]]

# A configured but unapproved executable is not a Git-only fallback.
printf 'worktrees: {create: prep}\n' >> "$repo/.sassywares/config.yaml"
printf '#!/bin/sh\necho approved >> "$SASSY_ROOT/ran"\n' > "$repo/prep"
chmod +x "$repo/prep"
reject "$CLI" --root "$repo" worktree create feat/one
grep -q 'needs-review' "$TMP/err"; [[ ! -e "$repo/ran" ]]
python3 "$REPO/tests/runtime-cli.py" "$CLI" permission "$repo"
[[ $(<"$repo/ran") == approved ]]
rm "$repo/ran"
reject "$CLI" --root "$repo" worktree create feat/one
[[ ! -e "$repo/ran" ]]
fixture_review "$repo"
"$CLI" --root "$repo" worktree create feat/one
[[ $(<"$repo/ran") == approved ]]
printf 'echo changed > "$SASSY_ROOT/ran"\n' >> "$repo/prep"
reject "$CLI" --root "$repo" worktree create feat/two
[[ $(<"$repo/ran") == approved ]]
cp "$TMP/before" "$repo/.sassywares/config.yaml"
"$CLI" --root "$repo" worktree create feat/topic --from origin/main > "$TMP/identity"
[[ $(grep -c '^WT_' "$TMP/identity") == 4 ]]
linked="$HOME/.sassywares/checkouts/api/feat-topic"
[[ -f "$linked/.git" && ! -e "$linked/.sassywares/config.yaml" ]]
"$CLI" --root "$linked" worktree list --env feat/topic > "$TMP/from-linked"
cmp "$TMP/identity" "$TMP/from-linked"
python3 "$REPO/tests/runtime-cli.py" "$CLI" linked "$repo" "$TMP/identity"
# A review from the linked copy must explain removal without offering it.
mkdir -p "$linked/.sassywares" "$linked/.agents/skills/sample-task"
printf 'fixture\n' > "$linked/.agents/skills/sample-task/SKILL.md"
printf '#!/bin/sh\ntouch ran\n' > "$linked/prepare"
chmod +x "$linked/prepare"
printf '%s\n' 'pr: {merge: true}' 'hooks: {pr: {"*": {after_merge: [sample-task]}}}' \
  'worktrees: {create: prepare, remove: prepare}' > "$linked/.sassywares/config.yaml"
python3 "$REPO/tests/runtime-cli.py" "$CLI" review "$linked" "$repo"
[[ ! -e "$linked/ran" ]]
rm "$linked/.sassywares/config.yaml" "$linked/.agents/skills/sample-task/SKILL.md" "$linked/prepare"
# A manually registered sibling (even with a matching slug) never inherits ownership.
sibling="${linked%/*}/feat-outsider"
git -C "$repo" worktree add -q --no-track -b feat/outsider "$sibling" origin/main
"$CLI" --root "$repo" worktree list > "$TMP/list"
absent 'feat/outsider|feat-outsider' "$TMP/list"
reject "$CLI" --root "$repo" worktree list --env feat/outsider
reject "$CLI" --root "$repo" worktree list --path feat-outsider
reject "$CLI" --root "$repo" worktree create feat/outsider
reject "$CLI" --root "$repo" worktree remove feat/outsider --force
[[ -f "$sibling/.git" ]]
registration="$(git -C "$linked" rev-parse --absolute-git-dir)/sassy-worktree.json"
cp "$registration" "$(git -C "$sibling" rev-parse --absolute-git-dir)/sassy-worktree.json"
reject "$CLI" --root "$repo" worktree remove feat/outsider
[[ -f "$sibling/.git" ]]

# Active HEAD supplies the new commit; the primary still owns the pool.
git -C "$linked" commit -qm 'linked only' --allow-empty
git -C "$linked" push -qu origin HEAD
active_head="$(git -C "$linked" rev-parse HEAD)"
[[ $active_head != "$(git -C "$repo" rev-parse HEAD)" ]]
"$CLI" --root "$linked" worktree create feat/child > "$TMP/child"
child="${linked%/*}/feat-child"
[[ $(git -C "$child" rev-parse HEAD) == "$active_head" ]]
"$CLI" --root "$repo" worktree remove feat/child
"$CLI" --root "$linked" worktree remove feat/topic
[[ ! -e "$linked" ]]
"$CLI" --root "$repo" workspace branches | grep -q 'api.*main'
python3 "$REPO/tests/runtime-cli.py" "$CLI" empty "$ws"
"$CLI" --root "$ws" workspace create feat/group --working api > "$TMP/group"
group="$HOME/.sassywares/checkouts/ws/feat-group"
"$CLI" --root "$group/api" workspace resume feat/group > "$TMP/resume"
cmp "$TMP/group" "$TMP/resume"
python3 "$REPO/tests/runtime-cli.py" "$CLI" group "$ws" "$TMP/group"
reject "$CLI" --root "$group" workspace snapshot
[[ ! -e "$group/.sassywares/workspace/mirror" ]]
printf 'glue\n' > "$ws/guide.md"
"$CLI" --root "$ws" workspace snapshot -m fixture
git --git-dir="$TMP/mirror.git" show main:guide.md | grep -qx glue
git --git-dir="$TMP/mirror.git" ls-tree -r --name-only main > "$TMP/snapshot-files"
absent '^api/' "$TMP/snapshot-files"
[[ ! -d "$ws/.git" && ! -e "$ws/.sassywares/workspace/snapshot" ]]
git -C "$ws/.sassywares/workspace/mirror" remote set-url --push origin "$TMP/api.git"
reject "$CLI" --root "$ws" workspace snapshot -m wrong-target
grep -q 'different origin' "$TMP/err"
bootstrap remove fixture-tool
[[ ! -e "$CLI" && ! -L "$CLI" && -d "$group" && -f "$HOME/.sassywares/config.yaml" ]]
echo 'ok: collision-safe bootstrap, four scopes, trust, repo, managed workspace and snapshot'
