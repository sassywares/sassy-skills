// generated_by: starcrew-setup@1.0.0
import { fstatSync, readSync, writeSync } from 'node:fs';
import { isatty } from 'node:tty';
import { hostReview } from './permission-ui.mjs';
import { terminalPaint as paint } from './display.mjs';
import { commandName } from './install.mjs';

export function reviewDisplay() {
  return isatty(0) && isatty(2) && fstatSync(0).rdev === fstatSync(2).rdev ? 2 : null;
}

// Use the same terminal for input and display. Reject queued or batched
// answers and escapes (including bracketed paste). A delayed unmarked byte
// is indistinguishable from a keypress. No flags, environment defaults or pipes.
export function terminalReview(prompt) {
  const fd = reviewDisplay();
  if (!fd) return null;
  const say = line => writeSync(fd, line + '\n');
  const stopped = 'Review stopped: expected one key at a time from this terminal. No choices saved.';
  if (process.stdin.isRaw || process.stdin.readableFlowing || process.stdin.readableLength) {
    say(stopped);
    return null;
  }
  const input = Buffer.alloc(4096);
  const wait = new Int32Array(new SharedArrayBuffer(4));
  const read = () => {
    // Ignore standalone Enter fragments even across screens. Only EAGAIN
    // means the queue is clear; EOF or a read failure stops the review.
    for (;;) {
      let length;
      try { length = readSync(0, input, 0, input.length, null); }
      catch (error) { return error.code === 'EAGAIN' ? null : ''; }
      if (!length) return '';
      const part = input.toString('latin1', 0, length);
      if (!/^[\r\n]+$/.test(part)) return part;
    }
  };
  let cancelled = false;
  function pick({ title, lines, choices }) {
    if (read() !== null) return null;
    say('');
    say(paint('title', `✦ ${commandName.toUpperCase()} · ${title}`));
    for (const line of lines) say(line);
    say('');
    const decisions = choices.filter(({ key }) => /^[1-9]$/.test(key));
    for (const { key, label } of decisions) say(`  ${paint('title', key)}  ${label}`);
    if (decisions.length) say('');
    for (const choice of choices) {
      if (!decisions.includes(choice)) say(paint('muted', `  ${choice.key}  ${choice.label}`));
    }
    say('');
    for (;;) {
      if (read() !== null) return null; // type-ahead during display or retry
      say(paint('muted', '› Choose a key:'));
      let part;
      while ((part = read()) === null) Atomics.wait(wait, 0, 0, 20);
      const key = /^[\r\n]*([ -~])[\r\n]*$/.exec(part)?.[1];
      if (!key) return null;
      // Catch closely spaced keys split across reads, not their provenance.
      Atomics.wait(wait, 0, 0, 50);
      if (read() !== null) return null;
      const choice = choices.find(choice => choice.key === key.toUpperCase());
      if (choice) {
        cancelled = choice.key === 'Q';
        return choice;
      }
      say(paint('warn', 'Key not listed. Choose one of: ' + choices.map(c => c.key).join(', ')));
    }
  }
  try {
    process.stdin.setRawMode(true);
    writeSync(fd, '\x1b[?2004h'); // bracketed paste starts with a rejected escape
    const answer = hostReview(pick, paint)(prompt);
    if (!answer) say(cancelled ? 'Review cancelled. No choices saved.' : stopped);
    return answer;
  } finally {
    process.stdin.setRawMode(false);
    writeSync(fd, '\x1b[?2004l');
  }
}
