// generated_by: starcrew-setup@1.0.0
import { closeSync, constants, fstatSync, openSync, readSync } from 'node:fs';
import { parseDocument, LineCounter, isAlias, isMap, isSeq, isScalar } from './vendor/yaml.mjs';
import { text, validateLayer } from './schema.mjs';

// Structural errors throw; typed issues retain the exact key segments so later
// operation-scoped readers can identify an affected subtree without flattening.
export function parseConfig(source) {
  const lines = new LineCounter();
  const doc = parseDocument(source, {
    version: '1.2', schema: 'core', strict: true, uniqueKeys: true,
    resolveKnownTags: false, prettyErrors: false, lineCounter: lines,
  });
  function fail(message, offset = 0) {
    const { line, col } = lines.linePos(offset);
    throw new Error(`line ${line}, column ${col}: ${message}`);
  }
  const issue = doc.errors[0] ?? doc.warnings[0];
  if (issue) {
    const message = {
      DUPLICATE_KEY: 'duplicate mapping key',
      MULTIPLE_DOCS: 'expected one YAML document',
      TAG_RESOLVE_FAILED: 'unsupported YAML tag',
    }[issue.code];
    fail(message ?? issue.message, issue.pos[0]);
  }
  if (doc.directives.yaml.version !== '1.2') fail('expected YAML 1.2');
  if (!isMap(doc.contents)) fail('expected a YAML mapping at the root');

  // Read only plain data from the AST, never resolve aliases or construct tagged
  // objects. Keep user-selected map keys literal, including dots and wildcards.
  function decode(node, depth) {
    const at = node?.range?.[0] ?? 0;
    if (depth > 32) fail('configuration exceeds 32 levels of nesting', at);
    if (node?.tag) fail('unsupported YAML tag', at);
    if (node?.anchor || isAlias(node)) fail('YAML anchors and aliases are unsupported', at);
    if (isScalar(node)) return node.value;
    if (isSeq(node)) return node.items.map(item => decode(item, depth + 1));
    if (!isMap(node)) fail('expected a YAML value', at);
    const result = Object.create(null);
    for (const pair of node.items) {
      const key = decode(pair.key, depth + 1);
      if (!text(key)) {
        fail('expected a nonempty string key (quote numeric or boolean names)', pair.key.range[0]);
      }
      if (key === '<<') fail('YAML merge keys are unsupported', pair.key.range[0]);
      result[key] = decode(pair.value, depth + 1);
    }
    return result;
  }
  const declarations = decode(doc.contents, 0);
  return { declarations, issues: validateLayer(declarations) };
}

const MAX_BYTES = 1024 * 1024;

export function readConfig(file, cache) {
  const fd = openSync(file, constants.O_RDONLY | constants.O_NONBLOCK | constants.O_NOFOLLOW);
  try {
    if (!fstatSync(fd).isFile()) throw new Error('expected a regular configuration file');
    // The file can grow after fstat. Allow one extra byte to distinguish overflow from EOF.
    const bytes = Buffer.allocUnsafe(MAX_BYTES + 1);
    let length = 0;
    while (length < bytes.length) {
      const count = readSync(fd, bytes, length, bytes.length - length, null);
      if (!count) break;
      length += count;
    }
    if (length > MAX_BYTES) throw new Error('configuration exceeds 1 MiB');
    const source = new TextDecoder('utf-8', { fatal: true }).decode(bytes.subarray(0, length));
    return cache ? cache.layer(file, source, parseConfig) : parseConfig(source);
  } finally {
    closeSync(fd);
  }
}
