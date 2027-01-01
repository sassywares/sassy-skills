"""D33 macOS rehearsal, not an upgrade tool. From a trusted checkout:

PI_SDK_INDEX=/absolute/installed/pi-coding-agent/dist/index.js /opt/homebrew/bin/timeout --foreground -k 30s 120s python3 -IB tests/starcrew-upgrade-isolation.py

A replacement supervisor gets a newly applied policy, not durable host exclusion.
No claim about unsupervised processes, stale or cached state, native role
resolution, dispatch, or a live installation. No nested sandbox.
"""

import json
import os
from pathlib import Path
import re
import secrets
import select
import shutil
import signal
import subprocess
import sys
import tempfile
import time


# All installation, recovery and SDK work runs inside sandbox-exec. The host
# alone may write the fixture. All actors share HOME and the same SDK calls.
ACTOR = r"""
import assert from 'node:assert/strict';
import { execFileSync, spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { cpSync, lstatSync, mkdirSync, readFileSync, readdirSync, realpathSync,
         renameSync, writeFileSync, writeSync } from 'node:fs';
import { join } from 'node:path';
import { createInterface } from 'node:readline';
import { pathToFileURL } from 'node:url';

const [actor, sdk, source] = process.argv.slice(1);
const { loadSkills } = await import(pathToFileURL(sdk).href);
const home = process.env.HOME, agentDir = join(home, '.pi/agent'), cwd = join(home, 'project');
const user = join(agentDir, 'skills'), roles = join(agentDir, 'agents');
const worker = join(roles, 'worker.md');
const old = join(user, 'release/skills'), next = join(user, 'candidate');
const live = join(cwd, '.pi/skills/unrelated/SKILL.md');
const release = '2e0dcb22ee7f92947fdfef02a15abd5b21356e6c';
const entry = (dir, name) => join(dir, name, 'SKILL.md');
const setup = dir => dir === old ? 'sassy-setup' : 'starcrew-setup';
let before;

function manifest(dir, modes = true) {
  const files = {};
  for (const name of readdirSync(dir, {recursive: true}).sort()) {
    const path = join(dir, name), stat = lstatSync(path);
    assert.equal(realpathSync(path), path);
    assert.ok(stat.isFile() || stat.isDirectory());
    files[name] = [modes && stat.mode, stat.isFile() && createHash('sha256').update(readFileSync(path)).digest('hex')];
  }
  return files;
}

function prepare() {
  const dest = join(user, 'release');
  mkdirSync(dest, {recursive: true});
  const run = (tool, args, input) => execFileSync(tool, args, {
    cwd: dest, input, maxBuffer: 32 * 1024 * 1024, timeout: 8000, killSignal: 'SIGKILL',
  });
  const tar = run('git', ['-C', source, 'archive', '--format=tar', release, 'package.json', 'skills']);
  assert.equal(run('git', ['get-tar-commit-id'], tar.subarray(0, 1024)).toString().trim(), release);
  run('/usr/bin/tar', ['-xf', '-'], tar);
  const pkg = JSON.parse(readFileSync(join(dest, 'package.json')));
  assert.equal(pkg.name, '@sassywares/skills');
  assert.equal(pkg.version, '0.19.16');
  mkdirSync(roles);
  cpSync(join(old, setup(old), 'assets/roles/worker.md'), worker);
  mkdirSync(join(live, '..'), {recursive: true});
  writeFileSync(live, '---\nname: unrelated\ndescription: SDK liveness control\n---\n');
  before = manifest(agentDir);
}

function entries(dir) {
  const names = readFileSync(join(dir, setup(dir), 'assets/roster'), 'utf8').trim().split('\n');
  assert.equal(names.length, 24);
  assert.deepEqual(names, readdirSync(dir).sort());
  return names.map(name => entry(dir, name));
}

// Verify the SDK's actual selections, not a narrative or an empty result.
function discover(paths, expected, denied = false) {
  const {skills, diagnostics} = loadSkills({cwd, agentDir, includeDefaults: paths === null, skillPaths: paths ?? []});
  for (const d of diagnostics) {
    assert.ok(denied && d.type === 'warning' && (paths ?? [user]).includes(d.path) && d.path !== live,
              `unexpected SDK diagnostic: ${JSON.stringify(d)}`);
  }
  assert.deepEqual(skills.map(s => [s.name, s.baseDir, s.filePath]).sort(),
    expected.map(p => [p.split('/').at(-2), join(p, '..'), p]).sort());
}

// Identical competing requests with and without the independent read guard.
function compete(overlap, denied) {
  const dirs = overlap ? [old, next] : [old];
  const files = dirs.map(dir => entry(dir, setup(dir)));
  const available = denied ? [] : dirs.flatMap(entries);
  discover(null, [live, ...available], denied);
  discover([live, ...dirs], [live, ...available], denied);
  discover([live, ...files], denied ? [live] : [live, ...files], denied);
  for (const path of [...dirs, roles, ...files, worker]) {
    const read = () => path.endsWith('.md') ? readFileSync(path) : readdirSync(path);
    if (denied) assert.throws(read, e => ['EPERM', 'EACCES'].includes(e.code) && e.path === path);
    else assert.ok(read().length > 0);
  }
}

function step(op) {
  switch (`${actor}:${op}`) {
    case 'host:prepare':
      prepare();
      discover([old], entries(old));
      return compete(false, false);
    case 'host:overlap': {
      const original = join(source, 'skills'), expected = manifest(original, false);
      cpSync(original, next, {recursive: true, force: false, errorOnExist: true});
      assert.deepEqual(manifest(next, false), expected);
      assert.deepEqual(entries(next), entries(old).map(p => p.replace(old, next).replace('/sassy-', '/starcrew-')));
      return compete(true, false); // negative control: both suites really resolve
    }
    case 'host:visible': return compete(true, false);
    case 'inspection:inspect':
      return discover([next], entries(next));
    case 'host:rollback':
      renameSync(next, join(home, 'parked'));
      assert.deepEqual(manifest(agentDir), before);
      discover([old], entries(old));
      return compete(false, false);
    case 'supervisor:old': return compete(false, true);
    case 'supervisor:both': return compete(true, true);
    case 'supervisor:fresh': {
      // No new sandbox invocation or discovery opt-out in this child.
      const child = spawnSync(process.execPath, [...process.execArgv, 'child', sdk, source], {
        encoding: 'utf8', timeout: 12000, killSignal: 'SIGKILL', stdio: ['ignore', 'pipe', 'inherit'],
      });
      assert.equal(child.status, 0);
      assert.deepEqual(JSON.parse(child.stdout), [child.pid, 'child', 'both']);
      return;
    }
    default: throw Error(`unexpected request ${actor}:${op}`);
  }
}
if (actor === 'child') {
  compete(true, true);
  writeSync(1, JSON.stringify([process.pid, actor, 'both']));
} else {
  for await (const line of createInterface({input: process.stdin})) {
    const [op, nonce] = JSON.parse(line);
    step(op);
    writeSync(1, JSON.stringify([process.pid, actor, op, nonce]) + '\n');
  }
}
"""


def require(ok, message):
    if not ok:
        raise RuntimeError(message)


stopping = False


def interrupted(*_):
    # Never raise between spawning a session leader and recording its Popen.
    global stopping
    stopping = True


def checkpoint():
    if stopping:
        raise TimeoutError('runner interrupted')


def request(proc, op):
    checkpoint()
    nonce = secrets.token_hex(16)
    proc.stdin.write((json.dumps([op, nonce]) + '\n').encode())
    deadline = time.monotonic() + 30
    while not select.select([proc.stdout], [], [], 0.2)[0]:
        checkpoint()
        require(time.monotonic() < deadline, f'timeout: {op}')
    reply = os.read(proc.stdout.fileno(), 512)
    require(reply and json.loads(reply) == [proc.pid, proc.args[-3], op, nonce], f'bad receipt: {op}')
    require(proc.poll() is None, f'exited: {op}')


def group_gone(proc):
    if proc.poll() is None:
        return False
    # After reaping, only probe for survivors. Never signal a recycled ID.
    try:
        os.killpg(proc.pid, 0)
    except ProcessLookupError:
        return True
    return False


def main():
    require(sys.platform == 'darwin', 'macOS sandbox-exec required')
    sdk = Path(os.environ['PI_SDK_INDEX'])
    require(sdk.is_absolute() and sdk.is_file() and sdk.as_posix().endswith('/pi-coding-agent/dist/index.js'),
            'supply a trusted absolute installed PI_SDK_INDEX')
    node, git = (Path(shutil.which(tool)).resolve(strict=True) for tool in ('node', 'git'))
    source = Path(__file__).resolve().parents[1]
    for sig in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
        signal.signal(sig, interrupted)
    os.umask(0o077)
    root = Path(tempfile.mkdtemp(prefix='starcrew-isolation-', dir='/private/tmp'))
    original = root.lstat()
    require(re.fullmatch(r'/private/tmp/starcrew-isolation-[a-z0-9_]{8}', str(root)) and
            root.resolve(strict=True) == root and root.is_dir() and original.st_uid == os.geteuid() and
            original.st_mode & 0o777 == 0o700 and not any(root.iterdir()), f'unsafe fixture: {root}')
    env = ['/usr/bin/env', '-i', f'HOME={root}', f'TMPDIR={root}', f'TEMP={root}', f'TMP={root}',
           f'PATH={node.parent}:{git.parent}:/opt/homebrew/bin:/usr/bin:/bin', 'npm_config_offline=true',
           'GIT_CONFIG_NOSYSTEM=1', 'GIT_CONFIG_GLOBAL=/dev/null', 'GIT_TERMINAL_PROMPT=0',
           'GIT_ALLOW_PROTOCOL=file', 'GIT_NO_REPLACE_OBJECTS=1', 'GIT_NO_LAZY_FETCH=1', 'GIT_OPTIONAL_LOCKS=0']
    children = []
    launching = False

    def start(actor):
        nonlocal launching
        checkpoint()
        rules = '(version 1)(allow default)(deny network*)(deny file-write*)(allow file-write* (literal "/dev/null"))'
        if actor == 'host':
            rules += f'(allow file-write* (subpath "{root}"))'
        if actor == 'supervisor':
            rules += f'(deny file-read* (subpath "{root}/.pi/agent") (subpath "{root}/parked"))'
        launching = True
        proc = subprocess.Popen([*env, '/usr/bin/sandbox-exec', '-p', rules, node, '--input-type=module',
                                 '-e', ACTOR, actor, sdk, source], env={}, cwd=root, start_new_session=True,
                                stdin=subprocess.PIPE, stdout=subprocess.PIPE, bufsize=0)
        children.append(proc)
        launching = False
        checkpoint()
        return proc

    def kill_owned(proc):
        # Only our live, unreaped session leader pins this PID and group ID.
        # No other thread or signal handler waits for children.
        require(proc in children and proc.poll() is None and proc.pid > 1 and
                os.getsid(proc.pid) == os.getpgid(proc.pid) == proc.pid, 'unverified session leader')
        os.killpg(proc.pid, signal.SIGKILL)

    def interrupt(proc):
        kill_owned(proc)
        require(proc.wait(4) == -signal.SIGKILL and group_gone(proc), 'interruption not confirmed')

    def cleanup():
        # One budget across all actors, well inside timeout's 30s kill grace.
        deadline = time.monotonic() + 15
        for proc in children:
            proc.stdin.close()
        while time.monotonic() < deadline - 11 and any(p.poll() is None for p in children):
            time.sleep(0.05)
        for proc in children:
            if proc.poll() is None:
                try:
                    kill_owned(proc)
                except ProcessLookupError:
                    pass  # Exited during the check; still require the entire group gone.
        while not all(group_gone(p) for p in children):
            require(time.monotonic() < deadline, 'session or descendants may still be running')
            time.sleep(0.05)
        for proc in children:
            proc.stdout.close()
        require(not launching and os.path.samestat(original, root.lstat()) and root.resolve(strict=True) == root,
                'uncertain spawn or fixture identity')
        shutil.rmtree(root)
        require(not os.path.lexists(root), 'fixture survived removal')

    try:
        host = start('host')
        request(host, 'prepare')
        guard = start('supervisor')
        request(guard, 'old')
        request(host, 'overlap')
        inspection = start('inspection')
        request(inspection, 'inspect')
        request(guard, 'both')
        request(inspection, 'inspect')  # fresh nonce + PID from this exact live child
        interrupt(inspection)
        request(guard, 'both')
        request(guard, 'fresh')
        request(start('inspection'), 'inspect')
        request(guard, 'both')
        interrupt(guard)
        request(host, 'visible')  # Neither supervisor restricts this independently allowed actor.
        replacement = start('supervisor')  # Fresh kernel policy, not inherited protection.
        request(replacement, 'both')
        request(host, 'rollback')
        request(replacement, 'old')
    finally:
        try:
            cleanup()
        except Exception as exc:
            raise RuntimeError(f'cleanup unverified; inspect retained fixture: {root}') from exc
    checkpoint()
    require([p.returncode for p in children] == [0, -signal.SIGKILL, -signal.SIGKILL, 0, 0], 'unexpected actor exit')
    print('PASS: visible overlap; guarded SDK and direct reads across inspection SIGKILL; '
          'inherited guard; fresh policy after supervisor SIGKILL; verified rollback and cleanup')


if __name__ == '__main__':
    main()
