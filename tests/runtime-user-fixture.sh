# Source with --fixture-only <prefix> [parent] to allocate an isolated fixture
# without installing the runtime. Older callers supply an unused mktemp TMP
# and an EXIT trap: disarm that trap before inspecting its untrusted target.
trap - EXIT
unset CDPATH
fixture_init() {
  local parent candidate leaf physical entry var
  parent=$(cd -P -- "$1" && pwd -P) || return 1
  [[ "$parent" = /* && "$parent" != / ]] || return 1
  if [[ -n "$2" ]]; then
    [[ "$2" =~ ^[a-zA-Z0-9_-]+$ ]] || return 1
    candidate=$(mktemp -d "$parent/$2.XXXXXXXX") || return 1
    [[ "$candidate" = "$parent/$2."???????? ]] || return 1
  else
    candidate=${TMP:-}
  fi
  leaf=${candidate##*/}
  [[ "$candidate" = /* && "$leaf" =~ ^[a-zA-Z0-9_-]+\.[a-zA-Z0-9]{6,8}$ &&
     -d "$candidate" && -O "$candidate" && ! -L "$candidate" && ! "$candidate" -ef . ]] || return 1
  physical=$(cd -P -- "$candidate" && pwd -P) || return 1
  [[ "$physical" = "$parent/$leaf" ]] || return 1
  for entry in "$physical"/* "$physical"/.[!.]* "$physical"/..?*; do
    [[ ! -e "$entry" && ! -L "$entry" ]] || return 1
  done

  readonly fixture_root="$physical"
  trap 'rm -rf -- "$fixture_root"' EXIT
  TMP=$fixture_root
  mkdir "$fixture_root/home" || return 1
  for var in "${!GIT_@}"; do unset "$var" || return 1; done
  export HOME="$fixture_root/home" XDG_CONFIG_HOME="$fixture_root/home/.config"
  export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL="$HOME/.gitconfig" GIT_ALLOW_PROTOCOL=file
}

if [[ ${1:-} = --fixture-only ]]; then
  [[ -n ${2:-} ]] && fixture_init "${3:-${TMPDIR:-/tmp}}" "$2" || exit 1
  return 0
fi
fixture_init "${TMPDIR:-/tmp}" '' || exit 1
export GIT_AUTHOR_NAME=Test GIT_COMMITTER_NAME=Test GIT_AUTHOR_EMAIL=test@example.invalid GIT_COMMITTER_EMAIL=test@example.invalid
SETUP="$HOME/.agents/skills/starcrew-setup"
mkdir -p "$HOME/.agents/skills" || exit 1
cp -R "$REPO/skills/starcrew-setup" "$SETUP" || exit 1
CLI="$(node "$SETUP/scripts/bootstrap.mjs" install fixture-tool)" || exit 1
DETECT="$SETUP/scripts/detect.sh"

# Simulate only the test user's explicit approval of the current fixture hooks.
# The tested processes get neither an approval flag nor a replacement trust API.
fixture_review() {
  node --input-type=module - "$SETUP/scripts/runtime/trust.mjs" "$1" "${2:-project}" <<'JS' || exit 1
import { pathToFileURL } from 'node:url';
const [, , module, start, scope] = process.argv;
const { reviewTrust } = await import(pathToFileURL(module));
const result = reviewTrust({ start, scope }, ({ challenge, rows }) => ({ challenge,
  choices: rows.map(r => r.allowed ? 'keep' : ['lifecycle', 'prune'].includes(r.permission.effect) ? 'project' : 'deny') }));
if (result.blocked.length) throw Error(JSON.stringify(result.blocked));
JS
}
