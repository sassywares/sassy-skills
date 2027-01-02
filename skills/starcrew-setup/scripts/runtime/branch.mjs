// generated_by: starcrew-setup@1.0.0
// Compatibility readout. All policy and base-map data comes from resolveConfig;
// --policy is a workflow choice only, never a direct-delivery setting.
import { join } from 'node:path';
import { git, isRepo } from './checkout.mjs';
import { resolveConfig } from './resolve.mjs';

export function patternFor(patterns, name) {
  return patterns.filter(p => p === name || (p.endsWith('*') && (p === '*' || name?.startsWith(p.slice(0, -1)))))
    .sort((a, b) => Number(a.endsWith('*')) - Number(b.endsWith('*')) || b.length - a.length)[0];
}

function decision(remote, position, policy, upstream, unpublished) {
  if (remote === 'none') return 'refuse';
  if (position === 'on-branch') return 'reuse';
  if (policy === 'current') return position === 'detached' ? 'refuse' : 'commit-here';
  if (!upstream) return 'refuse';
  return unpublished === '0' ? 'create' : 'stop-and-ask';
}

function state(config, policy, head, name) {
  const dir = config.identity.projectRoot;
  const { 'git.repo': remote, 'git.base_map': map } = config.get(['git.repo', 'git.base_map']);
  const actual = git(dir, 'branch', '--show-current');
  head ||= actual;
  const position = !head ? 'detached' : config.isBase(head) ? 'on-base' : 'on-branch';
  const ref = `refs/remotes/${remote}/${head}`;
  const upstream = head && git(dir, 'rev-parse', '--verify', '--quiet', ref);
  const start = upstream ? `${remote}/${head}` : 'none';
  const unpublished = position !== 'on-base' ? 'n/a' :
    (upstream && git(dir, 'rev-list', '--count', `${ref}..refs/heads/${head}`)) || 'unknown';
  const action = decision(remote, position, policy, upstream, unpublished);
  const key = patternFor(Object.keys(map), name || head);
  const base = map[key] ?? '';
  const source = !base ? 'unknown' : config.explain(['git', 'base_map', key]).leaves[0].source.kind === 'probe'
    ? 'probed' : 'config';
  return { actual, head, position, action, start, unpublished, base, source };
}

export function branch(start, scope, policy, head, name) {
  let config = resolveConfig({ start, scope });
  const { root, workspaceRoot } = config.identity;
  const workspace = root === workspaceRoot;
  if (workspace && scope !== 'workspace') config = resolveConfig({ start, scope: 'workspace' });
  const topology = workspace ? 'workspace' : isRepo(root) ? 'repo' : 'none';
  const configured = config.explain('commit.branch');
  if (policy === 'infer') policy = configured.value;
  const lines = [
    'topology: ' + topology,
    'config: ' + (config.layers.active.find(l => l.root === root)?.file ?? 'none'),
    'configured: ' + (configured.leaves[0].source.kind === 'suite' ? 'none' : configured.value),
    'policy: ' + policy,
  ];
  if (topology === 'none' || config.get(['git.repo'])['git.repo'] === 'none') {
    lines.push('state: no-git', 'action: refuse', 'reason: git.repo is none');
  } else if (workspace) {
    const repos = config.get(['repos']).repos;
    // A selective group carries the whole workspace declaration. Only its
    // verified working and supporting checkouts participate in this run.
    const selected = config.move?.managed && config.move.active === root
      ? config.move.members : Object.keys(repos);
    for (const repo of selected) {
      if (!Object.hasOwn(repos, repo)) throw new Error(`undeclared workspace participant: ${repo}`);
      const current = repo === config.identity.member;
      const path = current ? config.identity.projectRoot : join(root, repo);
      if (!isRepo(path)) throw new Error(`missing workspace checkout: ${path}`);
      const s = state(resolveConfig({ start: current ? start : path }), policy, head, name);
      lines.push(`repo ${repo}: head=${s.head || 'none'} state=${s.position} base=${s.base || 'none'} ` +
        `start-point=${s.start} unpublished=${s.unpublished} action=${s.action}`);
    }
  } else {
    const s = state(config, policy, head, name);
    if (head && head !== s.actual) lines.push('checked-out: ' + (s.actual || 'none'));
    lines.push('head: ' + (s.head || 'none'), 'state: ' + s.position, 'action: ' + s.action,
      'start-point: ' + s.start, 'unpublished: ' + s.unpublished, 'pr-base: ' + s.base,
      'pr-base-source: ' + s.source, 'pr-base-final: ' + (name ? 'yes' : 'no'));
  }
  console.log(lines.join('\n'));
}
