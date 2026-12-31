// generated_by: sassy-setup@0.19.16
// Setup owns one declaration file, not an effective configuration snapshot.
import { accessSync, constants, lstatSync, mkdirSync, readFileSync, readdirSync, realpathSync, writeFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { join } from 'node:path';
import { parseConfig, readConfig } from './config.mjs';
import { isRepo } from './checkout.mjs';
import { resolveConfig } from './resolve.mjs';
import { assets, registered, toolGroups } from './install.mjs';

const stat = path => lstatSync(path, { throwIfNoEntry: false });
const home = realpathSync(homedir());
const configFile = root => join(root, '.sassywares/config.yaml');
function issueText({ source, path, reason }) {
  const key = path.join('.');
  const where = source?.file ? `${source.file}: ` : '';
  if (['up', 'down', 'hooks.worktree'].includes(key)) {
    return `${where}${key} is gone — the lifecycle moved into worktrees.create and worktrees.remove. Delete the '${key}:' line from .sassywares/config.yaml only after review`;
  }
  if (['worktrees.start', 'worktrees.stop', 'worktrees.copy'].includes(key)) return `${where}${key} is retired — use paired lifecycle scripts`;
  if (key === 'worktrees.ports') return "worktrees.ports is gone — delete the 'ports:' line under worktrees in .sassywares/config.yaml";
  if (key === 'worktrees.groups') return `${where}${key} must be a map of named groups`;
  return `${key}: ${reason}${source?.file ? ' (' + source.file + ')' : ''}`;
}

function target(start, scope, existing) {
  if (scope && !['global', 'defaults', 'workspace', 'project'].includes(scope)) throw new Error('unknown setup scope');
  let root = scope === 'global' ? home : realpathSync(start);
  if (existing && (scope === 'workspace' || scope === 'project')) {
    root = resolveConfig({ start, scope }).identity.root;
  }
  if (!scope && root !== home && !stat(configFile(root))) root = resolveConfig({ start: root }).identity.root;
  if (/[\x00-\x1f]/.test(root)) throw new Error('unsafe setup path');
  const dir = join(root, '.sassywares');
  if (stat(dir) && !stat(dir).isDirectory()) throw new Error(`unsafe setup directory: ${dir}`);
  const file = configFile(root);
  const local = stat(file) && readConfig(file);
  const repo = root !== home && isRepo(root);
  const workspace = local?.declarations.git?.repo === 'workspace';
  const declared = local && (local.declarations.scope ?? (root === home ? 'global' : workspace ? 'workspace' : 'project'));
  if (declared && scope && scope !== declared) throw new Error(`${file} already has ${declared} scope; no automatic migration`);
  scope ||= declared || (root === home ? 'global' : !repo && readdirSync(root, { withFileTypes: true })
    .some(d => d.isDirectory() && !d.name.startsWith('.') && stat(join(root, d.name, '.git'))) ? 'workspace' : 'project');
  if ((scope === 'global') !== (root === home)) throw new Error('global configuration belongs only at home');
  if (scope === 'workspace' && repo) throw new Error('workspace requires a non-Git root');
  return { root, dir, file, scope, local, topology: scope === 'workspace' ? 'workspace' : repo ? 'repo' : 'none' };
}

// Scope restrictions apply to proposed declarations before any preview or
// filesystem change, not just to a subsequent check of the written file.
function validateScope(scope, values, checking = false) {
  const problems = [];
  if (scope === 'workspace') {
    if (values.git?.repo && values.git.repo !== 'workspace') problems.push('git.repo conflicts with workspace scope');
    // Check has a dedicated diagnostic that describes a safe per-repo split.
    if (!checking && values.dogfood?.recipe !== undefined) problems.push('dogfood.recipe is project-only; use dogfood.recipes');
  } else {
    if (values.git?.repo === 'workspace' || (scope !== 'project' && values.git?.repo !== undefined)) {
      problems.push(`git.repo conflicts with ${scope} scope`);
    }
    for (const key of ['repos', 'worktrees.repos', 'worktrees.groups', 'git.remote', 'git.mirror_branch', 'dogfood.recipes']) {
      const value = key.split('.').reduce((obj, k) => obj?.[k], values);
      if (value === undefined) continue;
      const keys = typeof value === 'object' && Object.keys(value).length ? Object.keys(value).map(k => `${key}.${k}`) : [key];
      for (const name of keys) problems.push(`${name} is workspace-only`);
    }
  }
  if (problems.length) throw new Error(problems.join('\n'));
}

function propose({ dir, file, scope, local, root }, write, settings) {
  if (local) {
    if (settings) throw new Error('existing file: preview and approve individual edits separately');
    if (local.issues.length) throw new Error(local.issues.map(issueText).join('\n'));
    validateScope(scope, local.declarations);
    process.stdout.write(readFileSync(file));
    return;
  }
  const overrides = settings ? parseConfig(settings) : { declarations: {}, issues: [] };
  if (overrides.issues.length) throw new Error(overrides.issues.map(issueText).join('\n'));
  const values = overrides.declarations;
  if (values.scope) throw new Error('settings conflict with the selected scope');
  validateScope(scope, values);
  if (write && scope === 'workspace' && (!values.git?.remote || !Object.keys(values.repos ?? {}).length)) {
    throw new Error('confirm workspace repos and git.remote with --settings');
  }
  if (scope !== 'global' && values.inherit !== false) {
    const config = resolveConfig({ start: root });
    if (config.issues.length) throw new Error(config.issues.map(issueText).join('\n'));
  }
  const lines = ['# Omit settings to inherit. Use config explain for current sources.', `scope: ${scope}`];
  for (const [key, value] of Object.entries(values)) lines.push(`${key}: ${JSON.stringify(value)}`);
  lines.push('# Example override:', '# pr: { babysit: false }');
  if (scope === 'workspace') lines.push('# repos: { api: main }', '# worktrees: { enabled: true, repos: { api: {} } }');
  const content = lines.join('\n') + '\n';
  if (write) {
    if (!stat(dir)) mkdirSync(dir, { mode: 0o700 });
    if (realpathSync(dir) !== dir) throw new Error(`unsafe setup directory: ${dir}`);
    writeFileSync(file, content, { flag: 'wx', mode: 0o600 });
  }
  process.stdout.write(content);
}

function tooling(root) {
  for (const group of Object.values(toolGroups)) {
    for (const file of Object.values(group)) accessSync(file, constants.R_OK);
  }
  for (const folder of ['workspace', 'worktree', 'workspace-worktree']) accessSync(join(assets, folder, '_lib.sh'), constants.R_OK);
  const roster = readFileSync(join(assets, 'roster'), 'utf8').trim().split(/\s+/);
  if (!roster.includes('sassy-setup')) throw new Error('missing suite roster');
  try { console.log(`note\tuser CLI: ${registered()}`); }
  catch (error) { console.log(`note\tuser CLI unavailable: ${error.message}`); }
  if (root === home) return;
  for (const name of roster) for (const location of ['.agents', '.claude']) {
    const path = join(root, location, 'skills', name);
    if (stat(path)) console.log(`note\tlegacy project suite: ${path} — unsupported; transition explicitly, no automatic removal`);
  }
  const lock = join(root, 'skills-lock.json');
  if (stat(lock)?.isFile()) {
    try {
      const pins = JSON.parse(readFileSync(lock, 'utf8')).skills;
      if (roster.some(n => Object.hasOwn(pins ?? {}, n))) console.log('note\tlegacy project suite pins; lock left untouched');
    } catch { console.log('note\tcould not inspect project lock; left untouched'); }
  }
  for (const file of ['worktree', 'workspace/worktree', 'workspace/snapshot', 'workspace/_lib.sh', 'workspace/branches', 'workspace/pull', 'workspace/checkout-bases']) {
    if (stat(join(root, '.sassywares', file))) console.log(`note\tlegacy project tool .sassywares/${file} — not used; preserve custom code and transition explicitly`);
  }
}

// Feed existing structural checks their effective, project-relative inputs.
// Never serialize this projection back to a project. Keep schema errors visible
// even when a nearer declaration masks a malformed ancestor.
function project({ root, scope, local }, mode, start) {
  const defaults = ['global', 'defaults'].includes(scope);
  const config = scope === 'global' ? null : resolveConfig({ start, scope: scope === 'workspace' ? scope : 'project' });
  const issues = config?.issues ?? local.issues;
  if (issues.length) {
    if (mode === 'check' && config && !issues.some(issue => issue.path[0] === 'tickets') &&
        !config.get(['tickets.tracker'])['tickets.tracker']) {
      console.error('  ticket/issue tracking: not configured — optional');
    }
    throw new Error(issues.map(issueText).join('\ndrift: '));
  }
  validateScope(scope, local.declarations, mode === 'check');
  if (defaults) return;
  if (config.identity.root !== root) throw new Error('setup target changed');
  for (const key of ['git', 'repos', 'artifacts', 'knowledge', 'pr', 'hooks', 'commit', 'worktrees', 'dogfood', 'tickets']) {
    for (const { path, source } of config.explain(key).leaves) {
      const name = path.join('.');
      if (source.value == null || (source.kind === 'suite' && !['git.repo', 'dogfood.enabled', 'commit.branch'].includes(name) && path[0] !== 'artifacts')) continue;
      const value = Array.isArray(source.value) ? JSON.stringify(source.value) : source.value;
      console.log(`${path.join('\x1f')}\t${value}`);
    }
  }
}

try {
  const [mode, start, scope, ...args] = process.argv.slice(2);
  if (mode === 'tools') tooling(start);
  else {
    if (mode === 'init' && args[0] === '1' && !scope) throw new Error('confirm --scope before writing');
    const data = target(start, scope, mode === 'target');
    if (mode === 'init') propose(data, args[0] === '1', args[1]);
    else if (mode === 'target') console.log([data.root, data.scope, data.topology].join('\t'));
    else {
      if (!data.local) throw new Error(`no local config: ${data.file} — run sassy-setup`);
      // The declaration belongs to the target; the effective view starts
      // where the caller ran, including defaults inside the project.
      project(data, mode, args[0] ?? start);
    }
  }
} catch (error) { console.error(`drift: ${error.message}`); process.exitCode = 1; }
