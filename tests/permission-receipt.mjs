import assert from 'node:assert/strict';
import { test } from 'node:test';
import { reviewLines } from '../skills/starcrew-setup/scripts/runtime/permission-ui.mjs';

test('verified receipt groups decisions by exact project and settings source and keeps details literal', () => {
  const project = '/projects/one\nRevoked: fake';
  const local = '/projects/one/.sassywares/config.yaml';
  const shared = '/defaults/.sassywares/config.yaml';
  const row = (effect, path, fields = {}) => ({ project, source: local, allowed: null, ...fields,
    permission: { effect, path, value: 'private arguments', target: fields.target } });
  const target = { path: '/projects/one/\u202eprepare', digest: 'private digest' };
  const hook = (pattern, index, allowed = null) => row('hook', ['hooks', 'pr', pattern, 'after_merge'],
    { target, index, allowed });
  const rows = [
    row('merge', ['pr', 'merge'], { allowed: 'project' }),
    hook('topic/*\u001b', 0, 'project'),
    row('delete-branch', ['pr', 'delete_branch'], { source: shared, allowed: 'inheritors' }),
    hook('topic/*\u001b', 1),
    row('direct-push', ['commit', 'branch'], { project: '/projects/two', source: shared }),
    hook('release/*', 1, 'project'),
    row('lifecycle', ['worktrees', 'repos', 'app"team', 'remove']),
  ];
  const choices = ['keep', 'project', 'inheritors', 'deny', 'deny', 'project', 'revoke'];
  assert.deepEqual(reviewLines({ reviewed: true, rows, choices }), [
    '', String.raw`Project: "/projects/one\nRevoked: fake"`,
    '  Settings source: "/projects/one/.sassywares/config.yaml"',
    '    Unchanged: Merge pull requests — this project only',
    '    Allowed: Run a project task after a pull request merges — this project only',
    String.raw`      Branch pattern: "topic/*\u001b" · step 1`,
    String.raw`      File: "/projects/one/\u202eprepare"`,
    '    Skipped: Run a project task after a pull request merges',
    String.raw`      Branch pattern: "topic/*\u001b" · step 2`,
    String.raw`      File: "/projects/one/\u202eprepare"`,
    '    Allowed: Run a project task after a pull request merges — this project only',
    '      Branch pattern: "release/*" · step 2',
    String.raw`      File: "/projects/one/\u202eprepare"`,
    '    Revoked: Run a script when removing a temporary work folder',
    String.raw`      Repository: "app\"team"`,
    '  Settings source: "/defaults/.sassywares/config.yaml"',
    '    Allowed: Delete merged branches — all projects using these settings, now and in the future',
    '', 'Project: "/projects/two"',
    '  Settings source: "/defaults/.sassywares/config.yaml"',
    '    Skipped: Push the current branch',
  ]);
});

test('an unverified review has no decision receipt', () => {
  assert.deepEqual(reviewLines({ reviewed: false }), []);
});
