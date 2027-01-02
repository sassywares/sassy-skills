// generated_by: starcrew-setup@1.0.0
import { accessSync, constants, lstatSync, mkdirSync, readdirSync, readFileSync, readlinkSync, realpathSync, symlinkSync, unlinkSync } from 'node:fs';
import { homedir } from 'node:os';
import { delimiter, dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

// Default registration only. Project integrations use the resolved SASSY_CLI.
export const commandName = 'starcrew';
export const scripts = fileURLToPath(new URL('../', import.meta.url));
export const assets = join(scripts, '../assets');
const paths = (folder, ...names) => Object.fromEntries(names.map(name => [name, join(assets, folder, name)]));
// In CLI help order. Setup checks these same scripts, including snapshot.
export const toolGroups = {
  worktree: paths('worktree', 'create', 'list', 'remove'),
  workspace: {
    ...paths('workspace', 'branches', 'checkout-bases', 'pull'),
    snapshot: join(assets, 'snapshot'),
    ...paths('workspace-worktree', 'create', 'list', 'resume', 'expand', 'deliver', 'reconcile', 'remove'),
  },
};

const entry = join(scripts, 'command.mjs');
const stat = path => lstatSync(path, { throwIfNoEntry: false });
const home = realpathSync(homedir());
const bin = join(home, '.local', 'bin');

function directory(create) {
  for (const dir of [dirname(bin), bin]) {
    if (create && !stat(dir)) mkdirSync(dir, { mode: 0o700 });
    const info = stat(dir);
    if (!info?.isDirectory() || info.uid !== process.getuid() || (info.mode & 0o022)) {
      throw new Error(`missing or unsafe user command directory: ${dir}`);
    }
  }
}

function owned(path) {
  const info = stat(path);
  return info?.isSymbolicLink() && info.uid === process.getuid() && readlinkSync(path) === entry;
}

function commands() {
  return readdirSync(bin).filter(name => {
    const file = join(bin, name);
    return stat(file)?.isSymbolicLink() && /\/skills\/(?:sassy|starcrew)-setup\/scripts\/command\.mjs$/.test(readlinkSync(file));
  });
}

function collisions(name) {
  const path = join(bin, name);
  if (stat(path) && !owned(path)) throw new Error(`command collision: ${path}`);
  for (const dir of (process.env.PATH ?? '').split(delimiter)) {
    const other = resolve(dir, name);
    if (!stat(other) || (realpathSync(dirname(other)) === bin && owned(path))) continue;
    try { accessSync(other, constants.X_OK); } catch { continue; }
    throw new Error(`command collision on PATH: ${other}`);
  }
}

// Check the physical installation, not just a package name: project dependencies
// and vendored copies can have an identical manifest under the user's home.
function requireUserInstall() {
  const location = relative(home, entry);
  const suffix = 'skills/starcrew-setup/scripts/command.mjs';
  if (['.agents', '.claude'].some(dir => location === `${dir}/${suffix}`)) return;
  const pkg = '.local/lib/node_modules/@sassywares/starcrew';
  const manifest = join(home, pkg, 'package.json');
  if (location === `${pkg}/${suffix}` && stat(manifest)?.isFile() &&
      JSON.parse(readFileSync(manifest, 'utf8')).name === '@sassywares/starcrew') return;
  throw new Error('bootstrap from the user skill or user package installation, not a project copy');
}

export function registered() {
  requireUserInstall();
  directory(false);
  const names = commands();
  if (names.length !== 1 || !owned(join(bin, names[0]))) throw new Error('expected one registered user CLI; run the user bootstrap');
  collisions(names[0]);
  accessSync(entry, constants.X_OK);
  return join(bin, names[0]);
}

export function bootstrap(action, name = commandName) {
  if (!['install', 'remove'].includes(action) || !/^[a-zA-Z][a-zA-Z0-9_-]{0,63}$/.test(name)) {
    throw new Error('usage: bootstrap.mjs install|remove [command-name]');
  }
  const path = join(bin, name);
  if (action === 'remove') {
    directory(false);
    if (!owned(path)) throw new Error(`not this installation’s command: ${path}`);
    unlinkSync(path);
    return `Removed ${path}`;
  }
  requireUserInstall();
  accessSync(entry, constants.X_OK);
  directory(true);
  collisions(name);
  if (commands().some(other => other !== name)) {
    throw new Error('remove the previous command with its own bootstrap before registering another');
  }
  // Exclusive create: an update at the same location needs no replacement.
  if (!owned(path)) symlinkSync(entry, path);
  return registered();
}
