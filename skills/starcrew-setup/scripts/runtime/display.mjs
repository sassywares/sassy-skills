// generated_by: starcrew-setup@1.0.0
import { isatty } from 'node:tty';
import { fstatSync } from 'node:fs';

export const interactive = [0, 1, 2].every(fd => isatty(fd) && fstatSync(fd).rdev === fstatSync(0).rdev);
// Wrap prose, never break identifiers, copyable commands or file paths.
export function prose(text) {
  const width = Math.min(80, process.stdout.columns || 80);
  return text.split(' ').reduce((result, word) => {
    const length = result.length - result.lastIndexOf('\n');
    return result + (length + word.length > width ? '\n' : ' ') + word;
  });
}

const palette = { title: '1;35', good: '1;32', warn: '1;33', error: '1;31', muted: '2' };
// Permission prompts verify their own input/display pair, even when the CLI
// captures the action’s stdout. Never style the captured stream.
export const terminalPaint = (tone, label) => process.env.TERM !== 'dumb' && process.env.NO_COLOR === undefined
  ? `\x1b[${palette[tone]}m${label}\x1b[0m` : label;
export const paint = (tone, label) => interactive ? terminalPaint(tone, label) : label;

// Escape controls (including C1, directional overrides and line separators)
// before adding our own styling. Do not strip data that resembles ANSI.
export const plain = value => String(value).replace(/[\p{Cc}\p{Cf}\p{Zl}\p{Zp}]/gu,
  ch => `\\u{${ch.codePointAt(0).toString(16)}}`);

function field(name, value, indent = '') {
  const label = indent + plain(name) + ':';
  if (value === null) return `${label} not set`;
  if (typeof value !== 'object') {
    const quoted = typeof value === 'string' && (!value.trim() || /^(true|false|null|[0-9]+)$/.test(value));
    return `${label} ${plain(quoted ? JSON.stringify(value) : value)}`;
  }
  const entries = Object.entries(value);
  if (!entries.length) return `${label} empty ${Array.isArray(value) ? 'list' : 'map'}`;
  return [label, ...entries.map(([k, v]) => field(Array.isArray(value) ? Number(k) + 1 : k, v, indent + '  '))].join('\n');
}

export function query(result) {
  if (Object.hasOwn(result, 'completed')) return result.completed ? 'Workflow closed.' : 'No active workflow to close.';
  const { scope, root, projectRoot, member, workspaceRoot, logicalRoot, values, operation, runId, route, checkout, permissions } = result;
  const lines = [`${paint('title', plain(scope))} · ${plain(root)}`];
  for (const [label, path] of Object.entries({ Project: projectRoot, Workspace: workspaceRoot, 'Logical root': logicalRoot })) {
    if (path && path !== root) lines.push(field(label, path));
  }
  if (member) lines.push(field('Member', member));
  if (runId) {
    lines.push(field('Workflow', operation), field('Run ID', runId));
    if (route) lines.push(field('Route', route));
    if (checkout) lines.push(field('Checkout', checkout));
    for (const row of permissions ?? []) lines.push(field(`Permission · ${row.path.join(' / ')}`, row.check));
    lines.push('Use this ID to continue or close the run. No action is authorized.');
  }
  if (values) {
    const entries = Object.entries(values);
    for (const [name, value] of entries) lines.push(field(name, value));
    if (!entries.length) lines.push('No settings needed for this operation.');
  } else {
    lines.push(field(result.key, result.value));
    for (const leaf of result.leaves) {
      if (result.leaves.length > 1) lines.push(plain(leaf.path.join(' / ')));
      for (const [i, item] of leaf.history.entries()) {
        const label = i === leaf.history.length - 1 ? paint('good', 'Source') : 'Overridden';
        const source = item.kind + (item.file ? ` · ${item.file}` : '');
        lines.push(`  ${label} · ${field(source, item.error ?? item.value)}`);
      }
      if (leaf.cutoff) lines.push(field('  Inheritance stops at', leaf.cutoff));
    }
    if (!result.leaves.length) lines.push('No matching declarations.');
  }
  return lines.join('\n');
}

const names = { PATH: 'Path', SLUG: 'Slug', NAMESPACE: 'Namespace', BRANCH: 'Branch', ROOT: 'Root',
  WORKSPACE: 'Workspace', WORKING: 'Working', SUPPORTING: 'Supporting' };
export function toolLine(group, op, line) {
  if (op === 'list' && group === 'workspace') {
    const parts = line.split('\t');
    if (parts.length === 6) {
      const [slug, branch, state, working, supporting, path] = parts.map(plain);
      return `${paint('title', slug)} · ${branch} · ${state}\n  Working: ${working || 'none'}\n  Supporting: ${supporting || 'none'}\n  Path: ${path}`;
    }
  }
  if (op === 'list' && group === 'worktree') {
    // The table uses fixed *minimum* widths. A long or multibyte
    // column can overflow; don't split paths on guessed whitespace.
    const row = /^  (.{34}) (.{50}) (yes|no) +([^ ]+) +(\S+)$/u.exec(line);
    if (row) return `${paint('title', plain(row[1].trimEnd()))}\n  ${plain(row[2].trimEnd())}\n  Dirty: ${row[3]} · Upstream: ${plain(row[4])} · State: ${plain(row[5])}`;
  }
  const identity = /^(WT|WW)_([A-Z]+)=(.*)$/u.exec(line);
  if (identity && Object.hasOwn(names, identity[2])) {
    const [, prefix, key, value] = identity;
    return `${prefix === 'WW' ? 'Group ' : ''}${names[key]}: ${plain(value) || '(empty)'}`;
  }
  return line.split('\t').map(plain).join('    ');
}

// Init generates one JSON-flow YAML value per override. Only expand
// exact canonical records; comments and user-authored YAML remain visible.
export function declaration(line) {
  const entry = /^([a-z_]+): (\{.*|\[.*)$/.exec(line);
  if (entry) {
    try {
      const value = JSON.parse(entry[2]);
      if (JSON.stringify(value) === entry[2]) return field(entry[1], value);
    } catch { /* ordinary YAML */ }
  }
  return plain(line);
}

export function checkLine(line) {
  const match = /^\s*(drift|action|verdict): (.*)$/u.exec(line);
  if (!match) return plain(line);
  const [, kind, message] = match;
  const [tone, label] = { drift: ['error', 'Fix'], action: ['warn', 'Optional'], verdict: ['title', 'Check'] }[kind];
  return `${paint(tone, label)} · ${plain(message)}`;
}
