// generated_by: starcrew-setup@1.0.0
// Frozen identity pairs at the Starcrew cutover. Historical references are
// reader data, never executable aliases or evidence of installation ownership.
export const historicalNames = Object.freeze({
  'sassy-babysit': 'starcrew-babysit',
  'sassy-commit': 'starcrew-commit',
  'sassy-commit-push-pr': 'starcrew-commit-push-pr',
  'sassy-compound': 'starcrew-compound',
  'sassy-cycle': 'starcrew-cycle',
  'sassy-debug': 'starcrew-debug',
  'sassy-docs': 'starcrew-docs',
  'sassy-dogfood': 'starcrew-dogfood',
  'sassy-goal': 'starcrew-goal',
  'sassy-handoff': 'starcrew-handoff',
  'sassy-overview': 'starcrew-overview',
  'sassy-plan': 'starcrew-plan',
  'sassy-review': 'starcrew-review',
  'sassy-scout': 'starcrew-scout',
  'sassy-setup': 'starcrew-setup',
  'sassy-ship': 'starcrew-ship',
  'sassy-simplify': 'starcrew-simplify',
  'sassy-sketch': 'starcrew-sketch',
  'sassy-skill': 'starcrew-skill',
  'sassy-strategy': 'starcrew-strategy',
  'sassy-ticket': 'starcrew-ticket',
  'sassy-validate': 'starcrew-validate',
  'sassy-work': 'starcrew-work',
  'sassy-worktree': 'starcrew-worktree',
});

// Reserve both generations for extension lookup, even in projects that
// contain vendored copies. New suite members only need the live roster.
export function reservedNames(roster) {
  const current = new Set(roster);
  if (Object.values(historicalNames).some(name => !current.has(name))) {
    throw new Error('incomplete suite roster');
  }
  return [...current, ...Object.keys(historicalNames)];
}
