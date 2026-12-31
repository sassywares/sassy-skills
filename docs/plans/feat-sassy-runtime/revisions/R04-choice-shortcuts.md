---
artifact: revision
r: 4
date: 2026-12-30
generated_by: sassy-plan@0.19.13
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: [P6]
commit: 76fa689785062f15ee55c583f145251558a20d63
---

# R04 — Short choices across the suite

## Asked

> For example, here, when you provide these choices, each of the choice should have a number or a letter associated so that the so that the user has to just type in one or type in A or type in B, something like that. And that should be a consistent principle across everything

## Shared context

> yes, You want to, you can use some existing CLI library that helps us and that already does all this. But if you want to and it's easy, you can build all this yourself as well. The goal again is to make everything be useful to the end user, and so if our CLI is not outputting actually useful things, or our agents are outputting instructions that have the user type all these things. For example, here, when you provide these choices, each of the choice should have a number or a letter associated so that the so that the user has to just type in one or type in A or type in B, something like that. And that should be a consistent principle across everything

## Items

- **R04.1 — amend · P6.** Cover all agent choices, not just trust. Use distinct short keys, accept a single key for a presented option without requiring the person to retype instructions, preserve genuine free-text input and keep sensitive decisions bound to the actual question.
  - Superseded: none — proposed additional acceptance criterion.

## Interview

- **R04-Q1 — shared interaction design.** Use the same choice language in the CLI and all agent prompts. Recommend numbers for decisions and letters for navigation/details. The alternative is letters for everything. Requires checking all explicit prompt templates, not just the shared harness reference; preserve authorization boundaries and action-specific choices.

- Answer to R04-Q1: “1” — user chose numbers for actions, letters for navigation. D details, ? explanation, B back, Q cancel where available. No default consent. Natural-language answers remain valid in conversation.

## Recorded

- R04.1 applied in `76fa689785062f15ee55c583f145251558a20d63`. Ten offline scripts passed, including the choice checks. This was structural coverage, not a live harness run.
- Added acceptance requirement (no existing requirement superseded): **R04.1 — Phase 1 release requirement:** Across all agent-facing workflows, present human choices with short numbered actions, letters for navigation (D details, ? why, B back, Q cancel when applicable), accept the displayed key or an unambiguous natural-language answer, and act on the chosen option without making users retype commands. Preserve genuine free input, separate gates, action binding, cancellation and explicit human consent.
