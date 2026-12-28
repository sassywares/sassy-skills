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
        if args[0] == 'remove' and (source not in args or '-p' in args):
            fail(f'{name}: remove must select suite source and use project default or -g: {args!r}')

def require(name, op, scope, extra=()):
    matches = [a for a in found[name] if a[0] == op and set(a[1:]) == set(extra) | ({scope} if scope else set())]
    if not matches:
        fail(f'{name}: missing {op} {scope or "project default"} {extra!r}')

for name in files:
    for scope in ('-p', '-g'):
        # README intentionally leaves confirmation interactive; other examples approve it.
        require(name, 'add', scope, (source,) if name == 'README' else (source, '-y'))
for name in ('README', 'template', 'setup'):
    for scope in ('-p', '-g'):
        # setup spells the user-scope substitution in prose rather than a second command.
        if name == 'setup' and scope == '-g':
            continue
        require(name, 'update', scope, ('--source', source, '-y'))
for scope in ('-p', '-g'):
    require('README', 'check', scope, ('--source', source))
require('README', 'remove', None, (source,))
require('README', 'remove', '-g', (source,))
setup = files['setup'].read_text()
check = (root / 'skills/sassy-setup/references/check.md').read_text()
readme = files['README'].read_text()
for label, text, terms in (
    ('setup', setup, ('already dirty when `mode:check`', 'matching suite-only', 'complete working-tree diff', 'untracked contents', 'index', 'mixed dirty lock', 'preserving unrelated', 'leave the lock blocked', 'never rewrite history')),
    ('check', check, ('pre-existing dirty suite pin', 'matching suite-only', 'complete diff', 'untracked contents and index', 'mixed dirty lock', 'preserving unrelated', 'leave it blocked')),
    ('README', readme, ('already dirty before `mode:check`', 'matching suite-only', 'unrelated-only lock', 'complete diff', 'untracked contents and index', 'left blocked', 'detector is read-only')),
):
    for term in terms:
        if term not in text:
            fail(f'{label}: missing commit-safety contract: {term}')
print('PASS: check-mode existing suite pin and mixed-lock safety prose')
print('PASS: explicit add scopes and source-limited update/check/remove examples')
print('LIMIT: structural proof only; no Skills CLI or setup staging executed or behavior verified')
PY
