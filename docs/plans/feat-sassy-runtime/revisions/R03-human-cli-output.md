---
artifact: revision
r: 3
date: 2026-12-30
generated_by: sassy-plan@0.19.13
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: [P5]
commit: 0f2ab614cc5c2b87ffa7cd3368c8352323710de9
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

- R03.1 applied in `0f2ab614cc5c2b87ffa7cd3368c8352323710de9`. Added navigable help, human configuration and checkout results, diagnostic guidance and PTY coverage. Isolated delivery and tooling tests passed, including positive confirmation and mismatched terminal refusal.
- Added acceptance requirement (no existing requirement superseded): **R03.1 — Phase 1 release requirement:** Design the human experience first. Make every public CLI command useful to people, including help, results, empty states, errors and recovery. Offer short number or letter choices, including for direct trust review, without manual challenge strings or serialized records as the human interface. Verify readable terminal and accessible plain-text use while preserving machine contracts, noninteractive safety and both installation routes. Use numbers for actions and letters for navigation, including D details, ? why, B back and Q cancel where applicable.
