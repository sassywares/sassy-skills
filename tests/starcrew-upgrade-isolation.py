"""macOS R07 discovery regression, not an installer. From a trusted checkout:

PI_SDK_INDEX=/absolute/installed/pi-coding-agent/dist/index.js /opt/homebrew/bin/timeout --foreground -k 30s 120s python3 -IB tests/starcrew-upgrade-isolation.py

One sandbox for the entire fixture. No read restrictions or SDK selection flags.
This exercises single-writer directory moves and CLI registration, not live reader
safety, installer provenance, package registration, role caches or dispatch.
"""

import ctypes
import errno
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import signal
import stat
import subprocess
import sys
import tempfile
import time


SOURCE = Path(__file__).resolve().parents[1]
RELEASE = '2e0dcb22ee7f92947fdfef02a15abd5b21356e6c'
READER = """
import {pathToFileURL} from 'node:url';
const {DefaultResourceLoader} = await import(pathToFileURL(process.env.PI_SDK_INDEX));
const loader = new DefaultResourceLoader({
    cwd: process.cwd() + '/project', agentDir: process.env.HOME + '/.pi/agent',
});
await loader.reload();
const {skills, diagnostics} = loader.getSkills();
console.log(JSON.stringify({diagnostics, entries: skills.map(s => [s.name, s.baseDir, s.filePath])}));
"""


def require(ok, message):
    if not ok:
        raise RuntimeError(message)


def run(*args, data=None):
    return subprocess.run(args, input=data, stdout=subprocess.PIPE, check=True, timeout=12).stdout


def manifest(root):
    result = {}
    for path in [root, *root.rglob('*')]:
        info = path.lstat()
        require(path.resolve(strict=True) == path and info.st_uid == os.getuid(), f'unsafe: {path}')
        digest = None
        if not stat.S_ISDIR(info.st_mode):
            require(stat.S_ISREG(info.st_mode) and info.st_nlink == 1, f'not a plain file: {path}')
            digest = hashlib.sha256(path.read_bytes()).hexdigest()
        result[str(path.relative_to(root))] = [info.st_mode, digest]
    return result


def roster(root, prefix):
    names = (root / f'{prefix}-setup/assets/roster').read_text().splitlines()
    require(len(names) == 24 and sorted(p.name for p in root.iterdir()) == names, 'wrong roster')
    return names


def discover(user, *generations):
    # A new process with the real defaults sees the custom sibling even in the gap.
    expected = []
    for directory, names in [(user, ['unrelated']), *generations]:
        for name in names:
            base = directory / name
            expected.append([name, str(base), str(base / 'SKILL.md')])
    result = json.loads(run('node', '--input-type=module', '-e', READER))
    require(not result['diagnostics'] and sorted(result['entries']) == sorted(expected),
            f'unexpected default SDK discovery: {result}')


def exclusive_move(source, destination):
    # Darwin RENAME_EXCL: one same-volume boundary, no copy or replace fallback.
    rename = ctypes.CDLL(None, use_errno=True).renamex_np
    rename.argtypes = (ctypes.c_char_p, ctypes.c_char_p, ctypes.c_uint)
    rename.restype = ctypes.c_int
    if rename(os.fsencode(source), os.fsencode(destination), 0x00000004):
        code = ctypes.get_errno()
        raise OSError(code, os.strerror(code), str(destination))


def move(source, destination, expected):
    if manifest(source) != expected:
        raise ValueError(f'changed source: {source}')
    exclusive_move(source, destination)


def recover(source, destination):
    # A fresh interpreter gets only two planned paths and the original manifest.
    # Dangling entries count as occupied. Never choose between two copies.
    expected = json.load(sys.stdin)
    present = []
    for path in (source, destination):
        try:
            path.lstat()
        except FileNotFoundError:
            continue
        present.append(path)
    if len(present) != 1 or manifest(present[0]) != expected:
        return 'ambiguous'
    return 'not-landed' if present[0] == source else 'landed'


def probe(source, destination, expected):
    reader = """import runpy, sys
from pathlib import Path
print(runpy.run_path(sys.argv[1])['recover'](Path(sys.argv[2]), Path(sys.argv[3])))"""
    return run(sys.executable, '-IB', '-c', reader, Path(__file__).resolve(), source, destination,
               data=json.dumps(expected).encode()).decode().strip()


def interrupt(source, destination, expected, *, after):
    # Single-threaded sandbox driver. Kill before the move or before its receipt.
    pid = os.fork()
    if not pid:
        try:
            if after:
                move(source, destination, expected)
            os.kill(os.getpid(), signal.SIGKILL)
        finally:
            os._exit(1)
    _, status = os.waitpid(pid, 0)
    require(os.waitstatus_to_exitcode(status) == -signal.SIGKILL, 'controller interruption failed')
    require(probe(source, destination, expected) == ('landed' if after else 'not-landed'),
            f'could not recover move: {source} → {destination}')


def refuse_collision(source, destination, expected):
    for dangling in (False, True):
        if dangling:
            destination.symlink_to('missing')
        else:
            destination.mkdir()  # Ordinary rename could replace this empty directory.
        require(probe(source, destination, expected) == 'ambiguous', 'recovery ignored collision')
        original = destination.lstat()
        try:
            move(source, destination, expected)
        except OSError as error:
            require(error.errno == errno.EEXIST or (dangling and error.errno == errno.ENOTDIR),
                    f'unexpected move error: {error}')
        else:
            raise RuntimeError('occupied destination replaced')
        require(os.path.samestat(original, destination.lstat()) and manifest(source) == expected,
                'collision changed an endpoint')
        if dangling:
            require(os.readlink(destination) == 'missing', 'link changed')
            destination.unlink()
        else:
            destination.rmdir()


def refuse_change(source, destination, expected):
    entry = source / 'starcrew-setup/SKILL.md'
    original = entry.read_bytes()
    entry.write_bytes(original + b'changed')
    changed = manifest(source)
    require(probe(source, destination, expected) == 'ambiguous', 'recovery accepted changed bytes')
    try:
        move(source, destination, expected)
    except ValueError:
        require(manifest(source) == changed and not os.path.lexists(destination), 'changed source moved')
    else:
        raise RuntimeError('changed source accepted')
    entry.write_bytes(original)  # Undo only the injected fixture fault.


def fixture():
    root = Path.cwd()
    require(root == Path(os.environ['HOME']) and root.parent == Path('/private/tmp') and
            not any(root.iterdir()), 'expected fresh fixture')
    user = root / '.pi/agent/skills'
    custom = user / 'unrelated'
    custom.mkdir(parents=True)
    (custom / 'SKILL.md').write_text('---\nname: unrelated\ndescription: SDK liveness control\n---\n')
    sibling = manifest(custom)
    private = root / 'private'
    private.mkdir()
    tools = private / 'tools'
    tools.mkdir()
    for name in ('node', 'git'):
        (tools / name).symlink_to(os.environ[name.upper()])
    run('git', 'init', '-q', root / 'project')
    command = root / '.local/bin/starcrew'
    require(shutil.which('starcrew') is None, 'unexpected existing command')
    archive = run('git', '-C', SOURCE, 'archive', '--format=tar', RELEASE, 'package.json', 'skills')
    require(run('git', 'get-tar-commit-id', data=archive[:1024]).decode().strip() == RELEASE,
            'wrong historical export')
    run('/usr/bin/tar', '-xf', '-', '-C', private, data=archive)
    package = json.loads((private / 'package.json').read_bytes())
    require((package['name'], package['version']) == ('@sassywares/skills', '0.19.16'), 'wrong release')
    baseline, candidate = private / 'skills', SOURCE / 'skills'
    old_names, new_names = roster(baseline, 'sassy'), roster(candidate, 'starcrew')
    require(new_names == [name.replace('sassy-', 'starcrew-', 1) for name in old_names], 'roster mismatch')
    old, new = manifest(baseline), manifest(candidate)
    active = root / '.agents/skills'
    active.parent.mkdir()
    staged, detached, withdrawn = private / 'stage', private / 'old', private / 'withdrawn'
    backup, restore = private / 'backup', private / 'restore'
    shutil.copytree(baseline, active)
    require(manifest(active) == old, 'baseline mismatch')
    discover(user, (active, old_names))
    shutil.copytree(active, backup)
    shutil.copytree(backup, restore)
    shutil.copytree(candidate, staged)

    slots = {active: old, restore: old, staged: new}

    def scripts(prefix):
        return active / f'{prefix}-setup/scripts'

    def inspect(registered=None):
        require(manifest(backup) == old and manifest(custom) == sibling, 'backup or custom sibling changed')
        for slot in (active, staged, detached, withdrawn, restore):
            actual = manifest(slot) if os.path.lexists(slot) else None
            require(actual == slots.get(slot), f'unexpected state at {slot}')
        visible = [(active, old_names if slots[active] == old else new_names)] if active in slots else []
        discover(user, *visible)
        if registered:
            entry = scripts(registered) / 'command.mjs'
            require(shutil.which('starcrew') == str(command) and os.readlink(command) == str(entry)
                    and command.resolve(strict=True) == entry, 'wrong CLI target')
            require(run('starcrew', '--help').startswith(b'Usage: starcrew [--root DIR] GROUP COMMAND'),
                    'wrong CLI help')
        else:
            require(not os.path.lexists(command) and shutil.which('starcrew') is None, 'CLI still visible')

    def bootstrap(prefix, action):
        run('node', scripts(prefix) / 'bootstrap.mjs', action)
        inspect(prefix if action == 'install' else None)

    def boundary(source, destination):
        interrupt(source, destination, slots[source], after=False)
        inspect()
        interrupt(source, destination, slots[source], after=True)
        slots[destination] = slots.pop(source)
        inspect()

    inspect()
    bootstrap('sassy', 'install')
    refuse_collision(active, detached, old)
    inspect('sassy')
    bootstrap('sassy', 'remove')
    boundary(active, detached)
    refuse_change(staged, active, new)
    inspect()
    boundary(staged, active)
    bootstrap('starcrew', 'install')
    bootstrap('starcrew', 'remove')
    boundary(active, withdrawn)
    boundary(restore, active)
    bootstrap('sassy', 'install')

    # Negative control only, outside the switch: prove the same reader sees 48.
    duplicate = user / 'unsafe-overlap'
    exclusive_move(withdrawn, duplicate)
    discover(user, (active, old_names), (duplicate, new_names))
    exclusive_move(duplicate, withdrawn)
    inspect('sassy')


def stop_group(proc, root):
    # Kill the whole sandbox session's group, not just the driver. Even when
    # the leader has exited we must prove that the group has disappeared.
    if proc.returncode is None:
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
    deadline = time.monotonic() + 8
    while time.monotonic() < deadline:
        if proc.poll() is not None:
            try:
                os.killpg(proc.pid, 0)
            except ProcessLookupError:
                return
        time.sleep(0.05)
    raise RuntimeError(f'possible survivors; retain fixture: {root}')


def launch():
    # Defer cancellation until the process handle is assigned. Never interrupt
    # group shutdown or verified cleanup with a second termination signal.
    cancelled = None

    def cancel(signum, frame):
        nonlocal cancelled
        cancelled = signum

    for sig in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
        signal.signal(sig, cancel)
    require(sys.platform == 'darwin', 'macOS sandbox-exec required')
    sdk = Path(os.environ['PI_SDK_INDEX'])
    require(sdk.is_absolute() and sdk.is_file() and sdk.as_posix().endswith('/pi-coding-agent/dist/index.js'),
            'supply a trusted absolute installed PI_SDK_INDEX')
    node, git = (Path(shutil.which(tool)).resolve(strict=True) for tool in ('node', 'git'))
    os.umask(0o077)
    root = Path(tempfile.mkdtemp(prefix='starcrew-isolation-', dir='/private/tmp'))
    original = root.lstat()
    require(re.fullmatch(r'/private/tmp/starcrew-isolation-[a-z0-9_]{8}', str(root)) and
            root.resolve(strict=True) == root and root.is_dir() and original.st_uid == os.geteuid() and
            original.st_mode & 0o777 == 0o700 and not any(root.iterdir()), f'unsafe fixture: {root}')
    env = ['/usr/bin/env', '-i', f'HOME={root}', f'TMPDIR={root}', f'TEMP={root}', f'TMP={root}',
           f'PATH={root}/.local/bin:{root}/private/tools:/usr/bin:/bin', f'NODE={node}', f'GIT={git}',
           'npm_config_offline=true',
           'GIT_CONFIG_NOSYSTEM=1', 'GIT_CONFIG_GLOBAL=/dev/null', 'GIT_TERMINAL_PROMPT=0',
           'GIT_ALLOW_PROTOCOL=file', 'GIT_NO_REPLACE_OBJECTS=1', 'GIT_NO_LAZY_FETCH=1', 'GIT_OPTIONAL_LOCKS=0',
           f'PI_SDK_INDEX={sdk}']
    rules = ('(version 1)(allow default)(deny network*)(deny file-write*)'
             f'(allow file-write* (literal "/dev/null") (subpath "{root}"))')
    driver = "import runpy, sys; runpy.run_path(sys.argv[1])['fixture']()"
    proc = None
    try:
        if not cancelled:
            proc = subprocess.Popen([*env, '/usr/bin/sandbox-exec', '-p', rules, sys.executable, '-IB',
                                     '-c', driver, Path(__file__).resolve()], cwd=root, env={}, start_new_session=True)
            print(f'Fixture: {root} group: {proc.pid}', flush=True)
            deadline = time.monotonic() + 95
            while not cancelled and proc.poll() is None:
                require(time.monotonic() < deadline, 'sandbox rehearsal timed out')
                time.sleep(0.1)
    finally:
        if proc is not None:
            stop_group(proc, root)
        require(os.path.samestat(original, root.lstat()) and root.resolve(strict=True) == root,
                f'fixture identity changed: {root}')
        shutil.rmtree(root)
        require(not os.path.lexists(root), f'fixture survived cleanup: {root}')
    if cancelled:
        sys.exit(128 + cancelled)
    require(proc.returncode == 0, f'sandboxed rehearsal failed ({proc.returncode})')
    print('PASS: fresh default discovery 24 → 0 → 24 → 0 → 24 plus custom sibling; CLI switch and restore; '
          'disk recovery after eight SIGKILLs; collision and changed-source refusal; backup restore; '
          'overlap control 48; cleaned fixture')


if __name__ == '__main__':
    launch()
