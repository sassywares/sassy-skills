// No mode executes actions. Only trust-review can request human consent.
import { reviewTrust } from './trust.mjs';
import { isatty } from 'node:tty';
import { blockedLines, literal, totals } from './permission-ui.mjs';
import { reviewDisplay, terminalReview } from './terminal-review.mjs';
import { paint } from './display.mjs';
import { parseConfig, readConfig } from './config.mjs';
import { resolveConfig } from './resolve.mjs';

import { context, completeContext, knownOperation } from './context.mjs';

function inputs(start, scope, request, session) {
  const options = { start, scope };
  for (const [kind, input] of Object.entries({ request, session })) {
    if (!input) continue;
    JSON.parse(input); // JSON only; the same strict decoder catches duplicate keys.
    options[kind] = parseConfig(input).declarations;
  }
  return options;
}

function workflow([mode, start, key, scope, request, session, runId, stats, ...extra]) {
  if (!start || !key || extra.length || !['project', 'workspace'].includes(scope) ||
      (mode === 'context' && !knownOperation(key))) {
    console.error('expected --context OPERATION [--run-id ID] or --complete-context ID');
    return 2;
  }
  try {
    const report = stats ? counters => console.error(JSON.stringify(counters)) : undefined;
    const result = mode === 'complete-context' ? completeContext(key)
      : context(key, { ...inputs(start, scope, request, session), runId: runId || undefined }, report);
    console.log(JSON.stringify(result));
    return 0;
  } catch (error) {
    console.error(error.message);
    return 1;
  }
}

function effective([mode, start, key, scope, request, session, ...extra]) {
  const keys = key?.split(',') ?? [];
  if (!start || !keys.length || keys.some(k => k.split('.').includes('')) || extra.length ||
      !['project', 'workspace'].includes(scope) || (mode === 'explain' && keys.length !== 1)) {
    console.error('usage: detect.sh [--root DIR] [--scope project|workspace] --get KEY[,KEY...] or --explain KEY');
    return 2;
  }
  const diagnostics = new Set();
  try {
    const options = inputs(start, scope, request, session);
    const result = resolveConfig(options);
    for (const { source, path, reason } of result.issues) {
      diagnostics.add(`${source.file ?? source.kind}: ${path.join('.')}: ${reason}`);
    }
    const output = mode === 'get' ? { values: result.get(keys) } : { layers: result.layers, ...result.explain(key) };
    console.log(JSON.stringify({ ...result.identity, ...output }));
    return 0;
  } catch (error) {
    diagnostics.add(error.message);
    return 1;
  } finally {
    for (const message of diagnostics) console.error(message);
  }
}

export function main([mode, file, key, ...extra]) {
  if (typeof readConfig !== 'function' || typeof resolveConfig !== 'function') throw new Error('missing runtime reader');
  if (mode === 'context' || mode === 'complete-context') return workflow([mode, file, key, ...extra]);
  if (mode === 'trust-review') {
    if (!file || !['project', 'workspace'].includes(key) || extra.length) return 2;
    try {
      const result = reviewTrust({ start: file, scope: key }, terminalReview);
      if (!isatty(1)) console.log(JSON.stringify(result));
      else {
        const interactive = !!reviewDisplay();
        let status;
        if (result.reviewed) status = 'Review complete';
        else if (result.rows.length && interactive) status = 'No review saved';
        else if (result.rows.length) status = 'Not reviewed — use an interactive terminal to review permissions';
        else if (result.blocked.length) status = 'Review blocked';
        else status = 'No permissions requested';
        console.log(`\n${status}. Nothing ran.\n${totals(result, paint)}`);
        if (result.blocked.length && (!result.rows.length || !interactive)) {
          console.log('');
          for (const line of blockedLines(result.blocked, paint)) console.log(line);
        }
      }
      return result.blocked.length || (!result.reviewed && result.rows.length) ? 1 : 0;
    } catch (error) {
      console.error(isatty(2) ? 'Review failed: ' + literal(error.message) : error.message);
      return 1;
    }
  }
  if (mode === 'get' || mode === 'explain') return effective([mode, file, key, ...extra]);
  const parts = key ? key.split('.') : [];
  if (mode !== 'validate' || !file || extra.length || parts.includes('')) {
    console.error('usage: detect.sh [--root DIR] --validate-config[=KEY]');
    return 2;
  }

  try {
    const { declarations, issues } = readConfig(file);
    if (issues.length) {
      for (const issue of issues) console.error(`${file}: ${issue.path.join('.')}: ${issue.reason}`);
      return 1;
    }
    const result = { valid: true };
    if (parts.length) {
      let value = declarations;
      for (const part of parts) {
        if (!value || typeof value !== 'object' || Array.isArray(value) || !Object.hasOwn(value, part)) {
          throw new Error(`${key}: not declared in this file`);
        }
        value = value[part];
      }
      result.value = value;
    }
    console.log(JSON.stringify(result));
    return 0;
  } catch (error) {
    console.error(`${file}: ${error.message}`);
    return 1;
  }
}
