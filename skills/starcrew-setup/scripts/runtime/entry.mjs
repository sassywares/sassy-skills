// generated_by: starcrew-setup@1.0.0
import { accessSync, constants } from 'node:fs';
import { join } from 'node:path';
import { resolveConfig } from './resolve.mjs';
import { registered, scripts } from './install.mjs';
import { inspectTrust } from './trust.mjs';

try {
  const [start, op, scope] = process.argv.slice(2);
  if (!['create', 'remove'].includes(op)) throw new Error('expected create or remove');
  registered();
  const cleanup = op === 'remove';
  const config = resolveConfig({ start, scope: cleanup && scope === 'project' ? 'auto' : scope, cleanup });
  const workspace = config.identity.workspaceRoot === config.identity.root || config.move?.managed;
  const options = { start, scope: workspace ? 'workspace' : 'project', cleanup };
  const issue = inspectTrust(options).blocked.find(row => row.path[0] === 'worktrees' && row.path.at(-1) === op);
  if (issue) throw new Error(`${issue.path.join('.')}: ${issue.reason}; no fallback`);
  const path = join(scripts, workspace ? '../assets/workspace-worktree/' + op : 'worktree-' + op);
  accessSync(path, constants.X_OK);
  console.log(path);
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
}
