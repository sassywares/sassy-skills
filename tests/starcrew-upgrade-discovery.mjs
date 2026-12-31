import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { cpSync, lstatSync, mkdirSync, mkdtempSync, readFileSync, readdirSync,
  realpathSync, renameSync, rmSync, symlinkSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { isAbsolute, join } from 'node:path';
import test from 'node:test';
import { fileURLToPath, pathToFileURL } from 'node:url';

const sdk = process.env.PI_SDK_INDEX;
const candidate = fileURLToPath(new URL('../', import.meta.url));
const release = '2e0dcb22ee7f92947fdfef02a15abd5b21356e6c';
const roles = ['reviewer', 'scout', 'simplifier', 'validator', 'worker'];

// Pi dist/index.d.ts exports loadSkills; dist/core/skills.d.ts defines its
// synchronous options and result. No session, settings, extensions or model.
// Only the explicitly supplied SDK is imported. Skill files remain data.
const discover = `
  const [sdk, ...skillPaths] = process.argv.slice(1);
  const { loadSkills } = await import(sdk);
  const { skills, diagnostics } = loadSkills({
    cwd: process.cwd(), agentDir: process.env.HOME + '/.pi/agent',
    skillPaths, includeDefaults: false,
  });
  process.stdout.write(JSON.stringify({ skills, diagnostics }));
`;

function extract(root, env) {
  const cwd = join(root, 'release');
  mkdirSync(cwd);
  const archive = execFileSync('git', ['archive', '--format=tar', release, 'package.json', 'skills'], {
    cwd: candidate, env, timeout: 10000, maxBuffer: 32 * 1024 * 1024,
  });
  const id = execFileSync('git', ['get-tar-commit-id'], {
    cwd, env, input: archive.subarray(0, 1024), encoding: 'utf8', timeout: 5000,
  });
  assert.equal(id.trim(), release);
  execFileSync('/usr/bin/tar', ['-xf', '-'], { cwd, env, input: archive, timeout: 10000 });
  const manifest = JSON.parse(readFileSync(join(cwd, 'package.json')));
  assert.equal(manifest.name, '@sassywares/skills');
  assert.equal(manifest.version, '0.19.16');
  return cwd;
}

function install(home, layout, source, suite) {
  const pkg = suite === 'sassy' ? 'skills' : 'starcrew';
  const base = layout === 'package' ? join(home, '.local/lib/node_modules/@sassywares', pkg) : join(home, '.agents');
  const skills = join(base, 'skills');
  const original = join(source, 'skills');
  const setup = `${suite}-setup`;
  const roster = readFileSync(join(original, setup, 'assets/roster'), 'utf8').trim().split('\n');
  assert.equal(roster.length, 24);
  assert.deepEqual(roster, readdirSync(original).sort());
  mkdirSync(skills, { recursive: true });
  if (layout === 'package') cpSync(join(source, 'package.json'), join(base, 'package.json'));
  const paths = roster.map(name => {
    const dest = join(skills, name);
    cpSync(join(original, name), dest, { recursive: true, errorOnExist: true, force: false,
      filter(path) {
        const stat = lstatSync(path);
        assert.ok(stat.isDirectory() || stat.isFile(), path);
        return true;
      },
    });
    return dest;
  });
  return { original, skills, setup, roster, paths, installed: layout === 'package' ? [base] : paths };
}

// Check companions relative to the actual SDK result, not a second name lookup.
// Reading bundled role bytes is NOT native registration, resolution or dispatch.
function verify({ skills, diagnostics }, expected) {
  assert.deepEqual(diagnostics, [], 'discovery diagnostics');
  assert.deepEqual(skills.map(s => s.name).sort(), expected.roster, 'exclusive roster');
  for (const { name, filePath, baseDir } of skills) {
    assert.equal(baseDir, join(expected.skills, name), 'wrong skill root');
    assert.equal(filePath, join(baseDir, 'SKILL.md'));
    const original = join(expected.original, name);
    function compare(relative) {
      const path = join(baseDir, relative);
      assert.equal(realpathSync(path), path, `redirected ${relative}`);
      assert.ok(lstatSync(path).isFile());
      assert.ok(readFileSync(path).equals(readFileSync(join(original, relative))), `damaged ${relative}`);
    }
    compare('SKILL.md');
    if (name !== expected.setup) continue;
    const scripts = readdirSync(join(original, 'scripts'), { recursive: true });
    for (const helper of ['detect.sh', 'bootstrap.mjs', 'command.mjs', 'runtime/install.mjs']) {
      assert.ok(scripts.includes(helper), helper);
    }
    for (const script of scripts) {
      const relative = join('scripts', script);
      if (lstatSync(join(original, relative)).isFile()) compare(relative);
    }
    for (const role of roles) compare(`assets/roles/${role}.md`);
  }
}

test('exclusive Pi SDK discovery across a reversible suite switch', {
  skip: sdk ? false : 'UNAVAILABLE: set PI_SDK_INDEX to the absolute installed Pi SDK dist/index.js; no discovery evidence',
}, async t => {
  assert.ok(isAbsolute(sdk) && sdk.endsWith('/dist/index.js'), 'expected absolute Pi SDK dist/index.js');
  const root = realpathSync(mkdtempSync(join(tmpdir(), 'starcrew-discovery-')));
  t.after(() => rmSync(root, { recursive: true, force: true }));
  const isolated = {
    HOME: root, TMPDIR: root, TEMP: root, TMP: root, PATH: process.env.PATH,
    GIT_CONFIG_NOSYSTEM: '1', GIT_CONFIG_GLOBAL: '/dev/null', GIT_ALLOW_PROTOCOL: 'file',
    GIT_OPTIONAL_LOCKS: '0', GIT_NO_REPLACE_OBJECTS: '1', GIT_NO_LAZY_FETCH: '1', GIT_TERMINAL_PROMPT: '0',
  };
  const baseline = extract(root, isolated);
  for (const layout of ['skills', 'package']) await t.test(layout, () => {
    const home = join(root, layout);
    const cwd = join(home, 'project');
    const env = { ...isolated, HOME: home };
    const old = install(home, layout, baseline, 'sassy');
    const defaults = join(home, '.pi/agent/skills');
    const shadow = join(cwd, '.pi/skills/starcrew-setup');
    // Stale user discovery and a same-name project shadow must not participate.
    cpSync(join(old.skills, old.setup), join(defaults, old.setup), { recursive: true });
    mkdirSync(cwd);
    function check(expected, paths = expected.paths) {
      const output = execFileSync(process.execPath, ['--input-type=module', '-e', discover,
        pathToFileURL(sdk).href, ...paths], { cwd, env, timeout: 10000, encoding: 'utf8' });
      verify(JSON.parse(output), expected);
    }
    check(old);
    const next = install(home, layout, candidate, 'starcrew');
    assert.deepEqual(next.roster, old.roster.map(name => name.replace(/^sassy-/, 'starcrew-')));
    const setup = join(next.skills, next.setup);
    cpSync(setup, shadow, { recursive: true });
    check(next); // Both intact; select only the candidate.
    assert.throws(() => check(next, old.paths), /exclusive roster/);
    assert.throws(() => check(next, [...next.paths, shadow]), /discovery diagnostics/);
    assert.throws(() => check(next, next.paths.map(p => p === setup ? shadow : p)), /wrong skill root/);

    // Simulate a stop partway through retiring the old directories, then
    // restart with the candidate selected and finally restore the old suite.
    const parked = join(home, 'parked-setup');
    renameSync(join(old.skills, old.setup), parked);
    check(next);
    renameSync(parked, join(old.skills, old.setup));
    check(old);

    for (const path of old.installed) rmSync(path, { recursive: true });
    const entry = join(setup, 'SKILL.md');
    const body = readFileSync(entry);
    writeFileSync(entry, Buffer.concat([body, Buffer.from('\nchanged body\n')]));
    assert.throws(() => check(next), /damaged SKILL\.md/);
    writeFileSync(entry, body);
    const helper = join(setup, 'scripts/command.mjs');
    const bytes = readFileSync(helper);
    writeFileSync(helper, 'damaged');
    assert.throws(() => check(next), /damaged scripts\/command.mjs/);
    writeFileSync(helper, bytes);
    const role = join(setup, 'assets/roles/scout.md');
    rmSync(role);
    symlinkSync(join(shadow, 'assets/roles/scout.md'), role);
    assert.throws(() => check(next), /redirected assets\/roles\/scout.md/);
    rmSync(role);
    cpSync(join(next.original, next.setup, 'assets/roles/scout.md'), role);
    check(next); // New only, with both default discovery traps still present.
  });
});
