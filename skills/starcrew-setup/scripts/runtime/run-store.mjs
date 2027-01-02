// generated_by: starcrew-setup@1.0.0
// The only writers are explicit workflow queries. Static readers don't even
// create the parent. A lease covers the read, resolution and atomic publish;
// never steal one, including from an apparently old or interrupted process.
import { randomUUID } from 'node:crypto';
import {
  closeSync, constants, fstatSync, futimesSync, lstatSync, mkdirSync, openSync, readdirSync, readSync,
  realpathSync, renameSync, rmdirSync, unlinkSync, writeFileSync,
} from 'node:fs';
import { join } from 'node:path';
import { digest } from './trust-store.mjs';

const FORMAT = 'sassy-context-v1';
const DAY = 24 * 60 * 60 * 1000;
const MAX = 16 * 1024 * 1024;
const idPattern = /^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$/;
const stat = path => lstatSync(path, { throwIfNoEntry: false });
const same = (a, b) => a && b && a.dev === b.dev && a.ino === b.ino;
const privateMode = (s, mode) => s?.uid === process.getuid() && (s.mode & 0o7777) === mode;

function directory(path, create = false, shared = false) {
  if (create && !stat(path)) {
    try { mkdirSync(path, { mode: 0o700 }); }
    catch (error) { if (error.code !== 'EEXIST') throw error; }
  }
  const s = stat(path);
  if (!s?.isDirectory() || realpathSync(path) !== path || s.uid !== process.getuid() ||
      (shared ? s.mode & 0o022 : !privateMode(s, 0o700))) {
    throw new Error(`unsafe workflow directory: ${path}`);
  }
  return s;
}

function root(create = true) {
  const base = join(realpathSync('/tmp'), 'sassywares');
  directory(base, create, true);
  const path = join(base, 'runtime');
  directory(path, create);
  return path;
}

function encode(record) {
  return JSON.stringify({ ...record, checksum: digest(JSON.stringify(record)) }) + '\n';
}

function load(path, id) {
  const info = stat(path);
  if (!info?.isFile() || !privateMode(info, 0o600) || info.nlink !== 1 || info.size > MAX) {
    throw new Error('unsafe workflow record');
  }
  const fd = openSync(path, constants.O_RDONLY | constants.O_NONBLOCK | constants.O_NOFOLLOW);
  try {
    const opened = fstatSync(fd);
    const data = Buffer.alloc(info.size + 1);
    if (!same(info, opened) || !privateMode(opened, 0o600) || opened.nlink !== 1 ||
        readSync(fd, data, 0, data.length, 0) !== info.size || !same(info, stat(path))) {
      throw new Error('changed workflow record');
    }
    const raw = data.toString('utf8', 0, info.size);
    let parsed;
    try { parsed = JSON.parse(raw); } catch { /* don't echo private contents */ }
    const { format, runId, updated, binding, session, layers, model } = parsed ?? {};
    const record = { format, runId, updated, binding, session, layers, model };
    if (format !== FORMAT || runId !== id || !Number.isSafeInteger(updated) || updated < 0 ||
        typeof binding !== 'string' || !Array.isArray(layers) || !model || encode(record) !== raw) {
      throw new Error('corrupt or mismatched workflow record');
    }
    return { record, info, raw };
  } finally { closeSync(fd); }
}

function locked(base, id, fresh, use) {
  const dir = join(base, id);
  if (fresh) mkdirSync(dir, { mode: 0o700 });
  const before = directory(dir);
  const lock = join(dir, '.busy');
  const file = join(dir, 'context.json');
  try { mkdirSync(lock, { mode: 0o700 }); }
  catch { throw new Error('workflow busy or unavailable; retry the handoff'); }
  const token = directory(lock);
  function verify() {
    if (base !== root(false) || !same(before, directory(dir)) || !same(token, directory(lock))) {
      throw new Error('workflow lease changed');
    }
  }
  let remove = fresh;
  try {
    verify();
    const prior = fresh ? null : load(file, id);
    function unchanged() {
      verify();
      if (prior) {
        const current = load(file, id);
        if (!same(current.info, prior.info) || current.raw !== prior.raw) throw new Error('workflow changed');
      } else if (stat(file)) throw new Error('workflow already exists');
    }
    return use(prior?.record, {
      delete(expiredBefore) {
        const names = readdirSync(dir);
        if (names.length !== 2 || !names.includes('context.json') || !names.includes('.busy') ||
            readdirSync(lock).length) throw new Error('unexpected workflow files');
        unchanged();
        if (expiredBefore !== undefined &&
            (prior.record.updated > expiredBefore || stat(file).mtimeMs > expiredBefore)) {
          throw new Error('workflow activity changed; retry the handoff');
        }
        unlinkSync(file);
        remove = true;
      },
      save(record) {
        const raw = encode(record);
        if (Buffer.byteLength(raw) > MAX) throw new Error('workflow too large');
        const tmp = join(lock, 'new');
        const fd = openSync(tmp, 'wx', 0o600);
        try {
          writeFileSync(fd, raw);
          futimesSync(fd, record.updated / 1000, record.updated / 1000);
          const opened = fstatSync(fd);
          if (!privateMode(opened, 0o600) || opened.nlink !== 1 || !same(opened, stat(tmp))) {
            throw new Error('unsafe workflow update');
          }
          unchanged();
          renameSync(tmp, file);
          remove = false;
        } finally {
          try { if (same(fstatSync(fd), stat(tmp))) unlinkSync(tmp); }
          finally { closeSync(fd); }
        }
      },
    });
  } finally {
    verify();
    rmdirSync(lock);
    if (remove) rmdirSync(dir);
  }
}

// Cheap candidate check first. All writers, completion and eviction then
// acquire the SAME exclusive lease and re-read state under it before deletion.
function sweep(base, except, cutoff) {
  for (const id of readdirSync(base)) {
    if (id === except || !idPattern.test(id)) continue;
    try {
      const dir = join(base, id);
      directory(dir);
      const candidate = stat(join(dir, 'context.json'));
      if (!candidate?.isFile() || candidate.mtimeMs > cutoff || stat(join(dir, '.busy'))) continue;
      locked(base, id, false, (record, lease) => {
        if (record.updated <= cutoff) lease.delete(cutoff);
      });
    } catch { /* active, unsafe, changed or unknown: leave it alone */ }
  }
}

export function withRun(runId, resolve, complete = false) {
  if ((runId !== undefined || complete) && (typeof runId !== 'string' || !idPattern.test(runId))) {
    throw new Error('invalid workflow ID');
  }
  const base = root();
  const cutoff = Date.now() - DAY;
  sweep(base, runId, cutoff);
  if (runId && stat(join(base, runId))) {
    const result = locked(base, runId, false, (record, lease) => {
      if (record.updated <= cutoff) {
        lease.delete(cutoff);
        return null;
      }
      if (complete) {
        lease.delete();
        return { completed: true };
      }
      return dispatch(runId, record, lease);
    });
    if (result) return result;
  }
  if (complete) return { completed: false };
  const id = randomUUID();
  return locked(base, id, true, (_, lease) => dispatch(id, null, lease));

  function dispatch(id, prior, lease) {
    const { output, binding, session, layers, model } = resolve(prior);
    lease.save({ format: FORMAT, runId: id, updated: Date.now(), binding, session, layers, model });
    return { runId: id, ...output };
  }
}
