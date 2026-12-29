import { spawnSync } from 'node:child_process';
import { lstatSync, realpathSync, statSync } from 'node:fs';
import { homedir } from 'node:os';
import { basename, dirname, isAbsolute, join } from 'node:path';
import { readConfig } from './config.mjs';
import { validateLayer } from './schema.mjs';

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

// Keep a file's canonical identity separate from its role and from the root
// where a declaration will be used. Missing is not the same as unreadable.
function layer(root, personal = false) {
  const dir = join(root, '.sassywares');
  const file = join(dir, 'config.yaml');
  try {
    const folder = lstatSync(dir, { throwIfNoEntry: false });
    if (!folder) return null;
    if (!folder.isDirectory()) throw new Error('expected a real .sassywares directory');
    const entry = lstatSync(file, { throwIfNoEntry: false });
    if (!entry) return null;
    if (!entry.isFile()) throw new Error('expected a regular configuration file, not a link');
    const { declarations, issues } = readConfig(file);
    const { scope, inherit, git } = declarations;
    const invalid = issues.find(i => ['scope', 'inherit'].includes(i.path[0]));
    if (invalid) throw new Error(`${invalid.path[0]}: ${invalid.reason}`);
    if (scope === 'global' && !personal) throw new Error('global scope is only valid at home');
    const workspace = scope === 'workspace' || git?.repo === 'workspace';
    if (!personal && scope !== 'defaults' && workspace &&
        (scope === 'project' || (git?.repo !== undefined && git.repo !== 'workspace'))) {
      throw new Error('conflicting scope and git.repo');
    }
    const kind = personal ? 'personal' : scope === 'defaults' ? 'defaults' : workspace ? 'workspace' : 'project';
    return { root, file, kind, declarations, issues, cutoff: inherit === false };
  } catch (error) {
    throw new Error(`${file}: ${error.message}`);
  }
}

// A bad base and a bad name both produce issues at repos.<name>. Check
// the key with a valid base so a value error cannot hide a participant.
export function membershipIssue({ path }) {
  return path[0] === 'repos' && (path.length === 1 || validateLayer({ repos: { [path[1]]: 'main' } }).length > 0);
}

// A workspace can name only its immediate children. Neither the child nor
// inherited repos/worktrees maps get to enroll a member in a workspace.
export function memberLayer(workspace, name) {
  if (!name || name === '.' || name === '..' || name.includes('/') ||
      !Object.hasOwn(workspace.declarations.repos ?? {}, name) ||
      workspace.issues.some(i => (i.path.length === 1 || i.path[1] === name) && membershipIssue(i))) {
    throw new Error(`${workspace.file}: invalid membership for ${name}`);
  }
  const root = join(workspace.root, name);
  const entry = lstatSync(root, { throwIfNoEntry: false });
  if (!entry) return null;
  if (!entry.isDirectory() || realpathSync(root) !== root) throw new Error(`${root}: unsafe workspace member`);
  return layer(root);
}

export function discover({ start = process.cwd(), scope = 'project', home = homedir() } = {}) {
  if (!['project', 'workspace'].includes(scope)) throw new Error('scope must be project or workspace');
  if (!isAbsolute(home)) throw new Error('expected an absolute home directory');
  home = realpathSync(home);
  start = realpathSync(start);
  if (!statSync(start).isDirectory()) throw new Error(`${start}: expected a directory`);
  const found = [];
  let projectRoot, workspace, member, child;
  let boundaryOnly = false;
  for (let dir = start; ; child = dir, dir = dirname(dir)) {
    // Personal settings have exactly one slot, even for projects outside HOME.
    const current = dir === home ? null : layer(dir);
    if (current && !boundaryOnly) found.push(current);
    if (current?.kind === 'workspace' && !workspace) {
      const name = child && basename(child);
      const repos = current.declarations.repos;
      const listed = name && repos && typeof repos === 'object' && !Array.isArray(repos) &&
        Object.hasOwn(repos, name) && !current.issues.some(i => i.path[1] === name && membershipIssue(i));
      if (listed && (!projectRoot || projectRoot === child)) {
        member = name;
        projectRoot = child;
      }
      if (!projectRoot || member) workspace = current;
      else if (scope === 'workspace') throw new Error(`${projectRoot}: not a member of ${dir}`);
    }
    if (!projectRoot && (['project', 'workspace'].includes(current?.kind) || isRepo(dir))) projectRoot = dir;
    if (dir === home || dirname(dir) === dir) break;
    // A defaults-only cutoff can sit inside a project. Keep looking for
    // its boundary and immediate workspace parent, never for more settings.
    if (boundaryOnly && projectRoot && (workspace || projectRoot === child)) break;
    if (current?.cutoff && (scope === 'project' || workspace)) {
      if (projectRoot) break;
      boundaryOnly = true;
    }
  }
  projectRoot ??= start;
  if (scope === 'workspace' && !workspace) throw new Error(`${start}: no applicable workspace`);
  const root = scope === 'workspace' ? workspace.root : projectRoot;
  const workspaceRoot = workspace?.root ?? null;
  const identity = { scope, root, projectRoot, workspaceRoot, member: member ?? null };
  // Workspace selection is a separate operation, not permission for a member
  // to inherit through a cutoff. Each view has its own source chain.
  if (!found.at(-1)?.cutoff) {
    const personal = layer(home, true);
    if (personal) found.push(personal);
  }
  function chain(from) {
    const sources = found.slice(from);
    const stop = sources.findIndex(s => s.cutoff);
    return (stop < 0 ? sources : sources.slice(0, stop + 1)).reverse();
  }
  const project = chain(0);
  const active = scope === 'workspace' ? chain(found.indexOf(workspace)) : project;
  return { identity, home, workspace, active, project };
}
