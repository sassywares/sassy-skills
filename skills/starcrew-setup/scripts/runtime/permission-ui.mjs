// generated_by: starcrew-setup@1.0.0
import { primaryCleanupReason } from './trust.mjs';

// All project-controlled fields are quoted literal text, including paths and
// diagnostics. A host must render these strings as plain text, never markup.
export const literal = value => JSON.stringify(String(value)).replace(/[\u007f-\uffff]/g,
  c => '\\u' + c.charCodeAt(0).toString(16).padStart(4, '0'));

const triggers = {
  before_create: 'before opening a pull request', after_create: 'after opening a pull request',
  before_merge: 'before merging a pull request', after_merge: 'after a pull request merges',
  before_start: 'before work starts', after_push: 'after pushing changes',
  before_slice: 'before starting part of a goal', after_close: 'after closing a goal',
};
const effects = {
  merge: ['Merge pull requests', 'Add an approved pull request’s changes to the branch it targets.'],
  'delete-branch': ['Delete merged branches', 'Remove the branch from the remote repository after a merge.'],
  'direct-push': ['Push the current branch', 'Publish commits directly, without a pull request.'],
  prune: ['Automatically remove a temporary work folder', 'Delete the temporary folder after a merge.'],
};
function action({ effect, path }) {
  const op = path.at(-1);
  if (effect === 'hook') return [`Run a project task ${triggers[op]}`, 'Project tasks can run commands with your access.'];
  if (effect === 'ticket-adapter') return [`Run a project task for tickets: ${literal(op)}`,
    'The task can read ticket data or make changes with your access.'];
  if (effect === 'lifecycle') return [`Run a script when ${op === 'create' ? 'creating' : 'removing'} a temporary work folder`,
    'Project scripts can run commands and change files with your access.'];
  return effects[effect];
}

const scope = { project: 'this project only', inheritors: 'all projects using these settings, now and in the future' };
const labels = {
  deny: 'Skip this permission',
  once: 'Allow once — only this action now',
  project: `Always allow for ${scope.project}`,
  inheritors: `Always allow for ${scope.inheritors}`,
  keep: 'Keep the existing permission',
  revoke: 'Revoke the permission everywhere it applies',
};
const unstyled = (_, text) => text;
export function totals({ rows, blocked }, style = unstyled) {
  const allowed = rows.filter(row => row.allowed).length;
  return [style('good', `${allowed} allowed`), `${rows.length - allowed} not allowed`,
    style('warn', `${blocked.length} blocked`)].join(' · ');
}

function blockedName(path) {
  const op = path.at(-1);
  if (path[0] === 'worktrees') {
    const member = path[1] === 'repos' ? ` for ${literal(path[2])}` : '';
    if (op === 'prune') return effects.prune[0];
    return `${op === 'create' ? 'Create' : 'Remove'} a temporary work folder${member}`;
  }
  if (path[0] === 'hooks') return `Run a project task ${triggers[op]} for ${literal(path[2])}`;
  if (path[0] === 'tickets') return `Run a ticket task: ${literal(op)}`;
  if (path[0] === 'commit') return effects['direct-push'][0];
  if (path[0] === 'pr') return effects[op === 'merge' ? 'merge' : 'delete-branch'][0];
  return literal(path.join('.'));
}

export function blockedLines(blocked, style = unstyled, rows = []) {
  return blocked.flatMap(({ path, index, reason }) => {
    const step = index == null ? '' : ` · step ${index + 1}`;
    const heading = style('warn', 'Blocked') + ` · ${blockedName(path)}${step}`;
    if (reason === primaryCleanupReason) return [heading,
      'Review removal from the original project folder, not this temporary copy.',
      ...(rows.length ? ['You can still review other permissions here.'] : [])];
    return [heading, `Could not verify this permission: ${literal(reason)}`];
  });
}

// A receipt describes verified standing permissions, not effects performed.
// Keep project text literal and omit task arguments and record internals.
export function reviewLines({ reviewed, rows, choices }) {
  if (!reviewed) return [];
  const outcome = { keep: 'Unchanged', revoke: 'Revoked', deny: 'Skipped', project: 'Allowed', inheritors: 'Allowed' };
  const projects = new Map();
  rows.forEach(({ project, source, permission, index, allowed }, i) => {
    const sources = projects.get(project) ?? new Map();
    projects.set(project, sources);
    const lines = sources.get(source) ?? [];
    sources.set(source, lines);
    const { path, target, effect } = permission;
    lines.push(`    ${outcome[choices[i]]}: ${action(permission)[0]}${allowed ? ' — ' + scope[allowed] : ''}`);
    if (effect === 'hook') {
      const kind = path[1] === 'goal' ? 'Goal' : 'Branch';
      lines.push(`      ${kind} pattern: ${literal(path[2])} · step ${index + 1}`);
    }
    if (effect === 'lifecycle' && path[1] === 'repos') lines.push(`      Repository: ${literal(path[2])}`);
    if (target) lines.push(`      File: ${literal(target.path)}`);
  });
  return [...projects].flatMap(([project, sources]) => ['', `Project: ${literal(project)}`,
    ...[...sources].flatMap(([source, lines]) => [`  Settings source: ${literal(source)}`, ...lines])]);
}

function identity(row, operation) {
  const { effect, path, value, target } = row.permission;
  const lines = [];
  if (target) lines.push(`Task: ${literal(value)}`, `File: ${literal(target.path)}`);
  if (effect === 'hook') {
    const kind = path[1] === 'goal' ? 'Goal' : 'Branch';
    lines.push(`${kind} pattern: ${literal(path[2])} · step ${row.index + 1}`);
  }
  if (effect === 'lifecycle' && path[1] === 'repos') lines.push(`Repository: ${literal(path[2])}`);
  if (operation?.subject) lines.push(`For: ${literal(operation.subject)}`);
  if (operation?.tracker) lines.push(`Tracker: ${literal(operation.tracker)}`);
  if (operation?.root && operation.root !== row.project) lines.push(`Working folder: ${literal(operation.root)}`);
  lines.push(`Project: ${literal(row.project)}`, `Source: ${literal(row.source)}`);
  if (row.allowed) lines.push(`Already allowed: ${scope[row.allowed]}. Changing this replaces the permission.`);
  return lines;
}

function details({ permission: { path, value, target, occurrence } }) {
  return [`Setting: ${path.map(literal).join('.')} = ${literal(value)}`, `Occurrence: ${occurrence}`,
    ...(target ? ['', `Entry digest: ${literal(target.digest)}`, `Target identity: ${literal(target.identity)}`] : []),
    '', 'Saved permissions and review history are private to you in ~/.sassywares/trust/.'];
}

// Only a trusted synchronous human picker can implement pick. Return the exact
// option object from this screen, not a key from chat or a previous prompt.
// No default, implicit submission or exposure of the internal review nonce.
export function hostReview(pick, style = unstyled) {
  if (typeof pick !== 'function') return undefined;
  return prompt => {
    const { mode, rows, selected, blocked, operation } = prompt;
    const answers = [];
    let view;
    for (;;) {
      const index = answers.length;
      const row = rows[index];
      const requested = row && row.id === selected;
      const heading = `Permissions · ${row ? `${index + 1} of ${rows.length}` : 'Confirm choices'}`;
      const lines = [];
      const choices = [];
      const add = (key, label) => choices.push(Object.freeze({ key, label }));
      if (view) {
        lines.push(action(row.permission)[0], ...identity(row, requested && operation), '');
        if (view === 'D') lines.push(...details(row));
        else lines.push(action(row.permission)[1],
          'Configuration requests this access; it cannot approve itself.',
          '', 'Saved permissions apply to matching requests from this source, not changed code.',
          'Workflow approval is separate. Cancel to leave the review unchanged.');
      } else if (row) {
        if (!index) {
          lines.push(totals(prompt, style), '');
          if (blocked.length) lines.push(...blockedLines(blocked, style, rows), '');
          lines.push(mode === 'setup' ? 'Choosing permissions here won’t run any actions.' :
            `${mode === 'first-use' ? 'First use' : 'Action review'} · Only the requested action can run now.`, '');
        }
        if (requested) lines.push('Requested now');
        lines.push(...action(row.permission), '', ...identity(row, requested && operation));
        row.choices.forEach((choice, i) => add(String(i + 1), labels[choice]));
        add('D', 'Details');
        add('?', 'Why is this needed?');
      } else {
        rows.forEach((item, i) => {
          lines.push(`${i + 1}. ${action(item.permission)[0]} — ${labels[answers[i]]}`,
            ...identity(item, item.id === selected && operation), '');
        });
        const run = selected && answers[rows.findIndex(item => item.id === selected)] !== 'deny';
        lines.push('Save this review and any ongoing permissions. Workflow approval is separate.');
        add('1', run ? 'Confirm and continue with the requested action' : 'Confirm review — run nothing');
      }
      if (view || index) add('B', 'Back');
      add('Q', 'Cancel review');
      const result = pick(Object.freeze({ title: heading, lines: Object.freeze(lines), choices: Object.freeze(choices) }));
      if (!choices.includes(result) || result.key === 'Q') return null;
      if (result.key === 'B') {
        if (view) view = undefined;
        else answers.pop();
      } else if (result.key === 'D' || result.key === '?') view = result.key;
      else if (row) answers.push(row.choices[Number(result.key) - 1]);
      else return { challenge: prompt.challenge, choices: answers };
    }
  };
}
