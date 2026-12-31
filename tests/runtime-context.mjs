import { test } from 'node:test';
import assert from 'node:assert/strict';
import { execFileSync, spawnSync } from 'node:child_process';
import {
  chmodSync, cpSync, existsSync, linkSync, mkdirSync, mkdtempSync, readFileSync, readdirSync,
  realpathSync, renameSync, rmSync, statSync, symlinkSync, writeFileSync,
} from 'node:fs';
import fs from 'node:fs';
import { syncBuiltinESMExports } from 'node:module';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const setup = fileURLToPath(new URL('../skills/starcrew-setup/', import.meta.url));
const mkdir = path => { mkdirSync(path, { recursive: true }); return path; };
const write = (path, value, mode = 0o600) => {
  mkdir(dirname(path));
  writeFileSync(path, value, { mode });
  return path;
};
const config = (root, source) => write(join(root, '.sassywares/config.yaml'), source);
const read = path => readFileSync(path, 'utf8');
const mode = path => statSync(path).mode & 0o777;
const epoch = 1_700_000_000_000;
const day = 86_400_000;

function fixture(t) {
  const tmp = realpathSync(mkdtempSync(join(tmpdir(), 'sassy-context-')));
  const home = mkdir(join(tmp, 'home'));
  const prior = process.env.HOME;
  process.env.HOME = home;
  t.after(() => {
    if (prior === undefined) delete process.env.HOME;
    else process.env.HOME = prior;
    rmSync(tmp, { recursive: true, force: true });
    assert(!existsSync(tmp));
  });
  // Exercise the real bridge in a copied installation. Redirect only /tmp,
  // never touch the host's shared runtime, installed skills or personal data.
  const skill = join(tmp, 'setup');
  cpSync(join(setup, 'scripts'), join(skill, 'scripts'), { recursive: true });
  cpSync(join(setup, 'assets/roster'), join(mkdir(join(skill, 'assets')), 'roster'));
  const runtime = join(skill, 'scripts/runtime');
  const module = name => import(pathToFileURL(join(runtime, name + '.mjs')));
  const store = join(runtime, 'run-store.mjs');
  assert(read(store).includes("realpathSync('/tmp')"));
  write(store, read(store).replace("realpathSync('/tmp')", JSON.stringify(tmp)));
  const detector = join(skill, 'scripts/detect.sh');
  const env = { HOME: home, PATH: process.env.PATH, TMPDIR: tmp, GIT_CONFIG_NOSYSTEM: '1',
    GIT_CONFIG_GLOBAL: '/dev/null', GIT_ALLOW_PROTOCOL: 'file', GIT_TERMINAL_PROMPT: '0' };
  const clock = write(join(tmp, 'clock.cjs'), 'Date.now = () => Number(process.env.FIXTURE_TIME)');
  let now = epoch;
  const advance = ms => { now += ms; };
  function run(root, code, ...args) {
    const { status, stdout, stderr } = spawnSync('bash', [detector, '--root', root, ...args], {
      env: { ...env, NODE_OPTIONS: '--require=' + clock, FIXTURE_TIME: String(now) },
      encoding: 'utf8', timeout: 8000,
    });
    assert.equal(status, code, JSON.stringify({ args, stdout, stderr }));
    if (code) { assert.equal(stdout, ''); return stderr; }
    if (args.includes('--branch')) return stdout;
    return { ...JSON.parse(stdout), ...(args.includes('--stats') ? { stats: JSON.parse(stderr) } : {}) };
  }
  const query = (root, op, ...args) => run(root, 0, '--context', op, '--stats', ...args);
  const git = (cwd, ...args) => execFileSync('git', ['-c', 'user.name=Test', '-c', 'user.email=test@example.invalid',
    ...args], { cwd, env, timeout: 5000, encoding: 'utf8' }).trim();
  const repo = root => {
    mkdir(root);
    git(root, 'init', '-qb', 'main');
    git(root, 'commit', '-qm', 'initial', '--allow-empty');
    git(root, 'init', '-q', '--bare', '-b', 'main', join(tmp, 'origin.git'));
    git(root, 'remote', 'add', 'origin', join(tmp, 'origin.git'));
    git(root, 'push', '-qu', 'origin', 'main');
    git(root, 'symbolic-ref', 'refs/remotes/origin/HEAD', 'refs/remotes/origin/main');
    return root;
  };
  const base = join(tmp, 'sassywares/runtime');
  const state = id => join(base, id, 'context.json');
  return { tmp, home, env, run, query, repo, git, base, state, advance, module };
}

test('compact explicit work → ship handoff: unchanged merge, session, additions, edits, removals, paths and identity', t => {
  const { home, run, query, repo, git, base, state } = fixture(t);
  const group = mkdir(join(home, 'group'));
  const parent = mkdir(join(group, 'nested'));
  const root = repo(join(parent, 'app'));
  config(group, 'scope: defaults\nartifacts: {plans: plans}\npr: {babysit: false}');
  config(root, 'knowledge: {read: [unrelated]}');
  run(root, 0, '--get', 'artifacts.plans');
  run(root, 0, '--explain', 'pr.babysit');
  run(root, 2, '--context', 'invalid');
  run(root, 2, '--context', 'work', '--check');
  run(root, 2, '--run-id', 'x');
  run(root, 1, '--context', 'plan', '--run-id', '../bad');
  assert(!existsSync(base));
  const work = query(root, 'work', '--session', '{"worktrees":{"enabled":true}}');
  const handoff = ['--run-id', work.runId];
  assert.equal(work.stats.parsed, 2);
  assert.equal(work.values['worktrees.enabled'], true);
  assert.equal(work.values['artifacts.plans'], join(root, 'plans'));
  assert(!/knowledge|unrelated|config.yaml|history|trust/.test(JSON.stringify(work)));
  const ship = query(root, 'ship', ...handoff);
  assert.equal(ship.runId, work.runId);
  assert.deepEqual(ship.stats, { parsed: 0, hits: 2, reused: true });
  assert.equal(ship.values['pr.babysit'], false);
  assert.equal(ship.route, 'prepare-pr');
  assert.equal(ship.checkout.branch, 'main');
  assert.equal(ship.checkout.base, 'main');
  git(root, 'switch', '-qc', 'feature');
  git(root, 'commit', '-qm', 'change', '--allow-empty');
  const next = query(root, 'work', ...handoff);
  assert.equal(next.checkout.branch, 'feature');
  assert.notEqual(next.checkout.sha, ship.checkout.sha);
  assert(next.stats.reused);
  git(root, 'symbolic-ref', 'refs/remotes/origin/HEAD', 'refs/remotes/origin/stable');
  const retargeted = query(root, 'ship', ...handoff);
  assert.equal(retargeted.checkout.base, 'stable');
  assert.equal(retargeted.stats.parsed, 0);
  assert(!retargeted.stats.reused);
  assert.equal(next.values['worktrees.enabled'], true);
  const separate = query(root, 'work');
  assert.notEqual(separate.runId, work.runId);
  assert.equal(separate.values['worktrees.enabled'], false);
  assert.equal(separate.stats.parsed, 2);
  const added = config(parent, 'scope: defaults\nartifacts: {plans: nearer}');
  const near = query(root, 'plan', ...handoff);
  assert.equal(near.values['artifacts.plans'], join(root, 'nearer'));
  assert.equal(near.stats.parsed, 1);
  config(parent, 'scope: defaults\nartifacts: {plans: edited}');
  assert.equal(query(root, 'plan', ...handoff).values['artifacts.plans'], join(root, 'edited'));
  const before = read(state(work.runId));
  config(parent, 'broken: [');
  run(root, 1, '--context', 'plan', ...handoff);
  assert.equal(read(state(work.runId)), before);
  rmSync(added);
  assert.equal(query(root, 'plan', ...handoff).values['artifacts.plans'], join(root, 'plans'));
  symlinkSync(home, join(root, 'plans'));
  assert.match(run(root, 1, '--context', 'plan', ...handoff), /escapes/);
  rmSync(join(root, 'plans'));
  assert.equal(query(root, 'work', ...handoff, '--request', '{"worktrees":{"enabled":false}}')
    .values['worktrees.enabled'], false);
  assert.equal(query(root, 'work', ...handoff).values['worktrees.enabled'], true);
  const other = mkdir(join(home, 'other'));
  assert.match(run(other, 1, '--context', 'plan', ...handoff), /another project/);
  renameSync(root, join(parent, 'original'));
  mkdir(root);
  assert.match(run(root, 1, '--context', 'plan', ...handoff), /another project/);
});

test('linked Git: logical workspace membership and parent, live checkout, primary-only destructive authority', async t => {
  const { home, tmp, repo, git, run, query, module } = fixture(t);
  const group = mkdir(join(home, 'group'));
  const ws = mkdir(join(group, 'primary'));
  const root = repo(join(ws, 'app'));
  config(group, 'scope: defaults\nartifacts: {plans: inherited}');
  config(ws, 'git: {repo: workspace}\nrepos: {app: staging}');
  config(root, 'worktrees: {enabled: true, prune: false}\npr: {babysit: false}');
  const outer = mkdir(join(tmp, 'unrelated'));
  config(outer, 'broken: [');
  write(join(outer, '.workspace'), 'unrelated project metadata');
  const linked = join(outer, 'not-app');
  git(root, 'worktree', 'add', '-qb', 'feature', linked);
  config(linked, 'worktrees: {enabled: false, prune: true}\npr: {babysit: true}');
  const { runId } = query(root, 'work', '--session', '{"commit":{"branch":"current"}}');
  const args = ['--run-id', runId];
  const work = query(linked, 'work', ...args);
  assert.equal(work.root, linked);
  assert.equal(work.logicalRoot, root);
  assert.equal(work.checkout.branch, 'feature');
  assert.equal(work.checkout.base, 'staging');
  assert.equal(work.values['artifacts.plans'], join(linked, 'inherited'));
  assert.equal(work.values['commit.branch'], 'current');
  assert.equal(work.values['worktrees.enabled'], false);
  const direct = query(linked, 'ship', ...args);
  assert.equal(direct.route, 'check-direct-push');
  assert.equal(direct.permissions[0].check, 'blocked'); // session choice isn't a source grant
  const pr = query(linked, 'ship', ...args, '--request', '{"commit":{"branch":"new"}}');
  assert.equal(pr.values['pr.babysit'], true);
  config(group, 'scope: defaults\nartifacts: {plans: updated}');
  assert.equal(query(linked, 'plan', ...args).values['artifacts.plans'], join(linked, 'updated'));
  assert.equal(run(linked, 0, '--get', 'artifacts.plans').member, 'app');
  const nested = mkdir(join(linked, 'independent'));
  git(nested, 'init', '-qb', 'child');
  const inside = mkdir(join(nested, 'src'));
  const child = query(inside, 'work');
  assert.equal(child.root, nested);
  assert.equal(child.logicalRoot, nested);
  assert.equal(child.checkout.branch, 'child');
  assert.equal(child.values['artifacts.plans'], join(nested, 'updated'));
  assert.equal(child.values['worktrees.enabled'], false);
  assert.match(run(inside, 1, '--context', 'work', ...args), /another project/);
  assert.match(run(inside, 1, '--context', 'cleanup'), /nested repository/);
  const clean = query(linked, 'cleanup', ...args);
  assert.equal(clean.root, root);
  assert.equal(clean.values['worktrees.enabled'], true);
  assert(!clean.permissions);
  assert.equal(clean.route, 'retain');
  const { inspectTrust, withPermission } = await module('trust');
  assert(!inspectTrust({ start: linked }).rows.some(r => r.permission.effect === 'prune'));
  config(root, 'worktrees: {enabled: true, prune: true}');
  config(linked, 'broken: [');
  const [entry] = query(linked, 'cleanup', ...args).permissions;
  assert.equal(entry.check, 'review');
  const options = { start: linked, cleanup: true };
  assert.equal(inspectTrust(options).rows[0].id, entry.id);
  config(root, 'worktrees: {enabled: true, prune: false}');
  assert.throws(() => withPermission(options, entry.id, assert.fail), /changed/);
  const admin = git(linked, 'rev-parse', '--absolute-git-dir');
  write(join(admin, 'gitdir'), join(root, '.git'));
  assert.match(run(linked, 1, '--context', 'cleanup', ...args), /unregistered/);
});

test('unrelated .workspace files do not establish a managed workspace', t => {
  const { home, query, repo } = fixture(t);
  const parent = mkdir(join(home, 'ordinary'));
  const root = repo(join(parent, 'repo'));
  const sub = mkdir(join(root, 'src'));
  write(join(parent, '.workspace'), join(home, 'unrelated'));
  write(join(root, '.workspace'), 'editor preferences');
  assert.equal(query(sub, 'plan').logicalRoot, root);
});

test('managed workspace: actual toolbox, relocated member, independent physical ancestry, manifest revalidation', async t => {
  const { tmp, home, env, repo, query, run, git, module } = fixture(t);
  const parent = mkdir(join(home, 'org'));
  const ws = mkdir(join(parent, 'workspace'));
  const pool = mkdir(join(tmp, 'pool'));
  const member = repo(join(ws, 'service'));
  git(ws, 'clone', '-q', join(tmp, 'origin.git'), 'excluded');
  config(parent, 'scope: defaults\nartifacts: {plans: convention}');
  const yaml = 'git:\n  repo: workspace\nrepos:\n  service: main\n  excluded: main\nworktrees:\n  enabled: true\n  dir: ' + pool + '\n  repos:\n    service: {}';
  config(ws, yaml);
  const branch = 'feat/a++b';
  execFileSync('bash', [join(setup, 'assets/workspace-worktree/create'), branch, '--working', 'service'],
    { cwd: ws, env, timeout: 20000, stdio: 'pipe' });
  const active = join(pool, 'workspace', 'feat-a--b');
  const linked = join(active, 'service');
  config(pool, 'broken: [');
  const opts = ['--scope', 'workspace'];
  assert.match(run(ws, 0, '--branch', ...opts), /repo excluded: head=main/);
  for (const root of [active, linked]) {
    const report = run(root, 0, '--branch', ...opts);
    assert(report.includes('repo service: head=' + branch));
    assert.doesNotMatch(report, /repo excluded:/);
  }
  renameSync(linked, linked + '-missing');
  assert.match(run(active, 1, '--branch', ...opts), /service/);
  renameSync(linked + '-missing', linked);
  const { runId } = query(ws, 'work', ...opts);
  opts.push('--run-id', runId);
  const moved = query(active, 'work', ...opts);
  assert.equal(moved.logicalRoot, ws);
  assert.equal(moved.stats.reused, false);
  const unchanged = query(active, 'ship', ...opts);
  assert.equal(unchanged.route, 'coordinate-members');
  assert.equal(unchanged.stats.parsed, 0);
  assert.equal(unchanged.stats.reused, true);
  assert.equal(moved.values['artifacts.plans'], join(active, 'convention'));
  config(active, yaml + '\nartifacts: {plans: local}');
  const fromMember = query(linked, 'work', ...opts);
  assert.equal(fromMember.root, active);
  assert.equal(fromMember.stats.reused, false);
  assert.equal(query(linked, 'work', ...opts).stats.reused, true);
  assert.equal(fromMember.checkout.branch, branch);
  assert.equal(fromMember.values['artifacts.plans'], join(active, 'local'));
  assert.equal(query(linked, 'cleanup', ...opts).root, ws);
  const independent = query(member, 'plan');
  const local = query(linked, 'plan', '--run-id', independent.runId);
  assert.equal(local.logicalRoot, member);
  assert.equal(local.values['artifacts.plans'], join(linked, 'local'));
  // The active configuration supplies the declarations, but neither a
  // same-name script nor a missing copy may redirect a lifecycle snapshot.
  const hooks = yaml.replace('  repos:', '  create: prepare\n  remove: teardown\n  repos:')
    .replace('service: {}', 'service: {create: prepare, remove: teardown}');
  config(ws, hooks);
  config(active, hooks);
  for (const root of [ws, member, active, linked]) write(join(root, 'prepare'), root, 0o700);
  const { resolveConfig } = await module('resolve');
  const { inspectTrust, withPermission } = await module('trust');
  const options = { start: linked, scope: 'workspace' };
  const selected = query(linked, 'worktree', ...opts).permissions;
  const { rows } = inspectTrust(options);
  assert.equal(rows.length, 2);
  for (const owner of [ws, member]) {
    const key = owner === ws ? 'worktrees.create' : 'worktrees.repos.service.create';
    const path = join(owner, 'prepare');
    assert.equal(resolveConfig(options).get([key])[key], path);
    const row = rows.find(r => r.permission.path.join('.') === key);
    assert.equal(row.project, owner);
    assert.equal(row.permission.target.path, path);
    assert(selected.some(p => p.id === row.id));
    const used = withPermission(options, row.id, ({ bytes }) => bytes.toString(),
      ({ challenge, rows }) => ({ challenge, choices: rows.map(r => r.id === row.id ? 'once' : 'deny') }));
    assert.equal(used.result, owner);
  }
  rmSync(join(member, 'prepare'));
  assert.throws(() => withPermission(options, rows.find(r => r.project === member).id, assert.fail), /changed/);
  const marker = join(active, '.sassywares/workspace-worktree');
  renameSync(marker, marker + '-missing');
  assert.match(run(active, 1, '--context', 'plan', ...opts), /missing managed/);
  assert.throws(() => inspectTrust(options), /unsafe checkout metadata/);
  renameSync(marker + '-missing', marker);
  const manifest = join(marker, 'manifest.tsv');
  const original = read(manifest);
  write(manifest, original.replace('status\tcomplete', 'status\tpartial'));
  assert.match(run(linked, 1, '--context', 'plan', ...opts), /cannot verify managed/);
  write(manifest, original);
  renameSync(linked, join(tmp, 'displaced'));
  git(mkdir(linked), 'init', '-qb', branch);
  config(active, hooks.replace('enabled: true', 'enabled: true\n  prune: true'));
  assert.match(run(linked, 1, '--context', 'cleanup', '--scope', 'workspace'), /cannot verify managed/);
  assert.throws(() => inspectTrust({ ...options, cleanup: true }), /cannot verify managed/);
  assert.throws(() => withPermission(options, rows[0].id, assert.fail), /cannot verify managed/);
});

test('permission hints refresh without a YAML parse; a cached selection never authorizes an action', async t => {
  const { home, query, module } = fixture(t);
  const root = mkdir(join(home, 'app'));
  config(root, 'tickets: {tracker: fixture, operations: {read: script:read}}');
  const script = write(join(root, 'read'), 'first', 0o700);
  const { reviewTrust, withPermission } = await module('trust');
  assert.equal(query(root, 'ship').route, 'no-delivery');
  const first = query(root, 'ticket');
  const args = ['--run-id', first.runId];
  assert.equal(first.permissions[0].check, 'review');
  const options = { start: root };
  const choice = value => ({ challenge }) => ({ challenge, choices: [value] });
  reviewTrust(options, choice('project'));
  const trusted = query(root, 'ticket', ...args);
  assert(trusted.stats.reused);
  assert.equal(trusted.stats.parsed, 0);
  assert.equal(trusted.permissions[0].check, 'revalidate');
  const id = trusted.permissions[0].id;
  write(script, 'second');
  assert.throws(() => withPermission(options, id, assert.fail), /changed/);
  const next = query(root, 'ticket', ...args);
  assert.equal(next.permissions[0].check, 'review');
  assert.notEqual(next.permissions[0].id, id);
  reviewTrust(options, choice('project'));
  reviewTrust(options, choice('revoke'));
  assert.equal(query(root, 'ticket', ...args).permissions[0].check, 'review');
  assert.equal(withPermission(options, next.permissions[0].id, assert.fail).status, 'needs-review');
});

test('completion, interruption and expiry: active lease excludes simultaneous use and sweeping; expired resume starts fresh', async t => {
  const { home, run, query, state, base, advance, module } = fixture(t);
  const project = mkdir(join(home, 'project'));
  config(project, 'artifacts: {plans: local}');
  const plans = write(join(home, '.sassywares/plans/existing'), 'untouched');
  const trust = write(join(home, '.sassywares/trust/existing'), 'untouched');
  const done = query(project, 'plan').runId;
  assert.equal(mode(base), 0o700);
  assert.equal(mode(join(base, done)), 0o700);
  assert.equal(mode(state(done)), 0o600);
  assert.deepEqual(run(project, 0, '--complete-context', done), { completed: true });
  assert(!existsSync(join(base, done)));
  const interrupted = query(project, 'plan').runId;
  const expired = query(project, 'plan', '--session', '{"artifacts":{"plans":"old"}}').runId;
  const active = query(project, 'plan').runId;
  const unknown = query(project, 'plan').runId;
  write(join(base, unknown, 'user-file'), 'other');
  const unrelated = write(join(base, 'notes'), 'untouched');
  const { context } = await module('context');
  const original = Date.now;
  Date.now = () => epoch;
  try {
    context('plan', { start: project, runId: active }, () => {
      advance(day - 1);
      assert.equal(query(project, 'plan', '--run-id', interrupted).runId, interrupted);
      advance(2);
      const independent = query(project, 'work');
      assert.notEqual(independent.runId, active);
      assert.equal(independent.stats.parsed, 1);
      assert.match(run(project, 1, '--complete-context', active), /busy/);
      assert.match(run(project, 1, '--context', 'plan', '--run-id', active), /busy/);
      assert(existsSync(state(active)));
      assert(!existsSync(state(expired)));
      assert(existsSync(state(interrupted)));
      assert(existsSync(state(unknown)));
      assert.equal(read(join(base, unknown, 'user-file')), 'other');
      const fresh = query(project, 'plan', '--run-id', expired);
      assert.notEqual(fresh.runId, expired);
      assert.equal(fresh.stats.parsed, 1);
      assert.equal(fresh.values['artifacts.plans'], join(project, 'local'));
      Date.now = () => epoch + day + 1;
    });
  } finally { Date.now = original; }
  assert.equal(query(project, 'plan', '--run-id', active).runId, active);
  for (const file of [plans, trust, unrelated]) assert.equal(read(file), 'untouched');
  assert.deepEqual(readdirSync(join(base, active)), ['context.json']);
});

test('a handoff winning the race between candidate discovery and the cleanup lease stays live', async t => {
  const { home, query, state, base, advance, module } = fixture(t);
  const root = mkdir(join(home, 'app'));
  const { runId } = query(root, 'work');
  const { context } = await module('context');
  const original = fs.mkdirSync;
  const clock = Date.now;
  let renewed;
  try {
    // Stop precisely before acquiring the candidate lease. A separate real
    // process, started just before expiry, publishes its renewed timestamp.
    Date.now = () => epoch + day + 1;
    fs.mkdirSync = (path, ...args) => {
      if (path === join(base, runId, '.busy')) {
        advance(day - 1);
        renewed = query(root, 'ship', '--run-id', runId);
      }
      return original(path, ...args);
    };
    syncBuiltinESMExports();
    context('plan', { start: root });
  } finally {
    fs.mkdirSync = original;
    syncBuiltinESMExports();
    Date.now = clock;
  }
  assert.equal(renewed?.runId, runId);
  assert(existsSync(state(runId)));
  assert.equal(query(root, 'plan', '--run-id', runId).runId, runId);
});

test('private store refuses symlinks, hardlinks, bad modes and modified data without deleting unrelated files', t => {
  const { tmp, home, query, run, state, base, advance } = fixture(t);
  const root = mkdir(join(home, 'project'));
  const outside = mkdir(join(tmp, 'outside'));
  symlinkSync(outside, dirname(base));
  run(root, 1, '--context', 'plan');
  rmSync(dirname(base));
  assert.deepEqual(readdirSync(outside), []);
  const { runId } = query(root, 'plan');
  const args = ['--context', 'plan', '--run-id', runId];
  const dir = join(base, runId);
  const file = state(runId);
  const original = read(file);
  chmodSync(dir, 0o755);
  run(root, 1, ...args);
  chmodSync(dir, 0o700);
  write(file, original.replace('docs/plans', 'forged'));
  assert.match(run(root, 1, ...args), /corrupt/);
  write(file, original);
  renameSync(file, join(outside, 'held'));
  linkSync(join(outside, 'held'), file);
  run(root, 1, ...args);
  rmSync(file);
  symlinkSync(join(outside, 'held'), file);
  run(root, 1, ...args);
  advance(day + 1);
  query(root, 'plan');
  assert.equal(read(join(outside, 'held')), original);
  assert(existsSync(dir));
  renameSync(dir, join(tmp, 'held'));
  symlinkSync(outside, dir);
  run(root, 1, ...args);
  assert.deepEqual(readdirSync(outside), ['held']);
});
