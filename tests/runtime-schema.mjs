import assert from 'node:assert/strict';
import fs from 'node:fs';
import { syncBuiltinESMExports } from 'node:module';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { parseConfig, readConfig } from '../skills/starcrew-setup/scripts/runtime/config.mjs';
import { assertSchema, schema } from '../skills/starcrew-setup/scripts/runtime/schema.mjs';

const valid = source => {
  const { declarations, issues } = parseConfig(source);
  assert.deepEqual(issues, []);
  return declarations;
};

test('each key, open map item and group requires explicit metadata, even when nested', () => {
  assertSchema();
  const copy = structuredClone(schema);
  const next = copy.fields.pr.fields.future = { ...copy.fields.pr.fields.merge };
  delete next.trust;
  assert.throws(() => assertSchema(copy), /pr.future: unclassified/);
  next.trust = 'container';
  assert.throws(() => assertSchema(copy), /pr.future: unclassified/);
  for (const property of ['owner', 'inherit', 'shape', 'trust', 'fallback']) {
    const changed = structuredClone(schema);
    delete changed.fields.worktrees.fields.repos.item.fields.create[property];
    assert.throws(() => assertSchema(changed), /worktrees.repos.\*.create/);
  }
});

test('permissions and coordinated ownership are distinct from preferences and local identity', () => {
  const { git, repos, pr, commit, worktrees, hooks, tickets, knowledge, inherit, scope } = schema.fields;
  for (const rule of [scope, inherit, git.fields.repo, repos, worktrees.fields.groups, worktrees.fields.repos]) {
    assert.equal(rule.inherit, 'local');
  }
  assert.equal(knowledge.fields.read.inherit, 'replace');
  assert.equal(git.fields.base_map.inherit, 'merge');
  assert.equal(git.fields.base_map.owner, 'repo');
  assert.equal(commit.fields.branch.owner, 'shared');
  assert.equal(commit.fields.branch.trust, 'direct-push');
  assert.equal(commit.fields.branch.when, 'current');
  assert.equal(pr.fields.merge.trust, 'merge');
  assert.equal(pr.fields.delete_branch.trust, 'delete-branch');
  assert.equal(pr.fields.babysit.trust, 'preference');
  assert.equal(worktrees.fields.enabled.trust, 'preference');
  assert.equal(worktrees.fields.prune.trust, 'prune');
  for (const key of ['create', 'remove']) {
    assert.equal(worktrees.fields[key].trust, 'lifecycle');
    assert.equal(worktrees.fields.repos.item.fields[key].trust, 'lifecycle');
  }
  for (const group of Object.values(hooks.fields)) {
    for (const event of Object.values(group.item.fields)) assert.equal(event.trust, 'hook');
  }
  for (const op of Object.values(tickets.fields.operations.fields)) assert.equal(op.trust, 'ticket-adapter');
});

test('one layer preserves literal segments, list order, false and absence without granting or filling', () => {
  const layer = valid(`
scope: defaults
inherit: false
git: {base_map: {"release/1.0/*": main, "*": staging}}
pr: {merge: false}
knowledge:
  read:
    - "docs/#1"  # comment
    - a
    - a
hooks:
  pr:
    "*": {before_create: [some-skill mode:auto], after_merge: []}
  goal: {"feat-example": {before_slice: [one, two]}}
  work: {"*": {before_start: []}}
  push: {"*": {after_push: [publish-step]}}
check: {accept: [agents-md]}
`);
  assert.equal(layer.pr.merge, false);
  assert.equal(Object.hasOwn(layer.pr, 'babysit'), false);
  assert.deepEqual(layer.knowledge.read, ['docs/#1', 'a', 'a']);
  assert.deepEqual(layer.hooks.pr['*'].after_merge, []);
  assert.equal(layer.git.base_map['release/1.0/*'], 'main');
  valid('hooks: {work: {"*": {before_start: [safe_hook]}}}');
  valid('check: {accept: false}');
});

test('workspace member and extension maps are typed without inspecting a live checkout', () => {
  valid(`
git: {repo: workspace, mirror_branch: trunk, remote: owner/repo}
repos: {api: dev, web: main}
worktrees:
  enabled: true
  repos:
    api: {create: bin/up, remove: bin/down}
    web: {}
  groups: {core: [api, web]}
dogfood:
  recipes: {api: false, web: docs/run.md}
tickets:
  tracker: Example Tracker
  operations:
    comment: skill:my-ticket comment
    read: script:bin/read
`);
});

test('file reads accept exactly 1 MiB and reject overflow even after a short read', () => {
  const dir = fs.mkdtempSync(join(tmpdir(), 'sassy-config-'));
  const file = join(dir, 'config.yaml');
  const limit = 1024 * 1024;
  const { readSync } = fs;
  try {
    fs.writeFileSync(file, 'pr: {merge: false}\n#'.padEnd(limit, 'x'));
    assert.equal(readConfig(file).declarations.pr.merge, false);
    fs.appendFileSync(file, 'x');
    assert.throws(() => readConfig(file), /exceeds 1 MiB/);
    fs.truncateSync(file, limit);

    // Grow the file between reads, after the size seen by fstat.
    let total = 0;
    fs.readSync = (fd, buffer, offset, length, position) => {
      assert.ok(total + length <= limit + 1);
      const count = readSync(fd, buffer, offset, Math.min(length, 65536), position);
      if (!total) fs.appendFileSync(file, 'more bytes');
      total += count;
      return count;
    };
    syncBuiltinESMExports();
    assert.throws(() => readConfig(file), /exceeds 1 MiB/);
    assert.equal(total, limit + 1);
  } finally {
    fs.readSync = readSync;
    syncBuiltinESMExports();
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

test('structural failures do not yield a partial document', () => {
  for (const [source, message] of [
    ['pr: {"merge": true, merge: false}', /duplicate/i],
    ['pr: {merge: !!bool false}', /tag/i],
    ['pr: !unknown hello', /tag/i],
    ['x: !!js/function "function() {}"', /tag/i],
    ['x: &one [*one]', /anchor/i],
    ['<<: {pr: {merge: true}}', /merge key/i],
    ['? [pr, merge]\n: true', /string key/i],
    ['[a, b]', /mapping/], ['', /mapping/],
    ['---\n{}\n---\n{}', /one YAML/],
    ['%YAML 1.1\n---\npr: {merge: yes}', /1.2/],
    ['pr: {merge: false', /line/],
  ]) assert.throws(() => parseConfig(source), message, source);
});

test('invalid fields are identified by exact path; no prototype or unknown-key fallback', () => {
  for (const [source, path] of [
    ['pr: {merge: "true"}', ['pr', 'merge']],
    ['pr: {merge: null}', ['pr', 'merge']],
    ['pr: {future: true}', ['pr', 'future']],
    ['__proto__: {merge: true}', ['__proto__']],
    ['pr: {constructor: true}', ['pr', 'constructor']],
    ['git: {base_map: {"v1.5": []}}', ['git', 'base_map', 'v1.5']],
    ['knowledge: {read: [ok, 123]}', ['knowledge', 'read']],
    ['hooks: {pr: {"*": {after_merge: hook}}}', ['hooks', 'pr', '*', 'after_merge']],
    ['hooks: {work: {"*": {after_merge: []}}}', ['hooks', 'work', '*', 'after_merge']],
    ['worktrees: {groups: {core: api}}', ['worktrees', 'groups', 'core']],
    ['artifacts: {plans: ../escape}', ['artifacts', 'plans']],
    ['dogfood: {recipes: {api: true}}', ['dogfood', 'recipes', 'api']],
    ['dogfood: {timeout: 0}', ['dogfood', 'timeout']],
    ['dogfood: {keep: 1.5}', ['dogfood', 'keep']],
    ['commit: {branch: default}', ['commit', 'branch']],
    ['hooks: {work: {"*": {before_start: [../escape]}}}', ['hooks', 'work', '*', 'before_start']],
    ['tickets: {operations: {read: "skill:bad_name"}}', ['tickets', 'operations', 'read']],
    ['tickets: {operations: {read: "script:/outside"}}', ['tickets', 'operations', 'read']],
    ['tickets: {operations: {invent: "skill:hello"}}', ['tickets', 'operations', 'invent']],
  ]) assert.deepEqual(parseConfig(source).issues.map(issue => issue.path), [path], source);
});
