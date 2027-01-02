// generated_by: starcrew-setup@1.0.0
// A projection, not a workflow engine. The host owns approval, execution,
// downstream inputs and completion. No action accepts this output as a grant.
import { lstatSync, realpathSync } from 'node:fs';
import { homedir } from 'node:os';
import { join } from 'node:path';
import { git, isRepo } from './checkout.mjs';
import { resolveConfig } from './resolve.mjs';
import { withRun } from './run-store.mjs';
import { digest } from './trust-store.mjs';
import { patternFor } from './branch.mjs';
import { hookPath } from './actions.mjs';
import { permissionHints } from './trust.mjs';

const plans = ['artifacts.plans'];
const repo = ['git.repo'];
const commit = [...repo, 'commit.branch'];
const branch = [...commit, 'worktrees.enabled'];
const pr = ['pr.babysit'];
const worktree = ['worktrees.enabled', 'worktrees.dir'];
const operations = {
  plan: plans, goal: plans, work: [...plans, ...branch], debug: branch, branch,
  ship: commit, commit, pr, babysit: pr, worktree, cleanup: worktree,
  ticket: ['tickets.tracker'], dogfood: ['dogfood.enabled', 'dogfood.recipe', 'dogfood.reports',
    'dogfood.timeout', 'dogfood.keep'],
  docs: ['artifacts.handbooks', 'artifacts.concepts'], strategy: ['artifacts.strategy'],
  compound: ['knowledge.write', 'artifacts.solutions'], sketch: ['artifacts.sketches'],
  scout: ['knowledge.read'], setup: repo, overview: repo,
  review: [], validate: [], simplify: [], cycle: [], handoff: [],
};

function binding(config) {
  const dir = config.logical;
  const info = lstatSync(dir);
  const dot = lstatSync(join(dir, '.git'), { throwIfNoEntry: false });
  if (!info.isDirectory() || realpathSync(dir) !== dir) throw new Error('unverified logical root');
  return digest(JSON.stringify([realpathSync(homedir()), config.identity.scope, dir,
    info.dev, info.ino, dot?.dev, dot?.ino]));
}

function matches(pattern, branch) {
  return pattern === '*' || (pattern.endsWith('*') ? branch?.startsWith(pattern.slice(0, -1)) : pattern === branch);
}

// The actual branch, HEAD, target base and applicable hooks are never cached.
function head(config) {
  const root = config.identity.projectRoot;
  if (!isRepo(root)) return null;
  const ref = git(root, 'symbolic-ref', '--quiet', 'HEAD');
  const branch = ref?.startsWith('refs/heads/') ? ref.slice(11) : null;
  const sha = git(root, 'rev-parse', '--verify', '--quiet', 'HEAD');
  if (!branch && !sha) throw new Error('unverifiable Git HEAD');
  const map = config.get(['git.base_map'])['git.base_map'];
  const key = patternFor(Object.keys(map), branch);
  const position = !branch ? 'detached' : config.isBase(branch) ? 'base'
    : key === undefined ? 'unknown' : 'topic';
  return { branch, sha, position, base: key === undefined ? null : map[key] };
}

function relevant(operation, gitState, path, route) {
  const [group, name, pattern] = path;
  if (operation === 'ship') {
    if (route === 'no-delivery' || route === 'coordinate-members') return false;
    if (route === 'check-direct-push') return group === 'commit' || (group === 'hooks' && name === 'push' &&
      matches(pattern, gitState?.branch));
    return group === 'pr' || (group === 'hooks' && name === 'pr' && matches(pattern, gitState?.branch));
  }
  switch (group) {
    case 'pr': return ['pr', 'babysit'].includes(operation);
    case 'tickets': return operation === 'ticket';
    case 'worktrees': return operation === 'cleanup'
      ? name === 'prune' || path.at(-1) === 'remove'
      : operation === 'worktree' && path.at(-1) === 'create';
    case 'hooks': {
      if (name === 'goal') return operation === 'goal';
      const event = name === operation || (operation === 'babysit' && name === 'pr');
      return event && matches(pattern, gitState?.branch);
    }
    default: return false;
  }
}

function decisions(config, operation, start) {
  const keys = operations[operation];
  const values = config.get(operation === 'dogfood' && config.identity.root === config.identity.workspaceRoot
    ? [...keys.filter(key => key !== 'dogfood.recipe'), 'dogfood.recipes', 'repos'] : keys);
  const checkout = ['plan', 'goal', 'work', 'debug', 'branch', 'commit', 'ship', 'pr', 'babysit',
    'worktree', 'cleanup'].includes(operation) ? head(config) : undefined;
  let route;
  if (operation === 'ship') {
    if (values['git.repo'] === 'none') route = 'no-delivery';
    else if (values['git.repo'] === 'workspace' && !config.identity.member) route = 'coordinate-members';
    else if (values['commit.branch'] === 'current') route = 'check-direct-push';
    else {
      route = 'prepare-pr';
      Object.assign(values, config.get(pr));
    }
  }
  const { rows, blocked } = permissionHints(config, start, operation === 'cleanup', path => {
    if (!relevant(operation, checkout, path, route)) return false;
    if (path[0] !== 'hooks' || path[1] === 'goal') return true;
    return hookPath(config, path[1], path[3], checkout?.branch)?.[2] === path[2];
  });
  const permissions = rows.map(({ id, permission, allowed }) => ({
    path: permission.path, id, check: allowed ? 'revalidate' : 'review',
  }));
  for (const { path } of blocked) permissions.push({ path, check: 'blocked' });
  if (operation === 'cleanup') {
    const prune = permissions.find(row => row.path[1] === 'prune');
    route = values['worktrees.enabled'] && prune && prune.check !== 'blocked' ? 'check-prune' : 'retain';
  } else if (operation === 'ticket') {
    route = !values['tickets.tracker'] ? 'none' : permissions.length ? 'check-adapters' : 'generic';
  }
  return { operation, ...config.identity, logicalRoot: config.logical, values, checkout, route,
    ...(permissions.length ? { permissions } : {}) };
}

export const knownOperation = name => Object.hasOwn(operations, name);
export const completeContext = runId => withRun(runId, null, true);

export function context(operation, { start = process.cwd(), scope = 'project', request, session, runId } = {}, report) {
  if (!knownOperation(operation)) throw new Error('unknown context operation');
  return withRun(runId, prior => {
    // Content (not mtime) and path. Bump the store format for decoder changes.
    // Only retain layers actually encountered on this handoff.
    const previous = new Map(prior?.layers);
    const layers = new Map();
    const stats = { parsed: 0, hits: 0, reused: false };
    const cache = {
      stats, model: prior?.model,
      layer(file, source, parse) {
        const hash = digest(source);
        let entry = layers.get(file) ?? previous.get(file);
        if (entry?.hash !== hash) {
          entry = { hash, data: parse(source) };
          stats.parsed++;
        } else stats.hits++;
        layers.set(file, entry);
        return entry.data;
      },
    };
    session ??= prior?.session;
    const config = resolveConfig({ start, scope, session, request, cleanup: operation === 'cleanup' }, cache);
    const key = binding(config);
    if (prior && prior.binding !== key) throw new Error('workflow belongs to another project or scope');
    const output = decisions(config, operation, start);
    report?.(stats);
    return { output, binding: key, session, layers: [...layers], model: cache.model };
  });
}
