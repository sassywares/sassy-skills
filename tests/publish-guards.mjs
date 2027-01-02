// Offline: run the workflow's actual Node blocks with no executable search
// path, fake Git responses and in-memory registry, npm and timer substitutes.
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';

const yaml = readFileSync(new URL('../.github/workflows/publish.yml', import.meta.url), 'utf8');
const blocks = [...yaml.matchAll(/^          node --input-type=module <<'NODE'\n([\s\S]*?)^          NODE$/gm)]
  .map(match => match[1].replace(/^          /gm, ''));
assert.equal(blocks.length, 2);
const [guard, publish] = blocks;
const name = '@sassywares/starcrew';
const head = 'a'.repeat(40);
const anchor = '2e0dcb22ee7f92947fdfef02a15abd5b21356e6c';

// Installed before either block executes; ESM named imports reflect the mocks.
function mocks(cp, timers, sync, write, fixture) {
  const log = event => write(1, `${event}\n`);
  const { head, tag, anchor, tags, refs, responses } = fixture;
  cp.execFileSync = (cmd, args) => {
    if (cmd !== 'git') throw Error('Unexpected executable');
    if (args.join(' ') === 'tag --list v*') return tags.join('\n');
    if (args.join(' ') === 'rev-parse --is-shallow-repository') return String(!!fixture.shallow);
    if (args[0] === 'merge-base' && args[1] === '--is-ancestor' && args[3] === head) {
      if (args[2] === fixture.diverged) throw Error('Not an ancestor');
      return '';
    }
    if (args[0] === 'rev-parse' && args[1] === '--verify' && args[2].endsWith('^{commit}')) {
      const ref = args[2].split('^')[0];
      const sha = { HEAD: head, 'refs/remotes/origin/main': head, [`refs/tags/${tag}`]: head,
        'refs/tags/v0.19.16': anchor, ...refs }[ref];
      if (sha) return sha;
    }
    throw Error(`Unexpected git ${args}`);
  };
  cp.execSync = (cmd, options) => {
    if (cmd === 'git rev-parse HEAD') return head;
    if (cmd !== 'npm publish' || options.env.NPM_CONFIG_FETCH_RETRIES !== '0') throw Error('Unexpected command');
    log('publish');
    if (fixture.uncertain) throw Error('Uncertain publish');
  };
  timers.setTimeout = async ms => {
    if (ms !== 30000) throw Error('Unexpected delay');
    log('wait');
  };
  sync();
  globalThis.fetch = async (url, options) => {
    if (url !== 'https://registry.npmjs.org/@sassywares%2Fstarcrew' || options.redirect !== 'error' || !options.signal) {
      throw Error('Unexpected request');
    }
    log('read');
    const next = responses.shift();
    if (next === 'timeout') throw new DOMException('timed out', 'TimeoutError');
    if (!next) throw Error('Unexpected extra read');
    return new Response(JSON.stringify(next[1]), { status: next[0] });
  };
}

function run(block, options = {}, error) {
  const { version = '0.20.0', tag = `v${version}`, prior = ['v0.19.16'], env } = options;
  const fixture = { head, tag, anchor, tags: [...prior, tag], ...options };
  const dir = mkdtempSync(join(tmpdir(), 'publish-guards-'));
  try {
    writeFileSync(join(dir, 'package.json'), JSON.stringify({ name, version }));
    const result = spawnSync(process.execPath, ['--input-type=module'], {
      cwd: dir, encoding: 'utf8', timeout: 5000,
      env: { HOME: dir, TMPDIR: dir, TMP: dir, TEMP: dir, PATH: dir, GIT_ALLOW_PROTOCOL: 'file',
        GITHUB_REPOSITORY: 'sassywares/starcrew', GITHUB_SHA: head, GITHUB_REF_NAME: tag,
        GITHUB_REF: `refs/tags/${tag}`, GITHUB_RUN_ATTEMPT: '1', ...env },
      input: `import cp from 'node:child_process'; import timers from 'node:timers/promises';
        import { syncBuiltinESMExports } from 'node:module'; import { writeSync } from 'node:fs';
        (${mocks})(cp, timers, syncBuiltinESMExports, writeSync, ${JSON.stringify(fixture)});\n${block}`,
    });
    assert.ifError(result.error);
    assert.equal(result.status, error ? 1 : 0, result.stderr || result.stdout);
    if (error) assert.match(result.stderr, error);
    return result.stdout.trim().split('\n').filter(Boolean);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

test('only protected tag job with full history and a single publication path', () => {
  assert.match(yaml, /on:\n  push:\n    tags:\n      - "v\*"/);
  assert.match(yaml, /jobs:\n  publish:\n(?:    #.*\n)*    environment: starcrew-publish\n/);
  assert.match(yaml, /persist-credentials: false\n          fetch-depth: 0\n          fetch-tags: true/);
  assert.match(yaml, /if: github.run_attempt == '1'\n        run: npm install -g npm@latest/);
  assert.equal(yaml.match(/npm publish/g).length, 1);
  assert.ok(yaml.indexOf(guard.trim().split('\n')[0]) < yaml.indexOf('npm publish'));
});

test('repository, package version, event, origin/main and local tag must agree', () => {
  run(guard);
  run(guard, { env: { GITHUB_REPOSITORY: 'sassywares/sassy-skills' } }, /Unexpected repository/);
  run(guard, { tag: 'v0.20.1' }, /Unexpected repository/);
  run(guard, { env: { GITHUB_SHA: anchor } }, /must agree/);
  for (const ref of ['refs/remotes/origin/main', 'refs/tags/v0.20.0']) {
    run(guard, { refs: { [ref]: anchor } }, /must agree/);
  }
});

test('missing, shallow, malformed, rewritten or diverged history fails closed', () => {
  for (const options of [{ prior: [] }, { tags: ['v0.19.16'] }, { shallow: true }, { refs: { 'refs/tags/v0.19.16': head } }]) {
    run(guard, options, /unverified release history/);
  }
  run(guard, { diverged: 'refs/tags/v0.19.16' }, /Not an ancestor/);
  run(guard, { prior: ['v0.19.16', 'vbad'] }, /Invalid release tag/);
  run(guard, { version: '0.20.0-rc.01' }, /Invalid release tag/);
});

test('reject build metadata on an otherwise newer candidate before contacting npm', () => {
  assert.ok(yaml.indexOf("node --input-type=module <<'NODE'") < yaml.indexOf('npm install'));
  assert.deepEqual(run(guard, { version: '0.20.0+build' }, /Cannot publish a version with build metadata/), []);
});

test('strictly newer than every retained release by SemVer, not tag order', () => {
  for (const [version, old, newer] of [
    ['0.20.10', '0.20.9', true], ['0.20.9', '0.20.10', false], ['0.19.15', '0.18.1', false],
    ['1.0.0-rc.10', '1.0.0-rc.9', true], ['1.0.0-rc.2', '1.0.0-rc.10', false],
    ['1.0.0', '1.0.0-rc', true], ['1.0.0-rc', '1.0.0', false], ['1.0.0', '1.0.0+build', false],
    ['1.0.1', '1.0.0+build', true],
  ]) run(guard, { version, prior: [`v${old}`, 'v0.19.16'] }, newer ? undefined : /must be newer/);
});

const version = '0.20.0';
const absent = [404, { error: 'Not found' }];
const entry = gitHead => [200, { name, versions: { [version]: { name, version, gitHead } } }];
const match = entry(head);
const mismatch = entry(anchor);
const verified = `Verified ${name}@${version} at ${head}`;
const rerun = { GITHUB_RUN_ATTEMPT: '2' };

test('preflight is one read: unknown responses and wrong gitHead block; matching identity skips publish', () => {
  for (const response of [[503, {}], [404, {}], [200, { name, versions: {} }], [200, { name: 'other', versions: {} }]]) {
    assert.deepEqual(run(publish, { responses: [response] }, /Unknown registry response/), ['read']);
  }
  assert.deepEqual(run(publish, { responses: ['timeout'] }, /TimeoutError/), ['read']);
  assert.deepEqual(run(publish, { responses: [mismatch] }, /does not match tag commit/), ['read']);
  assert.deepEqual(run(publish, { responses: [match] }), ['read', verified]);
});

test('uncertain publish stops and reruns can only reconcile, never republish', () => {
  assert.deepEqual(run(publish, { responses: [absent], uncertain: true }, /Uncertain publish/), ['read', 'publish']);
  assert.deepEqual(run(publish, { responses: [absent], env: rerun }, /Read-only reconciliation/), ['read']);
  assert.deepEqual(run(publish, { responses: [match], env: rerun }), ['read', verified]);
  assert.deepEqual(run(publish, { responses: [mismatch], env: rerun }, /does not match tag commit/), ['read']);
});

test('post-publish lag and transient errors retry reads only, within the bound', () => {
  const older = [200, { name, versions: { '0.19.0': { name, version: '0.19.0' } } }];
  assert.deepEqual(run(publish, { responses: [older, absent, [503, {}], 'timeout', match] }),
    ['read', 'publish', 'read', 'wait', 'read', 'wait', 'read', 'wait', 'read', verified]);
  const events = run(publish, { responses: [absent, ...Array(20).fill([429, {}])] }, /never appeared/);
  assert.equal(events.filter(event => event === 'publish').length, 1);
  assert.equal(events.filter(event => event === 'read').length, 21);
  assert.equal(events.filter(event => event === 'wait').length, 19);
});

test('post-publish mismatch and permanent errors fail immediately', () => {
  for (const [response, error] of [[mismatch, /does not match tag commit/], [[403, {}], /Unknown registry response/]]) {
    assert.deepEqual(run(publish, { responses: [absent, response, match] }, error), ['read', 'publish', 'read']);
  }
});
