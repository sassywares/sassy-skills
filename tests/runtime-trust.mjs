import assert from 'node:assert/strict';
import { execFileSync, spawn, spawnSync } from 'node:child_process';
import { once } from 'node:events';
import {
  appendFileSync, chmodSync, cpSync, existsSync, linkSync, mkdirSync, mkdtempSync, readFileSync,
  readdirSync, realpathSync, renameSync, rmSync, statSync, symlinkSync, writeFileSync,
} from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { test } from 'node:test';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { createHash } from 'node:crypto';
import { hostReview } from '../skills/starcrew-setup/scripts/runtime/permission-ui.mjs';
import { reviewAction, selectActions, useAction } from '../skills/starcrew-setup/scripts/runtime/actions.mjs';
import { inspectTrust, reviewTrust, withPermission } from '../skills/starcrew-setup/scripts/runtime/trust.mjs';

const runtime = new URL('../skills/starcrew-setup/scripts/runtime/trust.mjs', import.meta.url);
const detect = fileURLToPath(new URL('../detect.sh', runtime));
const hash = text => createHash('sha256').update(text).digest('hex');
const write = (path, text, mode = 0o600) => {
  mkdirSync(dirname(path), { recursive: true });
  writeFileSync(path, text, { mode });
  return path;
};
const config = (root, text) => write(join(root, '.sassywares/config.yaml'), text);
const extension = (root, name, text) => write(join(root, '.agents/skills', name, 'SKILL.md'), text);
const choose = (...choices) => ({ challenge }) => ({ challenge, choices });
const forbidden = () => assert.fail('unexpected action or prompt');
const rows = options => inspectTrust(options).rows;
const select = (options, effect) => rows(options).find(row => row.permission.effect === effect).id;
const mode = path => statSync(path).mode & 0o777;

function fixture(t) {
  const root = realpathSync(mkdtempSync(join(tmpdir(), 'runtime-trust-')));
  const home = join(root, 'home');
  const old = process.env.HOME;
  t.after(() => {
    if (old === undefined) delete process.env.HOME;
    else process.env.HOME = old;
    rmSync(root, { recursive: true, force: true });
    assert.equal(existsSync(root), false);
  });
  mkdirSync(home, { mode: 0o700 });
  process.env.HOME = home;
  const git = (...args) => execFileSync('git', args, {
    cwd: root, timeout: 5000, env: { HOME: home, PATH: process.env.PATH, TMPDIR: root,
      GIT_CONFIG_NOSYSTEM: '1', GIT_CONFIG_GLOBAL: '/dev/null', GIT_ALLOW_PROTOCOL: 'file' },
  });
  const start = join(root, 'projects/a');
  const sibling = join(root, 'projects/b');
  const remote = join(root, 'remote.git');
  git('init', '-q', '--bare', remote);
  for (const repo of [start, sibling]) {
    git('init', '-q', repo);
    git('-C', repo, 'remote', 'add', 'origin', remote);
  }
  const trust = join(home, '.sassywares/trust');
  const record = source => join(trust, `v2-${hash(source)}.json`);
  return { root, start, sibling, home, trust, record, options: { start }, remote, git };
}


function install(home) {
  const setup = join(home, '.agents/skills/starcrew-setup');
  cpSync(dirname(dirname(detect)), setup, { recursive: true });
  const scripts = join(setup, 'scripts');
  const cli = execFileSync(process.execPath, [join(scripts, 'bootstrap.mjs'), 'install', 'fixture-tool'],
    { timeout: 5000, encoding: 'utf8' }).trim();
  return { cli, scripts };
}

test('verified review: record loss after rename never reports completion or permits a first-use action', async t => {
  const { home, options, start } = fixture(t);
  config(start, 'pr: {merge: true}');
  const { cli, scripts } = install(home);
  // Fault only the disposable installation. Drop its own file between
  // publication and readback, including a review with no persistent grant.
  const store = join(scripts, 'runtime/trust-store.mjs');
  const publish = 'renameSync(temporary, path);';
  const src = readFileSync(store, 'utf8');
  assert.equal(src.split(publish).length, 2);
  write(store, src.replace(publish, publish + ` if (source === ${JSON.stringify(join(start, '.sassywares/config.yaml'))}) unlinkSync(path);`));
  const copy = await import(pathToFileURL(join(scripts, 'runtime/trust.mjs')));
  const id = select(options, 'merge');
  for (const choice of ['project', 'deny']) {
    assert.throws(() => copy.reviewTrust(options, choose(choice)), /verify|changed/);
  }
  for (const choice of ['project', 'once']) {
    assert.throws(() => copy.withPermission(options, id, forbidden, choose(choice)), /verify|changed/);
  }
  const failed = tty([cli, '--root', start, 'config', 'trust-review'], '21', 1).stderr;
  assert.match(failed, /could not verify/i);
  assert.match(failed, /Nothing ran[\s\S]*review again/i);
  assert.doesNotMatch(failed, /Review complete|saved and verified|challenge/i);
  assert.equal(rows(options)[0].allowed, null);

  // Other sources commit independently: one surviving grant is not proof
  // of a complete review. Even first-use of that grant must stop this time.
  config(home, 'pr: {delete_branch: true}');
  const actions = await import(pathToFileURL(join(scripts, 'runtime/actions.mjs')));
  const [remove] = actions.selectActions(options, { kind: 'delete' });
  assert.throws(() => actions.useAction(options, remove, forbidden, choose('project', 'project')), /verify|changed/);
  assert.deepEqual(rows(options).map(r => r.allowed), [null, 'project']);
  const [merge] = actions.selectActions(options, { kind: 'merge' });
  const result = actions.reviewAction(options, merge, choose('project', 'keep'));
  assert.equal(result.status, 'withheld');
  assert.match(result.reason, /some may be saved/);
});

test('verified review: only the reviewing terminal gets receipts, redirected stdout stays JSON', t => {
  const { home, start } = fixture(t);
  const source = config(start, 'pr: {merge: true}');
  const { cli } = install(home);
  const args = [cli, '--root', start, 'config', 'trust-review'];
  const expected = [
    `Project: "${start}"`,
    `  Settings source: "${source}"`,
    '    Skipped: Merge pull requests',
    '',
    '0 allowed · 1 not allowed · 0 blocked',
  ];
  const split = tty(args, '11', 0, 'split');
  assert.equal(split.stdout, '');
  assert.deepEqual(receiptLines(split.stderr), expected);
  const cancelled = tty(args, 'Q', 1, 'split');
  assert.equal(cancelled.stdout, '');
  assert.match(cancelled.stderr, /No review saved\. Nothing ran\./);
  assert.doesNotMatch(cancelled.stderr, /saved and verified|Settings source:|Skipped:/);
  const redirected = tty(args, '11', 0, 'pipe');
  const data = JSON.parse(redirected.stdout);
  assert.deepEqual(Object.keys(data).sort(), ['blocked', 'identity', 'reviewed', 'rows']);
  assert.equal(data.reviewed, true);
  assert.equal(data.rows[0].allowed, null);
  assert.deepEqual(receiptLines(redirected.stderr), expected);
});

test('verified review: registered CLI saves three linked permissions despite original-only cleanup', t => {
  const { home, start, root, git } = fixture(t);
  const linked = join(root, 'worktrees/topic');
  // A parent Git process must not redirect either fixture write.
  const previous = process.env.GIT_DIR;
  process.env.GIT_DIR = join(root, 'not-a-repository');
  try {
    git('-C', start, '-c', 'user.name=Test', '-c', 'user.email=test@example.invalid', 'commit', '-qm', 'fixture', '--allow-empty');
    git('-C', start, 'worktree', 'add', '-q', '--detach', linked);
  } finally {
    if (previous === undefined) delete process.env.GIT_DIR;
    else process.env.GIT_DIR = previous;
  }
  const { cli, scripts } = install(home);
  const source = config(linked, 'pr: {merge: true}\nhooks: {pr: {"*": {after_merge: [sample-task]}}}\nworktrees: {create: prepare, remove: prepare}');
  const task = extension(linked, 'sample-task', 'fixture task');
  const prepare = write(join(linked, 'prepare'), '#!/bin/sh\ntouch ran\n', 0o700);
  const args = [cli, '--root', linked, 'config', 'trust-review', '--scope', 'project'];
  const fresh = () => {
    const { status, stdout, stderr } = spawnSync(cli, args.slice(1), { input: '', encoding: 'utf8', timeout: 5000 });
    assert.equal(status, 1);
    assert.equal(stderr, '');
    const result = JSON.parse(stdout);
    assert.deepEqual(Object.keys(result).sort(), ['blocked', 'identity', 'reviewed', 'rows']);
    assert.equal(result.reviewed, false);
    assert.equal(result.blocked[0].reason, 'inspect cleanup from the primary checkout');
    assert.ok(result.rows.every(r => r.source === source && r.project === start));
    return result.rows.map(r => r.allowed);
  };
  assert.match(tty(args, '222Q', 1).stderr, /No review saved/);
  assert.deepEqual(fresh(), [null, null, null]);
  const expected = (merge, other, counts) => [
    `Project: "${start}"`,
    `  Settings source: "${source}"`,
    `    ${merge}`,
    `    ${other}: Run a project task after a pull request merges — this project only`,
    '      Branch pattern: "*" · step 1',
    `      File: "${task}"`,
    `    ${other}: Run a script when creating a temporary work folder — this project only`,
    `      File: "${prepare}"`,
    '',
    'Blocked · Remove a temporary work folder',
    'Review removal from the original project folder, not this temporary copy.',
    '',
    `${counts} · 1 blocked`,
  ];
  assert.deepEqual(receiptLines(tty(args, '2221', 0).stderr),
    expected('Allowed: Merge pull requests — this project only', 'Allowed', '3 allowed · 0 not allowed'));
  assert.deepEqual(fresh(), ['project', 'project', 'project']);
  assert.deepEqual(rows({ start }), []);
  assert.deepEqual(receiptLines(tty(args, '2111', 0).stderr),
    expected('Revoked: Merge pull requests', 'Unchanged', '2 allowed · 1 not allowed'));
  assert.deepEqual(fresh(), [null, 'project', 'project']);
  const detector = ['bash', detect, '--root', linked, '--trust-review', '--scope', 'project'];
  assert.deepEqual(receiptLines(tty(detector, '1111', 0).stderr),
    expected('Skipped: Merge pull requests', 'Unchanged', '2 allowed · 1 not allowed'));
  assert.deepEqual(fresh(), [null, 'project', 'project']);
  assert.equal(existsSync(join(linked, 'ran')), false);

  // The requesting process blocks on its own foreground UI, not a window
  // exit. Setup returns control to that process without invoking an action.
  const host = [
    "import {selectActions, reviewAction} from " + JSON.stringify(pathToFileURL(join(scripts, 'runtime/actions.mjs'))) + ";",
    "import {terminalReview} from " + JSON.stringify(pathToFileURL(join(scripts, 'runtime/terminal-review.mjs'))) + ";",
    "const options = { start: process.argv[1], scope: 'project' };",
    "const [merge] = selectActions(options, {kind:'merge'});",
    "console.log('returned:', reviewAction(options, merge, terminalReview).status);",
  ].join('\n');
  const resume = keys => tty([process.execPath, '--input-type=module', '-e', host, linked], keys, 0).stderr;
  assert.match(resume('Q'), /returned: withheld/);
  assert.match(resume('2111'), /returned: ready/);
  assert.deepEqual(fresh(), ['project', 'project', 'project']);
});

test('verified review: malformed handoffs are withheld before opening the picker', t => {
  const { start, options, trust } = fixture(t);
  config(start, 'pr: {merge: true}');
  const [merge] = selectActions(options, { kind: 'merge' });
  let prompts = 0;
  for (const [selection, request] of [[merge, { privateDetails() {} }], [null, {}]]) {
    const result = reviewAction(options, selection, () => { prompts++; }, request);
    assert.equal(result.status, 'withheld');
    assert.match(result.reason, /Nothing ran/);
    assert.doesNotMatch(result.reason, /privateDetails|TypeError|DataCloneError/);
  }
  assert.equal(prompts, 0);
  assert.equal(existsSync(trust), false);
});

test('verified review: a blocking picker returns only the exact request, never a grant or action', t => {
  const { start, options, sibling, home, record } = fixture(t);
  const source = config(home, 'pr: {merge: true, delete_branch: true}');
  const [merge] = selectActions(options, { kind: 'merge' });
  const handoff = ask => reviewAction(options, merge, ask);
  for (const ask of [undefined, () => null, () => true, () => { throw Error('private details'); }]) {
    const result = handoff(ask);
    assert.equal(result.status, 'withheld');
    assert.ok(result.reason);
    assert.doesNotMatch(JSON.stringify(result), /private details|challenge/);
  }
  const change = handoff(prompt => {
    options.start = sibling;
    return choose('project', 'deny')(prompt);
  });
  assert.equal(change.status, 'withheld');
  options.start = start;
  assert.equal(existsSync(record(source)), false);
  assert.equal(handoff(choose('deny', 'project')).status, 'withheld');
  assert.equal(useAction(options, merge, forbidden).status, 'needs-review');
  const keys = ['2', '1', '1'];
  const result = handoff(hostReview(({ choices }) => {
    const key = keys.shift();
    return choices.find(item => item.key === key);
  }));
  assert.equal(result.status, 'ready');
  assert.deepEqual(keys, []);
  assert.equal(useAction(options, merge, () => 'fixture only').result, 'fixture only');
  rmSync(record(source));
  assert.equal(useAction(options, merge, forbidden).status, 'needs-review');

  config(start, 'hooks: {pr: {"*": {after_merge: [lint]}}}');
  const entry = extension(start, 'lint', 'old');
  const [hook] = selectActions(options, { kind: 'hook', group: 'pr', point: 'after_merge', subject: 'topic' });
  assert.equal(reviewAction(options, hook, prompt => {
    write(entry, 'new');
    return choose('deny', 'deny', 'project')(prompt);
  }).status, 'withheld');
  assert.throws(() => useAction(options, hook, forbidden), /changed/);
});

test('first use consolidates; deny and once grant nothing durable; stale answers and flags are inert', t => {
  const { start, trust, options, record } = fixture(t);
  const source = config(start, 'pr: { merge: true, babysit: false }\nhooks: { pr: { "*": { before_merge: [lint] } } }');
  extension(start, 'lint', 'fixture action');
  const log = join(start, 'log');
  const run = ({ bytes }) => appendFileSync(log, bytes);
  const id = select(options, 'hook');
  assert.equal(withPermission({ ...options, allow: true, approved: id }, id, forbidden).status, 'needs-review');
  assert.equal(existsSync(trust), false);
  let reply;
  const use = withPermission(options, id, run, prompt => {
    assert.equal(prompt.mode, 'first-use');
    assert.deepEqual(prompt.rows.map(r => r.permission.effect), ['merge', 'hook']);
    assert.equal(prompt.rows[0].choices.includes('once'), false);
    return reply = choose('deny', 'once')(prompt);
  });
  assert.equal(use.status, 'used');
  assert.equal(readFileSync(log, 'utf8'), 'fixture action');
  assert.deepEqual(JSON.parse(readFileSync(record(source))).grants, []);
  assert.equal(withPermission(options, id, forbidden, () => reply).status, 'needs-review');
  assert.equal(withPermission(options, id, forbidden, prompt => {
    assert.equal(prompt.mode, 'use');
    assert.equal(prompt.rows.length, 1);
    return choose('deny')(prompt);
  }).status, 'denied');
  assert.equal(withPermission(options, id, forbidden).status, 'needs-review');
  assert.equal(readFileSync(log, 'utf8'), 'fixture action');
  for (const kind of ['request', 'session']) {
    const fake = { ...options, [kind]: { pr: { merge: true } } };
    assert.equal(rows(fake).some(r => r.permission.effect === 'merge'), false);
    assert.throws(() => withPermission(fake, select(options, 'merge'), forbidden, forbidden));
  }
});

test('project versus inheritors, replacement source, isolation, ordinary edits, reductions and expansion', t => {
  const { home, start, sibling, options, trust, record, remote } = fixture(t);
  const source = config(home, 'pr: {merge: true}\n');
  const id = select(options, 'merge');
  const other = { start: sibling };
  assert.equal(reviewTrust(options, choose('once')).reviewed, false);
  assert.equal(reviewTrust(options, choose('project')).reviewed, true);
  assert.equal(mode(trust), 0o700);
  assert.equal(mode(record(source)), 0o600);
  const approved = JSON.parse(readFileSync(record(source)));
  assert.equal(approved.version, 2);
  assert.equal(approved.domain, 'starcrew');
  assert.equal(approved.source, source);
  assert.equal(approved.grants[0].project, start);
  assert.ok(Date.parse(approved.grants[0].approvedAt));
  assert.equal(rows(other)[0].allowed, null);
  assert.throws(() => withPermission(other, id, forbidden));
  reviewTrust(options, choose('inheritors'));
  assert.equal(rows(other)[0].allowed, 'inheritors');
  const log = join(remote, 'fake-action');
  const act = () => appendFileSync(log, 'm');
  config(home, 'knowledge: {write: false}\npr: {merge: true, delete_branch: true}');
  assert.equal(withPermission(options, id, act, forbidden).status, 'used');
  assert.equal(withPermission(options, select(options, 'delete-branch'), forbidden).status, 'needs-review');
  config(home, 'pr: {merge: true, delete_branch: false}');
  assert.equal(withPermission(options, id, act, forbidden).status, 'used');
  assert.equal(readFileSync(log, 'utf8'), 'mm');
  config(sibling, 'inherit: false');
  assert.equal(rows(other).length, 0);
  config(sibling, 'pr: {merge: true}');
  assert.equal(rows(other)[0].allowed, null);
  config(sibling, '{}');
  reviewTrust(options, choose('project'));
  assert.equal(rows(other)[0].allowed, null);
  reviewTrust(options, choose('revoke'));
  assert.equal(withPermission(options, id, forbidden).status, 'needs-review');
  config(start, 'pr: {merge: false, babysit: true}\nworktrees: {enabled: true}\ncommit: {branch: new}');
  assert.deepEqual(rows(options), []);
  assert.equal(reviewTrust(options, forbidden).reviewed, false);
});

test('nearest bounded skill, hook path/args/occurrence, script bytes, substitutions and symlinks', t => {
  const { start, options, root, home } = fixture(t);
  const inner = join(start, 'nested');
  mkdirSync(inner);
  const here = { start: inner };
  const hooks = steps => config(start, `hooks: {pr: {"feat.v1/*": {after_merge: [${steps}]}}}`);
  hooks('lint now');
  extension(root, 'lint', 'above project');
  extension(home, 'lint', 'personal');
  assert.equal(rows(here).length, 0);
  const entry = extension(start, 'lint', 'v1');
  const helper = write(join(dirname(entry), 'scripts/lint'), 'helper');
  const id = select(here, 'hook');
  reviewTrust(here, choose('inheritors'));
  const row = rows(here)[0];
  assert.equal(row.permission.target.path, entry);
  assert.equal(row.permission.target.digest, hash('v1'));
  assert.deepEqual(row.permission.path, ['hooks', 'pr', 'feat.v1/*', 'after_merge']);
  hooks('lint now, lint now, lint later');
  assert.deepEqual(rows(here).map(r => r.allowed), ['inheritors', null, null]);
  hooks('lint now');
  assert.equal(withPermission(here, id, ({ bytes }) => bytes.toString(), forbidden).result, 'v1');
  write(helper, 'substituted');
  assert.throws(() => withPermission(here, id, forbidden, forbidden));
  write(helper, 'helper');
  extension(inner, 'lint', 'v1');
  assert.equal(rows(here)[0].allowed, null);
  rmSync(join(inner, '.agents'), { recursive: true });
  symlinkSync(join(start, '.agents'), join(inner, '.agents'));
  assert.equal(rows(here).length, 0);
  assert.match(inspectTrust(here).blocked[0].reason, /linked/);
  write(entry, 'v2');
  assert.equal(rows(options)[0].allowed, null);
  config(start, 'hooks: {pr: {"feat.v1/*": {before_merge: [lint now]}}}');
  write(entry, 'v1');
  assert.equal(rows(options)[0].allowed, null);
  config(start, 'tickets: {tracker: fixture, operations: {read: script:tool, search: "skill:lint arg"}}\nworktrees: {create: tool, remove: tool, prune: true}\ncommit: {branch: current}');
  const tool = write(join(start, 'tool'), '#!/bin/sh\nprintf fake', 0o700);
  assert.deepEqual(rows(options).map(r => r.permission.effect),
    ['direct-push', 'prune', 'lifecycle', 'lifecycle', 'ticket-adapter', 'ticket-adapter']);
  reviewTrust(options, choose(...rows(options).map(() => 'project')));
  const adapter = select(options, 'ticket-adapter');
  const result = withPermission(options, adapter, ({ bytes }) => execFileSync('/bin/sh', ['-s'], {
    input: bytes, cwd: start, timeout: 2000, encoding: 'utf8',
  }));
  assert.equal(result.result, 'fake');
  chmodSync(tool, 0o600);
  assert.throws(() => withPermission(options, adapter, forbidden));
  chmodSync(tool, 0o755);
  assert.throws(() => withPermission(options, adapter, forbidden));
  renameSync(tool, tool + '.old');
  symlinkSync(tool + '.old', tool);
  assert.throws(() => withPermission(options, adapter, forbidden));
  rmSync(tool);
  write(tool, '#!/bin/sh\nprintf fake', 0o700);
  assert.throws(() => withPermission(options, adapter, forbidden));
});

test('a narrower event pattern is covered, an additional or broader one is not; replaced content retires old grants', t => {
  const { start, options } = fixture(t);
  const hooks = (...patterns) => config(start, JSON.stringify({ hooks: { pr: Object.fromEntries(
    patterns.map(pattern => [pattern, { before_merge: ['lint'] }])) } }));
  hooks('feat/*');
  const entry = extension(start, 'lint', 'a');
  reviewTrust(options, choose('project'));
  hooks('feat/main');
  assert.equal(rows(options)[0].allowed, 'project');
  hooks('feat/main', 'feat/*');
  assert.deepEqual(rows(options).map(r => r.allowed), [null, 'project']);
  hooks('*');
  assert.equal(rows(options)[0].allowed, null);
  hooks('feat/*');
  write(entry, 'b');
  assert.equal(rows(options)[0].allowed, null);
  reviewTrust(options, choose('project'));
  write(entry, 'a');
  assert.equal(rows(options)[0].allowed, null);
});

test('a project skill action consumes only the verified entry, helper and reference snapshot', t => {
  const { start, options } = fixture(t);
  config(start, 'hooks: {pr: {"*": {before_merge: [lint]}}}');
  const entry = extension(start, 'lint', 'use scripts/lint');
  const helper = write(join(dirname(entry), 'scripts/lint'), 'printf original');
  const reference = write(join(dirname(entry), 'references/input'), 'approved');
  const id = select(options, 'hook');
  reviewTrust(options, choose('project'));
  const run = withPermission(options, id, ({ bytes, files }) => {
    write(entry, 'replaced');
    write(helper, 'printf replaced');
    rmSync(reference);
    assert.equal(bytes.toString(), 'use scripts/lint');
    assert.deepEqual(files.paths, ['SKILL.md', 'references/input', 'scripts/lint']);
    assert.equal(files.read('references/input').toString(), 'approved');
    assert.throws(() => files.read('../lint/scripts/lint'));
    assert.throws(() => files.read(helper));
    assert.throws(() => files.read('not-in-snapshot'));
    files.read('scripts/lint').fill(0);
    return execFileSync('/bin/sh', ['-s'], {
      input: files.read('scripts/lint'), cwd: start, encoding: 'utf8', timeout: 2000,
    });
  }, forbidden);
  assert.equal(run.result, 'original');
  assert.equal(withPermission(options, select(options, 'hook'), forbidden).status, 'needs-review');
});

test('revoking an overlapping declaration preserves the matched keep, not the revoked action', t => {
  const { start, options, record } = fixture(t);
  extension(start, 'lint', 'v1');
  const source = config(start, 'hooks: {pr: {"feat/*": {before_merge: [lint]}, "feat/main": {before_merge: [lint]}}}');
  reviewTrust(options, choose('project', 'project'));
  const grants = () => JSON.parse(readFileSync(record(source))).grants;
  const kept = grants().find(g => g.permission.path[2] === 'feat/*');
  const { rows: reviewed } = reviewTrust(options, ({ challenge, rows }) => ({
    challenge, choices: rows.map(row => row.permission.path[2] === 'feat/*' ? 'keep' : 'revoke'),
  }));
  assert.deepEqual(grants(), [kept]);
  const broad = reviewed.find(row => row.permission.path[2] === 'feat/*');
  const narrow = reviewed.find(row => row.permission.path[2] === 'feat/main');
  assert.equal(withPermission(options, broad.id, () => {}, forbidden).status, 'used');
  assert.equal(withPermission(options, narrow.id, forbidden).status, 'needs-review');
});

test('a retained wildcard cannot silently move to a revoked row after two reductions', t => {
  const { start, options, record } = fixture(t);
  extension(start, 'lint', 'v1');
  const source = config(start, 'hooks: {pr: {"*": {before_merge: [lint]}, "feat/*": {before_merge: [lint]}}}');
  reviewTrust(options, choose('project', 'project'));
  const before = readFileSync(record(source));
  config(start, 'hooks: {pr: {"feat/one": {before_merge: [lint]}, "feat/two": {before_merge: [lint]}}}');
  assert.deepEqual(rows(options).map(row => row.allowed), ['project', 'project']);
  assert.throws(() => reviewTrust(options, choose('revoke', 'keep')), /conflicting trust choices/);
  assert.deepEqual(readFileSync(record(source)), before);
});

test('an added permission invalidates both setup and first-use reviews before completion', t => {
  const { start, options, record } = fixture(t);
  const initial = 'pr: {merge: true}';
  const source = config(start, initial);
  const id = select(options, 'merge');
  const add = prompt => {
    config(start, 'pr: {merge: true, delete_branch: true}');
    return choose('project')(prompt);
  };
  assert.throws(() => reviewTrust(options, add), /stale/);
  assert.equal(existsSync(record(source)), false);
  config(start, initial);
  assert.throws(() => withPermission(options, id, forbidden, add), /stale/);
  assert.equal(existsSync(record(source)), false);
  assert.equal(withPermission(options, id, forbidden, prompt => {
    assert.equal(prompt.mode, 'first-use');
    assert.equal(prompt.rows.length, 2);
    return choose('deny', 'deny')(prompt);
  }).status, 'denied');
});

test('approving new content on a reduced pattern retires the superseded executable', t => {
  const { start, options } = fixture(t);
  const hooks = pattern => config(start, `hooks: {pr: {"${pattern}": {before_merge: [lint]}}}`);
  hooks('feat/*');
  const entry = extension(start, 'lint', 'A');
  const broad = select(options, 'hook');
  reviewTrust(options, choose('project'));
  hooks('feat/main');
  const narrow = select(options, 'hook');
  write(entry, 'B');
  reviewTrust(options, choose('project'));
  assert.equal(rows(options)[0].allowed, 'project');
  write(entry, 'A');
  assert.equal(withPermission(options, narrow, forbidden).status, 'needs-review');
  hooks('feat/*');
  assert.equal(withPermission(options, broad, forbidden).status, 'needs-review');
});

test('workspace review binds direct push and repository hooks to the member and respects its cutoff', t => {
  const { start, sibling } = fixture(t);
  config(dirname(start), 'scope: workspace\nrepos: {a: main, b: main}\ncommit: {branch: current}\nhooks: {push: {"*": {after_push: [lint]}}}');
  extension(start, 'lint', 'same');
  extension(sibling, 'lint', 'same');
  const a = { start, scope: 'workspace' };
  const b = { start: sibling, scope: 'workspace' };
  reviewTrust(a, choose('project', 'inheritors'));
  assert.deepEqual(rows(a).map(r => r.project), [start, start]);
  assert.deepEqual(rows(b).map(r => r.allowed), [null, null]);
  reviewTrust(a, choose('inheritors', 'keep'));
  assert.deepEqual(rows(b).map(r => r.allowed), ['inheritors', null]);
  config(sibling, 'inherit: false');
  assert.deepEqual(rows(b), []);
  assert.match(inspectTrust(b).blocked[0].reason, /inherit/);
});

test('unsafe, displaced, corrupt, locked or missing records do not authorize or get repaired', t => {
  const { home, start, options, trust, record } = fixture(t);
  const source = config(start, 'pr: {merge: true}');
  const id = select(options, 'merge');
  reviewTrust(options, choose('project'));
  const path = record(source);
  const approved = readFileSync(path);
  const unsafe = () => {
    assert.equal(rows(options).length, 0);
    assert.throws(() => withPermission(options, id, forbidden, forbidden));
    assert.equal(reviewTrust(options, forbidden).reviewed, false);
  };
  for (const [name, mode] of [[path, 0o600], [trust, 0o700], [join(home, '.sassywares'), 0o700]]) {
    chmodSync(name, 0o777);
    unsafe();
    chmodSync(name, mode);
  }
  mkdirSync(path + '.lock');
  unsafe();
  rmSync(path + '.lock', { recursive: true });
  linkSync(path, path + '.copy');
  unsafe();
  rmSync(path + '.copy');
  renameSync(path, path + '.moved');
  symlinkSync(path + '.moved', path);
  unsafe();
  assert.deepEqual(readFileSync(path + '.moved'), approved);
  rmSync(path);
  for (const data of ['{', '{}', approved.toString().replace('project"', 'inheritors"'), approved.toString().replace(source, home)]) {
    write(path, data);
    unsafe();
    assert.equal(readFileSync(path, 'utf8'), data);
  }
  rmSync(path);
  assert.equal(withPermission(options, id, forbidden).status, 'needs-review');
  renameSync(trust, trust + '.moved');
  symlinkSync(trust + '.moved', trust);
  unsafe();
  assert.deepEqual(readdirSync(trust + '.moved'), [`v2-${hash(source)}.json.moved`]);
});

test('re-resolve after a pause: source override, changed hook, competing review and checkout identity', t => {
  const { start, options, home, sibling, record } = fixture(t);
  const source = config(home, 'hooks: {push: {"*": {after_push: [lint]}}}');
  const entry = extension(start, 'lint', 'v1');
  const id = select(options, 'hook');
  const race = mutate => assert.throws(() => withPermission(options, id, forbidden, prompt => {
    mutate();
    return choose('once')(prompt);
  }), /stale|changed/);
  race(() => write(entry, 'v2'));
  write(entry, 'v1');
  race(() => config(start, readFileSync(source)));
  config(start, '{}');
  race(() => { options.start = sibling; });
  options.start = start;
  assert.equal(existsSync(record(source)), false);
  race(() => reviewTrust(options, choose('project')));
  assert.equal(rows(options)[0].allowed, 'project');
});

test('two processes reviewing one revision cannot overwrite each other or leave torn state', { timeout: 25000 }, async t => {
  const { start, trust, options } = fixture(t);
  config(start, 'pr: {merge: true, delete_branch: true}');
  const barrier = join(start, 'go');
  const children = [0, 1].map(i => spawn(process.execPath, ['--input-type=module', '-e', `
    import { reviewTrust } from ${JSON.stringify(runtime.href)};
    import { existsSync } from 'node:fs';
    try {
      reviewTrust({}, ({challenge}) => {
        console.log('ready');
        const deadline = Date.now() + 10000;
        while (!existsSync('go') && Date.now() < deadline) Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 10);
        return {challenge, choices: ${i} ? ['deny','project'] : ['project','deny']};
      });
    } catch (error) {
      process.exitCode = /stale|changed|EEXIST|in progress/.test(error.message) ? 3 : 4;
    }
  `], { cwd: start, timeout: 15000 }));
  t.after(() => children.forEach(child => child.kill()));
  const exits = children.map(child => once(child, 'exit'));
  await Promise.all(children.map(child => once(child.stdout, 'data')));
  write(barrier, 'go');
  assert.deepEqual((await Promise.all(exits)).map(([status]) => status).sort(), [0, 3]);
  assert.equal(rows(options).filter(row => row.allowed).length, 1);
  assert.equal(readdirSync(trust).length, 1);
});

test('detector refuses piped approvals and conflicting modes; real terminal requires an explicit scoped answer', t => {
  const { start, trust, options } = fixture(t);
  config(start, 'pr: {merge: true}');
  const cli = (...args) => spawnSync('bash', [detect, '--root', start, '--trust-review', ...args], {
    input: 'project\n', encoding: 'utf8', timeout: 10000,
  });
  const result = cli();
  assert.equal(result.status, 1, result.stderr);
  assert.equal(result.stderr, '');
  assert.equal(JSON.parse(result.stdout).reviewed, false);
  for (const args of [['--request', '{}'], ['--session', '{}'], ['--check'], ['--get', 'pr.merge'], ['--write']]) {
    assert.equal(cli(...args).status, 2);
  }
  assert.equal(existsSync(trust), false);
  const run = (keys, status, mode) => tty(['bash', detect, '--root', start, '--trust-review'], keys, status, mode);
  const ahead = run('', 1, 'ahead').stderr;
  assert.match(ahead, /Review stopped.*No choices saved\./);
  assert.doesNotMatch(ahead, /cancelled|Choose a key/);
  assert.equal(existsSync(trust), false);
  // Separate writes from one prompt: the second byte would confirm the grant.
  const burst = run([['2', '1']], 1, 'burst').stderr;
  assert.match(burst, /Review stopped.*No choices saved\./);
  assert.doesNotMatch(burst, /Confirm choices|cancelled|saved and verified/);
  assert.equal(existsSync(trust), false);
  for (const keys of ['q', '9Q', '2Q', '23Q']) {
    assert.match(run(keys, 1).stderr, /Review cancelled\. No choices saved\./);
    assert.equal(existsSync(trust), false);
  }
  for (const keys of [['\x04'], ['\x03'], ['\x1b[A'], ['\x1b[200~2\n\x1b[201~'], ['2\n1\n'],
    ['21'], ['x1'], ['2', '1\n1\n'], ['2', '1\x1b'], ['2', '\x1b[200~1\x1b[201~'],
    [['2', '\x1b[200~1\x1b[201~']]]) {
    const output = run(keys, 1).stderr;
    assert.match(output, /Review stopped.*No choices saved\./);
    assert.doesNotMatch(output, /cancelled|saved and verified|\x1b\[200~/);
    assert.equal(existsSync(trust), false);
  }
  const terminal = run('Db?B3B21', 0, 'pipe');
  assert.equal(JSON.parse(terminal.stdout).reviewed, true);
  assert.match(terminal.stderr, /Setting:.*merge/);
  assert.match(terminal.stderr, /cannot approve itself/);
  assert.match(terminal.stderr, /all projects using these settings, now and in the future/);
  assert.match(terminal.stderr, /Permissions · Confirm choices[\s\S]*Confirm review — run nothing/);
  assert.doesNotMatch(terminal.stderr, /Type [0-9a-f]+ followed|challenge|"permission":/);
  assert.equal(rows(options)[0].allowed, 'project');
  const saved = run('11', 0);
  assert.match(saved.stderr, /Already allowed: this project only/);
  assert.match(saved.stderr, /Permission review saved and verified\. Nothing ran\.[\s\S]*1 allowed/);
  assert.doesNotMatch(saved.stderr, /"reviewed"/);
  run('21', 0);
  assert.equal(rows(options)[0].allowed, null);
  config(start, 'worktrees: {create: missing}');
  assert.match(run('', 1).stderr, /Blocked.*Create a temporary work folder[\s\S]*missing/);
  config(start, '{}');
  assert.match(run('', 0).stderr, /No permissions requested/);
});

test('a delayed unmarked terminal byte at confirmation looks like a keypress', t => {
  const { start, options } = fixture(t);
  config(start, 'pr: {merge: true}');
  // No prompt synchronization between writes: unlike bracketed paste, a bare
  // byte arriving after the confirmation prompt carries no source information.
  const result = tty(['bash', detect, '--root', start, '--trust-review'], [['2', '1']], 0);
  assert.match(result.stderr, /Confirm choices[\s\S]*Permission review saved and verified/);
  assert.equal(rows(options)[0].allowed, 'project');
});

test('terminal permissions advance on bare 3 and retry only the current question', t => {
  const { start, options, trust } = fixture(t);
  config(start, 'pr: {merge: true, delete_branch: true}');
  const run = (keys, status) => tty(['bash', detect, '--root', start, '--trust-review'], keys, status).stderr;
  // No Enter, not even a delayed one: the driver waits for screen two before Q.
  const bare = run([['3'], 'Q'], 1);
  assert.match(bare, /Permissions · 2 of 2[\s\S]*Review cancelled/);
  assert.doesNotMatch(bare, /Confirm choices|then Enter/);
  assert.equal(existsSync(trust), false);
  for (const first of ['3\r', '3\n', '3\r\n', '3\r\n\n', ['3\r', '\n'], ['3', '\r\n\r']]) {
    const output = run([first, '2', ['\r\n\n', 'Q']], 1);
    assert.match(output, /Permissions · 2 of 2[\s\S]*Confirm choices[\s\S]*Review cancelled/);
    assert.doesNotMatch(output, /not listed|saved and verified/);
    assert.equal(existsSync(trust), false);
  }
  const recovered = run(['3', '9', 'x', '2', '3', '1'], 0);
  assert.match(recovered, /2 of 2[\s\S]*not listed[\s\S]*not listed[\s\S]*Confirm choices[\s\S]*not listed[\s\S]*Permission review saved and verified/);
  assert.deepEqual(rows(options).map(row => row.allowed), ['inheritors', 'project']);
});

function receiptLines(stderr) {
  const parts = stderr.split('Permission review saved and verified. Nothing ran.');
  assert.equal(parts.length, 2, stderr);
  return parts[1].replace(/\x1b\[[0-9;]*m/g, '').trim().split(/\r?\n/);
}

function tty(command, keys, status, mode = 'tty') {
  if (Array.isArray(keys)) keys = JSON.stringify(keys);
  const driver = fileURLToPath(new URL('./runtime-trust-terminal.py', import.meta.url));
  const result = spawnSync('python3', [driver, mode, keys, ...command], { timeout: 12000, encoding: 'utf8' });
  assert.equal(result.status, status, result.stderr);
  return result;
}

test('terminal first use offers once only for the live action; later reviews do not repeat setup', t => {
  const { start, options } = fixture(t);
  config(start, 'pr: {merge: true, delete_branch: true}');
  const script = `
    import { selectActions, useAction } from '${new URL('actions.mjs', runtime)}';
    import { terminalReview } from '${new URL('terminal-review.mjs', runtime)}';
    const options = { start: process.argv[1] };
    const [selection] = selectActions(options, { kind: 'delete' });
    const result = useAction(options, selection, () => console.log('fake deletion'), terminalReview);
    console.log(result.status);
  `;
  const run = keys => tty([process.execPath, '--input-type=module', '-e', script, start], keys, 0).stderr;
  const use = run('121');
  assert.match(use, /Permissions · 1 of 2[\s\S]*First use/);
  assert.match(use, /Requested now[\s\S]*Delete merged branches[\s\S]*Allow once/);
  assert.doesNotMatch(use.split('Requested now')[0], /Allow once/);
  assert.match(use, /fake deletion/);
  assert.ok(rows(options).every(row => !row.allowed));
  const denied = run('11');
  assert.match(denied, /Permissions · 1 of 1[\s\S]*Action review/);
  assert.match(denied, /denied/);
  assert.doesNotMatch(denied, /fake deletion/);
});

test('hook review and confirmation both name when each task runs', t => {
  const { start, options } = fixture(t);
  extension(start, 'lint', 'verified');
  for (const [group, trigger, when] of [
    ['pr', 'before_create', 'before opening a pull request'],
    ['pr', 'after_create', 'after opening a pull request'],
    ['pr', 'before_merge', 'before merging a pull request'],
    ['pr', 'after_merge', 'after a pull request merges'],
    ['work', 'before_start', 'before work starts'],
    ['goal', 'before_slice', 'before starting part of a goal'],
    ['goal', 'after_close', 'after closing a goal'],
    ['push', 'after_push', 'after pushing changes'],
  ]) {
    config(start, `hooks: {${group}: {"*": {${trigger}: [lint]}}}`);
    const screens = [];
    reviewTrust(options, hostReview(screen => {
      screens.push(screen);
      return screen.choices.find(c => c.key === (screens.length === 1 ? '1' : 'Q'));
    }));
    const task = `Run a project task ${when}`;
    assert.deepEqual(screens.map(s => s.title), ['Permissions · 1 of 1', 'Permissions · Confirm choices'], trigger);
    assert.ok(screens[0].lines.includes(task), trigger);
    assert.equal(screens[1].lines[0], `1. ${task} — Skip this permission`, trigger);
  }
});

const fixturePicker = (...keys) => hostReview(({ choices }) => {
  const key = keys.shift();
  return choices.find(c => c.key === key);
});

test('agent standing review pauses without a picker and resumes only on verified permission', t => {
  const { start, options, trust } = fixture(t);
  config(start, 'pr: {merge: true}');
  const [merge] = selectActions(options, { kind: 'merge' });
  const unavailable = reviewAction(options, merge, hostReview(undefined));
  assert.equal(unavailable.status, 'withheld');
  assert.doesNotMatch(unavailable.reason, /terminal/i);
  assert.equal(existsSync(trust), false);
  assert.equal(reviewAction(options, merge, fixturePicker('2', '1')).status, 'ready');
  assert.equal(useAction(options, merge, () => 'fake merge', hostReview(forbidden)).result, 'fake merge');
});

test('agent lifecycle suppresses terminal fallback without bypassing fresh permission checks', async t => {
  const { root, start, trust, record } = fixture(t);
  const options = { start, scope: 'project', cleanup: true };
  const source = config(start, 'worktrees: {enabled: true, prune: true}');
  // Even the direct-command control uses a sentinel, never a live terminal.
  const copy = join(root, 'scripts');
  cpSync(fileURLToPath(new URL('../', runtime)), copy, { recursive: true });
  write(join(copy, 'runtime/terminal-review.mjs'),
    'export function terminalReview() { throw Error("terminal picker reached"); }');
  const { withPrune } = await import(pathToFileURL(join(copy, 'runtime/lifecycle.mjs')));
  const previous = process.env.STARCREW_NO_TERMINAL_REVIEW;
  t.after(() => {
    if (previous === undefined) delete process.env.STARCREW_NO_TERMINAL_REVIEW;
    else process.env.STARCREW_NO_TERMINAL_REVIEW = previous;
  });
  delete process.env.STARCREW_NO_TERMINAL_REVIEW;
  const attempt = () => withPrune(start, 'project', forbidden);
  assert.throws(attempt, /terminal picker reached/);
  process.env.STARCREW_NO_TERMINAL_REVIEW = '1';
  assert.throws(attempt, /needs-review; action withheld/);
  assert.equal(reviewTrust(options, hostReview(undefined)).reviewed, false);
  assert.equal(reviewTrust(options, fixturePicker('2', 'Q')).reviewed, false);
  assert.equal(existsSync(trust), false);
  assert.throws(attempt, /needs-review; action withheld/);
  assert.equal(reviewTrust(options, fixturePicker('2', '1')).reviewed, true);
  assert.equal(withPrune(start, 'project', target => target), start);
  rmSync(record(source));
  assert.throws(attempt, /needs-review; action withheld/);
});

test('trusted picker binds screens, literal action, cancellation and confirmed scope to live use', t => {
  const { start, trust, options, sibling } = fixture(t);
  const source = config(start, 'hooks: {pr: {"feat/*": {before_merge: [lint now]}}}');
  const entry = extension(start, 'lint', 'verified');
  const event = { kind: 'hook', point: 'before_merge', group: 'pr', subject: 'feat/test\n1  Spoof\x1b[2J\u202e' };
  const [hook] = selectActions(options, event);
  const attempt = pick => useAction(options, hook, forbidden, hostReview(pick));
  let previous;
  assert.equal(attempt(({ choices }) => { previous = choices[2]; }).status, 'needs-review');
  for (const pick of [undefined, () => '3', () => previous, () => null, () => Promise.resolve('3'),
    ({ choices }) => choices.find(c => c.key === 'Q')]) {
    assert.equal(attempt(pick).status, 'needs-review');
    assert.equal(existsSync(trust), false);
  }
  const screens = [];
  const chooseKeys = keys => hostReview(screen => {
    screens.push([screen.title, ...screen.lines, ...screen.choices.map(c => c.label)].join('\n'));
    assert.equal(existsSync(trust), false);
    const key = keys.shift();
    return screen.choices.find(c => c.key === key);
  });
  const use = keys => useAction(options, hook, ({ bytes, args }) => bytes.toString() + ' ' + args, chooseKeys([...keys]));
  assert.equal(use('3Q').status, 'needs-review');
  assert.equal(use('DB?B4B21').result, 'verified now');
  const text = screens.join('\n');
  for (const part of [start, source, entry, 'feat/*', 'before_merge', 'lint now', 'Entry digest:', 'cannot approve itself',
    'Run a project task before merging a pull request', 'all projects using these settings, now and in the future',
    String.raw`feat/test\n1  Spoof\u001b[2J\u202e`]) assert.ok(text.includes(part), part);
  assert.doesNotMatch(text, /\x1b|\u202e|challenge|STARCREW/);
  assert.match(screens[0], /1 of 1\n0 allowed · 1 not allowed · 0 blocked\n\nFirst use/);
  assert.match(screens.at(-1), /Confirm choices[\s\S]*Allow once[\s\S]*Task: "lint now"\nFile:/);
  assert.equal(attempt().status, 'needs-review');
  assert.equal(rows({ start: sibling }).length, 0);
  assert.throws(() => attempt(({ choices }) => {
    if (choices.length !== 3) return choices[2];
    write(entry, 'stale');
    return choices[0];
  }), /changed|stale/);
  assert.equal(rows(options)[0].allowed, null);
});

test('ticket review rejects changed requests and invokes only with a detached snapshot', t => {
  const { start, options, trust } = fixture(t);
  config(start, 'tickets: {tracker: fixture, operations: {comment: "skill:lint arg"}}');
  extension(start, 'lint', 'verified');
  const [ticket] = selectActions(options, { kind: 'ticket', point: 'comment' });
  const request = { operation: 'comment', tracker: 'fixture', project: { root: ticket.root },
    ticket: { id: 'A-1' }, body: 'approved' };
  const approve = change => {
    const keys = ['2', '1']; // Allow once, then confirm.
    return hostReview(({ choices }) => {
      const key = keys.shift();
      if (key === '1') change?.();
      return choices.find(choice => choice.key === key);
    });
  };
  for (const change of [data => { data.ticket.id = 'B-2'; }, data => { data.body = 'different'; }]) {
    const data = structuredClone(request);
    assert.throws(() => useAction(options, ticket, forbidden, approve(() => change(data)), data), /ticket request changed/);
    assert.equal(existsSync(trust), false);
  }
  const { result } = useAction(options, ticket, ({ payload }) => payload, approve(), request);
  assert.deepEqual(result, request);
  assert.notEqual(result.ticket, request.ticket);
});

test('host setup confirms standing scope, never once; direct callbacks reject extra or malformed decisions', t => {
  const { home, options, sibling, trust } = fixture(t);
  const source = config(home, 'pr: {merge: true}');
  for (const reply of [choose('project', 'deny'), choose('1'), choose('once'), () => ({}), () => null]) {
    assert.equal(reviewTrust(options, reply).reviewed, false);
    assert.equal(existsSync(trust), false);
  }
  const setup = reviewTrust(options, hostReview(({ lines, choices }) => {
    assert.equal(existsSync(trust), false);
    assert.equal(choices.some(c => c.label.includes('once')), false);
    assert.ok(lines.some(line => line.includes(source)));
    return choices.find(c => c.key === (choices.length === 3 ? '1' : '3'));
  }));
  assert.equal(setup.reviewed, true);
  assert.equal(rows({ start: sibling })[0].allowed, 'inheritors');
  const [selection] = selectActions(options, { kind: 'merge' });
  assert.equal(useAction(options, selection, () => 'approved action', hostReview(forbidden)).result, 'approved action');
});
