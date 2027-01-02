---
artifact: revision
r: 5
date: 2027-01-01
generated_by: sassy-plan@0.19.16
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: [P4]
commit: 2d81336ef302e1eca15665b45c0a419810a36601
---

# R05 — Clarify the permission receipt

## Asked

> I do like CLI and I do like how the CLI behaves. The message that it sends at the end where it says that okay, these were the permissions that were granted, that message needs to be refined.

## Shared context

> I do like CLI and I do like how the CLI behaves. The message that it sends at the end where it says that okay, these were the permissions that were granted, that message needs to be refined. But I have a separate thing, which is that I've seen this CLI asking me things many times now. My question is: why doesn't the agent ask these questions? The user should never step out of whatever agent window or chat window they're using, whether that is a TUI or a GUI or anything, and they should simply be asked for those permissions within the chat window. And when they give their answer, the agent runs the CLI command behind the scenes. Why is that not the case

## Items

- **R05.1 — amend · P4.** Refine the final verified summary, not the interaction flow. Lead with what was saved and where it applies. Distinguish unchanged, skipped, revoked and blocked decisions as applicable, retain verifiable details and make clear that no action ran.
  - Superseded: none — additional P4 criterion. Defer implementation until the combined review ends.

## Recorded

- **R05.1 — applied.** The verified terminal receipt confirms nothing ran, groups decisions by project and settings source, and shows blocked permissions before totals. The prompts are unchanged. All 28 sandboxed tests in `tests/runtime-trust.mjs` and `tests/permission-receipt.mjs` passed, covering receipt order, attribution, CLI and detector output, and redirected JSON. No plan text was superseded.
