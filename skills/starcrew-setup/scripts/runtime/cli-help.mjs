// generated_by: starcrew-setup@1.0.0
import { createInterface } from 'node:readline';
import { paint, prose } from './display.mjs';

// Syntax, purpose / consequences and an example suffix. Help never dispatches.
const guide = {
  config: {
    init: ['--scope SCOPE [--settings JSON] [--write]', 'Preview declarations. Write creates a missing file only.', '--scope project'],
    check: ['[--scope SCOPE] [--head BRANCH] [--goal FOLDER]', 'Check wiring. Drift blocks; actions are optional.'],
    sync: ['[--scope SCOPE] [--no-agents] [--write]', 'Preview routing. Write can update AGENTS.md, not existing YAML.'],
    get: ['KEY[,KEY...]', 'Read effective values, including inherited settings.', 'git.repo,worktrees.enabled'],
    explain: ['KEY', 'Trace a setting to its source and overrides.', 'worktrees.enabled'],
    'trust-review': ['[--scope project|workspace]', 'Review permissions separately. No configured action runs.'],
    context: ['OP [--run-id ID] [--stats]', 'Open or refresh a private workflow run. This grants no access.', 'work'],
    'complete-context': ['ID', 'Close a workflow run by its returned ID.', 'RUN_ID'],
  },
  worktree: {
    create: ['BRANCH [--from REF]', 'Create or reuse a checkout. A project wrapper may run.', 'feat/search --from origin/main'],
    list: ['[--path SLUG | --env BRANCH]', 'Find checkouts, local edits and upstream state.'],
    remove: ['SLUG [--force]', 'Remove a checkout, not its branch. Force can lose work.', 'feat-search'],
  },
  workspace: {
    branches: ['', 'Compare member branches with their bases.'],
    'checkout-bases': ['', 'Switch member checkouts to their configured bases.'],
    pull: ['', 'Fetch and update member checkouts.'],
    snapshot: ['[-m TEXT] [--dry-run | --no-push] [--create-remote]', 'Mirror and push by default. Remote creation needs approval.', '--dry-run'],
    create: ['BRANCH [--working REPOS] [--supporting REPOS] [--group NAMES] [--exclude REPOS]', 'Create a selected group. Separate names with commas.', 'feat/search --working api'],
    list: ['[--env GROUP] [--path]', 'Find managed groups, members and paths.'],
    resume: ['GROUP', 'Verify a group and locate its checkout.', 'feat-search'],
    expand: ['GROUP [--promote REPOS] [--add-working REPOS] [--supporting REPOS] [--apply]', 'Preview adding or promoting members before applying.', 'feat-search --add-working web'],
    deliver: ['GROUP --repo NAME --outcome STATE', 'Record delivery evidence, not a merge. States: pending, failed, unknown, unchanged, merged. Merged needs --from after_merge --hooks ok --pr URL --head SHA --checkout DIR.', 'feat-search --repo api --outcome pending'],
    reconcile: ['GROUP [--check | --apply --plan DIGEST]', 'Preview file differences. Apply only the approved digest.', 'feat-search'],
    remove: ['GROUP [--apply] [--auto]', 'Preview teardown. Automatic cleanup also requires trusted pruning and delivery evidence.', 'feat-search'],
  },
};
const groups = Object.keys(guide);
const hints = {
  config: 'SCOPE: global, defaults, workspace or project. For get, explain and context: --scope project|workspace, --session JSON and --request JSON. Overrides are not approvals.',
  worktree: 'Use the standalone repository. Check the branch and local edits before removal.',
  workspace: 'Use the workspace root. GROUP is the slug or branch; working members share a branch, supporting members are detached.',
};
const why = 'Use config to inspect decisions, worktree for one repository, workspace for several. Confirm targets before any change. Configuration is not approval.';

export const known = (group, op) => groups.includes(group) && Object.hasOwn(guide[group], op);

function page(name, group, op, details = false) {
  if (!group) {
    console.log(`Usage: ${name} [--root DIR] GROUP COMMAND [arguments]`);
    for (const key of groups) console.log(`${paint('title', key)}\n${prose(Object.keys(guide[key]).join('  '))}`);
    console.log(`\n${name} config explain worktrees.enabled\n${name} worktree list\n${name} --root DIR workspace branches`);
    console.log(prose('Config init/sync preview without --write. Workspace removal, expansion and reconciliation preview without --apply. Trust is separate.'));
    console.log(`See ${name} help GROUP [COMMAND] for examples.`);
    return;
  }
  console.log(`${paint('title', group)}\n${prose(hints[group])}`);
  for (const [key, [syntax, purpose, example = '']] of Object.entries(guide[group])) {
    if (op && op !== key) continue;
    const command = `${name} ${group} ${key}`;
    console.log(`${paint('good', command)}${syntax ? ' ' + syntax : ''}\n  ${prose(purpose)}`);
    if (example && (op || details)) console.log(`  Example: ${command} ${example}`);
  }
}

export async function help(name, group, op, browse) {
  if (group && (!groups.includes(group) || (op && !known(group, op)))) throw new Error(`Unknown topic. See ${name} --help`);
  page(name, group, op, true);
  if (!browse) return;
  const input = createInterface({ input: process.stdin, terminal: false });
  const menu = () => {
    console.log(group ? 'D  Details   ?  Why\nB  Back      Q  Cancel' :
      '1  Config   2  Worktree   3  Workspace\nD  Details  ?  Why        Q  Cancel');
    console.log('Choose a key, then Enter:');
  };
  try {
    menu();
    for await (const answer of input) {
      const key = answer.trim().toUpperCase();
      if (!key || key === 'Q') break;
      if (key === '?') console.log(prose(why));
      else if (key === 'D') {
        for (const topic of group ? [group] : groups) page(name, topic, null, true);
      } else if (group && key === 'B') group = null;
      else if (!group && /^[123]$/.test(key)) {
        group = groups[Number(key) - 1];
        page(name, group);
      } else console.log('Choose one of the displayed keys and press Enter.');
      menu();
    }
  } finally { input.close(); }
}
