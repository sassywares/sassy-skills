#!/usr/bin/env node
// generated_by: starcrew-setup@1.0.0
// Inspect legacy project folders against skills-lock.json for local edits.
// A match is not permission to run a project copy. For the supported user
// installation and manual transition see README Installation.
//
// Read-only, offline. The folder hash is the `skills` CLI's own definition
// (./hash-skill.mjs), so "identical to the pin" is a fact this script asserts,
// not a claim the agent has to make in prose. Both hash eras are live — the
// lock's version names the one it was written with — so the definition that
// version names is tried first and the other second. Trying both cannot hide an
// edited folder: edited bytes match neither.
//
// Usage: lockcheck.mjs [--root DIR] [--roster a,b,c]
// A suite skill is a name in --roster (assets/roster in starcrew-setup); without
// one, use the exact historical roster, never a prefix.
// Prints "<drift|note>\t<message>" per finding and always exits 0: the caller
// owns the verdict and the formatting.

import { existsSync, readdirSync } from "node:fs";
import { readdir, readFile } from "node:fs/promises";
import { homedir } from "node:os";
import { join } from "node:path";

import { hashSkillFolder } from "./hash-skill.mjs";

import { historicalNames } from "./runtime/identity.mjs";

const SUITE = "sassywares/sassy-skills";

let roster = null;
const isSuite = (name) => roster ? roster.has(name) : Object.hasOwn(historicalNames, name);

const argv = process.argv.slice(2);
let root = process.cwd();
let hasSuitePins = false;
for (let i = 0; i < argv.length; i += 1) {
  if (argv[i] === "--roster") {
    const names = (argv[i + 1] ?? "").split(",").filter(Boolean);
    roster = names.length > 0 ? new Set(names) : null;
    i += 1;
  } else if (argv[i] === "--has-suite-pins") {
    hasSuitePins = true;
  } else if (argv[i] === "--root") {
    root = argv[i + 1];
    i += 1;
  }
}

const lines = [];
const drift = (message) => lines.push(`drift\t${message}`);
const note = (message) => lines.push(`note\t${message}`);

// suite skills in a skills directory. Follows symlinks: a user scope may link
// each skill to a working copy rather than holding the files.
function suiteIn(dir) {
  if (!existsSync(dir)) return [];
  return readdirSync(dir).filter(
    (name) => isSuite(name) && existsSync(join(dir, name, "SKILL.md")),
  );
}

function reportUserScope() {
    const userScope = [join(homedir(), ".agents", "skills"), join(homedir(), ".claude", "skills")]
      .map((dir) => [dir, suiteIn(dir).length])
      .filter(([, count]) => count > 0);
    if (userScope.length > 0) {
      const where = userScope.map(([dir, count]) => `${dir} (${count})`).join(", ");
      note(`suite files found in user skill directories: ${where}`);
    } else {
      note(`no suite files in user skill directories; for user packages see README Installation`);
    }
}

async function main() {
  const lockPath = join(root, "skills-lock.json");
  const suite = join(root, ".agents", "skills");
  const vendored = hasSuitePins || !existsSync(suite) ? [] : readdirSync(suite).filter(isSuite);
  if (hasSuitePins) process.exitCode = 1;
  if (!existsSync(lockPath) && vendored.length === 0) {
    if (!hasSuitePins) reportUserScope();
    return;
  }
  if (!existsSync(lockPath)) {
    drift(`suite skill folders in .agents/skills but no skills-lock.json — legacy project copies are unsupported`);
    return;
  }

  let lock;
  try {
    lock = JSON.parse(await readFile(lockPath, "utf8"));
  } catch {
    if (hasSuitePins) process.exitCode = 2;
    drift(`skills-lock.json is unreadable or invalid JSON — inspect and repair it before changing installations`);
    return;
  }

  const object = (value) => value !== null && typeof value === "object" && !Array.isArray(value);
  if (!object(lock) || ![1, 2].includes(lock.version) || !object(lock.skills) ||
      Object.values(lock.skills).some((entry) => !object(entry) || typeof entry.source !== "string" || !entry.source.trim() || typeof entry.computedHash !== "string" || !entry.computedHash.trim())) {
    if (hasSuitePins) process.exitCode = 2;
    drift(`skills-lock.json has an unsupported or malformed shape — inspect and repair it before changing installations`);
    return;
  }

  const pinned = Object.entries(lock.skills).filter(
    ([name]) => isSuite(name),
  );
  if (hasSuitePins) {
    if (pinned.some(([, entry]) => entry.source === SUITE)) process.exitCode = 0;
    return;
  }
  if (pinned.length === 0) {
    if (vendored.length === 0) reportUserScope();
    else drift(`skills-lock.json pins no suite skill — legacy project copies are unsupported`);
    return;
  }

  if (!existsSync(suite)) {
    drift(`no .agents/skills — the legacy copies are missing`);
    return;
  }

  // The lock's version names the hash era; the other era is the fallback.
  const legacyFirst = Number(lock.version) === 1;
  const installed = (await readdir(suite, { withFileTypes: true }))
    .filter((entry) => entry.isDirectory() && isSuite(entry.name))
    .map((entry) => entry.name);
  const installedNames = new Set(installed);
  const pinnedNames = new Set(pinned.map(([name]) => name));
  let matched = 0;
  let otherEra = 0;

  for (const [name, entry] of pinned) {
    if (!installedNames.has(name)) {
      drift(`legacy ${name} is missing from .agents/skills`);
      continue;
    }
    const dir = join(suite, name);
    if ((await hashSkillFolder(dir, legacyFirst)) === entry.computedHash) {
      matched += 1;
      continue;
    }
    if ((await hashSkillFolder(dir, !legacyFirst)) === entry.computedHash) {
      matched += 1;
      otherEra += 1;
      continue;
    }
    drift(`${name} does not match the pin — preserve local edits before any transition`);
  }

  for (const name of installed) {
    if (!pinnedNames.has(name)) {
      drift(`${name} is installed but not pinned in skills-lock.json — verify ownership before any transition`);
    }
  }

  if (matched > 0) {
    note(`${matched}/${pinned.length} suite skill folders match skills-lock.json byte for byte`);
  }
  if (otherEra > 0) {
    note(`${otherEra} of them matched the other skills-lock hash era`);
  }

  const sources = [...new Set(pinned.map(([, entry]) => String(entry.source ?? "unknown")))];
  if (sources.length === 1 && sources[0] !== SUITE) {
    note(`pinned from ${sources[0]}, not ${SUITE}`);
  }
}

main()
  .catch((error) => {
    if (hasSuitePins) process.exitCode = 3;
    drift(`could not verify the pin: ${error.message}`);
  })
  .finally(() => {
    if (!hasSuitePins && lines.length > 0) process.stdout.write(`${lines.join("\n")}\n`);
  });
