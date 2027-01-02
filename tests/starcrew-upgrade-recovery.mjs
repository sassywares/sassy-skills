// Offline rehearsal only. One quiescent writer owns the private fixture. The
// release pins, installer receipts and selections below are synthetic inputs,
// not authentication, a live upgrade writer, a harness or a permission review.
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import {
  chmodSync, cpSync, lstatSync, mkdirSync, mkdtempSync, readFileSync, realpathSync,
  renameSync, rmSync, writeFileSync,
} from 'node:fs';
import { tmpdir } from 'node:os';
import { basename, dirname, join } from 'node:path';
import test from 'node:test';
import { historicalNames } from '../skills/starcrew-setup/scripts/runtime/identity.mjs';
import { previewProject, recheckProject } from '../skills/starcrew-setup/scripts/runtime/upgrade-project.mjs';
import { compareUpgrade, releaseDigest } from '../skills/starcrew-setup/scripts/runtime/upgrade-proof.mjs';

const hash = bytes => createHash('sha256').update(bytes).digest('hex');
const read = path => readFileSync(path, 'utf8');
function create(path, bytes, mode = 0o600) {
  mkdirSync(dirname(path), { recursive: true, mode: 0o700 });
  writeFileSync(path, bytes, { flag: 'wx', mode });
  chmodSync(path, mode);
}

// releaseDigest includes every child name, type, mode and file digest.
function stamp(path) {
  const stat = lstatSync(path, { throwIfNoEntry: false });
  if (!stat) return null;
  assert.ok(stat.isDirectory() || (stat.isFile() && stat.nlink === 1));
  return { mode: stat.mode & 0o7777, sha256: stat.isDirectory() ? releaseDigest(path) : hash(readFileSync(path)) };
}

function copyToEmpty(from, to, expected) {
  assert.equal(stamp(to), null, 'occupied destination');
  assert.deepEqual(stamp(from), expected, 'source changed');
  cpSync(from, to, { recursive: true, force: false, errorOnExist: true });
  assert.deepEqual(stamp(to), expected, 'copy verification');
}

function syntheticPackage(base, name, repo, setup, roster) {
  const root = join(base, 'releases', setup);
  const installed = join(base, 'packages', setup);
  const version = '1.0.0-fixture';
  create(join(root, 'package.json'), JSON.stringify({
    name, version, repository: { url: `git+https://github.com/${repo}.git` }, pi: { skills: ['./skills'] },
  }));
  for (const skill of roster) {
    create(join(root, 'skills', skill, 'SKILL.md'), `---\nname: ${skill}\ndescription: fixture\n---\n`);
  }
  create(join(root, 'skills', setup, 'assets/roster'), roster.sort().join('\n') + '\n');
  create(join(root, 'skills', setup, 'scripts/example'), '#!/bin/sh\nexit 0\n', 0o700);
  const release = { source: name, revision: version, root, sha256: releaseDigest(root) };
  const selection = { source: name, revision: version, paths: [installed] };
  const receipt = join(base, 'receipts', setup);
  create(receipt, JSON.stringify(selection));
  copyToEmpty(root, installed, stamp(root));
  const verify = () => compareUpgrade(selection, () => release, () => {
    const bytes = read(receipt);
    return { ...JSON.parse(bytes), receiptSha256: hash(bytes) };
  });
  return { installed, verify };
}

function legacyRecords(project) {
  const plans = join(project, 'docs/plans');
  const plan = join(plans, 'feat-search/plan.md');
  const goal = join(plans, 'feat-index/goal.md');
  const done = join(dirname(goal), '01-load/plan.md');
  const slice = join(dirname(goal), '02-query/plan.md');
  const active = '---\nstatus: active\n---\n';
  const index = '\n## Revisions\n\n| ID | Status |\n|---|---|\n| [R01](revisions/R01-sort.md) | open |\n';
  const phases = '\n## Phases\n\n| Phase | Status |\n|---|---|\n| 1. Sort results | Pending |\n';
  create(plan, active + '# Search\n\nContinue with `sassy-work`.\n' + phases + index);
  create(goal, active + '# Index\n\nRecorded by `sassy-goal`.\n\n## Slices\n\n' +
    '| ID | Slice | Status |\n|---|---|---|\n| S1 | [Load](01-load/plan.md) | Done |\n' +
    '| S2 | [Query](02-query/plan.md) | Planned |\n' + index);
  create(done, '---\nstatus: done\n---\n# Load\n\n[Goal](../goal.md)\nDelivered with `sassy-ship`.\n');
  create(slice, active + '# Query\n\n[Goal](../goal.md)\nContinue with `sassy-work`.\n' + phases + index);
  // Same revision identity in three separate logs; never borrow confirmation.
  function amendment(owner, confirmed, asked) {
    const path = join(dirname(owner), 'revisions/R01-sort.md');
    create(path, `---\nstatus: open\nconfirmed: ${confirmed}\n---\n# R01 — Sort\n\n` +
      `Recorded by \`sassy-plan\` for [owner](../${basename(owner)}).\n\n## Asked\n\n> ${asked}\n`);
    return path;
  }
  const revision = amendment(plan, true, 'Sort search results by title.');
  const goalRevision = amendment(goal, false, 'Add another slice for sorting preferences?');
  const sliceRevision = amendment(slice, true, 'Sort query results by date.');
  return { plan, revision, goal, goalRevision, done, slice, sliceRevision };
}

// Structural coverage only. For separate human harness proof, run
// node tests/starcrew-upgrade-recovery.mjs --scaffold in an isolated TMPDIR.
// Inspect the printed paths with the installed readers, then remove the fixture.
if (process.argv[2] === '--scaffold') {
  const project = mkdtempSync(join(realpathSync(tmpdir()), 'starcrew-history-'));
  console.log(JSON.stringify({ project, ...legacyRecords(project) }, null, 2));
} else test('file-scoped migration, retirement and interrupted reverse recovery preserve local and historical data', t => {
  const base = mkdtempSync(join(realpathSync(tmpdir()), 'starcrew-recovery-'));
  t.after(() => rmSync(base, { recursive: true, force: true }));
  const old = syntheticPackage(base, '@sassywares/skills', 'sassywares/sassy-skills', 'sassy-setup', Object.keys(historicalNames));
  const next = syntheticPackage(base, '@sassywares/starcrew', 'sassywares/starcrew', 'starcrew-setup', Object.values(historicalNames));
  const project = join(base, 'project');
  const extension = join(project, '.agents/skills/sassy-local/SKILL.md');
  create(extension, '---\nname: sassy-local\ndescription: Project extension\n---\nUse `sassy-plan` here.\n');
  const custom = stamp(extension);
  const shipped = path => read(new URL(`../skills/${path}`, import.meta.url));
  const reader = shipped('starcrew-setup/references/plan-resolution.md');
  assert.match(reader, /exact, case-sensitive own key of the frozen `historicalNames` map.*scripts\/runtime\/identity\.mjs/);
  assert.match(reader, /as data only/);
  assert.match(reader, /no aliases, dispatch, approval or trust/);
  assert.match(reader, /Never rewrite history/);
  assert.match(shipped('starcrew-work/SKILL.md'), /plan-resolution\.md/);
  assert.match(shipped('starcrew-goal/SKILL.md'), /Historical skill names.*plan-resolution\.md.*nested slice plans and both revision logs/);
  const { plan, revision, goal, goalRevision, done: doneSlice, slice, sliceRevision } = legacyRecords(project);
  const docs = join(project, 'docs');
  const original = stamp(docs);
  function checkHistory() {
    assert.deepEqual(stamp(docs), original);
    for (const [path, status, current] of [
      [plan, 'active', 'starcrew-work'], [goal, 'active', 'starcrew-goal'],
      [doneSlice, 'done', 'starcrew-ship'], [slice, 'active', 'starcrew-work'],
      [revision, 'open', 'starcrew-plan'], [goalRevision, 'open', 'starcrew-plan'],
      [sliceRevision, 'open', 'starcrew-plan'],
    ]) {
      const text = read(path);
      assert.ok(text.startsWith(`---\nstatus: ${status}\n`));
      const name = text.match(/`(sassy-[a-z-]+)`/)[1];
      assert.equal(historicalNames[name], current);
    }
    assert.match(read(goal), /01-load\/plan\.md\) \| Done \|\n.*02-query\/plan\.md\) \| Planned \|/);
    for (const [owner, change] of [[plan, revision], [goal, goalRevision], [slice, sliceRevision]]) {
      const link = read(owner).match(/\[R01\]\(([^)]+)\)/)[1];
      assert.equal(join(dirname(owner), link), change);
      const text = read(change);
      assert.equal(join(dirname(change), text.match(/\[owner\]\(([^)]+)\)/)[1]), owner);
      assert.ok(text.includes(`\nconfirmed: ${owner !== goal}\n`));
    }
  }
  checkHistory();

  // Independent fixture inputs, not spans inferred by searching the target.
  const header = 'Local résumé `sassy-local`\n';
  const opening = '<!-- sassywares:skills v1 -->\nUse `';
  const template = opening + 'sassy-work` in `{{artifacts.plans}}`. Resume `sassy-work`.\n<!-- /sassywares:skills v1 -->';
  const firstOffset = Buffer.byteLength(header + opening);
  const secondOffset = Buffer.byteLength(header + opening + 'sassy-work` in `sassy-work`. Resume `');
  const block = {
    template, values: { 'artifacts.plans': 'sassy-work' }, evidence: 'fixture-template',
    spans: [firstOffset, secondOffset].map((start, i) => ({
      start, end: start + 'sassy-work'.length, from: 'sassy-work', to: 'starcrew-work', evidence: `fixture-work-${i}`,
    })),
  };
  const agents = header + template.replace('{{artifacts.plans}}', 'sassy-work') + '\n';
  const prefix = 'Résumé → `';
  const start = Buffer.byteLength(prefix);
  const spans = [{ start, end: start + 'sassy-plan'.length, from: 'sassy-plan', to: 'starcrew-plan', evidence: 'fixture-invocation' }];
  const instructions = prefix + 'sassy-plan`; prose `sassy-plan`; custom `sassy-local`.\r\n';
  function proposal(file, text, evidence) {
    create(join(project, file), text, 0o640);
    const request = () => ({
      root: project, file, beforeSha256: hash(text), ...evidence,
      oldRoster: old.verify().roster, newRoster: next.verify().roster,
    });
    return { preview: previewProject(request()), request };
  }
  const conflict = proposal('other/README.md', instructions, { spans });
  const managed = proposal('AGENTS.md', agents, { block });
  const direct = proposal('README.md', instructions, { spans });
  const local = instructions + 'New project edit\n';
  writeFileSync(conflict.preview.path, local);
  assert.throws(() => recheckProject(conflict.preview, conflict.request()), /stale project evidence/);

  const recovery = join(base, 'recovery');
  mkdirSync(recovery, { mode: 0o700 });
  const entries = [];
  function backup(path, after) {
    const before = stamp(path);
    const saved = join(recovery, `before-${entries.length}`);
    copyToEmpty(path, saved, before);
    entries.push({ path, saved, before, after });
  }
  // Record all verified backups before the first edit. The conflicting file
  // is not among the two independent selections.
  const selected = [
    [managed, header + opening + 'starcrew-work` in `sassy-work`. Resume `starcrew-work`.\n<!-- /sassywares:skills v1 -->\n'],
    [direct, instructions.replace('`sassy-plan`', '`starcrew-plan`')],
  ];
  for (const [{ preview }, expected] of selected) {
    assert.equal(preview.afterSha256, hash(expected));
    backup(preview.path, { mode: 0o640, sha256: preview.afterSha256 });
  }
  const prior = old.verify();
  backup(old.installed, null);
  const journal = join(recovery, 'journal.json');
  create(journal, JSON.stringify(entries));
  for (const [index, [{ preview, request }, expected]] of selected.entries()) {
    const { path, saved, before, after } = entries[index];
    assert.equal(path, preview.path);
    assert.deepEqual(stamp(saved), before);
    const bytes = recheckProject(preview, request());
    assert.deepEqual(readFileSync(path), bytes.before);
    assert.equal(bytes.after.toString(), expected);
    writeFileSync(path, bytes.after);
    assert.deepEqual(stamp(path), after);
  }
  assert.equal(read(conflict.preview.path), local);
  assert.deepEqual(stamp(extension), custom);

  const executable = join(old.installed, 'skills/sassy-setup/scripts/example');
  function retire() {
    next.verify();
    assert.deepEqual(old.verify(), prior);
    assert.deepEqual(stamp(entries.at(-1).saved), entries.at(-1).before);
    rmSync(old.installed, { recursive: true });
  }
  chmodSync(executable, 0o600);
  assert.throws(retire, /installation differs from release/);
  assert.equal(stamp(executable).mode, 0o600);
  chmodSync(executable, 0o700);
  retire();
  assert.equal(stamp(old.installed), null);
  next.verify();
  checkHistory();

  // Check exact post-state before vacating a slot. Never merge into or
  // overwrite a destination, even when resuming with a verified backup.
  function restore({ path, saved, before, after }) {
    assert.deepEqual(stamp(saved), before, 'backup changed');
    if (after) {
      assert.deepEqual(stamp(path), after, 'stale result');
      assert.equal(stamp(saved + '.result'), null, 'occupied result archive');
      renameSync(path, saved + '.result');
    }
    copyToEmpty(saved, path, before);
  }
  const reverse = () => JSON.parse(read(journal)).reverse();
  const retired = reverse()[0];
  const occupant = join(retired.path, 'unrelated');
  create(occupant, 'keep me');
  assert.throws(() => restore(retired), /occupied destination/);
  assert.equal(read(occupant), 'keep me');
  renameSync(retired.path, join(base, 'relocated-occupant'));
  restore(retired);
  assert.deepEqual(old.verify(), prior);
  create(join(recovery, 'restored-0'), retired.before.sha256);

  // Simulate a stop after one verified slot; reload the inventory and
  // reconcile the completed step before attempting the remaining two.
  const [done, second, first] = reverse();
  assert.equal(read(join(recovery, 'restored-0')), done.before.sha256);
  assert.deepEqual(stamp(done.path), done.before);
  const applied = read(second.path);
  writeFileSync(second.path, 'independent edit');
  assert.throws(() => restore(second), /stale result/);
  assert.equal(read(second.path), 'independent edit');
  writeFileSync(second.path, applied); // Fixture owner resolves the conflict.
  restore(second);
  chmodSync(first.saved, 0o600);
  assert.throws(() => restore(first), /backup changed/);
  assert.deepEqual(stamp(first.path), first.after);
  chmodSync(first.saved, first.before.mode);
  restore(first);
  for (const entry of reverse()) assert.deepEqual(stamp(entry.path), entry.before);
  assert.equal(read(conflict.preview.path), local);
  assert.deepEqual(stamp(extension), custom);
  checkHistory();
});
