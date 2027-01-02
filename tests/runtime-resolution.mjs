import assert from 'node:assert/strict';
import { execFileSync, spawnSync } from 'node:child_process';
import { mkdirSync, mkdtempSync, realpathSync, rmSync, symlinkSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';
import { resolveConfig } from '../skills/starcrew-setup/scripts/runtime/resolve.mjs';

const detector = fileURLToPath(new URL('../skills/starcrew-setup/scripts/detect.sh', import.meta.url));
function fixture(t) {
  const tmp = realpathSync(mkdtempSync(join(tmpdir(), 'runtime resolution ')));
  t.after(() => rmSync(tmp, { recursive: true, force: true }));
  function dir(...parts) {
    const root = join(...parts);
    mkdirSync(root, { recursive: true });
    return root;
  }
  const home = dir(tmp, 'home');
  const env = { ...process.env, HOME: home, GIT_CONFIG_NOSYSTEM: '1', GIT_CONFIG_GLOBAL: '/dev/null' };
  function git(root, ...args) {
    execFileSync('git', ['-C', root, ...args], { env, timeout: 5000 });
  }
  function repo(root) {
    git(root, 'init', '-q', '-b', 'main');
    git(root, 'init', '-q', '--bare', '-b', 'main', join(tmp, 'origin.git'));
    git(root, 'remote', 'add', 'origin', join(tmp, 'origin.git'));
    return root;
  }
  function config(root, yaml) {
    const file = join(dir(root, '.sassywares'), 'config.yaml');
    writeFileSync(file, yaml);
    return file;
  }
  function resolve(start, scope = 'project', options = {}) {
    return resolveConfig({ start, home, scope, ...options });
  }
  function run(start, code, ...args) {
    const { status, stdout, stderr } = spawnSync('bash', [detector, '--root', start, ...args], {
      env, encoding: 'utf8', timeout: 5000,
    });
    assert.equal(status, code, `${args}: ${stdout} ${stderr}`);
    if (code) assert.equal(stdout, '');
    return { output: stdout && JSON.parse(stdout), stderr };
  }
  return { home, tmp, dir, git, repo, config, resolve, run };
}

test('home never establishes a project or workspace; applies once inside and outside home', t => {
  const { home, tmp, dir, git, repo, config, resolve } = fixture(t);
  const file = config(home, 'git: {repo: workspace}\nrepos: {outside: stale}\npr: {merge: true}');
  const plain = dir(home, 'plain', 'sub');
  assert.equal(resolve(plain).identity.root, plain);
  assert.throws(() => resolve(plain, 'workspace'), /no applicable workspace/);
  const root = repo(dir(tmp, 'outside'));
  git(root, '-c', 'user.name=Test', '-c', 'user.email=test@example.invalid', 'commit', '-qm', 'init', '--allow-empty');
  git(root, 'update-ref', 'refs/remotes/origin/main', 'HEAD');
  git(root, 'symbolic-ref', 'refs/remotes/origin/HEAD', 'refs/remotes/origin/main');
  const sub = dir(root, 'src', 'nested');
  const view = resolve(sub);
  assert.equal(view.identity.root, root);
  assert.equal(view.identity.workspaceRoot, null);
  assert.deepEqual(view.explain('pr.merge'), resolve(root).explain('pr.merge'));
  const leaf = view.explain('pr.merge').leaves[0];
  assert.equal(leaf.source.file, file);
  assert.equal(leaf.source.kind, 'personal');
  assert.equal(leaf.trust, 'merge');
  assert.equal(leaf.history.length, 1);
  assert.equal(Object.hasOwn(leaf, 'approved'), false);
  assert.equal(view.explain('git.repo').value, 'origin');
  assert.equal(view.explain('git.base_map.*').value, 'main');
  assert.deepEqual(Object.keys(view.explain('repos').value), []);
  assert.equal(resolve(plain).explain('git.repo').value, 'none');
  rmSync(file);
  assert.equal(resolve(sub).explain('pr.merge').value, false);
  assert.equal(resolve(sub).explain('pr.merge').leaves[0].source.kind, 'suite');
});

test('defaults at arbitrary depths, maps, explicit false, lists, refreshed sources and active paths', t => {
  const { home, dir, repo, config, resolve } = fixture(t);
  const org = dir(home, 'Clients');
  const dept = dir(org, 'a', 'b', 'c', 'd');
  const root = repo(dir(dept, 'x', 'product'));
  const sub = dir(root, 'src', 'nested');
  config(home, 'knowledge: {read: [one, one, two], write: true}\npr: {merge: true}');
  config(org, `scope: defaults
artifacts: {plans: plans}
git: {repo: ignored, base_map: {"release/1.0/*": stable, "*": parent}}
pr: {babysit: false, merge: false}
hooks: {pr: {"*": {after_merge: [one, two], before_create: [three]}}}`);
  assert.equal(resolve(dept).identity.root, dept);
  assert.deepEqual(resolve(sub).explain('knowledge.read').value, ['one', 'one', 'two'].map(p => join(root, p)));
  const intermediate = config(dept, 'scope: defaults\npr: {merge: true}\nknowledge: {write: false}');
  const local = config(root, `knowledge: {read: []}
git: {base_map: {"*": local}}
pr: {merge: false}
hooks: {pr: {"*": {after_merge: []}}}`);
  const view = resolve(sub);
  assert.deepEqual(view.identity, resolve(root).identity);
  assert.equal(view.identity.root, root);
  assert.equal(view.explain('git.repo').value, 'origin');
  assert.equal(view.explain('git.base_map.*').value, 'local');
  assert.equal(view.explain(['git', 'base_map', 'release/1.0/*']).value, 'stable');
  assert.equal(view.explain('artifacts.plans').value, join(root, 'plans'));
  assert.deepEqual(view.explain('knowledge.read').value, []);
  assert.equal(view.explain('knowledge.write').value, false);
  assert.deepEqual(view.explain('hooks.pr.*.after_merge').value, []);
  assert.deepEqual(view.explain('hooks.pr.*.before_create').value, ['three']);
  assert.equal(view.explain('pr.babysit').value, false);
  const leaf = view.explain('pr.merge').leaves[0];
  assert.deepEqual(leaf.history.map(s => s.value), [true, false, true, false]);
  assert.equal(leaf.source.file, local);
  rmSync(local);
  assert.equal(resolve(sub).explain('pr.merge').value, true);
  writeFileSync(intermediate, 'scope: defaults\npr: {merge: false}');
  assert.equal(resolve(sub).explain('pr.merge').value, false);
});

test('cutoffs isolate even against unreadable ancestors; lower layers still inherit', t => {
  const { home, dir, config, resolve } = fixture(t);
  config(home, 'not: [');
  const parent = dir(home, 'org');
  const boundary = config(parent, 'scope: defaults\ninherit: false\npr: {babysit: false}');
  const root = dir(parent, 'sub', 'product');
  const sub = dir(root, 'a', 'b');
  config(root, 'scope: project\ngit: {repo: none}\npr: {merge: true}');
  const view = resolve(sub);
  assert.equal(view.identity.root, root);
  assert.equal(view.explain('inherit').value, true);
  assert.equal(view.explain('pr.merge').value, true);
  assert.equal(view.explain('pr.babysit').value, false);
  assert.equal(view.explain('pr.delete_branch').leaves[0].cutoff, boundary);
  config(parent, 'scope: defaults');
  assert.throws(() => resolve(sub), /config.yaml: line/);
  config(parent, 'scope: defaults\ninherit: nope');
  assert.throws(() => resolve(sub), /inherit: expected boolean/);
});

test('a defaults cutoff keeps project and member identity without importing excluded settings', t => {
  const { home, dir, config, resolve } = fixture(t);
  config(home, 'knowledge: {write: false}');
  const ws = dir(home, 'ws');
  const member = dir(ws, 'api');
  const plain = dir(home, 'plain');
  config(ws, 'scope: workspace\nrepos: {api: stable}\npr: {merge: true}');
  config(plain, 'scope: project\ngit: {repo: none}\npr: {merge: true}');
  for (const root of [member, plain]) {
    const sub = dir(root, 'src', 'lib');
    const cutoff = config(join(root, 'src'), 'scope: defaults\ninherit: false\nartifacts: {plans: local-plans}');
    const view = resolve(sub);
    assert.deepEqual(view.identity, resolve(root).identity);
    assert.equal(view.identity.root, root);
    assert.equal(view.identity.member, root === member ? 'api' : null);
    assert.deepEqual(view.layers.active.map(l => l.file), [cutoff]);
    assert.equal(view.explain('pr.merge').value, false);
    assert.equal(view.explain('pr.merge').leaves[0].cutoff, cutoff);
    assert.equal(view.explain('artifacts.plans').value, join(root, 'local-plans'));
    assert.deepEqual(Object.keys(view.explain('git.base_map').value), []);
  }
});

test('workspace membership is local, independent of Git, and not self-enrollable', t => {
  const { home, dir, repo, config, resolve } = fixture(t);
  const ws = dir(home, 'ws');
  const api = dir(ws, 'api');
  const sub = dir(api, 'sub');
  const outsider = repo(dir(ws, 'other'));
  config(home, 'repos: {other: main}\nworktrees: {groups: {all: [other]}}');
  config(ws, 'scope: workspace\nrepos: {api: stable}\nartifacts: {plans: workspace-plans}');
  config(outsider, 'repos: {other: main}\npr: {merge: true}');
  const local = resolve(sub);
  assert.equal(local.identity.root, api);
  assert.equal(local.identity.member, 'api');
  assert.equal(local.explain('git.base_map.*').value, 'stable');
  assert.equal(local.explain('git.repo').value, 'none');
  assert.equal(local.explain('artifacts.plans').value, join(api, 'workspace-plans'));
  assert.equal(local.explain('scope').value, null);
  assert.deepEqual(Object.keys(local.explain('repos').value), []);
  const shared = resolve(sub, 'workspace');
  assert.equal(shared.identity.root, ws);
  assert.equal(shared.identity.projectRoot, api);
  assert.equal(shared.explain('git.repo').value, 'workspace');
  assert.equal(shared.explain('artifacts.plans').value, join(ws, 'workspace-plans'));
  assert.equal(shared.explain('repos.api').value, 'stable');
  assert.deepEqual(Object.keys(shared.explain('worktrees.groups').value), []);
  assert.equal(resolve(outsider).identity.root, outsider);
  assert.throws(() => resolve(outsider, 'workspace'), /not a member/);
  assert.throws(() => resolve(sub, 'project', { request: { repos: { other: 'main' } } }), /cannot override/);
  config(ws, 'scope: workspace\ngit: {repo: none}');
  assert.throws(() => resolve(sub), /conflicting scope/);
});

test('coordinated runs check shared requirements and keep repository base and permissions separate', t => {
  const { home, dir, repo, config, resolve } = fixture(t);
  const ws = dir(home, 'workspace');
  const api = repo(dir(ws, 'api'));
  const sub = dir(api, 'lib');
  config(home, 'pr: {delete_branch: true}');
  config(ws, `git: {repo: workspace}
repos: {api: staging}
commit: {branch: new}
pr: {merge: true}
worktrees: {enabled: true, prune: true}`);
  const local = config(api, `commit: {branch: current}
pr: {merge: false}
worktrees: {prune: false}
git: {base_map: {"*": local}}`);
  assert.equal(resolve(sub).explain('commit.branch').value, 'current');
  for (const from of [ws, sub]) {
    const shared = resolve(from, 'workspace');
    assert.throws(() => shared.explain('commit.branch'), /conflicts with shared/);
    assert.throws(() => shared.explain('worktrees.prune'), /conflicts with shared/);
    assert.equal(shared.explain('worktrees.enabled').value, true);
  }
  const view = resolve(sub, 'workspace');
  assert.equal(view.explain('pr.merge').value, false);
  assert.equal(view.explain('git.base_map.*').value, 'local');
  assert.deepEqual(view.explain('git.base_map.*').leaves[0].history[0].path, ['repos', 'api']);
  writeFileSync(local, 'inherit: false\ncommit: {branch: new}');
  const isolated = resolve(sub, 'workspace');
  assert.equal(isolated.identity.root, ws);
  assert.equal(isolated.explain('commit.branch').value, 'new');
  assert.equal(isolated.explain('pr.merge').value, false);
  assert.equal(isolated.explain('pr.delete_branch').value, false);
  assert.equal(isolated.explain('pr.merge').leaves[0].cutoff, local);
});

test('a malformed member base cannot hide a shared policy conflict', t => {
  const { home, dir, config, resolve } = fixture(t);
  const ws = dir(home, 'ws');
  const api = dir(ws, 'api');
  config(ws, 'scope: workspace\nrepos: {api: false}\ncommit: {branch: new}\nworktrees: {enabled: true}');
  config(api, 'commit: {branch: current}');
  for (const start of [ws, api]) {
    const view = resolve(start, 'workspace');
    assert.throws(() => view.get(['commit.branch']), /conflicts with shared/);
    assert.throws(() => view.explain('repos.api'), /expected branch/);
    assert.equal(view.get(['worktrees.enabled'])['worktrees.enabled'], true);
  }
  assert.throws(() => resolve(api).explain('git.base_map.*'), /expected branch/);
  assert.equal(resolve(api).explain('commit.branch').value, 'current');
  for (const repos of ['broken', '{"../escape": main}']) {
    config(ws, `scope: workspace\nrepos: ${repos}\ncommit: {branch: new}`);
    const view = resolve(ws, 'workspace');
    assert.throws(() => view.explain('commit.branch'), /repos.*(expected a mapping|invalid member key)/);
    assert.equal(view.explain('pr.merge').value, false);
  }
});

test('invalid leaves never fall through; containment covers missing leaves, lists and scripts', t => {
  const { home, dir, config, resolve, run } = fixture(t);
  const root = dir(home, 'root');
  symlinkSync(dir(home, 'root-other'), join(root, 'escape'));
  config(home, 'pr: {merge: true}');
  config(root, `pr: {merge: nope, babysit: true}
artifacts: {plans: escape/missing/sub}
knowledge: {read: [ok, escape]}
tickets: {tracker: Tracker, operations: {read: script:escape/task}}`);
  const view = resolve(root);
  assert.throws(() => view.get(['pr.merge']), /expected boolean/);
  assert.throws(() => view.get(['pr']), /expected boolean/);
  for (const key of ['knowledge.read', 'artifacts.plans', 'tickets.operations.read']) {
    assert.throws(() => view.explain(key), /path escapes/);
  }
  const partial = run(root, 0, '--get', 'pr.babysit');
  assert.match(partial.stderr, /pr.merge: expected boolean/);
  assert.equal(partial.output.values['pr.babysit'], true);
  run(root, 1, '--get', 'pr.merge,pr.babysit');
  config(root, 'pr: broken');
  assert.throws(() => resolve(root).get(['pr.merge']), /expected a mapping/);
  config(root, 'pr: {merge: true, merge: false}');
  assert.match(run(root, 1, '--get', 'knowledge.write').stderr, /duplicate/);
});

test('workspace isolation, inherited errors, literal maps and independent repository overlays', t => {
  const { home, dir, config, resolve } = fixture(t);
  const parent = dir(home, 'org');
  const ws = dir(parent, 'department', 'ws');
  const api = dir(ws, 'api');
  const sub = dir(api, 'sub');
  config(home, 'pr: {merge: true}');
  config(parent, 'scope: defaults\ninherit: false\npr: {babysit: nope}\nknowledge: {write: false}');
  config(ws, `git: {repo: workspace}
repos: {api: trunk}
worktrees: {repos: {api: {create: bin/up, remove: bin/down}, outsider: {}}}
dogfood: {recipes: {api: false}}
commit: {branch: new}`);
  config(api, 'commit: {branch: new}\npr: {merge: false}');
  const view = resolve(sub, 'workspace', { request: { commit: { branch: 'current' } } });
  assert.equal(view.identity.root, ws);
  assert.equal(view.explain('commit.branch').value, 'current');
  assert.equal(view.explain('commit.branch').leaves[0].history[0].value, 'new');
  assert.equal(view.explain('worktrees.repos.api.create').value, join(api, 'bin/up'));
  assert.equal(view.explain('dogfood.recipes.api').value, false);
  assert.throws(() => view.explain('worktrees.repos.outsider'), /not a declared workspace member/);
  assert.equal(view.explain('knowledge.write').value, false);
  assert.throws(() => view.explain('pr.babysit'), /expected boolean/);
  assert.equal(view.explain('pr.merge').value, false);
  assert.equal(view.layers.active[0].kind, 'defaults');
  config(api, 'pr: {babysit: true}');
  const revised = resolve(sub);
  assert.equal(revised.explain('pr.babysit').value, true);
  assert.equal(revised.explain('pr.merge').value, false);
  assert.equal(revised.issues.length, 1); // retain the parent's error for setup
});

test('source links do not lend their identity to a different project', t => {
  const { home, dir, config, resolve } = fixture(t);
  const file = config(home, 'scope: global\npr: {merge: true}');
  const root = dir(home, 'root');
  symlinkSync(file, join(dir(root, '.sassywares'), 'config.yaml'));
  assert.throws(() => resolve(root), /not a link/);
  rmSync(join(root, '.sassywares'), { recursive: true });
  symlinkSync(join(home, '.sassywares'), join(root, '.sassywares'));
  assert.throws(() => resolve(root), /real .sassywares directory/);
});

test('guarded CLI: scope, query, provenance, session/request order, and mode separation', t => {
  const { home, dir, config, run } = fixture(t);
  const root = dir(home, 'root');
  const sub = dir(root, 'sub');
  config(root, 'git: {repo: workspace}\npr: {merge: false}');
  const args = ['--session', '{"pr":{"merge":true}}', '--request', '{"pr":{"merge":false}}'];
  const view = run(sub, 0, '--scope', 'workspace', '--explain', 'pr.merge', ...args).output;
  assert.equal(view.root, root);
  assert.equal(view.value, false);
  assert.deepEqual(view.leaves[0].history.map(h => h.kind), ['workspace', 'session', 'request']);
  assert.deepEqual(run(root, 0, '--get', 'pr.merge,pr.babysit', ...args).output.values,
    { 'pr.merge': false, 'pr.babysit': true });
  run(root, 1, '--get', 'unknown');
  run(root, 1, '--get', 'pr', '--request', '{"pr":{},"pr":{}}');
  for (const extra of [['--explain', 'pr'], ['--get', 'pr'], ['--validate-config'], ['--check'],
    ['--sync', '--write'], ['--scope', 'other'], ['--scope', 'project', '--scope', 'workspace']]) {
    run(root, 2, '--get', 'pr', ...extra);
  }
  // Setup accepts scope for a declaration preview; validation remains exact-file.
  run(root, 2, '--scope', 'workspace', '--validate-config');
  assert.equal(run(root, 0, '--scope', 'workspace', '--get', 'git.repo').output.root, root);
  run(root, 2, '--explain', 'pr,git');
});
