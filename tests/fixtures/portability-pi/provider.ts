// Deterministic provider for the offline Pi process fixture. Never makes a model request.
import { strict as assert } from "node:assert";
import { appendFileSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { createAssistantMessageEventStream, getCurrentSystemPrompt, type AssistantMessage } from "@earendil-works/pi-ai";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

export default function (pi: ExtensionAPI) {
  const root = process.env.PORTABILITY_FIXTURE_ROOT!;
  const mode = process.env.PORTABILITY_FIXTURE_MODE!;
  const brief = process.env.PORTABILITY_FIXTURE_BRIEF!;
  const receipt = join(root, "receipts", `${mode}.jsonl`);
  const rolesToFind = mode === "fresh" ? ["scout", "reviewer"] : ["reviewer", "fixture-profiled"];
  const dispatches = mode === "fresh" ? [
    { agent: "scout", result: "FIXTURE-SCOUT-OK" },
    { agent: "reviewer", result: "FIXTURE-REVIEWER-OK" },
  ] : [
    { agent: "reviewer", result: "FIXTURE-EXISTING-PIN-OK" },
    { agent: "fixture-profiled", profile: "saved", result: "FIXTURE-PROFILE-OK" },
    { agent: "fixture-profiled", profile: "missing", result: 'has no "missing" profile', fails: true },
  ];
  const marker = "fixture only: review the unchanged example";
  const parentOnly = "fixture parent-only context";
  const body = (role: string) => readFileSync(join(root, "expected", `${mode === "existing" ? "existing-" : ""}${role}.md`), "utf8").trim();

  pi.registerProvider("portability-fixture", {
    baseUrl: "https://offline-fixture.invalid",
    apiKey: "synthetic-placeholder",
    api: "portability-fixture-stream",
    models: ["session-model", "existing-pin", "profile-model"].map(id => ({
      id, name: id, input: ["text"], reasoning: false, contextWindow: 65536,
      maxTokens: 1024, cost: { input: 0, output: 0, cacheRead: 0, cacheWrite: 0 },
    })),
    streamSimple(model, context) {
      const stream = createAssistantMessageEventStream();
      const message: AssistantMessage = {
        role: "assistant", content: [], model: model.id, api: model.api,
        provider: model.provider, timestamp: Date.now(), stopReason: "stop",
        usage: { input: 0, output: 0, cacheRead: 0, cacheWrite: 0, totalTokens: 0,
          cost: { input: 0, output: 0, cacheRead: 0, cacheWrite: 0, total: 0 } },
      };
      const tool = (name: string, args: Record<string, unknown>, id: string) => {
        const block = { type: "toolCall" as const, id, name, arguments: args };
        message.content.push(block);
        message.stopReason = "toolUse";
        stream.push({ type: "toolcall_start", contentIndex: 0, partial: message });
        stream.push({ type: "toolcall_delta", contentIndex: 0, delta: JSON.stringify(args), partial: message });
        stream.push({ type: "toolcall_end", contentIndex: 0, toolCall: block, partial: message });
      };
      const say = (text: string) => {
        stream.push({ type: "text_start", contentIndex: 0, partial: message });
        message.content.push({ type: "text", text });
        stream.push({ type: "text_delta", contentIndex: 0, delta: text, partial: message });
        stream.push({ type: "text_end", contentIndex: 0, content: text, partial: message });
      };
      const record = (role: string, event: string) => appendFileSync(receipt,
        JSON.stringify({ event, role, pid: process.pid, ppid: process.ppid, model: model.id }) + "\n");
      try {
        const prompt = getCurrentSystemPrompt(context.messages);
        const roles = rolesToFind.filter(role => prompt.includes(body(role)));
        assert.ok(roles.length <= 1);
        const role = roles[0];
        const wire = JSON.stringify(context.messages.filter(message => message.role !== "system"));
        const results = context.messages.filter(message => message.role === "toolResult");
        stream.push({ type: "start", partial: message });
        if (role) {
          assert.equal(prompt.split(body(role)).length, 2, "load exactly one copy of the definition");
          assert.equal(model.id, mode === "fresh" ? "session-model" : role === "reviewer" ? "existing-pin" : "profile-model");
          assert.ok(!wire.includes("FIXTURE-NO-CHILD"), "missing profile did not launch a child");
          assert.ok(wire.includes(`FIXTURE-CHILD-${role}`), "the expected task reached the child");
          assert.ok(!wire.includes(parentOnly), "caller context did not leak to the child");
          if (mode === "existing") {
            assert.equal(results.length, 0);
            record(role, "completed");
            say(role === "reviewer" ? "FIXTURE-EXISTING-PIN-OK" : "FIXTURE-PROFILE-OK");
          } else if (!results.length) {
            if (role === "scout") {
              tool("write", { path: brief, content: readFileSync(join(root, "expected", "brief.md"), "utf8") }, "fixture-brf-write");
            } else {
              assert.ok(wire.includes(brief), "the parent passed the path");
              assert.ok(!wire.includes(marker), "the parent did not paste the brief");
              tool("read", { path: brief }, "fixture-brf-read");
            }
            record(role, "requested-tool");
          } else {
            assert.equal(results.length, 1);
            assert.equal(Boolean(results[0].isError), false);
            if (role === "reviewer") assert.ok(JSON.stringify(results[0].content).includes(marker));
            record(role, "completed");
            say(role === "scout" ? `FIXTURE-SCOUT-OK ${brief}` : "FIXTURE-REVIEWER-OK");
          }
        } else {
          assert.equal(model.id, "session-model");
          assert.ok(wire.includes(parentOnly));
          results.forEach((result, i) => {
            const expected = dispatches[i];
            const content = result.content.flatMap(part => part.type === "text" ? [part.text] : []).join("\n");
            assert.equal(Boolean(result.isError), Boolean(expected.fails), content);
            assert.ok(content.includes(expected.result), content);
            if (expected.fails) assert.ok(content.includes("Available profiles: saved"), content);
          });
          if (results.length < dispatches.length) {
            const { agent, profile, fails } = dispatches[results.length];
            const passesBrief = agent === "reviewer" && mode === "fresh";
            if (passesBrief) assert.ok(JSON.stringify(results[0].content).includes(brief));
            tool("subagent", { agent, task: fails ? "FIXTURE-NO-CHILD" : `FIXTURE-CHILD-${agent}${passesBrief ? ` use brief at ${brief}` : ""}`,
              ...(profile ? { profile } : {}), agentScope: mode === "fresh" ? "project" : "user" }, `fixture-subagent-${results.length}`);
            record("parent", fails ? "requested-missing-profile" : `requested-${agent}`);
          } else {
            record("parent", "completed");
            say("FIXTURE-PARENT-OK");
          }
        }
        stream.push({ type: "done", reason: message.stopReason, message });
      } catch (err) {
        stream.push({ type: "error", reason: "error", error: { ...message, stopReason: "error", errorMessage: String(err) } });
      } finally {
        stream.end();
      }
      return stream;
    },
  });
}
