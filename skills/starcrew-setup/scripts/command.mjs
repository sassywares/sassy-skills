#!/usr/bin/env node
// generated_by: starcrew-setup@1.0.0
import { spawnSync } from 'node:child_process';
import { realpathSync } from 'node:fs';
import { basename, join } from 'node:path';
import { registered, scripts, toolGroups } from './runtime/install.mjs';
import { repository } from './runtime/lifecycle.mjs';
import { help, known } from './runtime/cli-help.mjs';
import { failure, present } from './runtime/cli-human.mjs';
import { interactive, plain } from './runtime/display.mjs';

let human = interactive, topic;
async function main(args) {
  const cli = registered();
  const name = basename(cli);
  // Generated dispatchers invoke command.mjs directly, even on a TTY.
  // Only a person invoking the registered executable gets the display.
  human &&= process.argv[1] === cli;
  let start = process.cwd();
  if (args[0] === '--root') {
    args.shift();
    if (!args.length) throw new Error('Expected a directory after --root');
    start = realpathSync(args.shift());
  }
  const [group, op, ...rest] = args;
  const flag = value => ['-h', '--help'].includes(value);
  if (!group || group === 'help' || flag(group)) {
    if (!human && !(group === 'help' && op)) {
      console.log(`Usage: ${name} [--root DIR] GROUP COMMAND [arguments]
  config     init | check | sync [--scope global|defaults|workspace|project] [--write]
             get KEYS | explain KEY | trust-review | context OP | complete-context ID
  worktree   ${Object.keys(toolGroups.worktree).join(' | ')}
  workspace  ${Object.keys(toolGroups.workspace).join(' | ')}
Use an explicit target and selection for changes. Config init/sync preview without --write.
Workspace removal, expansion and reconciliation preview without --apply. Trust is separate.`);
    } else await help(plain(name), op, rest[0], human && group === 'help' && !op);
    return 0;
  }
  if (human && (flag(op) || (rest.length === 1 && flag(rest[0]) && known(group, op)))) {
    await help(plain(name), group, flag(op) ? null : op);
    return 0;
  }
  if ((op === 'list' && (rest.some(a => /^--(?:env|path)(?:=|$)/.test(a)) ||
      (group === 'workspace' && rest.length === 1 && !rest[0].startsWith('-')))) ||
      (op === 'context' && rest.includes('--stats')) || ['--version', '-V'].includes(rest[0])) human = false;
  if (known(group, op)) topic = { group, op, name: plain(name) };
  process.env.SASSY_CLI = cli;
  // Keep the user's transport restrictions, author and credential policy. Do
  // not let ambient repository variables redirect a command to another tree.
  for (const key of ['DIR', 'WORK_TREE', 'COMMON_DIR', 'INDEX_FILE', 'OBJECT_DIRECTORY', 'ALTERNATE_OBJECT_DIRECTORIES', 'NAMESPACE', 'PREFIX']) delete process.env[`GIT_${key}`];
  let file, argv = rest, standalone = false;
  if (group === 'config' && known(group, op)) {
    if (rest.some(a => a === '--root' || a.startsWith('--root='))) throw new Error('place --root before config');
    file = join(scripts, 'detect.sh');
    argv = ['--root', start, `--${op}`, ...rest];
  } else if (Object.hasOwn(toolGroups, group) && Object.hasOwn(toolGroups[group], op)) {
    file = toolGroups[group][op];
    if (group === 'worktree' && op !== 'list' && rest.length && !['--help', '-h', '--version'].includes(rest[0])) {
      const valid = op === 'create' ? /^(?:--from(?:=\S+| .+) )?[^-\s]\S*(?: --from(?:=\S+| .+))?$/ : /^(?:--force )?[^-\s]\S*(?: --force)?$/;
      if (rest.some(arg => /\s/.test(arg)) || !valid.test(rest.join(' '))) throw new Error(`invalid worktree ${op} arguments`);
      // Run the exact same guarded entry under the stream renderer. Its
      // piped output selects the raw path, including project wrappers.
      standalone = true;
      if (!human) {
        const result = repository(start, op, rest);
        if (result !== null) return result;
      }
    }
  } else if (human && (group === 'config' || Object.hasOwn(toolGroups, group))) {
    throw new Error(`${op ? 'Unknown command: ' + op : 'Choose a command'}. See ${name} help ${group}`);
  } else throw new Error(`unknown command; see ${basename(cli)} --help`);
  if (human) return present({ name: plain(name), start, group, op, rest, file, argv, standalone });
  const result = spawnSync('bash', [file, ...argv], { cwd: start, stdio: 'inherit' });
  if (result.error) throw result.error;
  return result.status ?? 1;
}
try { process.exitCode = await main(process.argv.slice(2)); }
catch (error) {
  if (human) failure(topic, error.message);
  else console.error(error.message);
  process.exitCode = 2;
}
