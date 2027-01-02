// generated_by: starcrew-setup@1.0.0
import { spawnSync } from 'node:child_process';
import { chmodSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { basename, join } from 'node:path';
import { isDeepStrictEqual } from 'node:util';
import { inspectTrust, withPermission } from './trust.mjs';
import { terminalReview } from './terminal-review.mjs';
import { registered, scripts } from './install.mjs';
import { resolveConfig } from './resolve.mjs';
import { isRepo } from './checkout.mjs';

// A path or pin is not a capability. Bind the action to exactly the selected
// declaration and execute only the private copy of the freshly checked bytes.
function use(options, path, expected, action) {
  const { rows, blocked } = inspectTrust(options);
  const row = rows.find(r => isDeepStrictEqual(r.permission.path, path));
  const issue = blocked.find(r => isDeepStrictEqual(r.path, path));
  if (!row || row.permission.target?.path !== expected) {
    throw new Error(`${path.join('.')}: ${issue?.reason ?? 'permission absent or target changed'}`);
  }
  // Agent-run command trees can suppress the CLI picker, never the check.
  const ask = process.env.STARCREW_NO_TERMINAL_REVIEW === '1' ? undefined : terminalReview;
  const result = withPermission(options, row.id, action, ask);
  if (result.status !== 'used') throw new Error(`${path.join('.')}: ${result.status}; action withheld`);
  return result.result;
}

export function execute({ bytes, permission }, args, cwd, extra, input) {
  if (!bytes?.length || bytes.subarray(0, 2).toString() !== '#!') throw new Error('expected a script with a shebang');
  const temp = mkdtempSync(join(tmpdir(), 'suite-lifecycle-'));
  try {
    const file = join(temp, basename(permission.target.path));
    writeFileSync(file, bytes, { flag: 'wx', mode: 0o600 });
    chmodSync(file, 0o700);
    const result = spawnSync(file, args, { cwd, input, encoding: 'utf8',
      stdio: input === undefined ? ['ignore', 'inherit', 'inherit'] : ['pipe', 'pipe', 'inherit'],
      env: { ...process.env, ...extra, SASSY_CLI: registered(), SASSY_SCRIPT: permission.target.path } });
    if (result.error) throw result.error;
    if (input === undefined) return result.status ?? 1;
    if (result.status !== 0) throw new Error(`ticket adapter failed (${result.status ?? result.signal}); verify outcome before retry`);
    return JSON.parse(result.stdout);
  } finally { rmSync(temp, { recursive: true, force: true }); }
}

export function repository(start, operation, args) {
  const options = { start, scope: 'project', cleanup: operation === 'remove' };
  const config = resolveConfig(options);
  const { root } = config.identity;
  if (!isRepo(root) || config.move?.managed) throw new Error('worktree requires a standalone repository');
  const key = `worktrees.${operation}`;
  const values = config.get([key, 'worktrees.enabled']);
  if (operation === 'create' && !values['worktrees.enabled']) throw new Error('worktrees are off here');
  if (!values[key]) return null;
  return use(options, ['worktrees', operation], values[key], snapshot => execute(snapshot, args, root, {
    SASSY_ROOT: root, SASSY_WORKTREE_GIT: join(scripts, '../assets/worktree', operation),
  }));
}

export function workspaceHook(primary, member, operation, script) {
  if (!['create', 'remove'].includes(operation)) throw new Error('unknown lifecycle operation');
  const options = { start: primary, scope: 'workspace', cleanup: operation === 'remove' };
  const path = member === '@root' ? ['worktrees', operation] : ['worktrees', 'repos', member, operation];
  const cwd = member === '@root' ? primary : join(primary, member);
  return use(options, path, script, snapshot => execute(snapshot, [], cwd, { SASSY_ROOT: cwd }));
}

export function withPrune(start, scope, action) {
  const options = { start, scope, cleanup: true };
  return use(options, ['worktrees', 'prune'], undefined, () => {
    const config = resolveConfig(options);
    if (!config.get(['worktrees.enabled'])['worktrees.enabled']) throw new Error('automatic pruning is off');
    return action(config.identity.root);
  });
}
