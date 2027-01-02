// generated_by: starcrew-setup@1.0.0
// The host owns workflow approval and the action. Never accept a grant,
// resolved layer, identity, target, home or review decision from options.
import { randomUUID } from 'node:crypto';
import { realpathSync } from 'node:fs';
import { isDeepStrictEqual } from 'node:util';
import { resolveConfig } from './resolve.mjs';
import { logicalRoot } from './checkout.mjs';
import { resolveTarget } from './targets.mjs';
import { digest, readRecord, updateRecord } from './trust-store.mjs';

export const primaryCleanupReason = 'inspect cleanup from the primary checkout';

function requests(leaf) {
  const { value } = leaf.source;
  if (value == null || value === false) return [];
  switch (leaf.trust) {
    case 'merge': case 'delete-branch': case 'prune': return value === true ? [value] : [];
    case 'direct-push': return value === leaf.when ? [value] : [];
    case 'lifecycle': case 'ticket-adapter': return [value];
    case 'hook': return value;
    default: throw new Error('unsupported permission');
  }
}

function covers(approved, permission) {
  if (isDeepStrictEqual(approved, permission)) return true;
  if (permission.effect !== 'hook' || approved.effect !== 'hook') return false;
  const [group, event, pattern, point] = approved.path;
  const narrower = permission.path[2];
  return pattern.endsWith('*') && narrower.startsWith(pattern.slice(0, -1)) &&
    isDeepStrictEqual({ ...approved, path: [group, event, narrower, point] }, permission);
}

function inScope(grant, row) {
  return grant.scope === 'inheritors' || grant.project === row.project;
}

// Prefer exact matches. A replaced '*' may narrow to a prefix or literal,
// but a second declaration alongside it is an addition, not a reduction.
function matchGrants(rows, grants) {
  const matched = new Map();
  const used = new Set();
  for (const match of [isDeepStrictEqual, covers]) {
    for (const row of rows) {
      if (matched.has(row)) continue;
      const grant = grants.find(g => !used.has(g) && inScope(g, row) &&
        match(g.permission, row.permission));
      if (grant) {
        matched.set(row, grant);
        used.add(grant);
      }
    }
  }
  return matched;
}

// A selection id locates one exact effect, never grants it. Even identical
// duplicate steps require separate grants. Removing a different step does not
// broaden a remaining one or invalidate its approval.
function scan({ start = process.cwd(), scope, request, session, cleanup = false } = {}, selected) {
  start = realpathSync(start);
  const config = resolveConfig({ start, scope, request, session, cleanup });
  return inspect(config, start, cleanup, selected);
}

// For compact decisions only. Action/review routes always call scan() above,
// never accept a model from a context and never take approvals from one.
export function permissionHints(config, start, cleanup, relevant) {
  const { rows, blocked } = inspect(config, realpathSync(start), cleanup, undefined, relevant);
  return { rows, blocked };
}

function inspect(config, start, cleanup, selected, relevant) {
  const { identity } = config;
  const records = new Map();
  const rows = [];
  const byId = new Map();
  const blocked = [];
  let snapshot;
  for (const path of config.permissionPaths()) {
    if (relevant && !relevant(path)) continue;
    try {
      const { leaves: [leaf] } = config.explain(path);
      const { file: source } = leaf.source;
      const steps = requests(leaf);
      if (!steps.length) continue;
      if (!source || realpathSync(source) !== source) throw new Error('permission requires a real configuration source');
      const teardown = leaf.trust === 'prune' || (leaf.trust === 'lifecycle' && path.at(-1) === 'remove');
      if (cleanup && !teardown) continue;
      if (!cleanup && teardown && config.move) throw new Error(primaryCleanupReason);
      const owner = leaf.trust === 'direct-push' ? identity.projectRoot : leaf.root;
      const project = cleanup ? owner : logicalRoot(config.move, owner);
      if (identity.member && !config.layers.project.some(layer => layer.file === source)) {
        throw new Error('member does not inherit this permission');
      }
      if (!records.has(source)) records.set(source, readRecord(source));
      const count = new Map();
      for (const [index, value] of steps.entries()) {
        const occurrence = (count.get(value) ?? 0) + 1;
        count.set(value, occurrence);
        try {
          const resolved = resolveTarget(leaf.trust, leaf.root, start, value, !!selected && !snapshot);
          const permission = { effect: leaf.trust, path, value, occurrence, target: resolved.target };
          const id = digest(JSON.stringify([identity, project, source, permission]));
          const row = { id, source, project, permission, index, allowed: null };
          rows.push(row);
          if (!byId.has(id)) byId.set(id, row);
          if (id === selected && !snapshot) snapshot = resolved;
        } catch (error) { blocked.push({ path, index, reason: error.message }); }
      }
    } catch (error) { blocked.push({ path, reason: error.message }); }
  }
  for (const [source, record] of records) {
    const relevant = rows.filter(row => row.source === source);
    for (const [row, grant] of matchGrants(relevant, record.grants)) row.allowed = grant.scope;
  }
  return { records, rows, byId, snapshot, blocked, identity };
}

export function inspectTrust(options) {
  const { identity, rows, blocked } = scan(options);
  return { identity, rows, blocked };
}

function select(state, id) {
  const row = state.byId.get(id);
  if (!row) throw new Error('permission unavailable or changed; inspect again');
  return row;
}

function optionsFor(row, selected) {
  if (row.allowed) return selected ? ['keep'] : ['keep', 'revoke', 'project', 'inheritors'];
  return row.id === selected ? ['deny', 'once', 'project', 'inheritors'] : ['deny', 'project', 'inheritors'];
}

function expectedScope(choice, previous) {
  if (!choice || choice === 'keep') return previous;
  return ['project', 'inheritors'].includes(choice) ? choice : undefined;
}

function editRecord(current, relevant, edits, decisions) {
  const changes = edits.filter(row => ['project', 'inheritors', 'revoke'].includes(decisions.get(row.id)));
  const matched = matchGrants(relevant, current.grants);
  const kept = new Set();
  for (const [row, grant] of matched) {
    if (!changes.includes(row)) kept.add(grant);
  }
  // Retire prior content even across pattern reductions. A grant used by
  // a different retained declaration is not this row's to revoke.
  current.grants = current.grants.filter(grant => kept.has(grant) || !changes.some(row => {
    if (decisions.get(row.id) !== 'inheritors' && !inScope(grant, row)) return false;
    const old = grant.permission;
    const { target } = row.permission;
    return old.target?.path === target?.path && covers({ ...old, target }, row.permission);
  }));
  for (const row of edits) {
    if (!current.reviewed.includes(row.project)) current.reviewed.push(row.project);
  }
  for (const row of changes) {
    const scope = decisions.get(row.id);
    if (scope !== 'revoke') current.grants.push({
      scope, project: scope === 'project' ? row.project : null,
      approvedAt: new Date().toISOString(), permission: row.permission,
    });
  }
  // A retained wildcard must not silently move onto a revoked declaration.
  const after = matchGrants(relevant, current.grants);
  for (const row of relevant) {
    const expected = expectedScope(decisions.get(row.id), matched.get(row)?.scope);
    if (after.get(row)?.scope !== expected) throw new Error('conflicting trust choices; review overlapping permissions');
  }
}

// ask is a trusted, synchronous human UI supplied separately by the host,
// never serialized into request/session data. No UI, cancellation or malformed
// reply means no consent. A prior reply cannot authorize a new operation.
function review(options, state, selected, ask) {
  if (typeof ask !== 'function') return null;
  const use = selected && select(state, selected);
  const first = use && ![...state.records.values()].some(record => record.reviewed.includes(use.project));
  const rows = state.rows.filter(row => !use || first || row.id === selected);
  if (!rows.length) return null;
  const challenge = randomUUID();
  const choices = rows.map(row => optionsFor(row, selected));
  const reply = ask(structuredClone({
    challenge, mode: !use ? 'setup' : first ? 'first-use' : 'use', selected,
    rows: rows.map((row, i) => ({ ...row, choices: choices[i] })), blocked: state.blocked,
  }));
  const answers = reply?.choices;
  if (reply?.challenge !== challenge || !Array.isArray(answers) || answers.length !== rows.length) return null;
  const decisions = new Map();
  for (const [i, row] of rows.entries()) {
    const answer = answers[i];
    if (!Object.hasOwn(answers, i) || !choices[i].includes(answer)) return null;
    decisions.set(row.id, answer);
  }
  const fresh = scan(options);
  if ((!use || first) && (fresh.rows.length !== rows.length || !isDeepStrictEqual(fresh.blocked, state.blocked))) {
    throw new Error('stale trust review; inspect again');
  }
  for (const row of rows) {
    if (!isDeepStrictEqual(select(fresh, row.id), row) ||
        fresh.records.get(row.source).revision !== state.records.get(row.source).revision) {
      throw new Error('stale trust review; inspect again');
    }
  }
  // Store completion of a review separately from grants. No target or nonce
  // from a deny/once choice is saved. Each source commits independently.
  const revisions = new Map();
  for (const source of new Set(rows.map(row => row.source))) {
    const record = state.records.get(source);
    const edits = rows.filter(row => row.source === source);
    const changed = edits.some(row => !record.reviewed.includes(row.project) ||
      ['inheritors', 'project', 'revoke'].includes(decisions.get(row.id)));
    const revision = changed ? updateRecord(record, current =>
      editRecord(current, state.rows.filter(row => row.source === source), edits, decisions)
    ) : record.revision;
    revisions.set(source, revision);
  }
  // An answer (even a successful rename) is not a receipt. Re-resolve the
  // original rows and read all affected sources after the last independent
  // write. For live use capture the executable in this same verified scan.
  const saved = scan(options, selected);
  if ((!use || first) && (saved.rows.length !== rows.length || !isDeepStrictEqual(saved.blocked, state.blocked))) {
    throw new Error('could not verify review: permissions changed');
  }
  for (const row of rows) {
    const record = saved.records.get(row.source);
    const allowed = expectedScope(decisions.get(row.id), row.allowed) ?? null;
    if (!record?.reviewed.includes(row.project) || record.revision !== revisions.get(row.source) ||
        !isDeepStrictEqual(saved.byId.get(row.id), { ...row, allowed })) {
      throw new Error('could not verify review: permission or saved record changed');
    }
  }
  return { decisions, saved };
}

// Setup route. A completed review is not permission to perform an action.
export function reviewTrust(options, ask) {
  const state = scan(options);
  const result = review(options, state, null, ask);
  if (!result) return { reviewed: false, ...inspectTrust(options) };
  const { identity, rows, blocked } = result.saved;
  return { reviewed: true, identity, rows, blocked, choices: rows.map(row => result.decisions.get(row.id)) };
}

// First-use and subsequent use route. Call *after* workflow gates. Invoke
// exactly one host action inline using the freshly inspected bytes. Return no
// bearer capability. Never retry an action that throws or loses its receipt.
export function withPermission(options, id, action, ask) {
  if (typeof action !== 'function') throw new Error('expected an action');
  const state = scan(options);
  const row = select(state, id);
  let fresh;
  let once = false;
  if (!row.allowed) {
    const result = review(options, state, id, ask);
    if (!result) return { status: 'needs-review' };
    const choice = result.decisions.get(id);
    if (choice === 'deny') return { status: 'denied' };
    once = choice === 'once';
    fresh = result.saved;
  } else {
    fresh = scan(options, id);
    if (fresh.records.get(row.source)?.revision !== state.records.get(row.source).revision) {
      throw new Error('permission changed before use');
    }
  }
  const current = select(fresh, id);
  if ((!once && !current.allowed) || readRecord(current.source).revision !== fresh.records.get(row.source).revision) {
    throw new Error('permission changed before use');
  }
  const { bytes, files } = fresh.snapshot;
  return { status: 'used', result: action({ ...current, bytes, files }) };
}
