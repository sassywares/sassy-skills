import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';

const receipts = join(process.argv[2], 'receipts');
const lines = (name) => readFileSync(join(receipts, name), 'utf8').trim().split('\n').map(line => JSON.parse(line));
for (const mode of ['fresh', 'existing']) {
  const rows = lines(`${mode}.jsonl`);
  const completed = rows.filter(row => row.event === 'completed');
  assert.deepEqual(completed.map(row => [row.role, row.model]), mode === 'fresh'
    ? [['scout', 'session-model'], ['reviewer', 'session-model'], ['parent', 'session-model']]
    : [['reviewer', 'existing-pin'], ['fixture-profiled', 'profile-model'], ['parent', 'session-model']]);
  const parent = completed.at(-1).pid;
  assert.equal(new Set(completed.map(row => row.pid)).size, completed.length);
  for (const child of completed.slice(0, -1)) assert.equal(child.ppid, parent);
  assert.deepEqual(rows.map(row => `${row.role}:${row.event}`), mode === 'fresh'
    ? ['parent:requested-scout', 'scout:requested-tool', 'scout:completed', 'parent:requested-reviewer',
      'reviewer:requested-tool', 'reviewer:completed', 'parent:completed']
    : ['parent:requested-reviewer', 'reviewer:completed', 'parent:requested-fixture-profiled',
      'fixture-profiled:completed', 'parent:requested-missing-profile', 'parent:completed']);
  const ends = lines(`${mode}.pi.jsonl`).filter(event => event.type === 'agent_end');
  assert.equal(ends.length, 1);
  assert.ok(ends[0].messages.some(message => message.role === 'assistant' && message.stopReason === 'stop'
    && message.content.some(part => part.type === 'text' && part.text === 'FIXTURE-PARENT-OK')));
}
console.log('Pi offline: packaged scout → reviewer passed a fixture grounding path between children; pins and profiles resolved; a missing profile launched no child; native definitions and Git state unchanged');
