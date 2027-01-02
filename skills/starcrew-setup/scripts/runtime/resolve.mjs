// generated_by: starcrew-setup@1.0.0
import { isDeepStrictEqual } from 'node:util';
import { lstatSync, realpathSync } from 'node:fs';
import { isAbsolute, join, relative, sep } from 'node:path';
import { discover, memberLayer, membershipIssue } from './discovery.mjs';
import { git, isRepo } from './checkout.mjs';
import { digest } from './trust-store.mjs';
import { schema, validateLayer } from './schema.mjs';

const prefix = (a, b) => a.length <= b.length && a.every((key, i) => key === b[i]);
const mapping = value => value !== null && typeof value === 'object' && !Array.isArray(value);
const at = (object, path) => path.reduce((value, key) =>
  mapping(value) && Object.hasOwn(value, key) ? value[key] : undefined, object);
const source = ({ kind, file, root }) => ({ kind, file, root });

// Check every existing prefix, including dangling links before a missing leaf.
// This describes today's path, not a grant to use it later.
function contained(root, name) {
  const target = join(root, name);
  let current = root;
  for (const part of relative(root, target).split(sep)) {
    current = join(current, part);
    if (!lstatSync(current, { throwIfNoEntry: false })) break;
    const rel = relative(root, realpathSync(current));
    if (rel === '..' || rel.startsWith(`..${sep}`) || isAbsolute(rel)) {
      throw new Error(`path escapes ${root}: ${name}`);
    }
  }
  return target;
}

function anchor(shape, value, root, home) {
  if (value === null || value === false) return value;
  if (shape === 'paths') return value.map(item => contained(root, item));
  if (shape === 'adapter' && value.startsWith('script:')) return `script:${contained(root, value.slice(7))}`;
  if (shape === 'parent') {
    if (value.startsWith('~/')) return join(home, value.slice(2));
    if (isAbsolute(value)) return value;
  }
  return ['path', 'recipe', 'parent'].includes(shape) ? contained(root, value) : value;
}

function override(kind, declarations) {
  const issues = validateLayer(declarations);
  function visit(rule, value, path) {
    if (rule.inherit === 'local') issues.push({ path, reason: 'cannot override source identity or topology' });
    else if (mapping(value)) {
      for (const key of Object.keys(value)) {
        const child = rule.item ?? (Object.hasOwn(rule.fields ?? {}, key) && rule.fields[key]);
        if (child) visit(child, value[key], [...path, key]);
      }
    }
  }
  visit(schema, declarations, []);
  if (issues.length) throw new Error(`${kind}: ${issues[0].path.join('.')}: ${issues[0].reason}`);
  return { kind, declarations, issues };
}

// A coordinated workspace owns shared decisions. Check explicit requirements
// in selected members (all declared members when starting at the workspace).
// Do not promote their values into the workspace's policy or membership.
function participants({ identity, workspace, project }, cache) {
  if (identity.scope !== 'workspace') return { members: [] };
  if (identity.member) return { members: project.filter(layer => layer.root === identity.projectRoot) };
  const repos = workspace.declarations.repos;
  const invalid = workspace.issues.filter(membershipIssue);
  const members = [];
  for (const name of mapping(repos) ? Object.keys(repos) : []) {
    if (invalid.some(i => i.path[1] === name)) continue;
    const layer = memberLayer(workspace, name, cache);
    if (layer) members.push(layer);
  }
  return { members, membershipError: invalid[0] };
}

export function resolveConfig(options = {}, cache, verifyingPrimary = false) {
  const context = discover(options, cache, primary => {
    if (verifyingPrimary) throw new Error('cannot verify managed workspace: recursive primary');
    // A managed workspace can inherit the pool convention. Never consult the
    // editable group copy or the unrelated physical parents of its checkout.
    const config = resolveConfig({ start: primary, scope: 'workspace', home: options.home }, cache, true);
    return config.get(['worktrees.dir'])['worktrees.dir'];
  });
  const { identity, active, project, home, workspace } = context;
  const { root, projectRoot, workspaceRoot, member } = identity;
  const overrides = options.cleanup ? [] : ['session', 'request'].filter(k => options[k] !== undefined)
    .map(k => override(k, options[k]));
  const { members, membershipError } = participants(context, cache);
  const issues = [];
  const blocked = [];
  const leaves = [];
  const layers = [...new Set([...active, ...project, ...members])];
  for (const layer of layers) {
    for (const issue of layer.issues) issues.push({ ...issue, source: source(layer) });
  }
  function problem(path, reason, layer) {
    const issue = { path, reason, source: source(layer) };
    issues.push(issue);
    blocked.push(issue);
  }

  // The member's workspace base is a convention for that repo, not an
  // inherited repos map. A repo's own mapping still overrides it.
  const repoLayers = [...project];
  if (member && project.includes(workspace)) {
    const base = workspace.declarations.repos[member];
    const issue = workspace.issues.find(i => i.path[0] === 'repos' && i.path[1] === member);
    repoLayers.splice(project.indexOf(workspace) + 1, 0, {
      ...source(workspace), from: ['repos', member], declarations: { git: { base_map: { '*': base } } },
      issues: issue ? [{ path: ['git', 'base_map', '*'], reason: issue.reason }] : [],
    });
  }
  const repo = isRepo(projectRoot);
  const concepts = lstatSync(join(root, 'CONCEPTS.md'), { throwIfNoEntry: false })?.isFile() ?? false;
  const remote = at(project.find(l => l.root === projectRoot && l.kind === 'project')?.declarations,
    ['git', 'repo']) ?? 'origin';
  const ref = typeof remote === 'string' ? `refs/remotes/${remote}/` : null;
  const remoteHead = repo && typeof remote === 'string' && !['workspace', 'none'].includes(remote)
    ? git(projectRoot, 'symbolic-ref', '--quiet', ref + 'HEAD') : null;
  function defaults(rule, path) {
    if (rule.owner === 'workspace' && root !== workspaceRoot) return null;
    if (path.join('.') === 'git.repo') {
      if (root === workspaceRoot) return 'workspace';
      if (!repo) return 'none';
    }
    if (rule.probe === 'root-concepts' && concepts) {
      return 'CONCEPTS.md';
    }
    return rule.fallback;
  }

  // Walk the schema, not flattened dotted strings. Every leaf has its own
  // chain; an invalid map blocks its descendants until individually replaced.
  function build(rule, path, local = false) {
    local ||= rule.inherit === 'local';
    const repoOwned = !local && rule.owner === 'repo';
    const ownerRoot = repoOwned ? projectRoot : root;
    const chain = repoOwned ? repoLayers : active;
    let sources = local ? chain.filter(l => l.root === root && ['workspace', 'project'].includes(l.kind)) : chain;
    if (rule.owner === 'workspace' && root !== workspaceRoot) sources = [];
    else if (!local) sources = [...sources, ...overrides];
    const shared = !local && rule.owner === 'shared';
    const compare = shared ? members : [];
    if (shared && membershipError) {
      problem(path, `${membershipError.path.join('.')}: ${membershipError.reason}`, workspace);
    }
    const mapRule = rule.fields || rule.item;
    const history = mapRule ? null : [];
    let invalid;
    for (const layer of sources) {
      const value = at(layer.declarations, path);
      const error = layer.issues.find(i => prefix(i.path, path));
      if (value === undefined && !error) continue;
      invalid = error && { ...error, path, source: source(layer) };
      history?.push({ ...source(layer), path: layer.from ?? path, ...(error ? { error: error.reason } : { value }) });
    }
    if (invalid) blocked.push(invalid);
    if (mapRule) {
      const result = Object.create(null);
      const keys = new Set(Object.keys(rule.fields ?? {}));
      for (const layer of [...sources, ...compare]) {
        const map = at(layer.declarations, path);
        if (rule.item && mapping(map)) for (const key of Object.keys(map)) keys.add(key);
        for (const issue of layer.issues) {
          const unknown = rule.fields && issue.path.length === path.length + 1 &&
            !Object.hasOwn(rule.fields, issue.path.at(-1));
          if ((unknown && prefix(path, issue.path)) || (compare.includes(layer) && prefix(issue.path, path))) {
            blocked.push({ ...issue, source: source(layer) });
          }
        }
      }
      if (rule.probe === 'remote-default' && !keys.has('*') && !invalid && remoteHead?.startsWith(ref)) {
        result['*'] = remoteHead.slice(ref.length);
        const key = [...path, '*'];
        const probe = { kind: 'probe', root: projectRoot, path: key, value: result['*'] };
        leaves.push({ path: key, root: ownerRoot, owner: rule.owner, trust: rule.item.trust,
          source: probe, history: [probe], cutoff: chain[0]?.cutoff ? chain[0].file : null });
      }
      for (const key of keys) {
        const value = build(rule.item ?? rule.fields[key], [...path, key], local);
        if (value !== null) result[key] = value;
      }
      return result;
    }
    const fallback = defaults(rule, path);
    const baseline = { kind: rule.probe && fallback !== rule.fallback ? 'probe' : 'suite', path, value: fallback };
    if (!history.length) history.push(baseline);
    const winner = history.at(-1);
    // Compare declared requirements, not an ephemeral branching token.
    if (compare.length) {
      const policy = history.findLast(h => h.kind !== 'session' && h.kind !== 'request') ?? baseline;
      for (const layer of compare) {
        const requirement = at(layer.declarations, path);
        const error = layer.issues.find(i => prefix(i.path, path));
        if (error || (requirement !== undefined && !isDeepStrictEqual(requirement, policy.value))) {
          problem(path, error?.reason ?? `member conflicts with shared workspace policy at ${root}`, layer);
        }
      }
    }
    leaves.push({ path, root: ownerRoot, shape: rule.shape, owner: rule.owner, trust: rule.trust, when: rule.when,
      source: winner, history, cutoff: chain[0]?.cutoff ? chain[0].file : null });
    return invalid ? null : winner.value;
  }
  // Cache the unanchored merge, not a checkout, path verdict, probe or grant.
  // Recompute discovery and all dynamic inputs even on an unchanged handoff.
  // Primary verification shares parsed layers, never the active merge slot.
  const modelCache = !verifyingPrimary && cache;
  const key = modelCache && digest(JSON.stringify([schema, context, members, overrides, repo, concepts, remoteHead]));
  let values;
  if (modelCache && modelCache.model?.key === key) {
    const saved = structuredClone(modelCache.model);
    ({ values } = saved);
    issues.push(...saved.extra);
    blocked.push(...saved.blocked);
    leaves.push(...saved.leaves);
    modelCache.stats.reused = true;
  } else {
    const count = issues.length;
    values = build(schema, []);
    if (modelCache) modelCache.model = structuredClone({ key, values, leaves, blocked, extra: issues.slice(count) });
  }
  for (const leaf of leaves) {
    const { path, shape } = leaf;
    delete leaf.shape;
    const value = at(values, path);
    if (value === undefined) continue;
    try {
      // Both path queries and trust snapshots use this owner. Managed
      // lifecycle scripts live in the primary, not in a mutable run copy.
      if (leaf.trust === 'lifecycle' && context.move?.managed) leaf.root = context.logical;
      if (path[0] === 'worktrees' && path[1] === 'repos') leaf.root = contained(leaf.root, path[2]);
      at(values, path.slice(0, -1))[path.at(-1)] = anchor(shape, value, leaf.root, home);
    } catch (error) {
      problem(path, error.message, leaf.source);
    }
  }
  // A secondary map is never evidence that a project belongs to the workspace.
  for (const [section, key] of [['worktrees', 'repos'], ['dogfood', 'recipes']]) {
    for (const name of Object.keys(values[section][key])) {
      if (!Object.hasOwn(values.repos, name)) {
        const path = [section, key, name];
        problem(path, 'not a declared workspace member', workspace);
      }
    }
  }
  for (const key of Object.keys(values.tickets.operations)) {
    if (!values.tickets.tracker) {
      const path = ['tickets', 'operations', key];
      problem(path, 'tickets.tracker is required', leaves.find(l => prefix(path, l.path)).source);
    }
  }
  function query(key, mode) {
    const path = Array.isArray(key) ? key : key.split('.');
    const hit = blocked.find(issue => prefix(issue.path, path) || (mode !== 'paths' && prefix(path, issue.path)));
    if (hit) throw new Error(`${hit.source.file ?? hit.source.kind}: ${hit.path.join('.')}: ${hit.reason}`);
    const value = at(values, path);
    const matches = l => prefix(path, l.path);
    if (!path.length || (value === undefined && !leaves.some(matches))) throw new Error(`${key}: unknown or absent key`);
    // Enumerate declarations, including invalid winners, without reading
    // sibling values. An omitted point is not an explicit empty list.
    if (mode === 'paths') return leaves.filter(l => matches(l) &&
      (l.source.kind !== 'suite' || blocked.some(issue => prefix(issue.path, l.path)))).map(l => l.path.slice());
    return mode === 'explain' ? { key, value: value ?? null, leaves: leaves.filter(matches) } : value ?? null;
  }
  const describe = l => ({ ...source(l), cutoff: l.cutoff });
  return {
    identity, issues, move: context.move, logical: context.logical, layers: { active: active.map(describe), project: project.map(describe) },
    // Retargeting PRs must not make a shared or remote base look like a
    // reusable feature branch. Respect cutoffs when protecting a member base.
    isBase(branch) {
      return !!branch && (Object.values(query('git.base_map')).includes(branch) ||
        (member && project.includes(workspace) && workspace.declarations.repos[member] === branch) ||
        remoteHead === ref + branch);
    },
    // Keep segment boundaries (including dots in hook patterns). Consumers
    // must still query the leaf: invalid dependencies may block its use.
    permissionPaths() {
      return leaves.filter(l => !['identity', 'retired', 'preference'].includes(l.trust))
        .map(l => l.path.slice());
    },
    declaredPaths(key) { return query(key, 'paths'); },
    get(keys) { return Object.fromEntries(keys.map(key => [key, query(key)])); },
    explain(key) { return query(key, 'explain'); },
  };
}
