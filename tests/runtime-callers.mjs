import { test } from 'node:test';
import assert from 'node:assert/strict';
import { cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, realpathSync, rmSync, writeFileSync } from 'node:fs';
import { execFileSync, spawnSync } from 'node:child_process';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { pathToFileURL } from 'node:url';

const write = (path, bytes, mode = 0o600) => {
  mkdirSync(dirname(path), { recursive: true });
  writeFileSync(path, bytes, { mode });
  return path;
};
const read = path => readFileSync(path, 'utf8');
const config = (root, yaml) => write(join(root, '.sassywares/config.yaml'), yaml);
const once = ({ challenge, rows, selected }) => ({
  challenge, choices: rows.map(row => row.id === selected ? 'once' : 'deny'),
});

test('effective compatibility modes, source-only editing, coordinated handoff and gated actions', async t => {
  const tmp = realpathSync(mkdtempSync(join(tmpdir(), 'runtime-callers-')));
  const home = join(tmp, 'home');
  const old = process.env.HOME;
  process.env.HOME = home;
  t.after(() => {
    if (old === undefined) delete process.env.HOME; else process.env.HOME = old;
    rmSync(tmp, { recursive: true, force: true });
    assert(!existsSync(tmp));
  });
  const suite = join(home, '.agents/skills');
  for (const name of ['starcrew-setup', 'starcrew-ticket', 'starcrew-sketch', 'starcrew-overview']) {
    cpSync(new URL('../skills/' + name, import.meta.url), join(suite, name), { recursive: true });
  }
  const scripts = join(suite, 'starcrew-setup/scripts');
  const store = join(scripts, 'runtime/run-store.mjs');
  write(store, read(store).replace("realpathSync('/tmp')", JSON.stringify(tmp)));
  const ws = join(tmp, 'org/workspace');
  const repo = join(ws, 'api');
  const start = join(repo, 'src');
  const env = { PATH: process.env.PATH, HOME: home, TMPDIR: tmp, GIT_CONFIG_NOSYSTEM: '1',
    GIT_CONFIG_GLOBAL: '/dev/null', GIT_ALLOW_PROTOCOL: 'file' };
  mkdirSync(start, { recursive: true });
  const run = (cmd, ...args) => execFileSync(cmd, args, { cwd: start, env, encoding: 'utf8', timeout: 8000 }).trim();
  run('node', join(scripts, 'bootstrap.mjs'), 'install', 'test-command');
  run('git', 'init', '-qb', 'topic', repo);
  run('git', 'init', '-q', '--bare', join(tmp, 'origin.git'));
  run('git', 'remote', 'add', 'origin', join(tmp, 'origin.git'));
  const detect = join(scripts, 'detect.sh');
  const query = (...args) => run('bash', detect, ...args);
  const wsArgs = ['--scope', 'workspace'];
  const coordinated = (...args) => JSON.parse(query(...wsArgs, ...args));
  const defaults = config(dirname(ws), `scope: defaults
commit: {branch: current}
artifacts: {sketches: boards, plans: records}
tickets: {tracker: example}
pr: {merge: true, delete_branch: true}
hooks: {pr: {"*": {before_merge: ["example-hook always"]}, "top*": {before_merge: []}}}
`);
  const original = read(defaults);
  config(ws, `scope: workspace
git: {remote: team/mirror}
repos: {api: staging}
dogfood: {recipes: {api: docs/api.md}}
`);
  const local = config(repo, 'git: {base_map: {"*": develop, "rel.*": stable}}\n');
  run('git', 'symbolic-ref', 'refs/remotes/origin/HEAD', 'refs/remotes/origin/main');
  for (const head of ['main', 'staging', 'develop']) {
    assert.match(query('--branch', '--head', head), /state: on-base/);
  }
  assert.match(query('--branch', '--name', 'rel.x'), /configured: current[\s\S]*pr-base: stable/);
  assert.match(query('--branch', ...wsArgs), /repo api: head=topic .*base=develop/);
  assert.equal(coordinated('--get', 'git.base_map').values['git.base_map']['*'], 'develop');
  assert.equal(query('--ticket-op', 'read'), 'generic\texample');
  assert.equal(query('--ticket-op', 'read', ...wsArgs), 'generic\texample');
  const entry = write(join(repo, '.agents/skills/example-hook/SKILL.md'), 'original');
  const initial = read(local);
  const nested = config(start, `scope: defaults
git: {base_map: {topic: promotion, other: topic, promotion: main}}
artifacts: {plans: nested-records}
tickets: {tracker: inner}
`);
  const nestedBytes = read(nested);
  const view = coordinated('--context', 'branch');
  assert.equal(view.checkout.position, 'base');
  assert.equal(view.checkout.base, 'promotion');
  assert.equal(coordinated('--get', 'git.base_map').values['git.base_map'].topic, view.checkout.base);
  assert.match(query('--branch', ...wsArgs), /repo api: head=topic state=on-base base=promotion/);
  assert.match(query('--branch'), /state: on-base[\s\S]*pr-base: promotion/);
  assert.match(query('--branch', '--head', 'promotion'), /state: on-base[\s\S]*pr-base: main/);
  assert.match(query('--branch', '--name', 'rel.x'), /pr-base: stable/);
  query('--complete-context', view.runId);
  const projectArgs = ['--scope', 'project'];
  assert.match(query('--check', ...projectArgs), /tickets.tracker: inner/);
  query('--sync', '--write', ...projectArgs);
  const routing = join(repo, 'AGENTS.md');
  assert.match(read(routing), /nested-records/);
  assert(!existsSync(join(start, 'AGENTS.md')));
  assert.doesNotMatch(query('--check', ...projectArgs), /action: agents-md/);
  assert.equal(read(local), initial);
  assert.equal(read(nested), nestedBytes);
  rmSync(routing);
  rmSync(nested);
  assert.match(query('--check', '--head', 'topic'), /before_merge: \[\]/);
  assert.match(query('--check', '--head', 'rel.x'), /base for 'rel.x': stable/);
  assert.match(query('--check'), /tickets.tracker: example/);
  query('--sync', '--write');
  assert.equal(read(local), initial);
  assert.match(read(join(repo, 'AGENTS.md')), /records/);
  const preview = write(join(tmp, 'board.html'), 'board');
  assert.equal(run('bash', join(suite, 'starcrew-sketch/scripts/keep'), preview), join(repo, 'boards/board.html'));
  const helper = write(join(dirname(entry), 'references/guide.md'), 'guide');
  const script = write(join(repo, 'adapter'), `#!/bin/sh
[ "$0" != "$SASSY_SCRIPT" ] || exit 95
[ "$2" = read ] || exit 96
printf '{"status":"ok","message":"%s"}' "$(cat current)"
`, 0o700);
  const writer = join(suite, 'starcrew-ticket/scripts/ticket-config');
  run('bash', writer, '--root', start, '--op', 'read=script:adapter', '--write');
  assert.equal(read(defaults), original);
  assert.doesNotMatch(read(local), /tracker:|artifacts:/);
  assert.equal(query('--ticket-op', 'read'), 'script\texample\t' + script);
  assert.equal(query('--ticket-op', 'read', ...wsArgs), 'generic\texample');
  assert.equal(query('--project-skill', 'example-hook'), entry);
  const standAlone = JSON.parse(query('--context', 'work'));
  assert.equal(standAlone.values['artifacts.plans'], join(repo, 'records'));
  query('--complete-context', standAlone.runId);
  const work = coordinated('--context', 'work');
  const handoff = ['--run-id', work.runId];
  const ship = coordinated('--context', 'ship', ...handoff);
  assert.equal(ship.route, 'check-direct-push');
  assert.equal(ship.checkout.base, 'develop');
  assert.equal(work.values['artifacts.plans'], join(ws, 'records'));
  assert.equal(coordinated('--context', 'dogfood', ...handoff).values['dogfood.recipes'].api, join(ws, 'docs/api.md'));

  const { selectActions, useAction } = await import(pathToFileURL(join(scripts, 'runtime/actions.mjs')));
  const project = { start };
  const workspace = { start, scope: 'workspace' };
  const [ticket] = selectActions(project, { kind: 'ticket', point: 'read' });
  const payload = { tracker: 'example', operation: 'read', project: { root: repo } };
  assert.equal(useAction(project, ticket, assert.fail, undefined, payload).status, 'needs-review');
  for (const message of ['before', 'after']) {
    write(join(repo, 'current'), message);
    assert.equal(useAction(project, ticket, assert.fail, once, payload).result.message, message);
  }
  run('bash', writer, '--root', start, '--op', 'comment=skill:example-hook comment --json', '--write');
  const [comment] = selectActions(project, { kind: 'ticket', point: 'comment' });
  assert.throws(() => useAction(project, comment, assert.fail, once, payload), /ticket request changed/);
  const result = useAction(project, comment, ({ bytes, files, args, payload }) => {
    assert.equal(bytes.toString(), 'original');
    assert.equal(files.read('references/guide.md').toString(), 'guide');
    assert.equal(args, 'comment --json');
    return payload.operation;
  }, once, { ...payload, operation: 'comment' });
  assert.equal(result.result, 'comment');
  const event = { kind: 'hook', group: 'pr', point: 'before_merge', subject: 'topic' };
  assert.deepEqual(selectActions(workspace, event), []); // cleared specific pattern
  const beforeHooks = read(local);
  write(local, beforeHooks + `hooks:
  pr:
    broken: {before_merge: invalid}
    other: {after_merge: invalid}
    duplicate: {before_merge: [example-hook, example-hook]}
`);
  assert.throws(() => selectActions(workspace, { ...event, subject: 'broken' }), /before_merge: expected steps/);
  assert.throws(() => selectActions(workspace, { ...event, subject: 'other', point: 'after_merge' }), /after_merge: expected steps/);
  const duplicates = selectActions(workspace, { ...event, subject: 'duplicate' });
  assert.deepEqual(duplicates.map(row => row.index), [0, 1]);
  assert.notEqual(duplicates[0].id, duplicates[1].id);
  assert.deepEqual(selectActions(workspace, event), []);
  const valid = selectActions(workspace, { ...event, subject: 'other' });
  assert.equal(valid[0].path[2], '*');
  assert.equal(useAction(workspace, valid[0], ({ args }) => args, once).result, 'always');
  write(local, beforeHooks);
  const [hook] = selectActions(workspace, { ...event, subject: 'other' });
  const used = useAction(workspace, hook, ({ bytes, args, files }) => {
    write(entry, 'changed');
    write(helper, 'changed');
    assert.equal(bytes.toString(), 'original');
    assert.equal(args, 'always');
    assert.equal(files.read('references/guide.md').toString(), 'guide');
    assert.throws(() => files.read('../other'));
  }, once);
  assert.equal(used.status, 'used');
  assert.throws(() => useAction(workspace, hook, assert.fail, once), /changed/);
  for (const kind of ['merge', 'delete', 'push']) {
    const [selection] = selectActions(workspace, { kind });
    assert.equal(useAction(workspace, selection, assert.fail).status, 'needs-review');
    assert.equal(useAction(workspace, selection, ({ root }) => root, once).result, repo);
  }
  const [push] = selectActions(workspace, { kind: 'push' });
  write(defaults, original.replace('branch: current', 'branch: new'));
  assert.equal(coordinated('--context', 'ship', ...handoff).route, 'prepare-pr');
  assert.throws(() => useAction(workspace, push, assert.fail, once), /changed/);
  query('--complete-context', work.runId);
  const removeOverrides = ['--root', start, '--unset-op', 'read', '--unset-op', 'comment'];
  assert.match(run('bash', writer, ...removeOverrides), /remove: tickets \(no local declarations left\)/);
  run('bash', writer, ...removeOverrides, '--write');
  assert.doesNotMatch(read(local), /tickets:|tracker:/);
  assert.equal(query('--ticket-op', 'read'), 'generic\texample');
  write(local, read(local) + 'commit: {branch: current}\n');
  assert.match(query('--branch'), /policy: current/);
  const conflict = spawnSync('bash', [detect, '--branch', ...wsArgs], { cwd: start, env, encoding: 'utf8', timeout: 8000 });
  assert.equal(conflict.status, 1);
  assert.match(conflict.stderr, /conflicts with shared/);
  rmSync(local);
  assert.match(run('bash', join(suite, 'starcrew-overview/scripts/identify.sh'), 'wired'), /wired\tno/);
  assert.throws(() => execFileSync('bash', [writer, '--root', start, '--tracker', 'no', '--write'],
    { env, timeout: 8000, stdio: 'pipe' }));
  assert.doesNotMatch(read(join(ws, '.sassywares/config.yaml')), /tickets:/);
});
