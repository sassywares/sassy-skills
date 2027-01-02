"""Sandbox worker for tests/install-demo.sh; do not run directly."""
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys


repo = Path(__file__).resolve().parents[1]
fixture = Path.cwd()
environment = {
    'HOME': str(fixture / 'home'),
    **dict.fromkeys(('TMPDIR', 'TMP', 'TEMP'), str(fixture / 'tmp')),
    'PATH': f'{fixture}/bin:/usr/bin:/bin:/usr/sbin:/sbin',
    'GIT_ALLOW_PROTOCOL': 'file',
    'GIT_CONFIG_NOSYSTEM': '1',
    'GIT_TERMINAL_PROMPT': '0',
    'npm_config_offline': 'true',
}
if (sys.argv[1:] != ['--isolated-worker'] or fixture.parent != Path('/private/tmp')
        or not fixture.name.startswith('starcrew-install-demo.')
        or fixture.stat().st_uid != os.getuid() or fixture.stat().st_mode & 0o777 != 0o700
        or any(os.environ.get(key) != value for key, value in environment.items())):
    raise SystemExit('Run tests/install-demo.sh for a bounded, sandboxed rehearsal.')

diagnostics = fixture / 'diagnostics'
diagnostics.mkdir()  # Refuse reuse rather than overwriting a previous run.


def require(condition, message):
    if not condition:
        raise SystemExit(f'Stopped: {message}.')


def run(label, args, *, home, cwd=fixture):
    try:
        result = subprocess.run(args, cwd=cwd, env={**environment, 'HOME': str(home)},
                                capture_output=True, encoding='utf-8', timeout=20)
    except subprocess.TimeoutExpired:
        raise SystemExit(f'Stopped: {label} timed out.') from None
    (diagnostics / f'{label}.out').write_text(result.stdout)
    (diagnostics / f'{label}.err').write_text(result.stderr)
    return result


readme = (repo / 'README.md').read_text().split('## Installation', 1)[1].split('\n## ', 1)[0]
blocks = re.findall(r'```bash\n(.*?)\n```', readme, re.S)
roster = set((repo / 'skills/starcrew-setup/assets/roster').read_text().splitlines())
expected = [
    'Starcrew’s terminal command is ready.',
    'Reload or restart your coding agent, then open a project and ask:',
    'Explain how this project runs and show me where you found each command.',
]
layouts = {
    'agents': '.agents/skills',
    'claude': '.claude/skills',
    'npm': '.local/lib/node_modules/@sassywares/starcrew/skills',
}
shells = {
    'bash': ['/bin/bash', '--noprofile', '--norc', '-o', 'pipefail', '-c'],
    'zsh': ['/bin/zsh', '-f', '-o', 'pipefail', '-c'],
}
for name, layout in layouts.items():
    home = fixture / name
    home.mkdir()
    skills = home / layout
    if name == 'npm':
        packed = run('npm-pack', ['npm', 'pack', '--offline', '--ignore-scripts',
                                  '--pack-destination', str(fixture)], home=home, cwd=repo)
        archives = list(fixture.glob('*.tgz'))
        require(packed.returncode == 0 and len(archives) == 1, 'local npm pack failed')
        installed = run('npm-install', ['npm', 'install', '--global', '--prefix', str(home / '.local'),
                                       '--offline', '--ignore-scripts', '--no-audit', '--no-fund',
                                       str(archives[0])], home=home)
        require(installed.returncode == 0, 'offline package install failed')
    else:
        shutil.copytree(repo / 'skills', skills)
    require({p.name for p in skills.iterdir() if (p / 'SKILL.md').is_file()} == roster,
            f'{name}: installed skill files do not match the roster')
    start = f'SETUP="$HOME/{layout}/starcrew-setup"\n'
    matches = [block for block in blocks if block.startswith(start)]
    require(len(matches) == 1, f'{name}: expected one matching README bootstrap block')
    cli = home / '.local/bin/starcrew'
    command = skills / 'starcrew-setup/scripts/command.mjs'
    for shell_name, shell in shells.items():
        label = f'{name}-{shell_name}'
        bootstrap = [*shell, matches[0]]
        result = run(label, bootstrap, home=home)
        require(result.returncode == 0 and result.stdout.splitlines() == expected and not result.stderr,
                f'{label}: unexpected bootstrap result')
        require(cli.is_symlink() and cli.resolve(strict=True) == command,
                f'{label}: command is not linked to the installed copy')
        help_result = run(f'{label}-help', [str(cli), '--help'], home=home)
        require(help_result.returncode == 0 and re.search(r'^Usage: starcrew ', help_result.stdout, re.M),
                f'{label}: explicit help failed')
        cli.unlink()  # Next shell starts without a command registration.

        if name == 'agents':
            blocked = fixture / f'{label}-linked-layout'
            (blocked / '.agents').mkdir(parents=True)
            (blocked / layout).symlink_to(skills, target_is_directory=True)
            result = run(f'{label}-linked-layout', bootstrap, home=blocked)
            require(result.returncode != 0 and not result.stdout and not (blocked / '.local').exists(),
                    f'{label}: linked skill layout did not stop before registration')

        for case, output, code in (
            ('wrong-help', 'Not Starcrew help', 0),
            ('failed-help', 'Usage: starcrew <command>', 7),
        ):
            blocked = fixture / f'{label}-{case}'
            broken_setup = blocked / layout / 'starcrew-setup'
            if name == 'npm':
                shutil.copytree(skills.parent, broken_setup.parent.parent)
            else:
                shutil.copytree(skills / 'starcrew-setup', broken_setup)
            stub = broken_setup / 'scripts/command.mjs'
            stub.write_text(f'#!/usr/bin/env node\nconsole.log("{output}");\nprocess.exitCode = {code};\n')
            result = run(f'{label}-{case}', bootstrap, home=blocked)
            link = blocked / '.local/bin/starcrew'
            require(link.is_symlink() and link.resolve(strict=True) == stub
                    and result.returncode != 0 and not result.stdout
                    and 'Could not verify Starcrew' in result.stderr,
                    f'{label}-{case}: unverified command did not stop with failure guidance')
            probe = run(f'{label}-{case}-probe', [str(link), '--help'], home=blocked)
            require(probe.returncode == code and probe.stdout == f'{output}\n' and not probe.stderr,
                    f'{label}-{case}: invalid help fixture')

project = fixture / 'project'
project.mkdir()
manifest = project / 'package.json'
manifest.write_text('{"scripts":{"test":"node --test"}}\n')


def snapshot():
    return [sorted(project.iterdir()), manifest.read_bytes(),
            *(p.stat().st_mtime_ns for p in (project, manifest))]


before = snapshot()
identify = fixture / 'agents/.agents/skills/starcrew-overview/scripts/identify.sh'
result = run('overview-identify', ['/bin/bash', str(identify)], home=fixture / 'agents', cwd=project)
require(result.returncode == 0 and snapshot() == before, 'Overview’s identify helper failed or changed the project')
require('test\tnpm test\tpackage.json' in result.stdout.splitlines(),
        'Overview’s identify helper did not find the test command and its source')

print(f'Offline rehearsal passed: all {len(layouts)} layouts ({len(roster)} skills each) worked in Bash and zsh. '
      'Overview’s identify helper found `npm test` in `package.json` without changing the sample project.')
