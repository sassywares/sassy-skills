#!/usr/bin/env bash
# Offline structural regression; never execute commands extracted from prose.
# Optional argument supplies an alternate init.md (e.g. a snapshot from HEAD).
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
INIT=${1:-"$ROOT/skills/sassy-setup/references/init.md"}
python3 - "$ROOT" "$INIT" <<'PY'
import pathlib, re, shlex, sys

root, init = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
source = 'sassywares/sassy-skills'
files = {
    'init': init,
    'README': root / 'README.md',
    'template': root / 'skills/sassy-setup/assets/sassywares-readme.md',
    'local guide': root / '.sassywares/README.md',
    'setup': root / 'skills/sassy-setup/SKILL.md',
}

def fail(message):
    sys.exit('FAIL: ' + message)

def commands(text):
    # Both fenced examples and inline commands, with optional npx -y.
    for match in re.finditer(r'\bnpx\s+(?:-y\s+)?skills\s+(?:add|update|remove|check)\b[^`\n|]*', text):
        raw = match.group().split('#', 1)[0].strip()
        yield shlex.split(raw)

def normalize(argv):
    if argv[1:2] == ['-y']:
        argv = [argv[0]] + argv[2:]
    return argv[2:]

found = {}
for name, path in files.items():
    found[name] = [normalize(a) for a in commands(path.read_text())]
    for args in found[name]:
        if '--all' in args:
            fail(f'{name}: broad --all command: {args!r}')
        if args[0] == 'add' and source in args:
            if ('-p' in args) == ('-g' in args):
                fail(f'{name}: suite add must select exactly one scope: {args!r}')
        if args == ['check']:  # Prose names the command, not an invocation to copy.
            continue
        if args[0] in ('update', 'check'):
            if ('-p' in args) == ('-g' in args) or args.count('--source') != 1 or args[args.index('--source') + 1:args.index('--source') + 2] != [source]:
                fail(f'{name}: {args[0]} must select one scope and suite source: {args!r}')
        if args[0] == 'remove' and (source not in args or (('-p' in args) == ('-g' in args))):
            fail(f'{name}: remove must select suite source and exactly one scope: {args!r}')

def require(name, op, scope, extra=()):
    matches = [a for a in found[name] if a[0] == op and set(a[1:]) == set(extra) | ({scope} if scope else set())]
    if not matches:
        fail(f'{name}: missing {op} {scope or "project default"} {extra!r}')

for name in files:
    for scope in ('-p', '-g'):
        # README intentionally leaves confirmation interactive; other examples approve it.
        require(name, 'add', scope, (source,) if name == 'README' else (source, '-y'))
for name in ('README', 'template', 'local guide', 'setup'):
    for scope in ('-p', '-g'):
        # setup spells the user-scope substitution in prose rather than a second command.
        if name == 'setup' and scope == '-g':
            continue
        require(name, 'update', scope, ('--source', source, '-y'))
for name in ('README', 'template', 'local guide'):
    for scope in ('-p', '-g'):
        require(name, 'check', scope, ('--source', source))
    if name != 'README' and ['check'] in found[name]:
        fail(f'{name}: bare CLI check omits scope and source')
require('README', 'remove', '-p', (source,))
require('README', 'remove', '-g', (source,))
setup = files['setup'].read_text()
check = (root / 'skills/sassy-setup/references/check.md').read_text()
readme = files['README'].read_text()
for name in ('README', 'template', 'local guide'):
    text = files[name].read_text()
    section = text.split('## Installation', 1)[1].split('\n## ', 1)[0] if name == 'README' else text.split('## Missing skills', 1)[0]
    command = section.find('npx skills install --frozen-lockfile')
    if command < 0:
        fail(f'{name}: missing frozen-restore command in installation guidance')
    block = section.rfind('```bash', 0, command)
    if block < 0:
        fail(f'{name}: frozen-restore command is not in a bash block')
    for term in ('inspect and preserve edits', 'whole project lock', 'unrelated skills', 'locally edited files', 'fetched content against locked hashes', 'does not preserve local edits'):
        if term not in section[:block]:
            fail(f'{name}: frozen-restore safeguard must precede command block: {term}')
    if 'experimental_install' in text or re.search(r'check` is an alias of `update', text):
        fail(f'{name}: obsolete installation guidance')
for name in ('template', 'local guide'):
    text = files[name].read_text()
    for term in ('may create per-agent links or copies', 'not guaranteed', 'checks upstream and local changes without installing', 'only after the whole-lock inspection and preservation'):
        if term not in text:
            fail(f'{name}: missing installation guidance: {term}')
if 'configured default can otherwise redirect removal' not in readme:
    fail('README: missing removal default warning')
for label, text, terms in (
    ('setup', setup, ('already dirty when `mode:check`', 'matching suite-only', 'complete working-tree diff', 'untracked contents', 'index', 'mixed tracked or untracked file', 'preserve unrelated', 'Never rely on partial staging', 'rewrite history')),
    ('check', check, ('pre-existing dirty suite pin', 'matching suite-only', 'complete diff', 'untracked contents and index', 'mixed tracked or untracked lock', 'preserving unrelated content', 'revalidation immediately before delegation')),
    ('README', readme, ('already dirty before `mode:check`', 'matching suite-only', 'unrelated-only lock', 'complete diff', 'untracked contents and index', 'left blocked', 'detector is read-only')),
):
    for term in terms:
        if term not in text:
            fail(f'{label}: missing commit-safety contract: {term}')
legacy = readme.split('### One-time upgrade from legacy agents', 1)[1].split('### While editing the suite', 1)[0]
paragraphs = legacy.strip().split('\n\n')
if not all(term in paragraphs[0] for term in ('**Hermes exception:**', 'Preserve existing Hermes links, their source, and effective model and profile choices', 'separate replacement has been independently verified', 'do not automatically migrate Hermes', 'do not use their backup, init, or recovery instructions to move Hermes links')):
    fail('legacy: Hermes exception must precede the migration instructions')
if 'apply only to Pi and Claude Code' not in paragraphs[1] or 'For each harness' in legacy or 'including Hermes' in legacy:
    fail('legacy: migration and recovery must be scoped to Pi and Claude Code')
if 'sassy-setup mode:check' not in paragraphs[1] or 'sassy-setup mode:init' in paragraphs[1]:
    fail('legacy: check must precede preservation and backup without premature init')
if 'backup' not in paragraphs[2] or 'sassy-setup mode:init' not in paragraphs[3] or 'approved missing-role wiring' not in paragraphs[3]:
    fail('legacy: post-backup wiring instruction must explicitly invoke approved init')
rule = next((line for line in setup.splitlines() if line.startswith('| Commit only what setup owns |')), '')
step8 = setup.split('8. **Commit what setup owns.**', 1)[1].split('\n9. **Report.**', 1)[0]
for term in ('only when step 7 is clean', 'uncommitted pin', 'config edited since the last commit', 'scaffold nobody committed', 'already dirty when `mode:check`', 'matching suite-only roster files', 'complete working-tree diff', 'untracked contents', 'index', 'mixed tracked or untracked file', 'preserve unrelated staged, unstaged, and untracked content', 'conflicting pre-staged version', 'exact proposed content', 'ownership uncertainty', 'Immediately before delegation revalidate', 'block it', 'never `git add -A`', 'never `git add .`'):
    if term not in step8:
        fail(f'setup step 8: missing commit-safety contract: {term}')
for term in ('step 8', 'named-file', 'ownership', 'user consent', 'no blanket vendored or lock staging'):
    if term not in rule:
        fail(f'setup commit hard rule: missing {term}')
if 'pre-existing' not in rule or 'eligibility' not in rule:
    fail('setup commit hard rule: pre-existing eligibility must be routed to step 8')
if re.search(r'sole exception|never stage (?:any )?(?:other )?untouched pre-existing file|sassy-\*', rule, re.I):
    fail('setup commit hard rule: conflicting pre-existing eligibility restriction')
print('PASS: legacy post-backup init and setup commit hard rule')
print('PASS: check-mode existing suite pin and mixed-lock safety prose')
print('PASS: explicit add scopes and source-limited update/check/remove examples')
print('LIMIT: structural proof only; no Skills CLI or setup staging executed or behavior verified')
PY
