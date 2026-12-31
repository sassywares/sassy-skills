---
artifact: revision
r: 2
date: 2026-12-30
generated_by: sassy-plan@0.19.13
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: [P3]
commit: d36a49f7dd6dd3aeda1ff547ace55fae1ac490a5
---

# R02 — Agent-guided permission review

## Asked

> What I mean is that when an agent encounters that a permission or an approval is needed, it can ask the user with options and even explain to them on demand the reason behind it, and then run the CLI for them

## Shared context

> What I mean is that when an agent encounters that a permission or an approval is needed, it can ask the user with options and even explain to them on demand the reason behind it, and then run the CLI for them, alternatively the user can use the CLI themselves as well, all of it needs to be pretty and well formatted

## Items

- **R02.1 — amend · P3.** Explain why an action needs permission on request, show choices, and handle CLI execution for the person. Preserve separate workflow and trust gates, human confirmation, operation binding and scope.
  - Superseded: none — proposed additional acceptance criteria, timing not confirmed.

## Interview

- **R02-Q1 — release scope.** Proposed: a trusted interactive prompt in supported harnesses; otherwise launch or guide a terminal prompt. No model-supplied consent. Requires host capability checks and security regression tests. Include before Phase 1 ships?
  - Answer: include in Phase 1 before shipping, design the experience first. Use short labeled choices, offer an explanation without granting anything, and handle execution rather than making the person type commands.

> yes, You want to, you can use some existing CLI library that helps us and that already does all this. But if you want to and it's easy, you can build all this yourself as well. The goal again is to make everything be useful to the end user, and so if our CLI is not outputting actually useful things, or our agents are outputting instructions that have the user type all these things. For example, here, when you provide these choices, each of the choice should have a number or a letter associated so that the so that the user has to just type in one or type in A or type in B, something like that. And that should be a consistent principle across everything

- Interaction design (shared with R04): “1” — user chose numbers for actions, letters for navigation. D details, ? explanation, B back, Q cancel where available. No default consent. Natural-language answers remain valid in conversation.

## Recorded

- R02.1 applied in `d36a49f7dd6dd3aeda1ff547ace55fae1ac490a5`. Host and terminal reviews use numbered choices with explanations, confirmation and cancellation. Bound ticket arguments to the reviewed request. Offline PTY and host-adapter tests passed; a live native picker was not exercised.
- Added acceptance requirement (no existing requirement superseded): **R02.1 — Phase 1 release requirement:** Guide permission requests in the agent with short labeled choices, the action and scope, optional explanations and agent-handled execution. Demonstrate a trusted human choice and refused, stale, cancelled and unavailable UI paths. Never simulate consent or collapse trust and workflow approvals. Provide a usable terminal alternative. Offer numbered actions; D details, ? why, B back, Q cancel as applicable.
