#!/usr/bin/env bash
# Structural checks only; conversation and direct human permission UI need separate QA.
set -euo pipefail
cd "$(dirname "$0")/.."
node --input-type=module <<'JS'
import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';
const read = file => readFileSync(`skills/sassy-${file}.md`, 'utf8');
const rules = read('setup/references/harness').split('## Agent choices\n')[1]?.split('\n## ')[0] ?? '';
for (const phrase of [
  'distinct number', 'single displayed number', 'natural language', '**D** details', '**?** explanation',
  '**B** back', '**Q** cancel', 'free-text', 'one current question and its displayed scope',
  'number them once across the report and make clear which one a reply selects',
  'No default consent: silence, ambiguity, an unknown key or a stale reply means stop and clarify',
  'If the target, options or preview change, ask again', 'direct human permission review',
])
  assert.ok(rules.includes(phrase), `Missing shared choice rule: ${phrase}`);
assert.ok(read('setup/SKILL').split('\n').some(line => line.includes('**Needs your call**') &&
  line.includes('Use unique numbers across the whole report, not restarted per bullet')),
  'setup: number offers across the report, not per bullet');
for (const name of readdirSync('skills').filter(name => name.startsWith('sassy-'))) {
  const body = readFileSync(`skills/${name}/SKILL.md`, 'utf8');
  assert.ok(body.split('\n').some(line => /asking for a decision/i.test(line) && line.includes('references/harness.md')), `${name}: route decisions through the shared harness rules`);
}
// Check the keys on the actual prompts, not the workflow's numbered steps or item IDs.
for (const [file, prompt, count] of [
  ['plan/references/sketches', 'Which sketch?', 4], ['plan/references/interview', 'is this complete and correct?', 2],
  ['review/SKILL', 'which to fix:', 4], ['simplify/SKILL', 'which to apply:', 3], ['validate/SKILL', 'which to close:', 3],
  ['dogfood/references/discover', 'How should we cover', 3], ['goal/references/close', 'what the product is for?', 2],
  ['setup/references/branching', 'a worktree of its own?', 2], ['setup/references/init', 'customize their models?', 2],
  ['setup/SKILL', 'want me to delete it?', 2], ['setup/references/check', 'want me to move it?', 2],
  ['strategy/references/check', 'revise Boundaries?', 2], ['strategy/references/write', 'seed one from the strategy?', 2],
  ['ticket/references/configure', 'setup should configure?', 2], ['ticket/references/supplied', 'Is C part of this run?', 2],
]) {
  const answer = read(file).split(prompt)[1]?.split('\n')[0] ?? '';
  const keys = Array.from(answer.matchAll(/\*\*(\d+)\*\*/g), m => Number(m[1]));
  assert.deepEqual(keys, Array.from({length: count}, (_, i) => i + 1), `${file}: ${prompt}`);
}
JS
