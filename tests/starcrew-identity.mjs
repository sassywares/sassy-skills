import assert from 'node:assert/strict';
import { readFileSync, readdirSync, statSync } from 'node:fs';
import test from 'node:test';
import { historicalNames, reservedNames } from '../skills/starcrew-setup/scripts/runtime/identity.mjs';
import { parseDocument } from '../skills/starcrew-setup/scripts/runtime/vendor/yaml.mjs';

const root = new URL('../', import.meta.url);
const read = name => readFileSync(new URL(name, root), 'utf8');
const roster = read('skills/starcrew-setup/assets/roster').trim().split('\n');
// The exact public names at cutover, independent of subsequent roster additions.
const cutover = `babysit commit commit-push-pr compound cycle debug docs dogfood goal
handoff overview plan review scout setup ship simplify sketch skill strategy ticket
validate work worktree`.split(/\s+/);

test('cutover mapping is frozen, bijective and not executable', () => {
  assert.ok(Object.isFrozen(historicalNames));
  assert.deepEqual(historicalNames, Object.fromEntries(cutover.map(suffix =>
    [`sassy-${suffix}`, `starcrew-${suffix}`])));
  assert.equal(new Set(Object.values(historicalNames)).size, cutover.length);
  assert.deepEqual(roster, readdirSync(new URL('skills/', root)).sort());
  const reserved = reservedNames(roster);
  for (const [prior, current] of Object.entries(historicalNames)) {
    assert.ok(!roster.includes(prior) && roster.includes(current));
    assert.ok(reserved.includes(prior) && reserved.includes(current));
    assert.throws(() => reservedNames(roster.filter(name => name !== current)), /incomplete suite roster/);
  }
  for (const name of ['starcrew-custom', 'sassy-custom', 'sassy-skills-closeout']) {
    assert.ok(!reserved.includes(name));
  }
});

function checkReferences(name, body) {
  // The authoring guide illustrates syntax with a placeholder, not a shipped file.
  if (name === 'starcrew-skill') body = body.replace('"read `references/x.md` before doing Y"', '');
  const setupRefs = new Set();
  // The guide lists the shared setup files by basename before its dogfood example.
  if (name === 'starcrew-skill') setupRefs.add('references/dogfood.md');
  const reference = /(?:`?([\w-]+)`?(?:\s+skill)?['’]s\s+)?`(references\/[\w-]+\.md)`(?: in the `([\w-]+)` skill)?/g;
  for (const [, before, path, after] of body.matchAll(reference)) {
    const explicit = before === 'this' ? name : before ?? after;
    if (explicit === 'starcrew-setup') setupRefs.add(path);
    // Only an already attributed shared file can be repeated in shorthand.
    const owner = explicit ?? (setupRefs.has(path) ? 'starcrew-setup' : name);
    const target = new URL(`skills/${owner}/${path}`, root);
    assert.ok(roster.includes(owner) && statSync(target, { throwIfNoEntry: false })?.isFile(),
      `${name}: ${owner}/${path}`);
  }
}

test('package and skill discovery agree, with no old launcher aliases', () => {
  const manifest = JSON.parse(read('package.json'));
  assert.equal(manifest.name, '@sassywares/starcrew');
  assert.deepEqual(manifest.pi.skills, ['./skills']);
  assert.equal(manifest.repository.url, 'git+https://github.com/sassywares/starcrew.git');
  assert.equal(manifest.bin, undefined);
  for (const name of roster) {
    const skill = read(`skills/${name}/SKILL.md`);
    const header = skill.match(/^---\n([\s\S]*?)\n---\n/);
    assert.ok(header, name);
    const doc = parseDocument(header[1]);
    assert.deepEqual(doc.errors, [], name);
    const meta = doc.toJS();
    assert.equal(meta.name, name);
    assert.match(name, /^starcrew-[a-z0-9]+(?:-[a-z0-9]+)*$/);
    assert.ok(name.length <= 64);
    assert.ok(meta.description?.trim() && meta.description.length <= 1024, name);
    assert.ok(!meta['disable-model-invocation'], name);
    checkReferences(name, skill.slice(header[0].length));
  }
});

test('a broken owner-qualified reference cannot borrow another skill’s file', () => {
  const goal = read('skills/starcrew-goal/SKILL.md');
  // check.md exists in both goal and setup, but not in the named plan skill.
  const broken = goal.replace('`references/revision-format.md`', '`references/check.md`');
  assert.throws(() => checkReferences('starcrew-goal', broken),
    /starcrew-goal: starcrew-plan\/references\/check\.md/);
});
