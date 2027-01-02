import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import {
  chmodSync, cpSync, existsSync, linkSync, mkdirSync, mkdtempSync, readFileSync, realpathSync, renameSync,
  rmSync, symlinkSync, writeFileSync,
} from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { compareUpgrade, releaseDigest } from '../skills/starcrew-setup/scripts/runtime/upgrade-proof.mjs';

const hash = bytes => createHash('sha256').update(bytes).digest('hex');
const header = name => `---\nname: ${name}\ndescription: Example\n---\n`;

// Fake independent records, not a simulation of installer authentication.
function fixture(t, { old = false, packaged = false, prepare } = {}) {
  const tmp = mkdtempSync(join(realpathSync(tmpdir()), 'proof-'));
  t.after(() => rmSync(tmp, { recursive: true }));
  const root = join(tmp, 'authenticated');
  const candidate = join(tmp, 'installed');
  const prefix = old ? 'sassy' : 'starcrew';
  const repo = old ? 'sassywares/sassy-skills' : 'sassywares/starcrew';
  const pkg = old ? '@sassywares/skills' : '@sassywares/starcrew';
  const source = packaged ? pkg : repo;
  const revision = packaged ? '0.19.16' : 'a'.repeat(40);
  const skills = packaged ? join(root, 'skills') : root;
  const setup = `${prefix}-setup`;
  const roster = [`${prefix}-plan`, setup];
  for (const name of roster) {
    mkdirSync(join(skills, name, 'assets'), { recursive: true });
    writeFileSync(join(skills, name, 'SKILL.md'), header(name));
  }
  writeFileSync(join(skills, setup, 'assets/roster'), `${roster.join('\n')}\n`);
  writeFileSync(join(skills, setup, '.helper'), Buffer.from([0, 255]));
  chmodSync(join(skills, setup, '.helper'), 0o700);
  if (packaged) {
    writeFileSync(join(root, 'package.json'), JSON.stringify({ name: pkg, version: revision,
      repository: { url: `git+https://github.com/${repo}.git` }, pi: { skills: ['./skills'] } }));
    writeFileSync(join(root, 'LICENSE'), 'fixture');
  }
  prepare?.(root, skills);
  const release = { source, revision, root, sha256: releaseDigest(root) };
  cpSync(root, candidate, { recursive: true });
  const paths = packaged ? [candidate] : roster.map(name => join(candidate, name));
  const expected = { source, revision, paths };
  const receipt = { ...structuredClone(expected), receiptSha256: hash('installer') };
  const compare = () => compareUpgrade(expected, () => release, () => receipt);
  return { root, candidate, expected, receipt, release, compare, tmp, helper: join(candidate, setup, '.helper') };
}

for (const old of [true, false]) {
  for (const packaged of [true, false]) {
    test(`exact ${old ? 'previous' : 'new'} ${packaged ? 'package' : 'skill roots'} match`, t => {
      const f = fixture(t, { old, packaged });
      const custom = join(f.candidate, 'sassy-custom');
      if (!packaged) mkdirSync(custom);
      const before = releaseDigest(f.candidate);
      const result = f.compare();
      assert.equal(result.releaseSha256, f.release.sha256);
      assert.deepEqual(result.trees.map(tree => tree.path), f.expected.paths);
      assert.equal(result.roster.length, 2);
      const { manifest, sha256 } = result.trees.at(-1);
      assert.equal(sha256, hash(JSON.stringify(manifest)));
      assert.deepEqual(manifest.find(([name]) => name.endsWith('.helper')).slice(1),
        ['file', 0o700, hash(Buffer.from([0, 255]))]);
      assert.equal(releaseDigest(f.candidate), before);
      assert.equal(existsSync(custom), !packaged);
    });
  }
}

test('current shipped roster and skill headers are supported', t => {
  const { compare } = fixture(t, { prepare(_, root) {
    const roster = readFileSync(new URL('../skills/starcrew-setup/assets/roster', import.meta.url), 'utf8');
    writeFileSync(join(root, 'starcrew-setup/assets/roster'), roster);
    for (const name of roster.trim().split('\n')) {
      mkdirSync(join(root, name), { recursive: true });
      cpSync(new URL(`../skills/${name}/SKILL.md`, import.meta.url), join(root, name, 'SKILL.md'));
    }
  }, packaged: true });
  assert.ok(compare().roster.includes('starcrew-setup'));
});

test('neither a digest, a floating reference nor a matching prefix establishes ownership', t => {
  const { expected, release, receipt, candidate, compare } = fixture(t);
  assert.throws(() => compareUpgrade(expected, () => release));
  assert.throws(() => compareUpgrade(expected, () => null, () => receipt));
  assert.throws(() => compareUpgrade(expected, () => release, () => expected));
  for (const change of [{ source: 'someone/starcrew' }, { revision: 'main' }, { revision: 'b'.repeat(40) }]) {
    assert.throws(() => compareUpgrade(expected, () => ({ ...release, ...change }), () => receipt));
    assert.throws(() => compareUpgrade(expected, () => release, () => ({ ...receipt, ...change })));
    if (change.revision?.length !== 40) {
      assert.throws(() => compareUpgrade({ ...expected, ...change }, () => ({ ...release, ...change }),
        () => ({ ...receipt, ...change })));
    }
  }
  for (const paths of [expected.paths.slice(1), [join(candidate, 'starcrew-custom'), expected.paths[1]],
    [expected.paths[0], expected.paths[0]], [expected.paths[0], join(candidate, 'sassy-setup')]]) {
    assert.throws(() => compareUpgrade(expected, () => release, () => ({ ...receipt, paths })));
    assert.throws(() => compareUpgrade({ ...expected, paths }, () => release, () => ({ ...receipt, paths })));
  }
  release.root = candidate;
  assert.throws(compare, /aliased/);
});

for (const [label, mutate] of Object.entries({
  'hidden bytes': f => writeFileSync(f.helper, Buffer.from([1, 255])),
  'extra hidden directory': f => mkdirSync(join(f.expected.paths[0], '.extra')),
  'missing entry': f => rmSync(f.helper),
  'file mode': f => chmodSync(f.helper, 0o644),
  'directory mode': f => chmodSync(f.expected.paths[0], 0o711),
  'stale symlink': f => symlinkSync('missing', join(f.expected.paths[1], '.stale')),
  'linked file': f => linkSync(f.helper, join(f.tmp, 'copy')),
  'linked ancestor': f => { renameSync(f.candidate, `${f.candidate}-real`); symlinkSync(`${f.candidate}-real`, f.candidate); },
  'matching change to reference and installation': f => {
    writeFileSync(f.helper, 'edited');
    writeFileSync(join(f.root, 'starcrew-setup/.helper'), 'edited');
  },
})) {
  test(`refuses ${label}`, t => {
    const f = fixture(t);
    mutate(f);
    assert.throws(f.compare, /Unverified/);
  });
}

test('package scope includes non-skill files and rejects incorrect package metadata', t => {
  const f = fixture(t, { packaged: true });
  for (const paths of [new Array(1), [`${f.candidate}/.`], [`${f.candidate}/../installed`]]) {
    assert.throws(() => compareUpgrade({ ...f.expected, paths }, () => f.release, () => ({ ...f.receipt, paths })));
  }
  writeFileSync(join(f.candidate, 'LICENSE'), 'changed');
  assert.throws(f.compare, /differs/);
  for (const fields of [{ name: '@sassywares/skills' }, { version: '1.0.0' }, { pi: {} }, { repository: {} }]) {
    const invalid = fixture(t, { packaged: true, prepare(root) {
      const path = join(root, 'package.json');
      writeFileSync(path, JSON.stringify({ ...JSON.parse(readFileSync(path)), ...fields }));
    } });
    assert.throws(invalid.compare, /package metadata/);
  }
});

test('matching packages cannot hide duplicate keys or use non-JSON syntax', t => {
  for (const entry of ['"name":"other",', '"na\\u006de":"other",', '"version":"0.0.0",',
    '"repository":{"url":"other"},', '"pi":{"skills":[]},', '"extra":{"a":1,"a":2},',
    'unquoted:1,']) {
    const f = fixture(t, { packaged: true, prepare(root) {
      const path = join(root, 'package.json');
      writeFileSync(path, readFileSync(path, 'utf8').replace('{', `{${entry}`));
    } });
    assert.throws(f.compare, /package metadata/, entry);
  }
});

test('matching skill descriptions must decode to nonempty YAML strings', t => {
  const withDescription = value => fixture(t, { prepare(root) {
    writeFileSync(join(root, 'starcrew-plan/SKILL.md'), header('starcrew-plan').replace('Example', value));
  } });
  assert.ok(withDescription('>-\n  First line:\n  second line').compare().roster.includes('starcrew-plan'));
  for (const invalid of ['# comment', 'null', '[]', '{}', 'false', '123', '"  "', '>-\n  ',
    '"unterminated', 'one\n"description": two']) {
    assert.throws(withDescription(invalid).compare, /skill metadata/, invalid);
  }
});

test('even identical bytes must have an exact roster and matching, unambiguous headers', t => {
  for (const prepare of [
    root => mkdirSync(join(root, 'starcrew-extra')),
    root => writeFileSync(join(root, 'starcrew-setup/assets/roster'), 'starcrew-setup\n'),
    root => writeFileSync(join(root, 'starcrew-plan/SKILL.md'), header('sassy-plan')),
    root => writeFileSync(join(root, 'starcrew-plan/SKILL.md'), header('starcrew-plan\nname: starcrew-plan')),
  ]) assert.throws(fixture(t, { prepare }).compare, /roster|metadata/);
});

test('rechecks live evidence and identities, including same-byte replacements', t => {
  for (const move of [
    f => { f.receipt.receiptSha256 = hash('other'); },
    f => { f.release.revision = 'b'.repeat(40); },
    f => { f.expected.paths.pop(); },
    f => { renameSync(f.helper, `${f.helper}-was`); cpSync(`${f.helper}-was`, f.helper); rmSync(`${f.helper}-was`); },
    f => { writeFileSync(join(f.root, 'starcrew-plan/SKILL.md'), 'moved'); },
  ]) {
    const f = fixture(t);
    let calls = 0;
    assert.throws(() => compareUpgrade(f.expected, () => {
      if (++calls === 2) move(f);
      return f.release;
    }, () => f.receipt), /changed/);
    assert.equal(calls, 2);
  }
});
