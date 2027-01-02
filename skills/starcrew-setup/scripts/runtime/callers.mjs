// generated_by: starcrew-setup@1.0.0
// Narrow, read-only adapters for the shell entry points. No output is authority.
import { join } from 'node:path';
import { resolveConfig } from './resolve.mjs';
import { resolveTarget } from './targets.mjs';
import { schema, validateLayer } from './schema.mjs';
import { readConfig } from './config.mjs';
import { branch, patternFor } from './branch.mjs';
import { hookPath } from './actions.mjs';

function print(...fields) {
  if (fields.some(v => /[\x00-\x1f\x7f]/.test(v))) throw new Error('unsafe control character in result');
  console.log(fields.join('\t'));
}

function extension(root, start, entry, skill) {
  try {
    if (skill && entry.includes(' ')) throw new Error('invalid project skill name');
    if (!skill) {
      const issue = validateLayer({ tickets: { operations: { read: entry } } })[0];
      if (issue) {
        if (entry.startsWith('skill:')) throw new Error(`skill name '${entry.slice(6).split(' ')[0]}' is not lowercase letters, numbers, and hyphens`);
        const script = entry.slice(7);
        if (/\s/.test(script)) throw new Error('script entry is one path with no arguments');
        if (script.split('/').includes('..')) throw new Error('script walks outside the project');
        throw new Error('script must be relative to the project');
      }
    }
    return resolveTarget(skill ? 'hook' : 'ticket-adapter', root, start, entry).target.path;
  } catch (error) {
    if (error.message.includes('is one of our skills')) throw error;
    if (error.message.includes('not found at .agents/skills/')) {
      throw new Error((skill ? '' : 'project skill ') + error.message);
    }
    throw new Error(`'${entry}' within project root ${root} (searched from ${start}): ${error.message}`);
  }
}

function ticket(config, start, op) {
  const key = 'tickets.operations.' + op;
  const tracker = config.get(['tickets.tracker'])['tickets.tracker'];
  const entry = config.explain(key).leaves[0].source.value;
  if (!tracker) return print('none');
  if (!entry) return print('generic', tracker);
  const target = extension(config.identity.root, start, entry, false);
  if (entry.startsWith('script:')) return print('script', tracker, target);
  const [name, ...args] = entry.slice(6).split(' ');
  print('skill', tracker, name, args.join(' '));
}

function describe(config, head, goal) {
  for (const [group, rule] of Object.entries(schema.fields.hooks.fields)) {
    const subject = group === 'goal' ? goal : head;
    if (!subject) continue;
    for (const point of Object.keys(rule.item.fields)) {
      const path = hookPath(config, group, point, subject);
      const list = path ? '[' + config.explain(path).value.join(', ') + ']' : 'none';
      print(`  ${group === 'goal' ? 'goal' : 'head'} '${subject}' → ${point}: ${list}`);
    }
  }
}

function main(mode, start, scope = 'project', arg, ...rest) {
  if (mode === 'branch') return branch(start, scope, arg, ...rest);
  const config = resolveConfig({ start, scope });
  const { root } = config.identity;
  const local = config.layers.active.find(layer => layer.root === root && ['workspace', 'project'].includes(layer.kind));
  switch (mode) {
    case 'base': {
      const map = config.get(['git.base_map'])['git.base_map'];
      return print(map[patternFor(Object.keys(map), arg)] ?? '');
    }
    case 'describe': return describe(config, arg, rest[0]);
    case 'wired':
      if (local) print(start === root ? '.sassywares/config.yaml' : local.file);
      break;
    case 'sketch':
      print(root, config.explain('artifacts.sketches').leaves[0].source.value);
      break;
    case 'ticket': return ticket(config, start, arg);
    case 'skill': print(extension(root, start, arg, true)); break;
    case 'adapter': extension(root, start, arg, false); break;
    case 'lifecycle':
      if (/\s/.test(arg)) throw new Error('takes one path, no arguments');
      resolveTarget('lifecycle', root, start, arg);
      break;
    case 'writer':
      if (!local || local.file !== join(root, '.sassywares/config.yaml')) throw new Error('no local config — run starcrew-setup first');
      print(root, config.get(['tickets.tracker'])['tickets.tracker'] ?? '');
      break;
    case 'preview': {
      if (!local || root !== rest[0]) throw new Error('configuration target changed');
      const { issues } = readConfig(arg);
      if (issues.length) throw new Error(issues.map(i => i.path.join('.') + ': ' + i.reason).join('; '));
      break;
    }
    default: throw new Error('unknown projection');
  }
}

const [mode, start, scope, arg] = process.argv.slice(2);
try { main(...process.argv.slice(2)); }
catch (error) {
  console.error(mode === 'ticket' ? `tickets.operations.${arg}: ${error.message} — a run never falls back to generic tools` : error.message);
  process.exitCode = ['ticket', 'skill', 'adapter'].includes(mode) ? 3 : 1;
}
