import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, realpathSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { inspectTrust, reviewTrust, withPermission } from '../skills/starcrew-setup/scripts/runtime/trust.mjs';

// Pin the pre-rename HEAD so this still exercises Sassy after the rename is committed.
const legacyStore = '06865d0d07601c19db0b75ed9b74231d491086a4:skills/sassy-setup/scripts/runtime/trust-store.mjs';

function filesUnder(dir) {
  return readdirSync(dir, { withFileTypes: true }).flatMap(entry => {
    const path = join(dir, entry.name);
    return entry.isDirectory() ? filesUnder(path) : [path];
  });
}

test('Starcrew trust is independent of Sassy trust for the same config source', async t => {
  const home = realpathSync(mkdtempSync(join(tmpdir(), 'starcrew-trust-domain-')));
  const previousHome = process.env.HOME;
  t.after(() => {
    if (previousHome === undefined) delete process.env.HOME;
    else process.env.HOME = previousHome;
    rmSync(home, { recursive: true, force: true });
    assert.equal(existsSync(home), false);
  });
  process.env.HOME = home;

  const oldModule = join(home, 'sassy-trust-store.mjs');
  writeFileSync(oldModule, execFileSync('git', ['show', legacyStore], {
    cwd: fileURLToPath(new URL('../', import.meta.url)),
    env: { HOME: home, PATH: process.env.PATH, GIT_CONFIG_NOSYSTEM: '1',
      GIT_CONFIG_GLOBAL: '/dev/null', GIT_ALLOW_PROTOCOL: '', GIT_NO_LAZY_FETCH: '1' },
    timeout: 5000,
  }));
  const sassy = await import(pathToFileURL(oldModule).href);
  const starcrew = await import('../skills/starcrew-setup/scripts/runtime/trust-store.mjs');

  const base = join(home, '.sassywares');
  const source = join(base, 'config.yaml');
  const project = join(home, 'project');
  mkdirSync(base, { mode: 0o700 });
  mkdirSync(project, { mode: 0o700 });
  execFileSync('git', ['init', '-q'], {
    cwd: project, timeout: 5000,
    env: { HOME: home, PATH: process.env.PATH, GIT_CONFIG_NOSYSTEM: '1',
      GIT_CONFIG_GLOBAL: '/dev/null', GIT_ALLOW_PROTOCOL: '' },
  });
  writeFileSync(source, 'pr:\n  merge: true\n');
  const options = { start: project };
  const baseline = inspectTrust(options);
  assert.deepEqual(baseline.blocked, []);
  assert.equal(baseline.rows.length, 1);
  const [selection] = baseline.rows;
  assert.equal(selection.source, source);
  assert.equal(selection.project, project);
  assert.equal(selection.allowed, null);
  assert.equal(selection.permission.effect, 'merge');
  const { id, permission } = selection;
  const forbidden = () => assert.fail('must not act or prompt');
  const legacyGrant = {
    permission,
    approvedAt: '2026-01-01T00:00:00.000Z',
    scope: 'inheritors',
    project: null,
  };
  sassy.updateRecord(sassy.readRecord(source), record => {
    record.reviewed.push(project);
    record.grants.push(legacyGrant);
  });
  const legacyRecord = sassy.readRecord(source);
  assert.deepEqual(legacyRecord.grants, [legacyGrant]);
  assert.deepEqual(legacyRecord.reviewed, [project]);
  const legacyPath = join(base, 'trust', `${sassy.digest(source)}.json`);
  const legacyBytes = readFileSync(legacyPath);
  const existingFiles = new Set(filesUnder(home));
  const legacyUnchanged = () => {
    assert.deepEqual(readFileSync(legacyPath), legacyBytes);
    assert.deepEqual(sassy.readRecord(source), legacyRecord);
  };

  const initial = starcrew.readRecord(source);
  assert.deepEqual(initial.grants, [], 'Starcrew must not load Sassy grants for the same config source');
  assert.deepEqual(initial.reviewed, []);
  assert.equal(initial.revision, null);
  assert.equal(initial.source, source);
  assert.notEqual(initial.version, legacyRecord.version, 'Starcrew must use a distinct trust record version');

  assert.equal(initial.version, 2);
  assert.equal(initial.domain, 'starcrew');

  assert.deepEqual(inspectTrust(options), baseline, 'legacy approval cannot authorize Starcrew');
  assert.equal(withPermission(options, id, forbidden).status, 'needs-review');
  let prompts = 0;
  assert.equal(withPermission(options, id, forbidden, prompt => {
    prompts++;
    assert.equal(prompt.mode, 'first-use', 'legacy review cannot suppress Starcrew first-use review');
    assert.equal(prompt.selected, id);
    assert.equal(prompt.rows[0].allowed, null);
    return null;
  }).status, 'needs-review');
  assert.equal(prompts, 1);
  assert.deepEqual(new Set(filesUnder(home)), existingFiles);

  const approved = reviewTrust(options, ({ challenge, rows }) => {
    assert.deepEqual(rows.map(row => row.id), [id]);
    return { challenge, choices: ['project'] };
  });
  assert.equal(approved.reviewed, true);
  assert.deepEqual(approved.rows, [{ ...selection, allowed: 'project' }]);
  const saved = starcrew.readRecord(source);
  const { revision } = saved;
  assert.ok(revision);
  const freshGrant = { ...legacyGrant, approvedAt: saved.grants[0]?.approvedAt, scope: 'project', project };
  assert.deepEqual(saved, { ...initial, revision, reviewed: [project], grants: [freshGrant] });
  legacyUnchanged();

  const newFiles = filesUnder(home).filter(path => !existingFiles.has(path));
  assert.equal(newFiles.length, 1, 'Starcrew must write a separate trust record');
  const [newPath] = newFiles;
  assert.equal(newPath, join(base, 'trust', `v2-${sassy.digest(source)}.json`));
  const savedBytes = readFileSync(newPath);
  const action = () => 'fixture action';
  assert.equal(withPermission(options, id, action, forbidden).result, 'fixture action');
  legacyUnchanged();

  const assertBlocked = reason => {
    const { rows, blocked } = inspectTrust(options);
    assert.deepEqual(rows, []);
    assert.equal(blocked.length, 1);
    assert.deepEqual(blocked[0].path, permission.path);
    assert.match(blocked[0].reason, reason);
    assert.ok(blocked[0].reason.endsWith(newPath));
    assert.throws(() => withPermission(options, id, forbidden, forbidden), /permission unavailable or changed/);
    assert.equal(reviewTrust(options, forbidden).reviewed, false);
    legacyUnchanged();
  };
  const mismatched = fields => {
    const record = { ...saved, ...fields };
    const checksum = starcrew.digest(JSON.stringify(record));
    return Buffer.from(JSON.stringify({ ...record, checksum }) + '\n');
  };
  for (const bytes of [Buffer.from('{not JSON\n'), legacyBytes, mismatched({ version: 1 }),
    mismatched({ domain: 'sassy' }), mismatched({ source: join(project, 'config.yaml') })]) {
    writeFileSync(newPath, bytes);
    const reason = /corrupt or mismatched trust record/;
    assert.throws(() => starcrew.readRecord(source), reason);
    assert.throws(() => starcrew.updateRecord(saved, forbidden), reason);
    assertBlocked(reason);
    assert.deepEqual(readFileSync(newPath), bytes);
  }

  writeFileSync(newPath, savedBytes);
  const lock = `${newPath}.lock`;
  mkdirSync(lock, { mode: 0o700 });
  assert.throws(() => starcrew.readRecord(source), /trust update in progress/);
  assert.throws(() => starcrew.updateRecord(saved, forbidden), { code: 'EEXIST' });
  assertBlocked(/trust update in progress/);
  assert.ok(existsSync(lock));
  assert.deepEqual(readFileSync(newPath), savedBytes);
  rmSync(lock, { recursive: true });
  assert.equal(withPermission(options, id, action, forbidden).result, 'fixture action');
  legacyUnchanged();
});
