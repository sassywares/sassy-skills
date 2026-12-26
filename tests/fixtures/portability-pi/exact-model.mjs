// Maintainer-only SDK experiment; not a launcher or a preference writer.
import assert from 'node:assert/strict';
import { join } from 'node:path';
import { createAssistantMessageEventStream } from '@earendil-works/pi-ai';
import {
  createAgentSession, createExtensionRuntime, ModelRuntime, SessionManager, SettingsManager,
} from '@earendil-works/pi-coding-agent';

const root = process.env.PORTABILITY_FIXTURE_ROOT;
const provider = 'portability-exact';
const physicalApi = 'portability-exact-stream';
const id = 'exact-model-long';
const callLog = [];
let routeCalls = 0;
let sessions = 0;
const runtime = await ModelRuntime.create({
  authPath: join(root, 'home', 'sdk-auth.json'),
  modelsPath: null,
  modelsStorePath: join(root, 'home', 'sdk-model-cache'),
  allowModelNetwork: false,
  refreshOnCreate: false,
});

const config = {
  baseUrl: 'https://offline-fixture.invalid',
  apiKey: 'synthetic-placeholder',
  api: physicalApi,
  models: [{ id, name: id, reasoning: false, input: ['text'], maxTokens: 1024, contextWindow: 65536,
    cost: { input: 0, output: 0, cacheRead: 0, cacheWrite: 0 } }],
  streamSimple(model) {
    callLog.push([model.provider, model.id]);
    const stream = createAssistantMessageEventStream();
    stream.push({ type: 'done', reason: 'stop', message: {
      role: 'assistant', content: [{ type: 'text', text: 'EXACT-SDK-OK' }],
      model: model.id, provider: model.provider, api: model.api, timestamp: Date.now(), stopReason: 'stop',
      usage: { input: 0, output: 0, cacheRead: 0, cacheWrite: 0, totalTokens: 0,
        cost: { input: 0, output: 0, cacheRead: 0, cacheWrite: 0, total: 0 } },
    } });
    stream.end();
    return stream;
  },
};

const resources = {
  getExtensions: () => ({ extensions: [], errors: [], runtime: createExtensionRuntime() }),
  getSkills: () => ({ skills: [], diagnostics: [] }),
  getPrompts: () => ({ prompts: [], diagnostics: [] }),
  getThemes: () => ({ themes: [], diagnostics: [] }),
  getAgentsFiles: () => ({ agentsFiles: [] }),
  getSystemPrompt: () => 'Offline exact-model dispatch fixture.',
  getSystemPromptSource: () => undefined,
  getAppendSystemPrompt: () => [],
  getAppendSystemPromptSources: () => [],
  extendResources: () => {},
  reload: async () => {},
};

async function dispatchExact(approved) {
  // Resolve INSIDE this process and pass the verified object, never a CLI pattern.
  const available = await runtime.getAvailable(approved.provider);
  const selected = available.filter(model => model.provider === approved.provider && model.id === approved.id);
  if (selected.length !== 1) throw new Error('exact model unavailable');
  const [model] = selected;
  // This is a fixture allowlist, not a generic claim about arbitrary provider routing.
  if (model.api !== physicalApi) throw new Error('unapproved model API');

  const { session, modelFallbackMessage } = await createAgentSession({
    agentDir: join(root, 'home'),
    model, modelRuntime: runtime, thinkingLevel: 'off', tools: [], resourceLoader: resources,
    sessionManager: SessionManager.inMemory(),
    settingsManager: SettingsManager.inMemory({ compaction: { enabled: false }, retry: { enabled: false } }),
  });
  sessions++;
  try {
    assert.ok(!modelFallbackMessage);
    assert.deepEqual([session.model?.provider, session.model?.id], [approved.provider, approved.id]);
    await session.prompt('Offline fixture dispatch.');
    const messages = session.messages.filter(message => message.role === 'assistant');
    assert.equal(messages.length, 1);
    assert.equal(messages[0].stopReason, 'stop');
    assert.deepEqual([messages[0].provider, messages[0].model], [approved.provider, approved.id]);
    assert.equal(session.getLastAssistantText(), 'EXACT-SDK-OK');
  } finally {
    session.dispose();
  }
}

try {
  runtime.registerProvider(provider, config);
  runtime.registerVirtualModel({ provider, id: 'router', name: 'fixture router', route() {
    routeCalls++;
    return { model: runtime.getModel(provider, id), thinkingLevel: 'off' };
  } });

  const choice = Object.freeze({ provider, id });
  await assert.rejects(dispatchExact({ provider, id: 'exact-model' }), /exact model unavailable/);
  await assert.rejects(dispatchExact({ provider, id: 'missing-model' }), /exact model unavailable/);
  await assert.rejects(dispatchExact({ provider: 'other-provider', id }), /exact model unavailable/);
  assert.ok((await runtime.getAvailable(provider)).some(model => model.id === 'router'));
  await assert.rejects(dispatchExact({ provider, id: 'router' }), /unapproved model API/);
  runtime.unregisterVirtualModel(provider, 'router');

  // The approved exact option is present at preview but gone when this dispatch resolves it.
  assert.ok((await runtime.getAvailable(provider)).some(model => model.id === id));
  const remaining = { ...config.models[0], id: `${id}-remaining` };
  runtime.registerProvider(provider, { ...config, models: [remaining] });
  assert.deepEqual((await runtime.getAvailable(provider)).map(model => model.id), [remaining.id]);
  await assert.rejects(dispatchExact(choice), /exact model unavailable/);
  assert.deepEqual(callLog, []);
  assert.equal(routeCalls, 0);
  assert.equal(sessions, 0);

  runtime.registerProvider(provider, config);
  await dispatchExact(choice);
  assert.deepEqual(callLog, [[provider, id]]);
  assert.equal(sessions, 1);
  console.log('Pi SDK offline: exact model answered; missing, removed, partial, wrong-provider and routed choices started no session or stream');
} finally {
  await runtime.dispose();
}
