// generated_by: starcrew-setup@1.0.0
import { checkout, isRepo, logicalRoot } from './checkout.mjs';
import { lstatSync, realpathSync, statSync } from 'node:fs';
import { homedir } from 'node:os';
import { basename, dirname, isAbsolute, join } from 'node:path';
import { readConfig } from './config.mjs';
import { validateLayer } from './schema.mjs';

// Keep a file's canonical identity separate from its role and from the root
// where a declaration will be used. Missing is not the same as unreadable.
function layer(root, personal, cache) {
  const dir = join(root, '.sassywares');
  const file = join(dir, 'config.yaml');
  try {
    const folder = lstatSync(dir, { throwIfNoEntry: false });
    if (!folder) return null;
    if (!folder.isDirectory()) throw new Error('expected a real .sassywares directory');
    const entry = lstatSync(file, { throwIfNoEntry: false });
    if (!entry) return null;
    if (!entry.isFile()) throw new Error('expected a regular configuration file, not a link');
    const { declarations, issues } = readConfig(file, cache);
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
export function memberLayer(workspace, name, cache) {
  if (!name || name === '.' || name === '..' || name.includes('/') ||
      !Object.hasOwn(workspace.declarations.repos ?? {}, name) ||
      workspace.issues.some(i => (i.path.length === 1 || i.path[1] === name) && membershipIssue(i))) {
    throw new Error(`${workspace.file}: invalid membership for ${name}`);
  }
  const root = join(workspace.root, name);
  const entry = lstatSync(root, { throwIfNoEntry: false });
  if (!entry) return null;
  if (!entry.isDirectory() || realpathSync(root) !== root) throw new Error(`${root}: unsafe workspace member`);
  return layer(root, false, cache);
}

export function discover({ start = process.cwd(), scope = 'project', home = homedir(), cleanup = false } = {}, cache, primaryPool) {
  if (!(cleanup && scope === 'auto') && !['project', 'workspace'].includes(scope)) throw new Error('scope must be project or workspace');
  if (!isAbsolute(home)) throw new Error('expected an absolute home directory');
  home = realpathSync(home);
  start = realpathSync(start);
  if (!statSync(start).isDirectory()) throw new Error(`${start}: expected a directory`);
  const move = checkout(start, home, primary => {
    const workspace = layer(primary, false, cache);
    if (workspace?.kind === 'workspace' && primaryPool) workspace.pool = primaryPool(primary);
    return workspace;
  });
  // Automatic cleanup can start inside either kind of linked checkout.
  // Select only from verified Git/managed identity, never the editable copy.
  if (cleanup && scope === 'auto') scope = move?.managed ? 'workspace' : 'project';
  if (cleanup && move) {
    if (move.nested) throw new Error('cannot target enclosing checkout for nested repository cleanup');
    if (move.managed && scope === 'project') {
      // Managed teardown is always workspace-owned, never a member script.
      throw new Error('managed cleanup requires workspace scope');
    }
    start = move.primary;
  }
  const activeMove = cleanup ? null : move;
  const found = [];
  let projectRoot, workspace, member, child;
  let boundaryOnly = false;
  for (let dir = start; ; ) {
    // Personal settings have exactly one slot, even for projects outside HOME.
    const current = dir === home ? null : layer(dir, false, cache);
    if (dir === activeMove?.active && activeMove.managed && current?.kind !== 'workspace') {
      throw new Error(`missing active workspace configuration: ${dir}`);
    }
    if (current && !boundaryOnly) found.push(current);
    if (current?.kind === 'workspace' && !workspace) {
      const name = child && basename(child === activeMove?.active ? activeMove.primary : child);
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
    child = dir;
    dir = dirname(dir === activeMove?.active ? activeMove.primary : dir);
  }
  projectRoot ??= start;
  if (scope === 'workspace' && !workspace) throw new Error(`${start}: no applicable workspace`);
  const root = scope === 'workspace' ? workspace.root : projectRoot;
  const workspaceRoot = workspace?.root ?? null;
  const identity = { scope, root, projectRoot, workspaceRoot, member: member ?? null };
  // Workspace selection is a separate operation, not permission for a member
  // to inherit through a cutoff. Each view has its own source chain.
  if (!found.at(-1)?.cutoff) {
    const personal = layer(home, true, cache);
    if (personal) found.push(personal);
  }
  function chain(from) {
    const sources = found.slice(from);
    const stop = sources.findIndex(s => s.cutoff);
    return (stop < 0 ? sources : sources.slice(0, stop + 1)).reverse();
  }
  const project = chain(0);
  const active = scope === 'workspace' ? chain(found.indexOf(workspace)) : project;
  return { identity, home, workspace, active, project, move, logical: logicalRoot(activeMove, root) };
}
