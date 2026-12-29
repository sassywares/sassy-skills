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

# Setup (including its project README template) is not a delivery mechanism.
# The maintainer's historical project guide is retired separately with release automation.
for name in ('init', 'setup', 'template'):
    if found[name]:
        fail(f'{name}: setup must not install, update or pin the suite')
for args in found['README']:
    if '-p' in args or '-g' not in args:
        fail(f'README: only user-level delivery is supported: {args!r}')
require('README', 'add', '-g', (source,))
require('README', 'update', '-g', ('--source', source, '-y'))
require('README', 'check', '-g', ('--source', source))
require('README', 'remove', '-g', (source,))
setup = files['setup'].read_text()
check = (root / 'skills/sassy-setup/references/check.md').read_text()
readme = files['README'].read_text()
section = readme.split('## Installation', 1)[1].split('\n## ', 1)[0]
for term in ('bootstrap.mjs" install', 'bootstrap.mjs" remove', 'pi install npm:@sassywares/skills',
             'never edits shell startup files', 'competing PATH commands', 'explicit approval',
             'unrelated project skills', 'retained groups', 'Never run a vendored suite'):
    if term not in section:
        fail(f'README: missing delivery safeguard: {term}')
if 'frozen-lockfile' in section:
    fail('README: unsupported restore of project suite')
for label, text, terms in (
    ('setup', setup, ('Exclude every lock and suite file', 'complete working-tree diff', 'untracked contents', 'index', 'mixed tracked or untracked file', 'preserve unrelated', 'Never rely on partial staging', 'rewrite history')),
    ('check', check, ('Never stage skills, locks or shared tooling', 'complete diff', 'untracked contents and index', 'Block mixed or uncertain files', 'revalidate immediately before delegation')),
    ('README', readme, ('suite-only lock entries manually after approval', 'Existing YAML needs no migration')),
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
for term in ('only when step 7 is clean', 'No suite copies, toolboxes or locks', 'config edited since the last commit', 'scaffold nobody committed', 'complete working-tree diff', 'untracked contents', 'index', 'mixed tracked or untracked file', 'preserve unrelated staged, unstaged, and untracked content', 'conflicting pre-staged version', 'exact proposed content', 'ownership uncertainty', 'Immediately before delegation revalidate', 'block it', 'never `git add -A`', 'never `git add .`'):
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
print('PASS: setup excludes suite copies and all locks')
print('PASS: user installation and source-limited update/check/remove examples')
print('LIMIT: structural proof only; no Skills CLI or setup staging executed or behavior verified')
PY
