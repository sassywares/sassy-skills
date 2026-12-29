import { readSync, writeSync } from 'node:fs';
import { isatty } from 'node:tty';

// Never consume piped answers, flags, or environment defaults. Escape even
// bidi control characters from untrusted configuration and filenames.
const display = value => JSON.stringify(value).replace(/[\u007f-\uffff]/g,
  c => '\\u' + c.charCodeAt(0).toString(16).padStart(4, '0'));

export function terminalReview({ mode, rows, selected, blocked, challenge }) {
  if (!isatty(0) || !isatty(2)) return null;
  const say = line => writeSync(2, line + '\n');
  say(`Configuration trust (${mode}). Workflow approval is still required.`);
  say('Always allow: project = this project only; inheritors = the declaring source and all present and future inheriting projects.');
  say('Changing scope replaces the matching grant. Revoke removes it. Deny skips. Once is this operation only.');
  say('Submitting saves reviewed project paths and only standing grants in ~/.sassywares/trust/.');
  for (const item of blocked) say(`Blocked: ${display(item)}`);
  for (const [i, row] of rows.entries()) {
    const { id, choices, index, ...summary } = row;
    say(`${i + 1}${id === selected ? ' (requested)' : ''}: ${display(summary)} [${choices.join('|')}]`);
  }
  const code = challenge.slice(0, 8);
  say(`Type ${code} followed by one choice per row in order, separated by spaces. Anything else cancels:`);
  const input = Buffer.alloc(4096);
  const n = readSync(0, input, 0, input.length, null);
  const line = input.toString('utf8', 0, n);
  if (!line.endsWith('\n') || !line.startsWith(code + ' ')) return null;
  return { challenge, choices: line.slice(code.length + 1, -1).split(' ') };
}
