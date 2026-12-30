// All project-controlled fields are quoted literal text, including paths and
// diagnostics. A host must render these strings as plain text, never markup.
export const literal = value => JSON.stringify(String(value)).replace(/[\u007f-\uffff]/g,
  c => '\\u' + c.charCodeAt(0).toString(16).padStart(4, '0'));

const effects = {
  merge: ['Merge pull requests', 'Merging changes the base branch.'],
  'delete-branch': ['Delete merged branches', 'Deletion removes the remote branch.'],
  'direct-push': ['Push the current branch', 'Publishes commits directly, without a pull request.'],
  prune: ['Remove managed worktrees', 'Cleanup deletes the managed checkout after delivery.'],
  lifecycle: ['Run a worktree script', 'Project code can change files during setup or teardown.'],
  'ticket-adapter': ['Run a ticket adapter', 'Project code can read ticket data or change the tracker.'],
  hook: ['Run a project hook', 'Project instructions and helpers can perform actions with your access.'],
};
const scope = { project: 'this project only', inheritors: 'this source and ALL current and future inheriting projects' };
const labels = {
  deny: 'Deny — skip this permission',
  once: 'Allow once — only this action now',
  project: `Always allow — ${scope.project}`,
  inheritors: `Always allow — ${scope.inheritors}`,
  keep: 'Keep the existing permission',
  revoke: 'Revoke the existing permission for its entire scope',
};
const modes = { setup: 'Setup review', 'first-use': 'First use', use: 'Action review' };
const field = path => path.map(literal).join(' / ');

export function totals({ rows, blocked }) {
  const allowed = rows.filter(row => row.allowed).length;
  return `${allowed} already allowed · ${rows.length - allowed} not allowed · ${blocked.length} blocked`;
}

export function blockedLines(blocked) {
  return blocked.map(({ path, index, reason }) =>
    `Blocked: ${field(path)}${index == null ? '' : ` step ${index + 1}`} — ${literal(reason)}`);
}

function describe(row, operation) {
  const { effect, path, value, target } = row.permission;
  const [name, why] = effects[effect];
  const lines = [name + ' — ' + why, `Project: ${literal(row.project)}`, `Source: ${literal(row.source)}`];
  if (effect === 'hook') {
    lines.push(`Hook: ${literal(path[1])} / ${literal(path[2])} / ${literal(path[3])} · step ${row.index + 1}`);
  } else if (target) lines.push(`Operation: ${literal(path.at(-1))}`);
  if (target) lines.push(`Runs: ${literal(value)}`, `Target: ${literal(target.path)}`);
  if (operation?.subject) lines.push(`For: ${literal(operation.subject)}`);
  if (operation?.tracker) lines.push(`Tracker: ${literal(operation.tracker)}`);
  if (operation?.root && operation.root !== row.project) lines.push(`Checkout: ${literal(operation.root)}`);
  if (row.allowed) lines.push(`Already allowed: ${scope[row.allowed]}. Changing scope replaces this grant.`);
  return lines;
}

function details({ permission: { path, value, target, occurrence } }) {
  return [`Setting: ${field(path)} = ${literal(value)}`, `Occurrence: ${occurrence}`,
    ...(target ? [`Entry digest: ${literal(target.digest)}`, `Target identity: ${literal(target.identity)}`] : []),
    'Standing permissions and review history are saved privately in ~/.sassywares/trust/.'];
}

// Only a trusted synchronous human picker can implement pick. Return the exact
// option object from this screen, not a key from chat or a previous prompt.
// No default, implicit submission or exposure of the internal review nonce.
export function hostReview(pick) {
  if (typeof pick !== 'function') return undefined;
  return prompt => {
    const { mode, rows, selected, blocked, operation } = prompt;
    const answers = [];
    let view;
    for (;;) {
      const index = answers.length;
      const row = rows[index];
      const requested = row && row.id === selected;
      const heading = `${modes[mode]} · ${row ? `${index + 1} of ${rows.length}` : 'Confirm choices'}`;
      const lines = [];
      const choices = [];
      const add = (key, label) => choices.push(Object.freeze({ key, label }));
      if (view) {
        if (view === 'D') lines.push(...details(row));
        else lines.push(effects[row.permission.effect][1],
          'Configuration requests this access; it cannot approve itself.',
          'A standing permission covers matching uses from this source, not changed code.',
          'Workflow approval is separate. Cancel to leave the review unchanged.');
      } else if (row) {
        if (!index) lines.push(totals(prompt), ...blockedLines(blocked),
          mode === 'setup' ? 'Nothing runs during setup.' : 'Only the requested action can run now.');
        if (requested) lines.push('Requested now');
        lines.push(...describe(row, requested && operation));
        row.choices.forEach((choice, i) => add(String(i + 1), labels[choice]));
        add('D', 'Details');
        add('?', 'Why is permission needed?');
      } else {
        rows.forEach((item, i) => {
          const { effect, value, path } = item.permission;
          const name = item.permission.target ? `${field(path)} step ${item.index + 1}: ${literal(value)}` : effects[effect][0];
          const choice = answers[i];
          lines.push(`${i + 1}. ${name} — ${labels[choice]}`);
          if (choice === 'project') lines.push(`   Project: ${literal(item.project)}`);
          if (choice === 'inheritors') lines.push(`   Source: ${literal(item.source)}`);
        });
        const run = selected && answers[rows.findIndex(item => item.id === selected)] !== 'deny';
        lines.push('Records this review and any standing permissions. Workflow approval is separate.');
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
