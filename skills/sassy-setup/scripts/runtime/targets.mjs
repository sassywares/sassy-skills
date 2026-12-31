// generated_by: sassy-setup@0.19.16
import {
  accessSync, closeSync, constants, fstatSync, lstatSync, openSync, readdirSync,
  readFileSync, readSync, realpathSync,
} from 'node:fs';
import { dirname, isAbsolute, join, relative, sep } from 'node:path';
import { digest } from './trust-store.mjs';

const stat = path => lstatSync(path, { throwIfNoEntry: false });
const contained = (root, path) => {
  const rel = relative(root, path);
  return !isAbsolute(rel) && rel !== '..' && !rel.startsWith('..' + sep);
};

// Reject links at every component, including dangling links on a nearer
// candidate. Only an absent candidate permits continuing toward the root.
function candidate(root, path) {
  if (!contained(root, path) || realpathSync(root) !== root) throw new Error(`unsafe boundary: ${root}`);
  let current = root;
  for (const part of relative(root, path).split(sep)) {
    current = join(current, part);
    const info = stat(current);
    if (!info) return false;
    if (info.isSymbolicLink()) throw new Error(`linked extension path: ${current}`);
    if (current !== path) {
      if (!info.isDirectory()) throw new Error(`not a directory: ${current}`);
      accessSync(current, constants.X_OK);
    }
  }
  return true;
}

function skill(root, start, name) {
  if (!/^[A-Za-z0-9_-][A-Za-z0-9_.-]*$/.test(name)) throw new Error(`skill name '${name}' is not a safe single path component`);
  const rosterFile = new URL('../../assets/roster', import.meta.url);
  if (!stat(rosterFile)?.isFile()) throw new Error('missing suite roster');
  const roster = readFileSync(rosterFile, 'utf8').split(/\s+/);
  if (!roster.includes('sassy-setup')) throw new Error('incomplete suite roster');
  if (roster.includes(name)) throw new Error(`'${name}' is one of our skills — not a project skill`);
  for (let dir = start; contained(root, dir); dir = dirname(dir)) {
    const path = join(dir, '.agents', 'skills', name, 'SKILL.md');
    if (candidate(root, path)) return path;
    if (dir === root) break;
  }
  throw new Error(`'${name}' not found at .agents/skills/${name}/SKILL.md within project root ${root} (searched from ${start})`);
}

// Only retain the inspected tree for the selected skill. No path lookup
// after authorization: missing files and aliases are never a fallback to disk.
function snapshot(path, script, selected) {
  const tree = [];
  const files = selected && !script ? new Map() : null;
  let remaining = 16 * 1024 * 1024;
  let entries = 2048;
  let bytes, entryDigest;
  function visit(file, depth) {
    if (--entries < 0 || depth > 32) throw new Error(`extension tree too large: ${path}`);
    const info = stat(file);
    if (!script && info?.isDirectory() && file !== path) {
      for (const child of readdirSync(file).sort()) visit(join(file, child), depth + 1);
      return;
    }
    if (!info?.isFile() || info.size > remaining) throw new Error(`unsafe or oversized extension: ${file}`);
    if (script) {
      try { accessSync(file, constants.X_OK); }
      catch { throw new Error(`script '${file}' is not executable`); }
    }
    const fd = openSync(file, constants.O_RDONLY | constants.O_NOFOLLOW | constants.O_NONBLOCK);
    try {
      const opened = fstatSync(fd);
      const data = Buffer.alloc(info.size + 1);
      if (!opened.isFile() || opened.dev !== info.dev || opened.ino !== info.ino ||
          readSync(fd, data, 0, data.length, 0) !== info.size || realpathSync(file) !== file) {
        throw new Error(`extension changed: ${file}`);
      }
      const content = data.subarray(0, info.size);
      const hash = digest(content);
      if (file === path) {
        bytes = content;
        entryDigest = hash;
      }
      files?.set(relative(dirname(path), file), content);
      remaining -= info.size;
      tree.push([file, opened.dev, opened.ino, opened.uid, opened.gid, opened.mode, hash]);
    } finally { closeSync(fd); }
  }
  visit(script ? path : dirname(path), 0);
  if (!bytes) throw new Error(`missing entry: ${path}`);
  const target = { path, digest: entryDigest, identity: digest(JSON.stringify(tree)) };
  if (!files) return { target, bytes };
  return {
    target, bytes: Buffer.from(bytes),
    files: Object.freeze({
      paths: Object.freeze([...files.keys()]),
      read(name) {
        const data = files.get(name);
        if (!data) throw new Error('file not in verified skill snapshot');
        return Buffer.from(data);
      },
    }),
  };
}

export function resolveTarget(effect, root, start, value, capture = false) {
  if (effect === 'lifecycle' || (effect === 'ticket-adapter' && value.startsWith('script:'))) {
    const path = join(root, effect === 'lifecycle' ? value : value.slice(7));
    if (!candidate(root, path)) throw new Error(`missing executable: '${path}' is missing`);
    return snapshot(path, true);
  }
  if (effect === 'hook' || effect === 'ticket-adapter') {
    const name = (effect === 'hook' ? value : value.slice(6)).split(' ')[0];
    return snapshot(skill(root, start, name), false, capture);
  }
  return { target: null };
}
