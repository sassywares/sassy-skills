// generated_by: starcrew-setup@1.0.0
// A layer has declarations, not effective defaults or grants. Owners describe
// coordinated runs: project = active root, shared = workspace policy, repo =
// member policy, workspace = workspace only, layer = source-local metadata.
// `local` on a map fences its entire subtree. null means absent, not YAML null.
const field = (shape, fallback, owner, inherit, trust) => ({ shape, fallback, owner, inherit, trust });
const map = (owner, inherit, trust, fields) => ({
  ...field('map', {}, owner, inherit, trust), fields,
});
const keyed = (key, owner, inherit, trust, item) => ({
  ...field('dictionary', {}, owner, inherit, trust), key, item,
});
const hook = (owner, points) => keyed('pattern', owner, 'merge', 'hook',
  map(owner, 'merge', 'hook', Object.fromEntries(points.map(point =>
    [point, field('steps', [], owner, 'replace', 'hook')]))));
const lifecycle = owner => ({
  create: field('path', null, owner, 'replace', 'lifecycle'),
  remove: field('path', null, owner, 'replace', 'lifecycle'),
});

export const schema = map('project', 'merge', 'container', {
  scope: field('scope', null, 'layer', 'local', 'identity'),
  inherit: field('boolean', true, 'layer', 'local', 'identity'),
  artifacts: map('project', 'merge', 'container', {
    plans: field('path', 'docs/plans', 'project', 'replace', 'preference'),
    sketches: field('path', 'docs/sketches', 'project', 'replace', 'preference'),
    solutions: field('path', 'docs/solutions', 'project', 'replace', 'preference'),
    handbooks: field('path', 'docs/handbooks', 'project', 'replace', 'preference'),
    concepts: { ...field('path', 'docs/concepts.md', 'project', 'replace', 'preference'), probe: 'root-concepts' },
    strategy: field('path', 'docs/strategy.md', 'project', 'replace', 'preference'),
  }),
  knowledge: map('project', 'merge', 'container', {
    read: field('paths', ['docs/solutions', 'docs/concepts.md'], 'project', 'replace', 'preference'),
    write: field('boolean', true, 'project', 'replace', 'preference'),
  }),
  git: map('project', 'merge', 'container', {
    repo: field('text', 'origin', 'project', 'local', 'identity'),
    base_map: { ...keyed('pattern', 'repo', 'merge', 'preference',
      field('branch', null, 'repo', 'replace', 'preference')), probe: 'remote-default' },
    remote: field('text', null, 'workspace', 'local', 'identity'),
    mirror_branch: field('branch', 'main', 'workspace', 'local', 'identity'),
  }),
  repos: keyed('member', 'workspace', 'local', 'identity',
    field('branch', null, 'workspace', 'local', 'preference')),
  commit: map('shared', 'merge', 'container', {
    // Only current requests a direct push. Branch selection alone is not a grant.
    branch: { ...field('policy', 'new', 'shared', 'replace', 'direct-push'), when: 'current' },
  }),
  pr: map('repo', 'merge', 'container', {
    babysit: field('boolean', true, 'repo', 'replace', 'preference'),
    merge: field('boolean', false, 'repo', 'replace', 'merge'),
    delete_branch: field('boolean', false, 'repo', 'replace', 'delete-branch'),
  }),
  hooks: map('project', 'merge', 'container', {
    pr: hook('repo', ['before_create', 'after_create', 'before_merge', 'after_merge']),
    push: hook('repo', ['after_push']),
    work: hook('shared', ['before_start']),
    goal: hook('project', ['before_slice', 'after_close']),
  }),
  worktrees: map('shared', 'merge', 'container', {
    enabled: field('boolean', false, 'shared', 'replace', 'preference'),
    prune: field('boolean', false, 'shared', 'replace', 'prune'),
    dir: field('parent', '~/.sassywares/worktrees', 'shared', 'replace', 'preference'),
    ...lifecycle('shared'),
    repos: keyed('member', 'workspace', 'local', 'identity',
      map('workspace', 'local', 'container', lifecycle('repo'))),
    groups: keyed('member', 'workspace', 'local', 'identity',
      field('members', [], 'workspace', 'local', 'identity')),
  }),
  dogfood: map('project', 'merge', 'container', {
    enabled: field('boolean', false, 'project', 'replace', 'preference'),
    recipe: field('path', 'docs/dogfood.md', 'repo', 'replace', 'preference'),
    recipes: keyed('member', 'workspace', 'merge', 'preference',
      field('recipe', null, 'workspace', 'replace', 'preference')),
    reports: field('path', '.sassywares/dogfood/reports', 'project', 'replace', 'preference'),
    timeout: field('positive', 900, 'project', 'replace', 'preference'),
    keep: field('positive', 10, 'project', 'replace', 'preference'),
  }),
  tickets: map('project', 'merge', 'container', {
    tracker: field('text', null, 'project', 'replace', 'preference'),
    operations: map('project', 'merge', 'container', Object.fromEntries(
      ['read', 'search', 'create', 'comment', 'upload'].map(op =>
        [op, field('adapter', null, 'project', 'replace', 'ticket-adapter')]))),
  }),
  // Accepted for old files only. Never interpret it as permission to suppress findings.
  check: map('layer', 'local', 'container', {
    accept: field('ignored', null, 'layer', 'local', 'retired'),
  }),
});

export const text = value => typeof value === 'string' && value.trim() !== '' && !/[\x00-\x1f\x7f]/u.test(value);
const path = value => text(value) && !/^(?:~|\/|[a-z]:)/i.test(value) &&
  !value.includes('\\') && !value.split('/').includes('..');
const member = value => path(value) && value !== '.' && !value.includes('/');
const pattern = value => text(value) && !value.slice(0, -1).includes('*');
const list = test => value => Array.isArray(value) && value.every(test);
const shapes = {
  text, path, member, pattern,
  boolean: value => typeof value === 'boolean',
  positive: value => Number.isSafeInteger(value) && value > 0,
  scope: value => ['project', 'defaults', 'workspace', 'global'].includes(value),
  policy: value => value === 'current' || value === 'new',
  branch: value => text(value) && !/[\s*]/u.test(value),
  recipe: value => value === false || path(value),
  parent: value => text(value) && (path(value) || /^(?:~?\/)/.test(value)),
  paths: list(path), members: list(member),
  ignored: () => true, // Historical check.accept had no enforced shape.
  // Project hooks accept safe names outside the narrower ticket skill grammar.
  steps: list(value => text(value) && /^[A-Za-z0-9_-][A-Za-z0-9_.-]*(?: .*)?$/.test(value)),
  adapter: value => text(value) && (/^skill:[a-z0-9]+(?:-[a-z0-9]+)*(?: .*)?$/.test(value) ||
    (value.startsWith('script:') && path(value.slice(7)) && !/\s/.test(value))),
};

// No implicit trust class, including inside open-ended maps or newly added groups.
const classes = ['preference', 'identity', 'retired', 'direct-push', 'merge', 'delete-branch',
  'prune', 'hook', 'lifecycle', 'ticket-adapter'];
export function assertSchema(rule = schema, name = '<root>') {
  const group = rule.shape === 'map' || rule.shape === 'dictionary';
  if ((!classes.includes(rule.trust) && !(group && rule.trust === 'container')) ||
      (rule.shape === 'ignored' && rule.trust !== 'retired')) {
    throw new Error(`${name}: unclassified trust effect`);
  }
  if (!['layer', 'project', 'workspace', 'shared', 'repo'].includes(rule.owner) ||
      !['local', group ? 'merge' : 'replace'].includes(rule.inherit) || rule.fallback === undefined) {
    throw new Error(`${name}: incomplete configuration rule`);
  }
  if (rule.shape === 'map') {
    for (const [key, child] of Object.entries(rule.fields)) assertSchema(child, `${name}.${key}`);
  } else if (rule.shape === 'dictionary') {
    if (!['pattern', 'member'].includes(rule.key)) throw new Error(`${name}: unknown key shape`);
    assertSchema(rule.item, `${name}.*`);
  } else if (!Object.hasOwn(shapes, rule.shape) ||
             (rule.fallback !== null && !shapes[rule.shape](rule.fallback))) {
    throw new Error(`${name}: unknown shape or invalid default`);
  }
}
assertSchema();

// Validate declarations only. Required siblings, effective topology, permission
// checks and path/executable resolution need the operation and the other layers.
export function validateLayer(value) {
  const issues = [];
  function visit(rule, current, keys) {
    const invalid = (reason, path = keys) => issues.push({ path, reason });
    if (rule.shape !== 'map' && rule.shape !== 'dictionary') {
      if (!shapes[rule.shape](current)) invalid(`expected ${rule.shape}`);
      return;
    }
    if (current === null || typeof current !== 'object' || Array.isArray(current)) {
      invalid('expected a mapping');
      return;
    }
    for (const [key, item] of Object.entries(current)) {
      const path = [...keys, key];
      if (rule.shape === 'dictionary') {
        if (!shapes[rule.key](key)) invalid(`invalid ${rule.key} key`, path);
        else visit(rule.item, item, path);
      } else if (Object.hasOwn(rule.fields, key)) visit(rule.fields[key], item, path);
      else invalid('unknown configuration key', path);
    }
  }
  visit(schema, value, []);
  return issues;
}
