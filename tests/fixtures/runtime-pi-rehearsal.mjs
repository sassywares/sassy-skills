// Explicitly loaded only in the offline fixture. No model, prompt or real integration.
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

export default function rehearsal(pi) {
  pi.on('session_start', async (_event, ctx) => {
    const { HOME, SCRIPTS, TMPDIR, FIXTURE } = process.env;
    if (!/^\/private\/tmp\/runtime-pi\.[a-zA-Z0-9]{8}$/.test(FIXTURE) || TMPDIR !== join(FIXTURE, 'tmp') ||
        !['copy', 'package'].some(form => HOME === join(FIXTURE, form)) ||
        process.cwd() !== join(HOME, 'group/repo') || !SCRIPTS?.startsWith(`${HOME}/`)) return;
    try {
      const skills = pi.getCommands().filter(c => c.source === 'skill').map(c => c.name);
      const roster = readFileSync(join(SCRIPTS, '../assets/roster'), 'utf8').trim().split('\n');
      assert.equal(roster.length, 24);
      assert.deepEqual(skills.sort(), roster.map(name => `skill:${name}`).sort());
      const start = process.cwd();
      const call = (root, ...args) => spawnSync('bash', [join(SCRIPTS, 'detect.sh'), '--root', root, ...args],
        { encoding: 'utf8', timeout: 8000 });
      function query(...args) {
        const result = call(start, ...args);
        assert.equal(result.status, 0, result.stderr);
        return result;
      }
      const rows = [];
      function measure(operation, runId, parsed) {
        const flags = ['--context', operation, ...(runId ? ['--run-id', runId] : [])];
        const sample = query(...flags, '--stats');
        const stats = JSON.parse(sample.stderr);
        assert.deepEqual(stats, { parsed, hits: 3 - parsed, reused: parsed === 0 });
        const decision = JSON.parse(sample.stdout);
        if (runId) assert.equal(decision.runId, runId);
        const plain = query('--context', operation, '--run-id', decision.runId).stdout;
        assert.deepEqual(JSON.parse(plain), decision);
        assert.doesNotMatch(plain, /unrelated|tickets|knowledge|config\.yaml|trust|instructions|approvedAt|session|stats/);
        rows.push({ operation, connected: !!runId, ...stats, bytes: Buffer.byteLength(JSON.stringify(decision)),
          keys: Object.keys(decision.values), route: decision.route });
        return decision;
      }
      const plan = measure('plan', undefined, 3);
      const { runId } = plan;
      assert.equal(plan.values['artifacts.plans'], join(start, 'plans'));
      for (const operation of ['work', 'ship']) {
        const cold = measure(operation, undefined, 3);
        const warm = measure(operation, runId, 0);
        assert.notEqual(cold.runId, runId);
        assert.deepEqual({ ...cold, runId }, warm);
        if (operation === 'work') assert.equal(warm.values['artifacts.plans'], join(start, 'plans'));
        else assert.equal(warm.route, 'check-direct-push');
        query('--complete-context', cold.runId);
      }
      const wrongRoot = call(join(HOME, 'group/other'), '--context', 'work', '--run-id', runId);
      assert.equal(wrongRoot.status, 1);
      assert.match(wrongRoot.stderr, /another project/);
      const { selectActions, useAction } = await import(pathToFileURL(join(SCRIPTS, 'runtime/actions.mjs')).href);
      const [push] = selectActions({ start }, { kind: 'push' });
      let sent = 0;
      const attempt = () => useAction({ start }, push, () => ++sent);
      assert.equal(attempt().status, 'needs-review');
      // No human approval. Pause, change one inherited file and resume the same run.
      await new Promise(resolve => setTimeout(resolve, 125));
      writeFileSync(join(HOME, 'group/.sassywares/config.yaml'),
        'scope: defaults\nartifacts: {plans: drafts}\ncommit: {branch: new}\n');
      assert.equal(measure('work', runId, 1).values['artifacts.plans'], join(start, 'drafts'));
      assert.equal(measure('ship', runId, 0).route, 'prepare-pr');
      assert.throws(attempt, /changed/);
      assert.equal(sent, 0);
      query('--complete-context', runId);
      writeFileSync(join(HOME, 'receipt'), rows.map(row => JSON.stringify(row)).join('\n') + '\n');
    } catch (error) {
      console.error(error.stack);
    } finally {
      ctx.shutdown();
    }
  });
}
