---
artifact: revision
r: 3
date: 2026-12-30
generated_by: sassy-plan@0.19.13
status: open
confirmed: true
supersedes: []
depends_on: []
phases: [P5]
commit: null
---

# R03 — Human-facing CLI output

## Asked

> alternatively the user can use the CLI themselves as well, all of it needs to be pretty and well formatted

## Shared context

> What I mean is that when an agent encounters that a permission or an approval is needed, it can ask the user with options and even explain to them on demand the reason behind it, and then run the CLI for them, alternatively the user can use the CLI themselves as well, all of it needs to be pretty and well formatted

## Items

- **R03.1 — amend · P5.** Make standalone commands and approval prompts readable without raw serialized records. Preserve script contracts and explain actionable next steps.
  - Superseded: none — proposed additional acceptance criteria, timing not confirmed.

## Interview

- **R03-Q1 — release scope.** Proposed: consistent terminal presentation across all commands and errors, details on demand and stable machine output. Requires output compatibility coverage. Include before Phase 1 ships?
  - Answer: include in Phase 1 before shipping, design the experience first. Use short labeled choices, useful summaries and next steps across the CLI. Library or built-in implementation is discretionary; no new user installation step.

> yes, You want to, you can use some existing CLI library that helps us and that already does all this. But if you want to and it's easy, you can build all this yourself as well. The goal again is to make everything be useful to the end user, and so if our CLI is not outputting actually useful things, or our agents are outputting instructions that have the user type all these things. For example, here, when you provide these choices, each of the choice should have a number or a letter associated so that the so that the user has to just type in one or type in A or type in B, something like that. And that should be a consistent principle across everything

- Interaction design (shared with R04): “1” — user chose numbers for actions, letters for navigation. D details, ? explanation, B back, Q cancel where available. No default consent. Natural-language answers remain valid in conversation.

## Recorded
