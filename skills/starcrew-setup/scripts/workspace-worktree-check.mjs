#!/usr/bin/env node
// generated_by: starcrew-setup@1.0.0
// Verify an installed `.sassywares/workspace/worktree/` set against the copy
// this skill ships. A stale or edited set is drift, never a silent upgrade.
//
// Usage: workspace-worktree-check.mjs --installed DIR --shipped DIR
// Prints "<drift|note>\t<message>" per finding and always exits 0.

import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";

import { hashFiles, skillFiles } from "./hash-skill.mjs";

let installed = "";
let shipped = "";

const argv = process.argv.slice(2);
for (let i = 0; i < argv.length; i += 1) {
  if (argv[i] === "--installed") {
    installed = argv[i + 1] ?? "";
    i += 1;
  } else if (argv[i] === "--shipped") {
    shipped = argv[i + 1] ?? "";
    i += 1;
  }
}

const lines = [];
const drift = (message) => lines.push(`drift\t${message}`);
const note = (message) => lines.push(`note\t${message}`);

if (!installed || !shipped) {
  drift("usage: workspace-worktree-check.mjs --installed DIR --shipped DIR");
  console.log(lines.join("\n"));
  process.exit(0);
}

if (!existsSync(installed)) {
  drift("missing .sassywares/workspace/worktree — preserve local edits and review the transition to user tooling");
  console.log(lines.join("\n"));
  process.exit(0);
}

const headerVersion = (dir) => {
  const file = join(dir, "_lib.sh");
  if (!existsSync(file)) return null;
  const match = readFileSync(file, "utf8").match(/^# workspace-worktree-version:\s*(\d+)\s*$/m);
  return match ? Number(match[1]) : null;
};

const installedVersion = headerVersion(installed);
const shippedVersion = headerVersion(shipped);
const stale =
  installedVersion !== null &&
  shippedVersion !== null &&
  installedVersion < shippedVersion;
const ahead =
  installedVersion !== null &&
  shippedVersion !== null &&
  installedVersion > shippedVersion;

const [installedFiles, shippedFiles] = await Promise.all([
  skillFiles(installed),
  skillFiles(shipped),
]);

const got = hashFiles(installedFiles);
const want = hashFiles(shippedFiles);

if (got === want) {
  note(`workspace worktree tooling matches the shipped set (hash ${got.slice(0, 12)})`);
  console.log(lines.join("\n"));
  process.exit(0);
}

if (stale) {
  drift("workspace worktree setup is stale — preserve local edits and review the transition to user tooling");
} else if (ahead) {
  drift("workspace worktree setup is ahead of the shipped set — this skill ships an older workspace tooling version; update the suite or reconcile deliberately");
}

const byPath = (files) => new Map(files.map((file) => [file.path, file.body]));
const installedByPath = byPath(installedFiles);
const shippedByPath = byPath(shippedFiles);

for (const [path, body] of shippedByPath) {
  if (!installedByPath.has(path)) {
    drift(`.sassywares/workspace/worktree/${path} is missing from the installed set — preserve local edits and review the transition to user tooling`);
  } else if (!installedByPath.get(path).equals(body)) {
    drift(`.sassywares/workspace/worktree/${path} differs from the shipped copy — preserve local edits and review the transition to user tooling`);
  }
}
for (const path of installedByPath.keys()) {
  if (!shippedByPath.has(path)) {
    drift(`.sassywares/workspace/worktree/${path} is retired — preserve local edits and review the transition to user tooling`);
  }
}

drift(`.sassywares/workspace/worktree hash ${got} != the shipped ${want} — preserve local edits and review the transition to user tooling`);
console.log(lines.join("\n"));
