import assert from 'node:assert/strict';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { test } from 'node:test';
import { preview, readChoice } from './fixtures/guarded-role-models/preferences.mjs';

const pin = (model = 'fixture/model-a') => ({ kind: 'pin', model });
const follow = { kind: 'follow' };
const clear = { kind: 'clear' };

function fixture(t) {
  const dir = mkdtempSync(join(tmpdir(), 'sassy-model-write-'));
  const file = join(dir, 'fixture.sqlite');
  const db = new DatabaseSync(file);
  const second = new DatabaseSync(file);
  t.after(() => { second.close(); db.close(); rmSync(dir, { recursive: true }); });
  db.exec('CREATE TABLE prefs (scope TEXT PRIMARY KEY, bytes TEXT NOT NULL) STRICT');
  const put = (cx, scope, before, after) => (before === null
    ? cx.prepare('INSERT INTO prefs VALUES (?, ?) ON CONFLICT(scope) DO NOTHING').run(scope, after)
    : cx.prepare('UPDATE prefs SET bytes = ? WHERE scope = ? AND bytes = ?').run(after, scope, before)).changes === 1;
  const state = { scope: 'private profile / project A', source: 'effective unpinned role / trusted', blocked: null, available: true, attempts: 0 };
  const host = {
    privateScope: () => state.scope,
    resolve: (scope, role) => state.blocked === role ? undefined : `${scope}: ${role}: ${state.source}`,
    available: (model) => state.available && ['fixture/model-a', 'fixture/model-b'].includes(model),
    read: (scope) => db.prepare('SELECT bytes FROM prefs WHERE scope = ?').get(scope)?.bytes ?? null,
    compareAndSet: (...args) => { state.attempts++; return put(db, ...args); },
  };
  const prepare = (changes) => preview(host, changes);
  async function save(changes) {
    const candidate = await prepare(changes);
    assert.equal((await candidate.apply(candidate.shown)).status, 'saved');
    return host.read(state.scope);
  }
  return { host, prepare, save, state, compete: (...args) => put(second, ...args) };
}

test('pin, follow, and clear update only the selected choices; clear retains a revision', async (t) => {
  const { prepare, save, state } = fixture(t);
  const first = await save({ reviewer: pin(), worker: pin('fixture/model-b') });
  assert.deepEqual(readChoice(first, 'reviewer'), pin());
  assert.deepEqual(readChoice(first, 'worker'), pin('fixture/model-b'));
  const second = await save({ reviewer: follow });
  assert.deepEqual(readChoice(second, 'reviewer'), follow);
  const third = await save({ reviewer: clear });
  assert.equal(readChoice(third, 'reviewer'), undefined);
  assert.deepEqual(readChoice(third, 'worker'), pin('fixture/model-b'));
  assert.deepEqual(JSON.parse(third), { revision: 3, choices: { worker: pin('fixture/model-b'), reviewer: clear } });
  const repeat = await prepare({ reviewer: clear });
  assert.equal((await repeat.apply(repeat.shown)).status, 'no-change');
  assert.equal(state.attempts, 3);
});

test('discarded, copied or already consumed approvals do not write', async (t) => {
  const { prepare, host, state } = fixture(t);
  const declined = await prepare({ reviewer: pin() });
  assert.equal((await declined.apply(undefined)).status, 'not-approved');
  assert.equal((await declined.apply(declined.shown)).status, 'closed');
  const copied = await prepare({ reviewer: pin() });
  assert.equal((await copied.apply({ ...copied.shown })).status, 'not-approved');
  assert.equal(host.read(state.scope), null);
  assert.equal(state.attempts, 0);
});

test('all roles preflight as one request and cannot silently shrink', async (t) => {
  const { prepare, host, state } = fixture(t);
  const all = { scout: follow, worker: follow, reviewer: follow, simplifier: follow, validator: follow };
  state.blocked = 'validator';
  await assert.rejects(prepare(all), /validator/);
  state.blocked = null;
  const agreed = await prepare(all);
  state.blocked = 'validator';
  assert.deepEqual(await agreed.apply(agreed.shown), { status: 'blocked', reason: 'Unverified target: validator', role: 'validator' });
  assert.equal(host.read(state.scope), null);
  assert.equal(state.attempts, 0);
  state.blocked = null;
  const renewed = await prepare(all);
  assert.equal((await renewed.apply(renewed.shown)).status, 'saved');
  assert.deepEqual(JSON.parse(host.read(state.scope)), { revision: 1, choices: all });
  assert.equal(state.attempts, 1);
});

test('re-resolves identity, private scope and same-session availability before applying', async (t) => {
  const { prepare, state } = fixture(t);
  const changedRole = await prepare({ reviewer: pin() });
  state.source = 'different source';
  assert.equal((await changedRole.apply(changedRole.shown)).status, 'stale');
  const changedModel = await prepare({ reviewer: pin() });
  state.available = false;
  assert.deepEqual(await changedModel.apply(changedModel.shown), { status: 'blocked', reason: 'Unverified model: reviewer', role: 'reviewer' });
  await assert.rejects(prepare({ reviewer: pin() }), /Unverified model/);
  const changedScope = await prepare({ reviewer: follow });
  state.scope = 'private profile / project B';
  assert.equal((await changedScope.apply(changedScope.shown)).status, 'stale');
  state.scope = undefined;
  await assert.rejects(prepare({ reviewer: follow }), /private scope/);
  assert.equal(state.attempts, 0);
});

test('private project keys coexist; a newer choice returning to the old value still invalidates preview', async (t) => {
  const { prepare, save, host, state } = fixture(t);
  const alpha = state.scope;
  await save({ reviewer: pin() });
  const stale = await prepare({ reviewer: follow });
  await save({ reviewer: clear });
  const restored = await save({ reviewer: pin() });
  assert.equal((await stale.apply(stale.shown)).status, 'stale');
  state.scope = 'private profile / project B';
  const bravo = await save({ reviewer: follow });
  assert.deepEqual(readChoice(bravo, 'reviewer'), follow);
  assert.equal(host.read(alpha), restored);
});

for (const existing of [false, true]) {
  test(`a competing SQLite connection wins at compare-and-set (${existing ? 'update' : 'first write'})`, async (t) => {
    const { prepare, save, host, state, compete } = fixture(t);
    if (existing) await save({ scout: pin() });
    const candidate = await prepare({ reviewer: follow });
    const opponent = await prepare({ worker: follow });
    const apply = host.compareAndSet;
    host.compareAndSet = (scope, before, after) => {
      assert.equal(compete(scope, opponent.shown.before, opponent.shown.after), true);
      return apply(scope, before, after);
    };
    assert.equal((await candidate.apply(candidate.shown)).status, 'stale');
    assert.equal(host.read(state.scope), opponent.shown.after);
    assert.equal(readChoice(host.read(state.scope), 'reviewer'), undefined);
  });
}

test('a lost commit response is unverified, is not retried and does not undo the commit', async (t) => {
  const { prepare, host, state } = fixture(t);
  const candidate = await prepare({ reviewer: follow });
  const apply = host.compareAndSet;
  host.compareAndSet = (...args) => { apply(...args); throw new Error('lost response'); };
  assert.equal((await candidate.apply(candidate.shown)).status, 'unverified');
  assert.equal((await candidate.apply(candidate.shown)).status, 'closed');
  assert.equal(state.attempts, 1);
  assert.equal(host.read(state.scope), candidate.shown.after);
});

test('invalid stored bytes or request fail closed without repair or fallback', async (t) => {
  const { prepare, host, state, compete } = fixture(t);
  await assert.rejects(prepare({ reviewer: { kind: 'follow', model: 'fixture/model-a' } }), /Invalid preference/);
  await assert.rejects(prepare({ substitute: pin() }), /canonical roles/);
  assert.equal(compete(state.scope, null, '{"revision":0,"choices":{"reviewer":{"kind":"follow"}}}'), true);
  const invalid = host.read(state.scope);
  await assert.rejects(prepare({ reviewer: clear }), /stored preferences/);
  assert.equal(host.read(state.scope), invalid);
  assert.equal(state.attempts, 0);
});

test('mixed no-op and change are saved as one revision', async (t) => {
  const { save, state } = fixture(t);
  await save({ reviewer: pin() });
  const result = await save({ reviewer: pin(), validator: follow });
  assert.deepEqual(JSON.parse(result), { revision: 2, choices: { reviewer: pin(), validator: follow } });
  assert.equal(state.attempts, 2);
});

test('non-JSON and non-canonical stored records are not repaired', async (t) => {
  const { prepare, host, state, compete } = fixture(t);
  for (const invalid of ['!', '{"revision":1,"choices":{"reviewer":{"kind":"follow"}},"extra":1}',
    '{"revision":1,"choices": {"reviewer":{"kind":"follow"}}}']) {
    assert.equal(compete(state.scope, host.read(state.scope), invalid), true);
    await assert.rejects(prepare({ reviewer: clear }));
    assert.equal(host.read(state.scope), invalid);
  }
  assert.equal(state.attempts, 0);
});
