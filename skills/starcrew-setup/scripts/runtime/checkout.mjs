// generated_by: starcrew-setup@1.0.0
import { spawnSync } from 'node:child_process';
import { lstatSync, readFileSync, realpathSync } from 'node:fs';
import { basename, dirname, isAbsolute, join, relative, sep } from 'node:path';
import { digest } from './trust-store.mjs';

// Local probes only. An inherited GIT_DIR or a caller's working tree must not
// redirect identity or branch discovery to a different checkout.
export function git(root, ...args) {
  const env = Object.fromEntries(Object.entries(process.env).filter(([k]) => !k.startsWith('GIT_')));
  const result = spawnSync('git', ['-C', root, ...args], {
    encoding: 'utf8', timeout: 5000, env: { ...env, GIT_CONFIG_NOSYSTEM: '1', GIT_CONFIG_GLOBAL: '/dev/null' },
  });
  if (result.error) throw result.error;
  return result.status === 0 ? result.stdout.replace(/\n$/, '') : null;
}

export function isRepo(root) {
  if (!lstatSync(join(root, '.git'), { throwIfNoEntry: false })) return false;
  if (git(root, 'rev-parse', '--show-toplevel') !== root) {
    throw new Error(`${root}: cannot verify Git root`);
  }
  return true;
}

const stat = path => lstatSync(path, { throwIfNoEntry: false });
const marker = root => join(root, '.sassywares', 'workspace-worktree');

function metadata(path) {
  const info = stat(path);
  if (!info?.isFile() || info.size > 4 * 1024 * 1024 || realpathSync(path) !== path) {
    throw new Error(`unsafe checkout metadata: ${path}`);
  }
  return readFileSync(path, 'utf8').replace(/\n$/, '');
}

// Neither a .git file, the caller's environment nor an editable manifest is
// proof of ancestry. Require Git's reciprocal registration in the primary.
export function primaryOf(root) {
  if (!isRepo(root)) throw new Error(`missing checkout: ${root}`);
  const dot = join(root, '.git');
  if (stat(dot).isDirectory()) {
    if (stat(join(dot, 'commondir'))) throw new Error(`unexpected Git common directory: ${root}`);
    return root;
  }
  const admin = git(root, 'rev-parse', '--absolute-git-dir');
  const common = git(root, 'rev-parse', '--path-format=absolute', '--git-common-dir');
  if (!admin || !common || !stat(dot).isFile()) throw new Error(`invalid Git checkout: ${root}`);
  // A submodule or separate git-dir is not a linked worktree.
  if (admin === common) return root;
  const primary = dirname(common);
  if (basename(common) !== '.git' || realpathSync(admin) !== admin ||
      dirname(admin) !== join(common, 'worktrees') ||
      metadata(join(admin, 'gitdir')) !== dot || !isRepo(primary) ||
      git(primary, 'rev-parse', '--absolute-git-dir') !== common ||
      !git(primary, 'worktree', 'list', '--porcelain', '-z')?.split('\0').includes('worktree ' + root)) {
    throw new Error(`unregistered linked checkout: ${root}`);
  }
  return primary;
}

function managed(root, selected, home, readPrimary) {
  const fail = () => { throw new Error(`cannot verify managed workspace: ${root}`); };
  const primary = metadata(join(marker(root), 'identity'));
  if (!isAbsolute(primary) || realpathSync(primary) !== primary ||
      metadata(join(dirname(root), '.workspace')) !== primary ||
      root.startsWith(primary + sep) || primary.startsWith(dirname(root) + sep)) fail();
  const workspace = readPrimary(primary);
  if (workspace?.kind !== 'workspace' || stat(join(primary, '.git')) ||
      workspace.issues.some(i => i.path[0] === 'repos' || i.path[0] === 'worktrees' && i.path[1] === 'dir')) fail();
  const setting = workspace.pool ?? workspace.declarations.worktrees?.dir ?? '~/.sassywares/worktrees';
  if (typeof setting !== 'string') fail();
  const dir = setting.startsWith('~/') ? join(home, setting.slice(2)) :
    isAbsolute(setting) ? setting : join(primary, setting);
  const name = basename(primary);
  if (dirname(dirname(root)) !== realpathSync(dir) || !workspaceName(dirname(root), primary)) fail();
  const rows = metadata(join(marker(root), 'manifest.tsv')).split('\n').map(line => line.split('\t'));
  function field(key) {
    const hits = rows.filter(row => row[0] === key);
    if (hits.length !== 1 || hits[0].length !== 2) fail();
    return hits[0][1];
  }
  const branch = field('branch');
  if (field('schema') !== '2' || field('kind') !== 'workspace-worktree' ||
      field('primary') !== primary || field('workspace') !== name || field('status') !== 'complete' ||
      field('slug') !== basename(root) || !branch ||
      branch.replace(/[/ ]+/g, '-').replace(/[^A-Za-z0-9._-]/gu, '-') !== basename(root)) fail();
  const members = new Set();
  let working = false;
  for (const row of rows.filter(row => row[0] === 'member')) {
    const [, role, repo, , , path] = row;
    if (row.length !== 6 || !['working', 'supporting'].includes(role) || members.has(repo) ||
        !repo || repo === '.' || repo === '..' || repo.includes('/') ||
        !Object.hasOwn(workspace.declarations.repos ?? {}, repo) ||
        !Object.hasOwn(workspace.declarations.worktrees?.repos ?? {}, repo) || path !== join(root, repo) ||
        realpathSync(path) !== path || primaryOf(path) !== join(primary, repo)) fail();
    const ref = git(path, 'symbolic-ref', '-q', 'HEAD');
    if (role === 'working' ? ref !== 'refs/heads/' + branch : ref !== null) fail();
    working ||= role === 'working';
    members.add(repo);
  }
  if (!working || (selected && !members.has(selected))) fail();
  return { active: root, primary, managed: true, members: [...members] };
}

// A generic .workspace file is not a managed marker. Only the toolbox's
// owner path and matching pool name corroborate a missing group identity.
function workspaceHome(dir) {
  const file = join(dir, '.workspace');
  const entry = stat(file);
  if (!entry?.isFile() || entry.size > 4096) return false;
  const primary = metadata(file);
  return isAbsolute(primary) && workspaceName(dir, primary);
}

function workspaceName(dir, primary) {
  const name = basename(primary);
  return basename(dir) === name || basename(dir) === name + '-' + digest(primary).slice(0, 6);
}

// Ordinary nested repositories own their identities, but don't end the
// search for the enclosing checkout's logical ancestry switch.
export function checkout(start, home, readPrimary) {
  let nested;
  for (let dir = start; dir !== home; dir = dirname(dir)) {
    const parent = dirname(dir);
    if (stat(marker(dir))) return { ...managed(dir, null, home, readPrimary), nested };
    if (workspaceHome(parent)) throw new Error(`missing managed workspace identity: ${dir}`);
    if (stat(join(dir, '.git'))) {
      // Verify the selected member even if its linked .git was replaced.
      if (stat(marker(parent)) || workspaceHome(dirname(parent))) {
        return { ...managed(parent, basename(dir), home, readPrimary), nested };
      }
      const primary = primaryOf(dir);
      if (primary !== dir) return { active: dir, primary, managed: false, nested };
      nested = dir;
    }
    if (dir === parent) break;
  }
  return null;
}

export function logicalRoot(move, path) {
  if (!move || (path !== move.active && !path.startsWith(move.active + sep))) return path;
  if (move.nested && (path === move.nested || path.startsWith(move.nested + sep))) return path;
  const primary = join(move.primary, relative(move.active, path));
  if (realpathSync(primary) !== primary) throw new Error(`unsafe logical project: ${primary}`);
  return primary;
}
