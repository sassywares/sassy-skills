// generated_by: starcrew-setup@1.0.0
// Private persistence only. A source's entire record is the unit of CAS.
import { createHash, randomUUID } from 'node:crypto';
import {
  closeSync, constants, fstatSync, fsyncSync, lstatSync, mkdirSync, openSync, readSync,
  realpathSync, renameSync, rmdirSync, unlinkSync, writeFileSync,
} from 'node:fs';
import { homedir } from 'node:os';
import { isAbsolute, join } from 'node:path';

const recordVersion = 2;
const recordDomain = 'starcrew';
const limit = 4 * 1024 * 1024;
const stat = path => lstatSync(path, { throwIfNoEntry: false });
export const digest = value => createHash('sha256').update(value).digest('hex');

function directory(path, create, privateMode = false) {
  if (!stat(path) && create) {
    try { mkdirSync(path, { mode: 0o700 }); }
    catch (error) { if (error.code !== 'EEXIST') throw error; }
  }
  const info = stat(path);
  if (!info) return false;
  if (!info.isDirectory() || info.uid !== process.getuid() || realpathSync(path) !== path ||
      (privateMode ? (info.mode & 0o7777) !== 0o700 : info.mode & 0o022)) {
    throw new Error(`unsafe trust directory: ${path}`);
  }
  return true;
}

function location(source, create = false) {
  const requested = homedir();
  if (!isAbsolute(requested) || !stat(requested)?.isDirectory()) throw new Error('unsafe trust home');
  const home = realpathSync(requested);
  if (!directory(home, false)) throw new Error('unsafe trust home');
  const base = join(home, '.sassywares');
  const dir = join(base, 'trust');
  if (!directory(base, create) || !directory(dir, create, true)) return null;
  return join(dir, `v${recordVersion}-${digest(source)}.json`);
}

function checkFile(info, path) {
  if (!info?.isFile() || info.uid !== process.getuid() || (info.mode & 0o7777) !== 0o600 ||
      info.nlink !== 1 || info.size > limit) throw new Error(`unsafe trust record: ${path}`);
}

// The checksum catches corrupt but still parseable JSON. It is not authority:
// the private filesystem boundary, exact source and matched grants are required.
function encode(record) {
  return JSON.stringify({ ...record, checksum: digest(JSON.stringify(record)) }) + '\n';
}

function load(source, path) {
  const before = path && stat(path);
  if (!before) return { version: recordVersion, domain: recordDomain, source, revision: null, reviewed: [], grants: [] };
  checkFile(before, path);
  const fd = openSync(path, constants.O_RDONLY | constants.O_NOFOLLOW | constants.O_NONBLOCK);
  try {
    const info = fstatSync(fd);
    checkFile(info, path);
    const buffer = Buffer.alloc(info.size + 1);
    const count = readSync(fd, buffer, 0, buffer.length, 0);
    const after = stat(path);
    checkFile(after, path);
    if (count !== info.size || [before, after].some(s => s.ino !== info.ino || s.dev !== info.dev)) {
      throw new Error(`changed trust record: ${path}`);
    }
    const raw = buffer.toString('utf8', 0, count);
    let data;
    try { data = JSON.parse(raw); } catch { /* report the path, never record contents */ }
    const { version, domain, source: saved, revision, reviewed, grants } = data ?? {};
    const record = { version, domain, source: saved, revision, reviewed, grants };
    if (version !== recordVersion || domain !== recordDomain || source !== saved ||
        typeof revision !== 'string' || !revision ||
        !Array.isArray(reviewed) || !reviewed.every(p => typeof p === 'string' && isAbsolute(p)) ||
        !Array.isArray(grants) || !grants.every(g => g?.permission && Number.isFinite(Date.parse(g.approvedAt)) &&
          (g.scope === 'inheritors' ? g.project === null : g.scope === 'project' &&
            typeof g.project === 'string' && isAbsolute(g.project))) || encode(record) !== raw) {
      throw new Error(`corrupt or mismatched trust record: ${path}`);
    }
    return record;
  } finally { closeSync(fd); }
}

export function readRecord(source) {
  const path = location(source);
  const record = load(source, path);
  if (path && stat(path + '.lock')) throw new Error(`trust update in progress: ${path}`);
  return record;
}

// Never steal an occupied lock or silently rebase a consent onto a newer review.
export function updateRecord(expected, update) {
  const { source } = expected;
  const path = location(source, true);
  const lock = path + '.lock';
  const temporary = path + '.' + randomUUID();
  mkdirSync(lock, { mode: 0o700 });
  let created = false;
  try {
    const current = load(source, path);
    if (current.revision !== expected.revision) throw new Error(`stale trust review: ${source}`);
    update(current);
    current.revision = randomUUID();
    const bytes = encode(current);
    if (Buffer.byteLength(bytes) > limit) throw new Error('trust record too large');
    const fd = openSync(temporary, 'wx', 0o600);
    created = true;
    try {
      checkFile(fstatSync(fd), temporary);
      writeFileSync(fd, bytes);
      fsyncSync(fd);
    } finally { closeSync(fd); }
    if (location(source) !== path || load(source, path).revision !== expected.revision) {
      throw new Error(`trust state changed: ${source}`);
    }
    renameSync(temporary, path);
    created = false;
    return current.revision;
  } finally {
    if (created) unlinkSync(temporary);
    rmdirSync(lock);
  }
}
