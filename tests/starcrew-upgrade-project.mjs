import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { linkSync, mkdirSync, mkdtempSync, readFileSync, realpathSync, renameSync, rmSync, symlinkSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import test from 'node:test';
import { historicalNames } from '../skills/starcrew-setup/scripts/runtime/identity.mjs';
import { previewProject, recheckProject } from '../skills/starcrew-setup/scripts/runtime/upgrade-project.mjs';

const hash = bytes => createHash('sha256').update(bytes).digest('hex');
const oldRoster = Object.keys(historicalNames);
const newRoster = Object.values(historicalNames);
const source = 'π → `sassy-work` and `sassy-worktree`\r\nKeep `sassy-work`, `sassy-work-local`, `sassy-custom` and sassy-work.';
const span = (from, text = source, offset = 0) => {
  const start = Buffer.from(text).indexOf(from, offset);
  return { start, end: start + from.length, from, to: historicalNames[from], evidence: `resolution:${start}` };
};

function fixture(t, text = source, file = 'AGENTS.md') {
  const root = mkdtempSync(join(realpathSync(tmpdir()), 'project-preview-'));
  t.after(() => rmSync(root, { recursive: true, force: true }));
  mkdirSync(dirname(join(root, file)), { recursive: true });
  writeFileSync(join(root, file), text);
  return { root, file, oldRoster, newRoster, beforeSha256: hash(text), spans: [span('sassy-work', text)] };
}

test('byte diff is precise, sorted and read-only; custom references and unattributed occurrences survive', t => {
  const request = fixture(t, source, 'client/AGENTS.md');
  request.spans.unshift(span('sassy-worktree'));
  const expected = 'π → `starcrew-work` and `starcrew-worktree`\r\n' + source.split('\r\n')[1];
  const preview = previewProject(request);
  assert.equal(preview.beforeSha256, hash(source));
  assert.equal(preview.afterSha256, hash(expected));
  assert.deepEqual(preview.edits, [span('sassy-work'), span('sassy-worktree')]);
  assert.deepEqual(recheckProject(preview, request), { before: Buffer.from(source), after: Buffer.from(expected) });
  assert.deepEqual(readFileSync(preview.path), Buffer.from(source));
});

test('no name inference, prose, unknown or misbound mapping, duplicate range or incomplete roster', t => {
  const request = fixture(t);
  const [work] = request.spans;
  const local = span('sassy-work-local').start;
  for (const change of [
    { oldRoster: oldRoster.slice(1) }, { newRoster: [...newRoster, 'starcrew-local'] },
    { newRoster: [newRoster[1], ...newRoster.slice(1)] }, { spans: [] }, { spans: undefined },
    { spans: [work, work] }, { spans: [{ ...work, evidence: ' ' }] },
    { spans: [{ ...work, to: 'starcrew-worktree' }] }, { spans: [{ ...work, end: work.end + 1 }] },
    { spans: [{ ...span('sassy-custom'), to: 'starcrew-custom' }] },
    { spans: [{ ...work, start: local, end: local + work.from.length }] },
  ]) assert.throws(() => previewProject({ ...request, ...change }));
  for (const text of ['Read about sassy-work here.', '``sassy-work``', '`sassy-work`\0']) {
    assert.throws(() => previewProject(fixture(t, text)));
  }
});

// Synthetic independently supplied old template; not a release provenance test.
const template = ['<!-- sassywares:skills v6 -->', '## Skills', '| `sassy-work` | `sassy-ship` |',
  'Plans: `{{artifacts.plans}}`', 'Also `sassy-work` and `sassy-local`.', '<!-- /sassywares:skills v6 -->'].join('\r\n');
const rendered = template.replace('{{artifacts.plans}}', 'sassy-work');
const managed = `私: \`sassy-work\`\n${rendered}\r\nCustom: \`sassy-ship\``;

const work = span('sassy-work', managed, Buffer.from(managed).indexOf('|'));
const ship = span('sassy-ship', managed);
const repeat = span('sassy-work', managed, Buffer.from(managed).indexOf('Also'));
const block = { template, values: { 'artifacts.plans': 'sassy-work' }, evidence: 'fixture:verified-routing-v6',
  spans: [repeat, ship, work] };

test('exact managed template only: preserve markers, anchors, mixed endings and neighboring text', t => {
  const request = { ...fixture(t, managed), spans: undefined, block };
  const expected = managed.replace('| `sassy-work` | `sassy-ship` |', '| `starcrew-work` | `starcrew-ship` |')
    .replace('Also `sassy-work`', 'Also `starcrew-work`');
  const preview = previewProject(request);
  assert.deepEqual(preview.edits, [work, ship, repeat]);
  assert.equal(preview.blockEvidence, block.evidence);
  assert.equal(preview.afterSha256, hash(expected));
  assert.deepEqual(recheckProject(preview, request).after, Buffer.from(expected));
  assert.deepEqual(readFileSync(preview.path), Buffer.from(managed));
});

test('authentic block fails as a unit if any invocation is custom, unresolved or misattributed', t => {
  const request = { ...fixture(t, managed), spans: undefined, block };
  const preview = previewProject(request);
  for (const spans of [
    undefined, [work, repeat], [work, ship], [work, ship, work],
    [work, ship, { ...repeat, evidence: ' ' }], [work, ship, { ...repeat, evidence: work.evidence }],
    [work, ship, { ...repeat, evidence: block.evidence }], [work, ship, { ...repeat, to: ship.to }],
    [work, ship, span('sassy-work', managed)], [work, ship, span('sassy-work', managed, ship.end)],
    [...block.spans, span('sassy-work', managed)],
  ]) {
    const mixed = { ...request, block: { ...block, spans } };
    assert.throws(() => previewProject(mixed), /evidence/);
    assert.throws(() => recheckProject(preview, mixed), /evidence/);
  }
  for (const change of [{ evidence: 'other-template' }, { spans: [work, ship, { ...repeat, evidence: 'other-resolution' }] }]) {
    assert.throws(() => recheckProject(preview, { ...request, block: { ...block, ...change } }), /changed/);
  }
  assert.deepEqual(readFileSync(preview.path), Buffer.from(managed));
});

test('edited, ambiguous, misplaced and stale managed blocks cannot fall back to spans', t => {
  for (const text of [managed.replace('Skills', 'Local'), managed.replace('v6', 'v7'),
    managed.replace('<!-- /sassywares:skills v6 -->', ''), managed + '\n' + rendered, 'x' + rendered, rendered + 'x']) {
    const request = fixture(t, text);
    assert.throws(() => previewProject(request));
    assert.throws(() => previewProject({ ...request, spans: undefined, block }));
  }
  const request = fixture(t, managed);
  assert.throws(() => previewProject({ ...request, block }));
  assert.throws(() => previewProject({ ...request, spans: undefined, block: { ...block, values: {} } }));
  assert.throws(() => previewProject({ ...fixture(t, managed, 'README.md'), spans: undefined, block }));
});

test('exclude historical ledgers, revisions, custom extensions and noncanonical paths even with matching names', t => {
  for (const file of ['docs/plans/feat-old.md', 'ledger/feature/plan.md', 'ledger/goal.md', 'plans/README.md',
    'revisions/R01-add.md', '.agents/skills/sassy-custom/SKILL.md', '.sassywares/config.yaml']) {
    const request = fixture(t, source, file);
    assert.throws(() => previewProject(request), /not a live/);
    assert.equal(readFileSync(join(request.root, file), 'utf8'), source);
  }
  const request = fixture(t);
  for (const file of ['./AGENTS.md', 'a/../AGENTS.md', '../AGENTS.md', join(request.root, request.file)]) {
    assert.throws(() => previewProject({ ...request, file }), /not a live/);
  }
});

test('linked directories, files, dangling and multiple links are refused', t => {
  const request = fixture(t, source, 'real/AGENTS.md');
  const { root, file } = request;
  symlinkSync('real', join(root, 'alias'));
  symlinkSync(file, join(root, 'AGENTS.md'));
  symlinkSync('absent', join(root, 'README.md'));
  for (const name of ['alias/AGENTS.md', 'AGENTS.md', 'README.md']) {
    assert.throws(() => previewProject({ ...request, file: name }), /linked/);
  }
  assert.throws(() => previewProject({ ...request, root: join(root, 'alias'), file: 'AGENTS.md' }), /linked/);
  linkSync(join(root, file), join(root, 'second'));
  assert.throws(() => previewProject(request), /linked/);
});

test('recheck binds exact reviewed scope, evidence, byte content and physical identity', t => {
  const request = fixture(t);
  const preview = previewProject(request);
  assert.throws(() => recheckProject(preview, fixture(t)), /changed/);
  assert.throws(() => recheckProject(preview, { ...request, spans: [{ ...request.spans[0], evidence: 'different' }] }), /changed/);
  renameSync(preview.path, preview.path + '.saved');
  writeFileSync(preview.path, source);
  assert.throws(() => recheckProject(preview, request), /changed/);
  const fresh = previewProject(request);
  writeFileSync(preview.path, source + ' unrelated change');
  assert.throws(() => recheckProject(fresh, request), /stale/);
  assert.throws(() => previewProject(request), /stale/);
  assert.equal(readFileSync(preview.path, 'utf8'), source + ' unrelated change');
});
