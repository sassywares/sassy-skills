// generated_by: starcrew-setup@1.0.0
// Read-only comparison, NOT authentication or a capability to modify anything.
import { createHash } from 'node:crypto';
import {
  closeSync, constants, fstatSync, lstatSync, openSync, readFileSync, readdirSync, realpathSync,
} from 'node:fs';
import { basename, dirname, join, resolve } from 'node:path';
import { isDeepStrictEqual } from 'node:util';
import { isMap, isScalar, parseDocument } from './vendor/yaml.mjs';

const suites = [
  { repo: 'sassywares/sassy-skills', pkg: '@sassywares/skills', setup: 'sassy-setup' },
  { repo: 'sassywares/starcrew', pkg: '@sassywares/starcrew', setup: 'starcrew-setup' },
];
function exactVersion(version) {
  const match = /^(\d+\.\d+\.\d+)(?:-([\da-z-]+(?:\.[\da-z-]+)*))?$/i.exec(version);
  return match && !version.split(/[.-]/).some(part => /^0\d+$/.test(part));
}
const sha256 = bytes => createHash('sha256').update(bytes).digest('hex');
const digest = manifest => sha256(JSON.stringify(manifest));
const stat = path => lstatSync(path, { bigint: true });
const utf8 = bytes => new TextDecoder('utf-8', { fatal: true, ignoreBOM: true }).decode(bytes);

function requireMatch(ok, reason) {
  if (!ok) throw new Error(`Unverified upgrade: ${reason}`);
}

function physical(path) {
  requireMatch(typeof path === 'string' && path !== '/' && resolve(path) === path &&
    realpathSync.native(path) === path, 'expected an exact absolute physical path');
}

// Ignore access times: the comparison itself can change them.
function identity(s) {
  return [s.dev, s.ino, s.mode, s.nlink, s.uid, s.gid, s.size, s.mtimeNs, s.ctimeNs].join(':');
}

function inspect() {
  const seen = new Set();
  const observations = new Map();
  function tree(root, capture) {
    physical(root);
    const manifest = [];
    function visit(path, relative) {
      const s = stat(path);
      const id = `${s.dev}:${s.ino}`;
      requireMatch(!seen.has(id), 'aliased or overlapping entries');
      seen.add(id);
      observations.set(path, identity(s));
      const mode = Number(s.mode & 0o7777n);
      if (s.isDirectory()) {
        manifest.push([relative, 'directory', mode]);
        const names = readdirSync(path, { encoding: 'buffer' }).map(utf8).sort();
        const folded = new Set(names.map(name => name.normalize().toUpperCase()));
        requireMatch(folded.size === names.length, 'ambiguous directory entries');
        for (const name of names) visit(join(path, name), join(relative, name));
        return;
      }
      requireMatch(relative !== '.' && s.isFile() && s.nlink === 1n, 'linked or non-regular entry');
      const fd = openSync(path, constants.O_RDONLY | constants.O_NOFOLLOW | constants.O_NONBLOCK);
      try {
        requireMatch(identity(fstatSync(fd, { bigint: true })) === identity(s), 'file replaced');
        const bytes = readFileSync(fd);
        manifest.push([relative, 'file', mode, sha256(bytes)]);
        if (capture && /^(?:package\.json|(?:skills\/)?[^/]+\/(?:SKILL\.md|assets\/roster))$/.test(relative)) {
          capture.set(relative, utf8(bytes));
        }
      } finally {
        closeSync(fd);
      }
    }
    visit(root, '.');
    return { path: root, sha256: digest(manifest), manifest };
  }
  function recheck() {
    for (const [path, before] of observations) {
      physical(path);
      requireMatch(identity(stat(path)) === before, 'tree changed during comparison');
    }
  }
  return { tree, recheck };
}

// Pin this digest only inside an independent authenticated extraction process.
// Its input is the complete skills/ directory (Git) or unpacked package (npm).
export function releaseDigest(root) {
  const scan = inspect();
  const { sha256 } = scan.tree(root);
  scan.recheck();
  return sha256;
}

function metadataMap(text, reason) {
  requireMatch(typeof text === 'string', reason);
  const doc = parseDocument(text, {
    version: '1.2', schema: 'core', strict: true, uniqueKeys: true,
    resolveKnownTags: false, prettyErrors: false,
  });
  requireMatch(!doc.errors.length && !doc.warnings.length && doc.directives.yaml.version === '1.2' &&
    isMap(doc.contents), reason);
  return doc.contents;
}

function checkRelease(reference, metadata, suite, packaged, revision) {
  const skills = packaged ? 'skills/' : '';
  if (packaged) {
    const text = metadata.get('package.json');
    // JSON.parse enforces JSON syntax but silently keeps the last duplicate.
    // Check the original document for duplicate decoded keys at every depth.
    metadataMap(text, 'package metadata');
    let pkg;
    try { pkg = JSON.parse(text); } catch { throw new Error('Unverified upgrade: package metadata'); }
    requireMatch(pkg.name === suite.pkg && pkg.version === revision &&
      pkg.repository?.url === `git+https://github.com/${suite.repo}.git` &&
      isDeepStrictEqual(pkg.pi?.skills, ['./skills']), 'package metadata');
  }
  const roster = metadata.get(`${skills}${suite.setup}/assets/roster`)?.replace(/\n$/, '').split('\n');
  const names = reference.manifest.map(([name]) => name).filter(name =>
    name !== '.' && name.startsWith(skills) && !name.slice(skills.length).includes('/'))
    .map(name => name.slice(skills.length));
  requireMatch(roster?.includes(suite.setup) && isDeepStrictEqual(names, roster), 'release roster');
  for (const name of roster) {
    const text = metadata.get(`${skills}${name}/SKILL.md`);
    const header = text?.match(/^---\r?\n([\s\S]*?)\r?\n---(?:\r?\n|$)/)?.[1];
    const reason = `skill metadata for ${name}`;
    const fields = metadataMap(header, reason);
    const description = fields.get('description');
    requireMatch(fields.items.every(({ key, value }) => isScalar(key) && /^[a-z_-]+$/.test(key.value) &&
      isScalar(value)) && /^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(name) &&
      name.startsWith(suite.setup.slice(0, -5)) && fields.get('name') === name &&
      typeof description === 'string' && description.trim(), reason);
  }
  return roster;
}

/**
 * expected = { source: official owner/repo or @scope/package, revision: full Git
 * commit or exact npm version, paths: sorted absolute skill roots or [packageRoot] }.
 * Two independent trusted synchronous readers must revalidate on EVERY call:
 *   readRelease() => { source, revision, root, sha256: pinned releaseDigest }
 *   readProvenance() => { ...expected, receiptSha256: installer evidence digest }
 * Neither reader nor the expected selection may derive authority from the candidate.
 * Throws on missing, conflicting or changing evidence. Success is a point-in-time
 * comparison only; no guarantee against concurrent writers or later substitution.
 */
export function compareUpgrade(expected, readRelease, readProvenance) {
  const { source, revision, paths } = structuredClone(expected);
  const suite = suites.find(s => s.repo === source || s.pkg === source);
  const packaged = suite?.pkg === source;
  requireMatch(suite && typeof revision === 'string' && (packaged ? exactVersion(revision) :
    /^(?!0+$)[a-f0-9]{40}$/.test(revision)), 'official immutable release required');
  requireMatch(Array.isArray(paths) && paths.length && [...paths].every(p => typeof p === 'string') &&
    typeof readRelease === 'function' && typeof readProvenance === 'function' &&
    readRelease !== readProvenance, 'missing scope or independent evidence');
  const release = structuredClone(readRelease());
  const receipt = structuredClone(readProvenance());
  const pin = value => typeof value === 'string' && /^[0-9a-f]{64}$/.test(value);
  requireMatch(pin(release?.sha256) && isDeepStrictEqual(release,
    { source, revision, root: release.root, sha256: release.sha256 }), 'release binding');
  requireMatch(pin(receipt?.receiptSha256) && isDeepStrictEqual(receipt,
    { source, revision, paths, receiptSha256: receipt.receiptSha256 }), 'installer binding');

  const scan = inspect();
  const metadata = new Map();
  const reference = scan.tree(release.root, metadata);
  requireMatch(reference.sha256 === release.sha256, 'release digest');
  const roster = checkRelease(reference, metadata, suite, packaged, revision);
  requireMatch(packaged ? paths.length === 1 : isDeepStrictEqual(paths,
    roster.map(name => join(dirname(paths[0]), name))), 'incomplete or mixed installation');
  const trees = paths.map(path => {
    const tree = scan.tree(path);
    const name = basename(path);
    const wanted = packaged ? reference.sha256 : digest(reference.manifest
      .filter(([entry]) => entry === name || entry.startsWith(`${name}/`))
      .map(([entry, ...rest]) => [entry.slice(name.length + 1) || '.', ...rest]));
    requireMatch(tree.sha256 === wanted, 'installation differs from release');
    return tree;
  });
  requireMatch(isDeepStrictEqual(readRelease(), release) && isDeepStrictEqual(readProvenance(), receipt) &&
    isDeepStrictEqual(expected, { source, revision, paths }), 'evidence changed');
  scan.recheck();
  return { source, revision, releaseSha256: release.sha256, receiptSha256: receipt.receiptSha256, roster, trees };
}
