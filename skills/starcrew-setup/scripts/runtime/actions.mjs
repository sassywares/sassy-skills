// generated_by: starcrew-setup@1.0.0
// Host API, not a command that turns flags, JSON or a run ID into approval.
// Only call useAction after the owning workflow approves this exact operation.
import { isDeepStrictEqual as matches } from 'node:util';
import { patternFor } from './branch.mjs';
import { resolveConfig } from './resolve.mjs';
import { inspectTrust, reviewTrust, withPermission } from './trust.mjs';
import { execute } from './lifecycle.mjs';

// Use declared points only. An omitted point inherits a less-specific
// pattern; an explicitly empty list suppresses it.
export function hookPath(config, kind, point, subject) {
  const candidates = config.declaredPaths(['hooks', kind]).filter(path => path[3] === point);
  const pattern = patternFor(candidates.map(path => path[2]), subject);
  return candidates.find(path => path[2] === pattern);
}

function route(options, event) {
  const config = resolveConfig(options);
  const { kind, point, subject } = event;
  if (kind === 'hook') {
    if (!subject) throw new Error('missing hook subject');
    const path = hookPath(config, event.group, point, subject);
    return { path, root: config.identity.root, values: path ? config.explain(path).value : [] };
  }
  if (kind === 'ticket') {
    const path = ['tickets', 'operations', point];
    const entry = config.explain(path).leaves[0].source.value;
    return { path, root: config.identity.root, tracker: config.get(['tickets.tracker'])['tickets.tracker'],
      values: entry ? [entry] : [] };
  }
  const path = { merge: ['pr', 'merge'], delete: ['pr', 'delete_branch'], push: ['commit', 'branch'] }[kind];
  if (!Array.isArray(path)) throw new Error('unknown action');
  const { identity } = config;
  const topology = config.get(['git.repo'])['git.repo'];
  if (topology === 'none' || (topology === 'workspace' && !identity.member)) throw new Error('select a repository first');
  const value = config.explain(path).value;
  return { path, root: identity.projectRoot, values: value === (kind === 'push' ? 'current' : true) ? [value] : [] };
}

function resolveActions(options, event) {
  const selection = route(options, event);
  if (!selection.values.length) return [];
  const { rows, blocked } = inspectTrust(options);
  const issue = blocked.find(row => matches(row.path, selection.path));
  if (issue) throw new Error(issue.reason);
  const byIndex = new Map();
  for (const row of rows) {
    if (!byIndex.has(row.index) && matches(row.permission.path, selection.path)) byIndex.set(row.index, row);
  }
  return selection.values.map((value, index) => {
    const row = byIndex.get(index);
    if (!row || row.permission.value !== value) throw new Error('selection changed');
    return { selection: { ...selection, event, index, id: row.id }, allowed: row.allowed };
  });
}

export function selectActions(options, event) {
  return resolveActions(options, event).map(item => item.selection);
}

function matchesTicket(request, event, { tracker, root }) {
  return request?.operation === event.point && request?.tracker === tracker && request?.project?.root === root;
}

// Blocking rendezvous for a host requesting standing permission. The trusted
// UI runs on this stack; a window exit, chat reply or detached process is
// not a review. "ready" is a hint to resume gates, never a capability.
export function reviewAction(options, selection, ask, request) {
  const withheld = reason => ({ status: 'withheld', reason });
  if (typeof ask !== 'function') return withheld('Direct human permission review is unavailable. No action ran.');
  try {
    const expected = structuredClone({ options, selection, request });
    const { event, index, id } = expected.selection;
    function reselect() {
      if (!matches({ options, selection, request }, expected) ||
          (event.kind === 'ticket' && !matchesTicket(request, event, expected.selection))) throw new Error('request changed');
      const item = resolveActions(options, event)[index];
      if (!matches(item?.selection, expected.selection)) throw new Error('selection changed');
      return item.allowed;
    }
    reselect();
    const review = reviewTrust(options, prompt => {
      const reply = ask(prompt);
      if (reply) reselect();
      return reply;
    });
    if (!review.reviewed) return withheld('Review cancelled or unavailable. No action ran.');
    const row = review.rows.find(item => item.id === id);
    const allowed = reselect();
    if (!row?.allowed || row.allowed !== allowed) {
      return { ...withheld('No matching standing permission. Nothing ran.'), review };
    }
    return { status: 'ready', review };
  } catch {
    return withheld('Review interrupted or changed. Could not verify all choices; some may be saved. ' +
      'Nothing ran. Check the request, folder and scope before reviewing again.');
  }
}

export function useAction(options, selection, invoke, ask, request) {
  const { event, index, id, ...expected } = structuredClone(selection);
  const payload = event.kind === 'ticket' ? structuredClone(request) : request;
  function verify(row) {
    if (!matches(route(options, event), expected) || row?.index !== index ||
        !matches(row.permission.path, expected.path)) throw new Error('action changed; review again');
    if (event.kind === 'ticket' && (!matchesTicket(payload, event, expected) || !matches(request, payload))) {
      throw new Error('ticket request changed');
    }
  }
  const review = typeof ask === 'function' ? prompt => {
    const row = prompt.rows.find(item => item.id === id);
    verify(row);
    const reply = ask({ ...prompt, operation: { root: expected.root, tracker: expected.tracker, subject: event.subject } });
    if (reply) verify(row);
    return reply;
  } : undefined;
  return withPermission(options, id, snapshot => {
    verify(snapshot);
    if (event.kind === 'ticket') {
      if (snapshot.permission.value.startsWith('script:')) {
        return execute(snapshot, ['--operation', event.point], expected.root, { SASSY_ROOT: expected.root },
          JSON.stringify(payload) + '\n');
      }
    }
    if (snapshot.files) {
      const { bytes, files, permission } = snapshot;
      const entry = permission.value;
      const args = entry.includes(' ') ? entry.slice(entry.indexOf(' ') + 1) : '';
      // No filesystem location or name-based lookup is needed by the host.
      return invoke({ bytes, files, args, payload });
    }
    return invoke({ root: expected.root, event });
  }, review);
}
