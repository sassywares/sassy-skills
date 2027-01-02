// generated_by: starcrew-setup@1.0.0
// Narrow data projections for the Git mechanics. Nothing here emits shell code.
import { spawnSync } from 'node:child_process';
import { lstatSync, readFileSync, realpathSync, writeFileSync } from 'node:fs';
import { dirname, join, relative } from 'node:path';
import { git, isRepo, primaryOf } from './checkout.mjs';
import { resolveConfig } from './resolve.mjs';
import { workspaceHook, withPrune } from './lifecycle.mjs';
import { registered, scripts } from './install.mjs';

const field = value => {
  if (/[\x00-\x1f\x7f]/u.test(value)) throw new Error('unsafe control character in tool input');
  return String(value ?? '');
};
const row = (...fields) => console.log(fields.map(field).join('\t'));
const safe = value => {
  if (!/^[a-zA-Z0-9_.-]+$/.test(value) || value.startsWith('-')) throw new Error(`unsafe name: ${value}`);
  return value;
};

function repo(start, cleanup) {
  const config = resolveConfig({ start, cleanup });
  const { root } = config.identity;
  if (!isRepo(root) || config.move?.managed) throw new Error('worktrees need the repo topology');
  const values = config.get(['worktrees.enabled', 'worktrees.dir']);
  row(config.logical, values['worktrees.enabled'], values['worktrees.dir'], root);
}

// Git removes this private registration with the checkout. Reusing a branch
// or pool path cannot transfer ownership to a later manual worktree.
function ownedCheckout(root, primary, record) {
  const regular = file => lstatSync(file, { throwIfNoEntry: false })?.isFile() && realpathSync(file) === file;
  if (root === primary || realpathSync(root) !== root || primaryOf(root) !== primary) return false;
  const admin = git(root, 'rev-parse', '--absolute-git-dir');
  const file = join(admin, 'sassy-worktree.json');
  const identity = JSON.stringify({ primary, root }) + '\n';
  const marker = lstatSync(file, { throwIfNoEntry: false });
  // Previously managed configured trees predate individual registrations.
  if (!record && !marker) return regular(join(root, '.sassywares/config.yaml'));
  const pool = join(dirname(root), '.repo');
  if (!regular(pool) || readFileSync(pool, 'utf8') !== primary + '\n') return false;
  if (record) writeFileSync(file, identity, { flag: 'wx', mode: 0o600 });
  return regular(file) && readFileSync(file, 'utf8') === identity;
}

function workspace(start, mode) {
  const selective = mode === 'group';
  // Membership, pin contracts and durable pool identity belong to the primary.
  const active = resolveConfig({ start, scope: 'workspace' });
  if (active.move?.managed && mode === 'snapshot') throw new Error('snapshot from the primary workspace after reconciliation');
  const root = selective ? active.logical : active.identity.root;
  const config = resolveConfig({ start: root, scope: 'workspace' });
  if (config.identity.root !== root || isRepo(root)) throw new Error('invalid workspace root');
  row('root', root);
  if (mode === 'snapshot') {
    const { git } = config.get(['git']);
    row('remote', git.remote);
    row('mirror_branch', git.mirror_branch);
    return;
  }
  const { repos } = config.get(['repos']);
  if (selective) {
    const { worktrees } = config.get(['worktrees']);
    for (const key of ['enabled', 'dir', 'prune']) row('worktrees.' + key, worktrees[key]);
    for (const op of ['create', 'remove']) if (worktrees[op]) row('worktrees.' + op, relative(root, worktrees[op]));
    for (const [name, hooks] of Object.entries(worktrees.repos)) {
      const rel = op => hooks[op] ? relative(join(root, name), hooks[op]) : '';
      row('member', safe(name), rel('create'), rel('remove'));
    }
    for (const [name, members] of Object.entries(worktrees.groups)) row('group', safe(name), `[${members.map(safe).join(',')}]`);
  }
  for (const [name, base] of Object.entries(repos)) {
    safe(name);
    const member = join(root, name);
    const exists = lstatSync(member, { throwIfNoEntry: false });
    if (exists && !exists.isDirectory()) throw new Error(`unsafe workspace member: ${member}`);
    const local = exists && isRepo(member) ? resolveConfig({ start: member }) : null;
    const values = local?.get(['git.base_map', 'git.repo']);
    const map = values?.['git.base_map'] ?? {};
    if (Object.values(map).some(b => b.startsWith('-')) || base.startsWith('-')) throw new Error(`unsafe base: ${name}`);
    const remote = values?.['git.repo'] ?? 'origin';
    if (remote.startsWith('-') || /\s/.test(remote)) throw new Error(`unsafe remote: ${name}`);
    row('repo', name, map['*'] ?? base, remote);
    for (const [pattern, target] of Object.entries(map)) row('base', name, pattern, target);
    if (selective) row('reserved', base);
  }
}

function main([mode, start, ...args]) {
  switch (mode) {
    case 'cleanup': {
      const config = resolveConfig({ start, cleanup: true, scope: 'auto' });
      const { root, scope } = config.identity;
      const values = config.get(['worktrees.enabled', 'worktrees.prune']);
      row(scope, root, values['worktrees.enabled'] && values['worktrees.prune'], registered());
      break;
    }
    case 'prune-repo': {
      const [branch, slug, checkout] = args;
      const cli = registered();
      if (!slug || slug.startsWith('-') || !branch || !checkout) throw new Error('missing checkout identity');
      return withPrune(start, 'project', root => {
        if (root !== start || checkout === root || primaryOf(checkout) !== root ||
            git(checkout, 'symbolic-ref', '-q', 'HEAD') !== 'refs/heads/' + branch) {
          throw new Error('cleanup checkout identity changed');
        }
        const current = spawnSync(cli, ['worktree', 'list', '--env', branch], { cwd: root, encoding: 'utf8' });
        if (current.status !== 0 || !current.stdout.includes('WT_PATH=' + checkout + '\n') ||
            !current.stdout.includes('WT_SLUG=' + slug + '\n')) throw new Error('managed checkout changed');
        const child = spawnSync(cli, ['worktree', 'remove', slug], { cwd: root, stdio: 'inherit' });
        if (child.error) throw child.error;
        return child.status ?? 1;
      });
    }
    case 'repo': repo(start, args[0] === 'remove'); break;
    case 'record':
      if (!ownedCheckout(start, args[0], true)) throw new Error(`cannot record worktree ownership: ${start}`);
      break;
    case 'managed': return ownedCheckout(start, args[0], false) ? 0 : 1;
    case 'group': case 'workspace': case 'snapshot': workspace(start, mode); break;
    case 'hook': return workspaceHook(start, ...args);
    case 'auto-remove':
      return withPrune(start, 'workspace', root => {
        const child = spawnSync('bash', [join(scripts, '../assets/workspace-worktree/remove'), ...args, '--apply'],
          { cwd: root, stdio: 'inherit' });
        if (child.error) throw child.error;
        return child.status ?? 1;
      });
    default: throw new Error('unknown tool operation');
  }
  return 0;
}
try { process.exitCode = main(process.argv.slice(2)); }
catch (error) { console.error(error.message); process.exitCode = 1; }
