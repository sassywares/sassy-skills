#!/usr/bin/env node
import { spawnSync } from 'node:child_process';
import { realpathSync } from 'node:fs';
import { basename, join } from 'node:path';
import { registered, scripts, toolGroups } from './runtime/install.mjs';
import { repository } from './runtime/lifecycle.mjs';

function main(args) {
  const cli = registered();
  let start = process.cwd();
  if (args[0] === '--root') {
    args.shift();
    start = realpathSync(args.shift());
  }
  const [group, op, ...rest] = args;
  if (!group || ['-h', '--help', 'help'].includes(group)) {
    console.log(`Usage: ${basename(cli)} [--root DIR] GROUP COMMAND [arguments]
  config     init | check | sync [--scope global|defaults|workspace|project] [--write]
             get KEYS | explain KEY | trust-review | context OP | complete-context ID
  worktree   ${Object.keys(toolGroups.worktree).join(' | ')}
  workspace  ${Object.keys(toolGroups.workspace).join(' | ')}
Use an explicit target and selection for changes. Config init/sync preview without --write.
Workspace removal, expansion and reconciliation preview without --apply. Trust is separate.`);
    return 0;
  }
  process.env.SASSY_CLI = cli;
  // Keep the user's transport restrictions, author and credential policy. Do
  // not let ambient repository variables redirect a command to another tree.
  for (const key of ['DIR', 'WORK_TREE', 'COMMON_DIR', 'INDEX_FILE', 'OBJECT_DIRECTORY', 'ALTERNATE_OBJECT_DIRECTORIES', 'NAMESPACE', 'PREFIX']) delete process.env[`GIT_${key}`];
  let file, argv = rest;
  if (group === 'config' && ['init', 'check', 'sync', 'get', 'explain', 'trust-review', 'context', 'complete-context'].includes(op)) {
    if (rest.some(a => a === '--root' || a.startsWith('--root='))) throw new Error('place --root before config');
    file = join(scripts, 'detect.sh');
    argv = ['--root', start, `--${op}`, ...rest];
  } else if (Object.hasOwn(toolGroups, group) && Object.hasOwn(toolGroups[group], op)) {
    file = toolGroups[group][op];
    if (group === 'worktree' && op !== 'list' && rest.length && !['--help', '-h', '--version'].includes(rest[0])) {
      const valid = op === 'create' ? /^(?:--from(?:=\S+| .+) )?[^-\s]\S*(?: --from(?:=\S+| .+))?$/ : /^(?:--force )?[^-\s]\S*(?: --force)?$/;
      if (rest.some(arg => /\s/.test(arg)) || !valid.test(rest.join(' '))) throw new Error(`invalid worktree ${op} arguments`);
      const result = repository(start, op, rest);
      if (result !== null) return result;
    }
  } else throw new Error(`unknown command; see ${basename(cli)} --help`);
  const result = spawnSync('bash', [file, ...argv], { cwd: start, stdio: 'inherit' });
  if (result.error) throw result.error;
  return result.status ?? 1;
}
try { process.exitCode = main(process.argv.slice(2)); }
catch (error) { console.error(error.message); process.exitCode = 2; }
