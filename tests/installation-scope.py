import pathlib, re, shlex, sys

root, init = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
source = 'sassywares/starcrew'
name_ops = ('check', 'update', 'remove')
files = {
    'init': init,
    'README': root / 'README.md',
    **{name: root / 'docs' / (name + '.md') for name in (
        'reference', 'configuration', 'terminal', 'contributing', 'legacy-agents',
        'workflows/first-look',
        'workflows/plan-and-deliver', 'workflows/coordinate-an-initiative',
        'workflows/investigate-a-bug', 'workflows/review-changes', 'workflows/resume-work',
    )},
    **{path.relative_to(root).as_posix(): path for path in (root / 'docs/skills').glob('*.md')},
    'template': root / 'skills/starcrew-setup/assets/sassywares-readme.md',
    'local guide': root / '.sassywares/README.md',
    'setup': root / 'skills/starcrew-setup/SKILL.md',
    'maintainer guide': root / 'AGENTS.md',
    'glossary': root / 'docs/concepts.md',
    'legacy diagnostic': root / 'skills/starcrew-setup/scripts/lockcheck.mjs',
}

def fail(message):
    sys.exit('FAIL: ' + message)

def commands(text):
    # Both fenced examples and inline commands, including confirmation bypasses.
    for match in re.finditer(r'\bnpx\s+(?:(?:-y|--yes)\s+)?skills\s+(?:add|update|remove|check)\b[^`\n|]*', text):
        raw = match.group().split('#', 1)[0].strip()
        yield shlex.split(raw)

contents = {name: path.read_text() for name, path in files.items()}
found = {}
for name, text in contents.items():
    found[name] = list(commands(text))
    for argv in found[name]:
        if '-y' in argv or '--yes' in argv:
            fail(f'{name}: do not bypass confirmation: {argv!r}')
        args = argv[2:]
        if '--all' in args:
            fail(f'{name}: broad --all command: {args!r}')
        if '-g' not in args or '-p' in args or '--project' in args:
            fail(f'{name}: only user-level delivery is supported: {args!r}')
        if args[0] in name_ops:
            # Skills CLI 1.9 selects positional names; repository selectors can silently do nothing.
            if args != [args[0], '-g', 'NAMES']:
                fail(f'{name}: expected exactly {args[0]} -g NAMES: {args!r}')
        elif source not in args:
            fail(f'{name}: command must select the suite: {args!r}')
setup = contents['setup']
check = (root / 'skills/starcrew-setup/references/check.md').read_text()
readme = contents['README']
section = readme.split('## Installation', 1)[1].split('\n## ', 1)[0]
# Check each route in isolation. A shared bootstrap or a location in the
# other route doesn't make a first-run block ready to copy.
skills, package = section.split('### npm ', 1)
package, after = package.split('### After either route', 1)
request = 'Explain how this project runs and show me where you found each command.'
for route, installer, prefixes in (
    (skills, 'npx skills add sassywares/starcrew -g', ('.agents', '.claude')),
    (package, 'npm install --global --prefix "$HOME/.local" @sassywares/starcrew',
     ('.local/lib/node_modules/@sassywares/starcrew',)),
):
    blocks = re.findall(r'```bash\n(.*?)\n```', route, re.S)
    if not blocks or blocks[0] != installer:
        fail(f'README: expected installer first: {installer}')
    for prefix in prefixes:
        location = f'SETUP="$HOME/{prefix}/skills/starcrew-setup"'
        if not any(block.startswith(location) and 'bootstrap.mjs" install)' in block
                   and 'CLI_HELP="$("$SASSY_CLI" --help)"' in block
                   and 'Reload or restart your coding agent' in block and request in block
                   for block in blocks[1:]):
            fail(f'README: missing standalone bootstrap, quiet verification or first prompt for {prefix}')
maintenance = after.partition('### Update or remove\n')[2].split('</details>', 1)[0]
maintenance_commands = [argv[2:] for argv in commands(maintenance)]
for op in name_ops:
    if [op, '-g', 'NAMES'] not in maintenance_commands:
        fail(f'README: missing npx skills {op} -g NAMES in Update or remove')
for label, text, terms in (
    ('Update or remove', maintenance, (
        'replace `NAMES` with the full list of installed Starcrew skill names, separated by spaces',
        'Verify ownership',
        f'[official roster](https://github.com/{source}/blob/main/skills/starcrew-setup/assets/roster)',
        'Never omit the names, use a wildcard or substitute a repository name',
        'Stop if names changed, the selection includes unrelated skills, or the CLI reports missing or deleted skills',
        '“No matches” can exit successfully without doing anything',
        'Don’t use these steps to switch from Sassy Skills',
    )),
    ('upgrade notice', section.split('### Skills CLI', 1)[0], (
        'Upgrades are preview-only for now', 'Keep using Sassy Skills',
        'Don’t rerun its installer or updater or accept deletion prompts after the rename',
    )),
):
    prose = ' '.join(text.split())
    for term in terms:
        if term not in prose:
            fail(f'README {label}: missing delivery safeguard: {term}')
help_section = after.split('### Installation help', 1)[-1].split('</details>', 1)[0]
if not re.search(r'Only after (?:[^\n]*?)reports success\*\*, run `"\$SASSY_CLI" --help`', help_section):
    fail('README: only offer terminal help after successful verification')
if not all(term in help_section for term in ('A new link may already exist',
                                           'earlier registration', 'rerun the block blindly')):
    fail('README: explain partial registration and stale shell state before any retry')
if 'Reload or restart' not in after.partition(request)[0] or request not in after:
    fail('README: reload guidance must precede the Overview request')
for term in ('bootstrap.mjs" install', 'bootstrap.mjs" remove', 'npm install --global --prefix "$HOME/.local" @sassywares/starcrew',
             'npm uninstall --global --prefix "$HOME/.local" @sassywares/starcrew', 'All explicit values stay pinned',
             'never edits shell startup files', 'competing PATH commands', 'explicit approval',
             'unrelated project skills', 'retained groups', 'Never run a vendored suite'):
    if term not in section:
        fail(f'README: missing delivery safeguard: {term}')
if 'frozen-lockfile' in section or 'pi install npm:@sassywares/starcrew' in section:
    fail('README: unsupported restore or package location')
for name, outside in contents.items():
    outside_commands = found[name]
    if name == 'README':
        outside = outside.replace(section, '', 1)
        outside_commands = list(commands(outside))
    if outside_commands or re.search(r'bootstrap\.mjs["\x27]? (install|remove)|npm (un)?install .*@sassywares/starcrew', outside):
        fail(f'{name}: delivery steps belong only in README Installation')
for label, text, terms in (
    ('setup', setup, ('Exclude every lock and suite file', 'complete working-tree diff', 'untracked contents', 'index', 'mixed tracked or untracked file', 'preserve unrelated', 'Never rely on partial staging', 'rewrite history')),
    ('check', check, ('Never stage skills, locks or shared tooling', 'complete diff', 'untracked contents and index', 'Block mixed or uncertain files', 'revalidate immediately before delegation')),
    ('README', readme, ('suite-only lock entries manually after approval', 'Existing YAML needs no migration')),
):
    for term in terms:
        if term not in text:
            fail(f'{label}: missing commit-safety contract: {term}')
legacy = contents['legacy-agents'].split('# One-time upgrade from legacy agents', 1)[1]
paragraphs = legacy.strip().split('\n\n')
if not all(term in paragraphs[0] for term in ('**Hermes exception:**', 'Preserve existing Hermes links, their source, and effective model and profile choices', 'separate replacement has been independently verified', 'do not automatically migrate Hermes', 'do not use their backup, init, or recovery instructions to move Hermes links')):
    fail('legacy: Hermes exception must precede the migration instructions')
if 'apply only to Pi and Claude Code' not in paragraphs[1] or 'For each harness' in legacy or 'including Hermes' in legacy:
    fail('legacy: migration and recovery must be scoped to Pi and Claude Code')
if 'starcrew-setup mode:check' not in paragraphs[1] or 'starcrew-setup mode:init' in paragraphs[1]:
    fail('legacy: check must precede preservation and backup without premature init')
if 'backup' not in paragraphs[2] or 'starcrew-setup mode:init' not in paragraphs[3] or 'approved missing-role wiring' not in paragraphs[3]:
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
if re.search(r'sole exception|never stage (?:any )?(?:other )?untouched pre-existing file|(?:sassy|starcrew)-\*', rule, re.I):
    fail('setup commit hard rule: conflicting pre-existing eligibility restriction')
print('PASS: legacy post-backup init and setup commit hard rule')
print('PASS: setup excludes suite copies and all locks')
print('PASS: user installation and explicit-name update/check/remove examples')
print('LIMIT: structural proof only; no Skills CLI or setup staging executed or behavior verified')
