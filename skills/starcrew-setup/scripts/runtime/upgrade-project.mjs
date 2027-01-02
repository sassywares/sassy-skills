// generated_by: starcrew-setup@1.0.0
// Read-only, one confirmed project instruction file at a time. The trusted host
// supplies BOTH independently verified release rosters and nonsecret evidence
// IDs for each resolved suite invocation and any authentic old template. Never
// derive that evidence, the template or its anchor values from the target file.
import { createHash } from 'node:crypto';
import { closeSync, constants, fstatSync, lstatSync, openSync, readFileSync, realpathSync } from 'node:fs';
import { isAbsolute, join, resolve } from 'node:path';
import { isDeepStrictEqual } from 'node:util';
import { historicalNames } from './identity.mjs';

const sha256 = bytes => createHash('sha256').update(bytes).digest('hex');
function check(condition, reason) {
  if (!condition) throw new Error(reason);
}

function roster(names, expected) {
  check(Array.isArray(names) && names.length === expected.length &&
    expected.every(name => names.includes(name)), 'missing or ambiguous release roster');
}

// Restrict even an explicitly named target to live instruction surfaces. In
// particular, arbitrary Markdown (including flat v1 plans) is not eligible.
function inspectPath(root, file) {
  check(isAbsolute(root) && resolve(root) === root && root !== '/', 'expected a physical project root');
  check(typeof file === 'string' && /^(?:[\w-]+\/)*(?:AGENTS|README)\.md$/.test(file) &&
    !/(?:^|\/)(?:plans?|goals?|revisions?|history|archive)(?:\/|$)/i.test(file), 'not a live project instruction file');
  let path = root;
  const parents = [];
  for (const part of file.split('/')) {
    const dir = lstatSync(path, { bigint: true });
    check(dir.isDirectory() && dir.uid === BigInt(process.getuid()) && realpathSync.native(path) === path,
      'linked, aliased or foreign project directory');
    parents.push(`${dir.dev}:${dir.ino}:${dir.uid}:${dir.gid}:${dir.mode}`);
    path = join(path, part);
  }
  const stat = lstatSync(path, { bigint: true });
  check(stat.isFile() && stat.nlink === 1n && stat.uid === BigInt(process.getuid()) && realpathSync.native(path) === path,
    'linked, aliased, foreign or non-regular project file');
  return { path, parents, identity: identity(stat) };
}

function identity(stat) {
  return [stat.dev, stat.ino, stat.uid, stat.gid, stat.mode, stat.nlink, stat.size, stat.mtimeNs, stat.ctimeNs].join(':');
}

function snapshot(root, file) {
  const state = inspectPath(root, file);
  const fd = openSync(state.path, constants.O_RDONLY | constants.O_NOFOLLOW | constants.O_NONBLOCK);
  try {
    check(identity(fstatSync(fd, { bigint: true })) === state.identity, 'changed project file');
    const bytes = readFileSync(fd);
    check(identity(fstatSync(fd, { bigint: true })) === state.identity &&
      isDeepStrictEqual(inspectPath(root, file), state), 'changed project path or file');
    check(!bytes.includes(0) && Buffer.from(bytes.toString()).equals(bytes), 'expected UTF-8 project text');
    return { state, bytes };
  } finally {
    closeSync(fd);
  }
}

const markers = /sassywares\s*:\s*skills/gi;

// Template runs from the opening '<' to the closing '>', using the attested
// line endings. Only literal skill tokens in the authentic template qualify;
// even an anchor value equal to a skill name is project data, not a reference.
function managedEdits(file, bytes, { template, values = {}, evidence, spans }) {
  const version = /^<!-- sassywares:skills v([1-9]\d*) -->\r?\n/.exec(template)?.[1];
  check(file.endsWith('AGENTS.md') && version && template.endsWith(`\n<!-- /sassywares:skills v${version} -->`) &&
    bytes.toString().match(markers)?.length === 2, 'ambiguous managed block');
  let rendered = '';
  const edits = [];
  for (const part of template.split(/(\{\{[^{}]+\}\})/g)) {
    if (part.startsWith('{{')) {
      const key = part.slice(2, -2);
      check(/^artifacts\.\w+$/.test(key) && Object.hasOwn(values, key) && typeof values[key] === 'string' &&
        !/[\r\n`]/.test(values[key]), 'missing or ambiguous managed anchor');
      rendered += values[key];
      continue;
    }
    const base = Buffer.byteLength(rendered);
    for (const match of part.matchAll(/`(sassy-[a-z-]+)`/g)) {
      const from = match[1];
      if (!Object.hasOwn(historicalNames, from)) continue;
      const start = base + Buffer.byteLength(part.slice(0, match.index)) + 1;
      edits.push({ start, end: start + from.length, from, to: historicalNames[from] });
    }
    rendered += part;
  }
  const offset = bytes.indexOf(rendered);
  const tail = offset + Buffer.byteLength(rendered);
  check(offset >= 0 && (offset === 0 || bytes[offset - 1] === 10) &&
    (tail === bytes.length || bytes[tail] === 10 || (bytes[tail] === 13 && bytes[tail + 1] === 10)),
    'edited or missing managed block');
  // Template authenticity identifies eligible positions, not skill resolution.
  // Require a separate host attestation at every occurrence, including repeats.
  check(typeof evidence === 'string' && evidence.trim() && Array.isArray(spans) && spans.length === edits.length,
    'incomplete managed block evidence');
  const byStart = new Map(spans.map(span => [span.start, span]));
  const ids = new Set([evidence.trim()]);
  return edits.map(edit => {
    const span = byStart.get(offset + edit.start);
    check(span && span.end === offset + edit.end && span.from === edit.from && span.to === edit.to &&
      typeof span.evidence === 'string' && span.evidence.trim() && !ids.has(span.evidence.trim()),
      'missing or ambiguous managed invocation evidence');
    ids.add(span.evidence.trim());
    return span;
  });
}

function prepare({ root, file, beforeSha256, oldRoster, newRoster, spans, block }) {
  roster(oldRoster, Object.keys(historicalNames));
  roster(newRoster, Object.values(historicalNames));
  const { state, bytes } = snapshot(root, file);
  check(sha256(bytes) === beforeSha256, 'stale project evidence');
  check((block === undefined) !== (spans === undefined), 'choose spans or a managed block');
  if (block === undefined) {
    check(Array.isArray(spans) && !bytes.toString().match(markers), 'cannot bypass managed block verification');
  }
  const candidates = block === undefined ? spans : managedEdits(file, bytes, block);
  check(candidates.length > 0, 'no attributable references');
  const edits = candidates.map(({ start, end, from, to, evidence }) => {
    check(typeof evidence === 'string' && evidence.trim() && typeof from === 'string' &&
      Object.hasOwn(historicalNames, from) && historicalNames[from] === to, 'unverified suite mapping');
    check(Number.isSafeInteger(start) && start > 0 && end === start + from.length &&
      bytes.subarray(start - 1, end + 1).equals(Buffer.from('`' + from + '`')) &&
      bytes[start - 2] !== 96 && bytes[end + 1] !== 96, 'expected exact inline skill token');
    return { start, end, from, to, evidence };
  }).sort((a, b) => a.start - b.start);

  const chunks = [];
  let cursor = 0;
  for (const { start, end, to } of edits) {
    check(start >= cursor, 'overlapping project edits');
    chunks.push(bytes.subarray(cursor, start), Buffer.from(to));
    cursor = end;
  }
  const after = Buffer.concat([...chunks, bytes.subarray(cursor)]);
  const preview = { root, file, ...state, beforeSha256, afterSha256: sha256(after), edits };
  if (block !== undefined) preview.blockEvidence = block.evidence;
  return { preview, before: bytes, after };
}

// {root: absolute, file: relative, beforeSha256, oldRoster, newRoster, ...}
// plus either spans: [{start,end,from,to,evidence}] for independently resolved
// inline `name` tokens or block: {template,values,evidence,spans} for AGENTS.md.
// Block spans use the same file offsets and require distinct resolution IDs.
// Each edit is a byte diff: [start,end) in the original UTF-8 file, from → to.
// No surrounding (possibly secret) project text is included in the preview.
export function previewProject(request) {
  return prepare(request).preview;
}

// Supply newly revalidated evidence, not a cached request. This equality check
// grants no authority or lock. The host still owns approval, guarded no-follow
// compare-through-use of the exact identity and bytes, and result verification.
export function recheckProject(preview, request) {
  const current = prepare(request);
  check(isDeepStrictEqual(preview, current.preview), 'project preview changed; review again');
  return { before: current.before, after: current.after };
}
