"""Real PTYs and disposable installations supplied by runtime-{delivery,tooling}.sh."""
import json
import os
import re
from pathlib import Path
import select
import subprocess
import sys
from tempfile import TemporaryDirectory

cli, case, *args = sys.argv[1:]
name = Path(cli).name
driver = Path(__file__).with_name('runtime-trust-terminal.py')
root = Path(args[0]) if args else Path.cwd()


def tty(*command, keys='', status=0, color=False, dumb=False, path=None):
    env = dict(os.environ, TERM='dumb' if dumb else 'xterm', NO_COLOR='1')
    if path:
        env['PATH'] = path + os.pathsep + env['PATH']
    if color or dumb:
        del env['NO_COLOR']
    p = subprocess.run([sys.executable, str(driver), 'narrow', keys, cli, '--root', str(root), *command],
                       env=env, capture_output=True, timeout=12, text=True)
    out = p.stderr
    assert p.returncode == status and not p.stdout, (command, p.returncode, out)
    # The permission gate enables bracketed-paste rejection even in plain mode.
    display = out.replace('\x1b[?2004h', '').replace('\x1b[?2004l', '')
    if color:
        # Only standard foreground roles or dim, each with its own reset.
        display = re.sub(r'\x1b\[(?:1;3[1235]|2)m[^\x1b]*\x1b\[0m', '', display)
    assert '\x1b' not in display, out
    assert 'challenge' not in out, out
    return out


def contains(text, *parts):
    for part in parts:
        assert part in text, (part, text)


def redirected(*cmd, status, mismatch=False):
    # Leave the former display variable and a matching terminal on fd 3.
    # Neither redirects consent away from stderr, nor changes the stdout contract.
    master, slave = os.openpty()
    other, display = os.openpty()
    try:
        # If a broken review starts, cancel via type-ahead instead of hanging.
        os.write(master, b'Q\n')
        assert os.read(master, 64).strip() == b'Q'
        result = subprocess.run(['bash', '-c', 'exec 3<&0; exec "$@"', '_', *cmd],
                                env=dict(os.environ, SASSY_REVIEW_DISPLAY='3'), stdin=slave,
                                stdout=subprocess.PIPE, stderr=display if mismatch else subprocess.PIPE,
                                timeout=6, text=True)
        assert result.returncode == status, result
        assert '\x1b' not in result.stdout and '\x1b' not in (result.stderr or ''), result
        assert not select.select([master], [], [], 0)[0], 'review used inherited fd 3'
        if mismatch:
            assert select.select([other], [], [], 1)[0]
            output = os.read(other, 8192)
            assert b'needs-review' in output and b'Choose a key' not in output, output
        return result
    finally:
        for fd in (master, slave, other, display):
            os.close(fd)


if case == 'installed':
    original = (root / '.sassywares/config.yaml').read_bytes()
    contains(tty('--help'), 'Usage: ' + name, name + ' config explain worktrees.enabled')
    contains(tty('help', keys='1?DB3BQ'), '1  Config', 'D  Details', '?  Why', 'B  Back', 'Q  Cancel',
             'Example: ' + name + ' config get', name + ' workspace snapshot')
    contains(tty('config', 'get', 'git.repo,worktrees.enabled', dumb=True), 'git.repo: origin', 'worktrees.enabled: false')
    contains(tty('config', 'explain', 'git.repo', color=True), '\x1b[1;35m', '\x1b[1;32mSource\x1b[0m')
    contains(tty('config', 'check'), 'Check · clean', 'user CLI: ' + cli)
    contains(tty('config', 'sync'), 'Routing preview', 'explicit settings preserved')
    contains(tty('worktree', 'list'), 'main checkout', 'No managed worktrees listed')
    contains(tty('workspace', 'branches', status=1, color=True), 'no applicable workspace',
             '\x1b[1;33m', '\x1b[1;31m', name + ' help workspace branches')
    assert (root / '.sassywares/config.yaml').read_bytes() == original
    # A plain pipe is still a protocol, not another human display.
    result = subprocess.run([cli, 'config', 'get', 'git.repo'], input='', capture_output=True, text=True, timeout=6, check=True)
    assert '\x1b' not in result.stdout and not result.stderr
    assert json.loads(result.stdout)['values'] == {'git.repo': 'origin'}
elif case == 'renamed':
    contains(tty('worktree', 'create', '--help'), name + ' worktree create feat/search')
    contains(tty('config', 'get', 'absent', status=1), 'unknown or absent key', name + ' help config get')
    contains(tty('config', 'get', 'git.repo', '--root', '..', status=2), 'place --root before config')
    contains(tty('worktree', 'create', '--bad', status=2), 'invalid worktree create arguments')
    contains(tty('config', 'nonsense\x1b[2J', status=2), 'nonsense\\u{1b}[2J')
    contains(tty('config', 'get', 'absent\x1b[2J', status=1), 'absent\\u{1b}[2J')
    # Work on a separate, non-Git project. Do not touch the delivery fixture's config.
    root = root.parent / ('preview-' + str(os.getpid()))
    root.mkdir()
    setup = ('config', 'init', '--scope', 'project', '--settings', '{"pr":{"merge":true}}')
    preview = tty(*setup)
    contains(preview, 'Config preview', str(root / '.sassywares/config.yaml'), 'merge: true')
    assert not (root / '.sassywares').exists() and '{"merge"' not in preview
    contains(tty(*setup, '--write'), 'config check')
    contains(tty('config', 'trust-review', keys='DB?BQ', status=1), '✦ STARCREW · Permissions · 1 of 1', 'Setting:',
             'Configuration requests this access', 'No review saved', 'Nothing ran.')
    detect = Path(cli).resolve().with_name('detect.sh')
    for cmd in ([cli, '--root', root, 'config', 'trust-review'], ['bash', detect, '--root', root, '--trust-review']):
        result = redirected(*cmd, status=1)
        assert not result.stderr and json.loads(result.stdout)['reviewed'] is False, result
    # An installed CLI child must display a partial, sanitized question before
    # trying to read a response. The PTY driver waits for the exact question.
    with TemporaryDirectory(dir=root.parent) as tools:
        stub = Path(tools) / 'bash'
        stub.write_text(r"""#!/bin/sh
printf '\033[2JChoose a key, then Enter:' >&2
read -r reply && [ "$reply" = Q ] || exit 1
printf 'response received\n' >&2
""")
        stub.chmod(0o700)
        contains(tty('config', 'get', 'git.repo', keys='Q', path=tools),
                 r'\u{1b}[2JChoose a key, then Enter:Q', 'response received')
    # The production store deliberately ignores TMPDIR. Redirect only the
    # disposable installation, including its expiry sweep, then restore it.
    store = Path(cli).resolve().parent / 'runtime/run-store.mjs'
    home = root.parent / 'home'
    assert home == Path.home() and home.parent.name.startswith('sassy-runtime.') and home in store.resolve().parents
    original = store.read_bytes()
    assert original.count(b"realpathSync('/tmp')") == 1
    try:
        store.write_bytes(original.replace(b"realpathSync('/tmp')", b'realpathSync(process.env.HOME)'))
        run = tty('config', 'context', 'plan')
        contains(run, 'Run ID:', 'artifacts.plans:')
        run_id = run.split('Run ID: ')[1].splitlines()[0]
        record = home / 'sassywares/runtime' / run_id
        assert record.is_dir()
        contains(tty('config', 'complete-context', run_id), 'Workflow closed.')
        assert not record.exists()
    finally:
        store.write_bytes(original)
    (root / '.sassywares/config.yaml').write_text('pr: {merge: not-a-boolean}\n')
    contains(tty('config', 'check', status=1), 'expected boolean', name + ' help config check')
elif case == 'review':
    review = ('config', 'trust-review')
    header = '✦ STARCREW · Permissions · '
    keys = '21DB?B1Q'  # Return from details/help and cancel at confirmation.
    plain = tty(*review, keys=keys, status=1)
    assert tty(*review, keys=keys, status=1, dumb=True) == plain
    color = tty(*review, keys=keys, status=1, color=True)
    for output, style in ((plain, ''), (color, '\x1b[1;35m')):
        assert output.replace('\x1b[?2004h', '').lstrip().startswith(style + header), output
    contains(color, '\x1b[1;32m0 allowed', '\x1b[1;33m1 blocked',
             '\x1b[1;35m2\x1b[0m  Always allow', '\x1b[2m  D  Details')
    assert re.sub(r'\x1b\[[0-9;]+m', '', color) == plain
    first, task, create, details, _, why, _, confirm = plain.split(header)[1:]
    source = root / '.sassywares/config.yaml'
    contains(first, '1 of 3\n0 allowed · 3 not allowed · 1 blocked\n\n'
             'Blocked · Remove a temporary work folder\n'
             'Review removal from the original project folder, not this temporary copy.\n'
             'You can still review other permissions here.\n\n'
             'Choosing permissions here won’t run any actions.\n\n'
             'Merge pull requests\nAdd an approved pull request’s changes to the branch it targets.\n\n'
             f'Project: "{args[1]}"\nSource: "{source}"\n\n'
             '  1  Skip this permission\n  2  Always allow for this project only\n'
             '  3  Always allow for all projects using these settings, now and in the future\n\n'
             '  D  Details\n  ?  Why is this needed?\n  Q  Cancel review\n\n› Choose a key')
    assert 'sample-task' not in first and 'prepare' not in first and 'primary checkout' not in plain
    entry = root / '.agents/skills/sample-task/SKILL.md'
    contains(task, '2 of 3\nRun a project task after a pull request merges\n'
             'Project tasks can run commands with your access.\n\n'
             f'Task: "sample-task"\nFile: "{entry}"\nBranch pattern: "*" · step 1', 'B  Back')
    contains(create, '3 of 3\nRun a script when creating a temporary work folder', f'File: "{root / "prepare"}"')
    contains(details, 'Setting:', 'Entry digest:', '\n\n  B  Back\n  Q  Cancel review')
    contains(why, 'cannot approve itself', '\n\n  B  Back')
    contains(confirm, 'Confirm choices', str(entry), str(source), '1  Confirm review — run nothing\n\n  B  Back',
             'Review cancelled. No choices saved.', 'No review saved. Nothing ran.')
    assert 'saved and verified' not in confirm.lower(), confirm
    # Redirected output is still the structured result with the original blocked reason.
    result = redirected(cli, '--root', root, *review, status=1)
    data = json.loads(result.stdout)
    assert not result.stderr and not data['reviewed'] and all(row['allowed'] is None for row in data['rows'])
    assert data['blocked'] == [{'path': ['worktrees', 'remove'], 'reason': 'inspect cleanup from the primary checkout'}]
    # The same linked checkout with nothing reviewable must not offer another review here.
    original = source.read_bytes()
    try:
        source.write_text('worktrees: {remove: prepare}\n')
        blocked = tty(*review, status=1)
        contains(blocked, 'Review blocked. Nothing ran.', 'Blocked · Remove a temporary work folder',
                 'Review removal from the original project folder, not this temporary copy.')
        assert 'You can still review other permissions here.' not in blocked, blocked
        assert 'saved and verified' not in blocked.lower() and 'Choose a key' not in blocked, blocked
    finally:
        source.write_bytes(original)
    # A verified review is distinct from cancellation and from an action.
    saved = tty(*review, keys='1111', status=0).split('Permission review saved and verified. Nothing ran.')
    assert len(saved) == 2, saved
    assert saved[1].strip('\n').splitlines() == [
        f'Project: "{args[1]}"',
        f'  Settings source: "{source}"',
        '    Skipped: Merge pull requests',
        '    Skipped: Run a project task after a pull request merges',
        '      Branch pattern: "*" · step 1',
        f'      File: "{entry}"',
        '    Skipped: Run a script when creating a temporary work folder',
        f'      File: "{root / "prepare"}"',
        '',
        'Blocked · Remove a temporary work folder',
        'Review removal from the original project folder, not this temporary copy.',
        '',
        '0 allowed · 3 not allowed · 1 blocked',
    ], saved[1]
elif case == 'permission':
    action = ('worktree', 'create', 'feat/one')
    ran = root / 'ran'
    contains(tty(*action, keys='Q', status=2), 'Cancel review', 'action withheld')
    for mismatch in (False, True):
        redirected(cli, '--root', root, *action, status=2, mismatch=mismatch)
    assert not ran.exists()
    contains(tty(*action, keys='21'), '2  Allow once', '1  Confirm and continue', 'Finished')
    assert ran.read_bytes() == b'approved\n'
elif case == 'linked':
    identity = Path(args[1]).read_text()
    assert tty('worktree', 'list', '--env', 'feat/topic') == identity
    assert tty('worktree', 'list', '--path', 'feat-topic').strip() == identity.splitlines()[0].split('=', 1)[1]
    contains(tty('worktree', 'list', '--env', 'feat/missing', status=3), 'no worktree for')
    contains(tty('worktree', 'list'), 'main checkout', 'feat/topic')
    # Generated dispatchers use this script path, not the registered name.
    cli = str(Path(cli).resolve())
    raw = tty('worktree', 'list')
    contains(raw, 'BRANCH', 'WORKTREE', 'UPSTREAM', 'STATE')
    assert 'Dirty:' not in raw
elif case == 'empty':
    contains(tty('workspace', 'list'), 'No managed groups listed', name + ' help workspace create')
elif case == 'group':
    assert tty('workspace', 'list', '--env', 'feat/group') == Path(args[1]).read_text()
    contains(tty('workspace', 'list'), 'feat/group', 'Working: api', 'Path:')
    contains(tty('workspace', 'resume', 'feat/group'), 'Group Working: api', 'Branch: feat/group')
else:
    raise AssertionError(case)
