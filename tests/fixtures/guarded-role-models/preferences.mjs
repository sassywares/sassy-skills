// Maintainer-only write candidate. Not loaded by setup or any dispatcher.
// A host adapter must own the private store, trusted role resolution and the
// human confirmation UI. The exact-preview object is not an auth token.
const roles = ['scout', 'worker', 'reviewer', 'simplifier', 'validator'];
const id = (value) => typeof value === 'string' && value.length > 0 && value.length <= 512
  && !/[\u0000-\u001f\u007f]/u.test(value);
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
class PreflightError extends Error {
  constructor(reason, role) {
    super(role ? `${reason}: ${role}` : reason);
    this.role = role;
  }
}

function choice(value) {
  if (value?.kind === 'pin' && id(value.model)) {
    const result = { kind: 'pin', model: value.model };
    if (same(value, result)) return Object.freeze(result);
  }
  if (value?.kind === 'follow' || value?.kind === 'clear') {
    const result = { kind: value.kind };
    if (same(value, result)) return Object.freeze(result);
  }
  throw new Error('Invalid preference');
}

function decode(bytes) {
  if (bytes === null) return { revision: 0, choices: {} };
  const row = JSON.parse(bytes);
  if (!Number.isSafeInteger(row?.revision) || row.revision < 1
      || !row.choices || typeof row.choices !== 'object' || Array.isArray(row.choices)
      || !Object.keys(row.choices).length || Object.keys(row.choices).some((role) => !roles.includes(role))) {
    throw new Error('Invalid stored preferences');
  }
  const choices = {};
  for (const role of roles) if (Object.hasOwn(row.choices, role)) choices[role] = choice(row.choices[role]);
  if (JSON.stringify({ revision: row.revision, choices }) !== bytes) throw new Error('Invalid stored preferences');
  return { revision: row.revision, choices };
}

// resolve() must use current native evidence, not a supplied role name or
// filename. Its source identity must cover precedence, trust, effective scope,
// definition contents and dispatch support. No fallback targeting is allowed.
async function observe(host, requests) {
  const scope = await host.privateScope();
  if (!id(scope)) throw new PreflightError('No verified private scope');
  const sources = [];
  for (const [role, proposed] of requests) {
    const source = await host.resolve(scope, role, proposed);
    if (!id(source)) throw new PreflightError('Unverified target', role);
    if (proposed.kind === 'pin' && await host.available(proposed.model) !== true) {
      throw new PreflightError('Unverified model', role);
    }
    sources.push(Object.freeze([role, source]));
  }
  return { scope, sources: Object.freeze(sources) };
}

// Store contract: a read-only read returns exact bytes or null; compareAndSet
// checks and replaces those bytes atomically in a private, adapter-owned key.
// All cooperating writers retain the monotonic revision, including on clear.
// This is not a predicate on external native files during the store commit.
export async function preview(host, changes) {
  if (!changes || typeof changes !== 'object' || Array.isArray(changes)
      || !Object.keys(changes).length || Object.keys(changes).some((role) => !roles.includes(role))) {
    throw new Error('Select one or more canonical roles');
  }
  const requests = roles.filter((role) => Object.hasOwn(changes, role)).map((role) => [role, choice(changes[role])]);
  const { scope, sources } = await observe(host, requests);
  const before = await host.read(scope);
  const row = decode(before);
  const updated = { ...row.choices };
  for (const [role, proposed] of requests) {
    if (proposed.kind !== 'clear' || Object.hasOwn(updated, role)) updated[role] = proposed;
  }
  const choices = Object.fromEntries(roles.filter((role) => Object.hasOwn(updated, role)).map((role) => [role, updated[role]]));
  const changed = !same(choices, row.choices);
  if (changed && row.revision === Number.MAX_SAFE_INTEGER) throw new Error('Preference revision exhausted');
  const after = changed ? JSON.stringify({ revision: row.revision + 1, choices }) : before;
  const shown = Object.freeze({ scope, sources, before, after });
  let spent = false;

  return { shown, async apply(approved) {
    if (spent) return { status: 'closed' };
    spent = true; // Consume once, even on decline, conflict, or lost response.
    if (approved !== shown) return { status: 'not-approved' };
    let current;
    try {
      current = await observe(host, requests);
      if (current.scope !== scope || !same(current.sources, sources) || await host.read(scope) !== before) return { status: 'stale' };
    } catch (error) {
      if (error instanceof PreflightError) return { status: 'blocked', reason: error.message, role: error.role };
      return { status: 'blocked', reason: 'Could not revalidate approved state' };
    }
    if (!changed) return { status: 'no-change' };
    try {
      const written = await host.compareAndSet(scope, before, after);
      if (written === false) return { status: 'stale' };
      if (written !== true || await host.read(scope) !== after) return { status: 'unverified' };
    } catch {
      // A lost response can follow a successful commit. Never auto-retry.
      return { status: 'unverified' };
    }
    return { status: 'saved' }; // Store receipt only; not runtime or child-model proof.
  } };
}

export function readChoice(bytes, role) {
  if (!roles.includes(role)) throw new Error('Invalid role');
  const selected = decode(bytes).choices[role];
  return selected?.kind === 'clear' ? undefined : selected;
}
