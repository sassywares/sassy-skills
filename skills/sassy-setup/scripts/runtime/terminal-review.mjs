import { fstatSync, readSync, writeSync } from 'node:fs';
import { isatty } from 'node:tty';
import { hostReview } from './permission-ui.mjs';
import { terminalPaint as paint } from './display.mjs';

export function reviewDisplay() {
  return isatty(0) && isatty(2) && fstatSync(0).rdev === fstatSync(2).rdev ? 2 : null;
}

// Use the same terminal for input and display. Raw mode lets us reject
// type-ahead, escapes, Ctrl-D and multiple lines instead of leaving a pasted
// answer for the next prompt. No flags, environment defaults or stdin pipes.
export function terminalReview(prompt) {
  const fd = reviewDisplay();
  if (!fd || process.stdin.isRaw || process.stdin.readableFlowing || process.stdin.readableLength) return null;
  const input = Buffer.alloc(4096);
  const wait = new Int32Array(new SharedArrayBuffer(4));
  const read = () => {
    try { return input.toString('latin1', 0, readSync(0, input, 0, input.length, null)); }
    catch (error) { if (error.code === 'EAGAIN') return null; throw error; }
  };
  const say = line => writeSync(fd, line + '\n');
  function pick({ title, lines, choices }) {
    if (read() !== null) return null;
    say('');
    say(paint('title', '✦ STARCREW · ' + title));
    for (const line of lines) say(line);
    say('');
    const decisions = choices.filter(({ key }) => /^[1-9]$/.test(key));
    for (const { key, label } of decisions) say(`  ${paint('title', key)}  ${label}`);
    if (decisions.length) say('');
    for (const choice of choices) {
      if (!decisions.includes(choice)) say(paint('muted', `  ${choice.key}  ${choice.label}`));
    }
    say('');
    say(paint('muted', '› Choose a key, then Enter:'));
    let answer = '';
    for (;;) {
      const part = read();
      if (part === '') return null;
      if (part !== null) {
        answer += part;
        if (!/^[1-9dDbBqQ?][\r\n]?$/.test(answer)) return null;
        if (answer.length === 2) {
          Atomics.wait(wait, 0, 0, 50);
          if (read() !== null) return null;
          return choices.find(choice => choice.key === answer[0].toUpperCase());
        }
      }
      Atomics.wait(wait, 0, 0, 20);
    }
  }
  try {
    process.stdin.setRawMode(true);
    writeSync(fd, '\x1b[?2004h'); // bracketed paste starts with a rejected escape
    const answer = hostReview(pick, paint)(prompt);
    if (!answer) say('Review cancelled. No choices saved.');
    return answer;
  } finally {
    process.stdin.setRawMode(false);
    writeSync(fd, '\x1b[?2004l');
  }
}
