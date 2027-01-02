// generated_by: starcrew-setup@1.0.0
import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { createInterface } from 'node:readline';
import { homedir } from 'node:os';
import { join } from 'node:path';
import { scripts } from './install.mjs';
import { checkLine, declaration, paint, plain, prose, query, toolLine } from './display.mjs';

const advice = {
  config: 'Check the named setting, file and scope. Use config explain KEY to trace its source.',
  worktree: 'Check worktrees.enabled and the checkout list. Preserve local edits before removal.',
  workspace: 'Check the primary workspace, selected members and branch. Inspect partial changes before retrying.',
};
export function failure({ group, op, name } = {}, message) {
  console.error(`${paint('error', 'Stopped')} · ${plain(message)}`);
  if (group) {
    const hint = op === 'trust-review' ? 'Review permissions in a terminal when ready. Workflow approval is separate.' : advice[group];
    console.error(prose(hint));
    console.error(`See ${name} help ${group} ${op}.`);
  }
}

// A child may wait for input without ending its prompt with a newline.
// Decode split UTF-8 characters, but never wait for a whole line to display it.
function diagnostics(stream, check) {
  let start = true;
  stream.setEncoding('utf8').on('data', chunk => {
    for (const part of chunk.split(/(\n)/)) {
      if (!part) continue;
      if (part === '\n') {
        process.stderr.write('\n');
        start = true;
      } else {
        if (start) process.stderr.write(paint('warn', '›') + ' ');
        process.stderr.write(start && check ? checkLine(part) : plain(part));
        start = false;
      }
    }
  });
  stream.on('end', () => { if (!start) process.stderr.write('\n'); });
}

export async function present({ name, start, group, op, rest, file, argv, standalone }) {
  const config = group === 'config';
  const structured = config && ['get', 'explain', 'context', 'complete-context'].includes(op);
  const preview = config && ['init', 'sync'].includes(op) && !rest.includes('--write');
  const title = preview ? `${op === 'init' ? 'Config' : 'Routing'} preview · no write` : `${group} ${op}`;
  const setupReview = config && op === 'trust-review';
  if (!setupReview) console.log(paint('title', title));
  const index = rest.indexOf('--scope');
  const scope = index >= 0 && rest[index + 1];
  if (op === 'init' && scope) {
    console.log(`File: ${plain(join(scope === 'global' ? homedir() : start, '.sassywares/config.yaml'))}`);
  } else if (!setupReview && !structured && op !== 'check') console.log(`From: ${plain(start)}`);
  // Consent requires the actual input and error terminal. Trust review also
  // owns its terminal summary; piping that stdout would request JSON.
  const review = setupReview || standalone || (group === 'workspace' && ['create', 'expand', 'remove'].includes(op));
  const args = standalone ? [join(scripts, 'command.mjs'), '--root', start, group, op, ...rest] : [file, ...argv];
  const child = spawn(standalone ? process.execPath : 'bash', args, {
    cwd: start,
    stdio: ['inherit', setupReview ? 'inherit' : 'pipe', review ? 'inherit' : 'pipe'],
  });
  const closed = once(child, 'close');
  let lines = 0, table = false, primary = false;
  // Keep unknown output intact, including partial results on failure. Exit
  // status comes exclusively from the process, never a matched output line.
  if (child.stdout) createInterface({ input: child.stdout, crlfDelay: Infinity }).on('line', line => {
    lines++;
    if (structured) {
      try { console.log(query(JSON.parse(line))); }
      catch { console.log(plain(line)); }
    } else if (config) console.log(op === 'check' ? checkLine(line) : declaration(line));
    else if (op === 'list' && lines === 1 && (line === 'SLUG\tBRANCH\tSTATUS\tWORKING\tSUPPORTING\tPATH' ||
        /^ +BRANCH +WORKTREE +DIRTY +UPSTREAM +STATE$/.test(line))) {
      table = true;
      if (group === 'worktree') console.log('Branch · Checkout · Dirty · Upstream · State');
    } else {
      if (table && lines === 2 && line.includes(' (main checkout)')) primary = true;
      console.log(toolLine(group, op, line));
    }
  });
  if (child.stderr) diagnostics(child.stderr, op === 'check');
  const [status, signal] = await closed;
  if (status !== 0) failure({ group, op, name }, `${group} ${op} · ${signal ?? 'exit ' + status}`);
  else if (op === 'list' && (!lines || (table && (lines === 1 || (group === 'worktree' && lines === 2 && primary))))) {
    console.log(`No managed ${group === 'workspace' ? 'groups' : 'worktrees'} listed. See ${name} help ${group} create.`);
  } else if (op === 'branches' && !lines) console.log('No members listed. Check repos in the workspace configuration.');
  else if (preview) console.log('Review the target and scope before using --write. Existing YAML stays intact.');
  else if (config && ['init', 'sync'].includes(op)) console.log('Existing YAML preserved. Verify the selected scope with config check.');
  else if (op === 'get') console.log(`Trace a value with the same root and scope: ${name} config explain KEY`);
  else if (op === 'check') console.log(prose('No changes made. Review optional actions before applying them.'));
  else if (!config && !['branches', 'list'].includes(op)) {
    const plan = group === 'workspace' && ['expand', 'remove', 'reconcile'].includes(op) && !rest.includes('--apply');
    console.log(plan ? 'Review the selection and any conflicts before applying.' : `${paint('good', 'Finished')} · ${group} ${op}`);
  }
  return status ?? 1;
}
