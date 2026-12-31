import assert from 'node:assert/strict';
import { execFileSync, spawnSync } from 'node:child_process';
import { cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, readlinkSync,
  realpathSync, rmSync, symlinkSync, unlinkSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';

// Quiescent fixture only: separate processes, no competing writers. The native host
// still owns discovery, approvals, stopping active runs, reload and retirement.
// Copies model physical user layouts, not a network install or a live host switch.
const source = fileURLToPath(new URL('../', import.meta.url));
const release = '2e0dcb22ee7f92947fdfef02a15abd5b21356e6c';

function extractRelease(root, env) {
  const cwd = join(root, 'release');
  mkdirSync(cwd);
  const archive = execFileSync('git', ['archive', '--format=tar', release, 'package.json', 'skills'], {
    cwd: source, env, timeout: 10000, maxBuffer: 32 * 1024 * 1024,
  });
  const id = execFileSync('git', ['get-tar-commit-id'], {
    cwd, env, input: archive.subarray(0, 1024), encoding: 'utf8', timeout: 5000,
  });
  assert.equal(id.trim(), release);
  execFileSync('tar', ['-xf', '-'], { cwd, env, input: archive, timeout: 10000 });
  const manifest = JSON.parse(readFileSync(join(cwd, 'package.json')));
  assert.equal(manifest.name, '@sassywares/skills');
  assert.equal(manifest.version, '0.19.16');
  return cwd;
}

function stage(home, layout, from, suite, pkg) {
  const base = layout === 'package' ? join(home, '.local/lib/node_modules/@sassywares', pkg) : join(home, '.agents');
  const skills = join(base, 'skills');
  mkdirSync(skills, { recursive: true });
  if (layout === 'package') cpSync(join(from, 'package.json'), join(base, 'package.json'));
  const dirs = readdirSync(join(from, 'skills')).map(name => {
    const dest = join(skills, name);
    cpSync(join(from, 'skills', name), dest, { recursive: true, force: false, errorOnExist: true });
    return dest;
  });
  const scripts = join(skills, `${suite}-setup/scripts`);
  const cli = join(scripts, 'command.mjs');
  const bootstrap = join(scripts, 'bootstrap.mjs');
  for (const file of [cli, bootstrap]) assert.equal(realpathSync(file), file);
  return { cli, bootstrap, installed: layout === 'package' ? [base] : dirs };
}

// Unit-test the delivered script runner with inert, unconfigured test bytes.
// No project hook, permission record, terminal review or trust decision is involved.
function probeScript(owner, cwd, env, cli, identity) {
  const scripts = dirname(owner.cli);
  const runner = join(scripts, 'runtime/lifecycle.mjs');
  // The standalone caller supplies these two fields behind the trust gate.
  // Check its wiring structurally; exercise forwarding and runner-owned fields below.
  assert.match(readFileSync(runner, 'utf8'),
    /SASSY_ROOT: root,\s*SASSY_WORKTREE_GIT: join\(scripts, '\.\.\/assets\/worktree', operation\)/);
  const target = join(cwd, 'env-probe');
  const extra = { SASSY_ROOT: cwd, SASSY_WORKTREE_GIT: join(scripts, '../assets/worktree/create') };
  // WT_* is caller-exported, not injected by execute. Consume the exact simple
  // assignments asserted below without evaluating any CLI output as shell code.
  const wt = Object.fromEntries(identity.trimEnd().split('\n').map(line => line.split('=')));
  const probe = `#!/usr/bin/env node
    const entries = Object.entries(process.env).filter(([key]) => /^(SASSY|WT)_/.test(key));
    console.log(JSON.stringify(Object.fromEntries(entries)));`;
  const output = execFileSync(process.execPath, ['--input-type=module', '-e', `
    const [runner, target, probe, extra] = process.argv.slice(1);
    const { execute } = await import(runner);
    const bytes = Buffer.from(probe);
    const permission = { target: { path: target } };
    process.exitCode = execute({ bytes, permission }, [], process.cwd(), JSON.parse(extra));
  `, runner, target, probe, JSON.stringify(extra)], { cwd, env: { ...env, ...wt }, encoding: 'utf8', timeout: 5000 });
  assert.deepEqual(JSON.parse(output), { ...wt, ...extra, SASSY_CLI: cli, SASSY_SCRIPT: target });
}

test('reversible CLI switch from released Sassy to Starcrew', async t => {
  const root = realpathSync(mkdtempSync(join(tmpdir(), 'starcrew-upgrade-')));
  t.after(() => rmSync(root, { recursive: true, force: true }));
  const tools = join(root, 'tools');
  mkdirSync(tools);
  symlinkSync(process.execPath, join(tools, 'node'));
  // Keep unrelated executables (including a possible real user CLI) off PATH.
  const git = execFileSync('/usr/bin/which', ['git'], { env: { PATH: process.env.PATH }, encoding: 'utf8' }).trim();
  symlinkSync(realpathSync(git), join(tools, 'git'));
  const isolated = {
    HOME: root, TMPDIR: root, TMP: root, TEMP: root, PATH: `${tools}:/usr/bin:/bin`,
    GIT_CONFIG_NOSYSTEM: '1', GIT_CONFIG_GLOBAL: '/dev/null', GIT_ALLOW_PROTOCOL: 'file',
    GIT_OPTIONAL_LOCKS: '0', GIT_NO_REPLACE_OBJECTS: '1', GIT_NO_LAZY_FETCH: '1', GIT_TERMINAL_PROMPT: '0',
  };
  const oldSource = extractRelease(root, isolated);
  for (const layout of ['skills', 'package']) for (const name of ['starcrew', 'crew-alt']) {
    await t.test(`${layout}: ${name}`, () => {
      const home = join(root, `${layout}-${name}`);
      const bin = join(home, '.local/bin');
      const path = join(bin, name);
      const cwd = join(home, 'project');
      const env = { ...isolated, HOME: home, PATH: `${bin}:${isolated.PATH}` };
      mkdirSync(join(cwd, '.sassywares'), { recursive: true });
      const gitFixture = (...args) => execFileSync('git', args, { cwd, env, encoding: 'utf8', timeout: 5000 });
      gitFixture('init', '-q', '-b', 'main');
      gitFixture('-c', 'user.name=Fixture', '-c', 'user.email=fixture@example.invalid',
        'commit', '-q', '--allow-empty', '-m', 'fixture');
      writeFileSync(join(cwd, '.sassywares/config.yaml'), 'pr:\n  babysit: false\nworktrees:\n  enabled: true\n');

      function invoke(file, args, status) {
        const result = spawnSync(file, args, { cwd, env, encoding: 'utf8', timeout: 5000 });
        assert.ifError(result.error);
        assert.equal(result.status, status, `${file} ${args.join(' ')}: ${result.stderr}`);
        return result;
      }
      function run(file, args, refusal) {
        const result = invoke(file, args, refusal ? 1 : 0);
        if (refusal) assert.match(result.stderr, refusal);
        else assert.equal(result.stderr, '');
        return result.stdout;
      }
      function bootstrap(owner, action, refusal) {
        // Exercise both owners' implicit default, not just an explicit alias.
        run(process.execPath, [owner.bootstrap, action, ...(name === 'starcrew' ? [] : [name])], refusal);
      }
      function contract(owner) {
        const branch = 'feat/cli';
        const checkout = join(home, '.sassywares/worktrees/project/feat-cli');
        const identity = invoke(name, ['worktree', 'create', branch], 0).stdout;
        assert.equal(identity, `WT_PATH=${checkout}\nWT_BRANCH=${branch}\nWT_SLUG=feat-cli\nWT_NAMESPACE=project-feat-cli\n`);
        assert.equal(gitFixture('-C', checkout, 'branch', '--show-current').trim(), branch);
        assert.equal(run(name, ['worktree', 'list', '--env', branch]), identity);
        const missing = invoke(name, ['worktree', 'list', '--env', 'missing'], 3);
        assert.equal(missing.stdout, '');
        const usage = invoke(name, ['worktree', 'create', '--invalid'], 2);
        assert.equal(usage.stdout, '');
        assert.match(usage.stderr, /invalid worktree create arguments/);
        probeScript(owner, cwd, env, path, identity);
        return { identity, missing: missing.stderr, usage: usage.stderr };
      }
      function probe(owner) {
        assert.deepEqual(readdirSync(bin), [name]);
        assert.equal(readlinkSync(path), owner.cli);
        const help = run(name, ['--help']);
        assert.ok(help.startsWith(`Usage: ${name} [--root DIR] GROUP COMMAND`));
        const query = run(name, ['--root', cwd, 'config', 'get', 'pr.babysit']);
        assert.match(query, /"pr\.babysit":false/);
        JSON.parse(query);
        return { help, query };
      }

      const old = stage(home, layout, oldSource, 'sassy', 'skills');
      bootstrap(old, 'install');
      const expected = probe(old);
      const machine = contract(old);
      const candidate = stage(home, layout, source, 'starcrew', 'starcrew');
      assert.deepEqual(probe(old), expected);

      // Stop immediately after removal. A fresh bootstrap can restore the old
      // command without reinstalling either payload or guessing a link target.
      bootstrap(old, 'remove');
      assert.deepEqual(readdirSync(bin), []);
      assert.equal(spawnSync(name, ['--help'], { cwd, env, timeout: 5000 }).error?.code, 'ENOENT');
      bootstrap(old, 'install');
      assert.deepEqual(probe(old), expected);

      function switchOwner(from, to) {
        bootstrap(to, 'install', /command collision/);
        bootstrap(to, 'remove', /not this installation/);
        assert.deepEqual(probe(from), expected);
        bootstrap(from, 'remove');
        // A foreign occupant in the gap must survive both operations untouched.
        writeFileSync(path, 'foreign command', { flag: 'wx' });
        bootstrap(to, 'install', /command collision/);
        bootstrap(to, 'remove', /not this installation/);
        assert.equal(readFileSync(path, 'utf8'), 'foreign command');
        unlinkSync(path); // fixture owner withdraws its own sentinel
        bootstrap(to, 'install');
        assert.deepEqual(probe(to), expected);
      }
      switchOwner(old, candidate);
      switchOwner(candidate, old);

      bootstrap(old, 'remove');
      bootstrap(candidate, 'install');
      assert.deepEqual(probe(candidate), expected);
      // Reuse the checkout minted by the released command, not a fresh pool.
      assert.deepEqual(contract(candidate), machine);
      for (const location of old.installed) assert.ok(existsSync(location));
      // Deliberate retirement only after proving rollback and the final switch.
      for (const location of old.installed) rmSync(location, { recursive: true });
      assert.deepEqual(probe(candidate), expected);
    });
  }
});
