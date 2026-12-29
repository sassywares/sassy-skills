# Sourced by the two offline Git toolbox fixtures after allocating TMP.
TMP="$(cd "$TMP" && pwd -P)" || exit 1
export HOME="$TMP/home" GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL="$TMP/home/.gitconfig" GIT_ALLOW_PROTOCOL=file
export GIT_AUTHOR_NAME=Test GIT_COMMITTER_NAME=Test GIT_AUTHOR_EMAIL=test@example.invalid GIT_COMMITTER_EMAIL=test@example.invalid
SETUP="$HOME/.agents/skills/sassy-setup"
mkdir -p "$HOME/.agents/skills" || exit 1
cp -R "$REPO/skills/sassy-setup" "$SETUP" || exit 1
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
