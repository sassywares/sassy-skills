---
artifact: revision
r: 6
date: 2027-01-01
generated_by: sassy-plan@0.19.16
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: [P4]
commit: 20fc53f8e0abf5164597c75807e792158d1433a8
---

# R06 — Review permissions in the agent window

## Asked

> But I have a separate thing, which is that I've seen this CLI asking me things many times now. My question is: why doesn't the agent ask these questions? The user should never step out of whatever agent window or chat window they're using, whether that is a TUI or a GUI or anything, and they should simply be asked for those permissions within the chat window. And when they give their answer, the agent runs the CLI command behind the scenes. Why is that not the case

## Shared context

> I do like CLI and I do like how the CLI behaves. The message that it sends at the end where it says that okay, these were the permissions that were granted, that message needs to be refined. But I have a separate thing, which is that I've seen this CLI asking me things many times now. My question is: why doesn't the agent ask these questions? The user should never step out of whatever agent window or chat window they're using, whether that is a TUI or a GUI or anything, and they should simply be asked for those permissions within the chat window. And when they give their answer, the agent runs the CLI command behind the scenes. Why is that not the case

## Items

- **R06.1 — amend · P4.** Use the available trusted in-window human input capability when supported, without naming or requiring a harness-specific tool, extension or adapter. Keep command handling and verification behind the scenes. Do not turn model-relayed text into authorization.
  - Superseded: none — additional P4 criterion. Defer implementation until the combined review ends.

## Interview

- **R06-Q1 — Support and fallback.** D32 requires direct human input. The runtime already provides a synchronous picker contract but a working native binding is host-specific. Recommend an in-window trusted picker with no model transcription; if unavailable, pause the protected action rather than forcing a window switch. Decide whether to offer a user-initiated CLI fallback, and the scope of native integration, before implementation. A host adapter may require work outside the suite; no external edits authorized.
  - Answer (2027-01-01): “I dont want to make the skills be harness specific or something like that. Whatever tooling is available or that can work across all chats can be enough”
  - Confirmed scope: one portable capability-based flow, no harness-specific integration. Use existing trusted tools where available. Otherwise explain in chat and pause the affected operation; retain the existing optional direct CLI route. This does not authorize changing D32, granting from ordinary chat text, or claiming every host supports in-window approval. Implement after review.

## Recorded

- **R06.1 — applied.** Prefer a trusted in-window human picker when the host supports it, without requiring a specific harness. The agent handles commands and verification behind the scenes. If direct input is needed but unavailable, explain in chat and pause only the affected work and its dependents. Guarded agent flows never fall back to a terminal prompt. User-initiated interactive CLI review is unchanged. Workflow approval and direct human permission remain separate gates; chat replies cannot grant permission.
- **Evidence:** 31 sandboxed Node tests passed, along with runtime-lifecycle-callers, runtime-tooling, worktree-cleanup, worktree-create, guide and delivery checks. Synthetic picker and scoped caller coverage only; no native harness proof.
- **Superseded:** none — additional P4 criterion.
