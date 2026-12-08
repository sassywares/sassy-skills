---
status: active
created: 2026-12-08
updated: 2026-12-08
---

## Purpose

Help people take software work from an idea or bug to a verified delivery while keeping control over consequential decisions.

## Positioning

Sassy Skills connects proven software-development practices into workflows that adapt to different projects and work of any size, from a small change to an entire product. It gives each piece of work a fitting level of rigor while keeping the person in control.

## Users

- **Individual developers** want a dependable process tailored to their project; today they use their agent’s defaults or assemble skills that may not fit.
- **Teams and maintainers** want consistent development practices across people, projects, and potentially different agents; today they rely on tool mandates, team guidance, or individual habits.

## Boundaries

_Resist a change when:_ it takes control from the user, restricts the suite to a particular vendor or project type, or makes project-owned workflows dependent on an unmodifiable system.

- Never start consequential end-to-end work without the user explicitly choosing it; retain the controls agreed for that workflow.
- Do not require a particular harness, model, model provider, language, audience, or project architecture.
- Keep suite skills updateable as a baseline; let projects extend them through project-owned building blocks.
- Keep project-created artifacts under the user’s control and provide extension points where project-specific behavior belongs.

## Key metrics

These are quality proxies, not measures of adoption or user satisfaction.

- **Fixture health:** offline test scripts passing in a run — read from test-run results; investigate failures before shipping.
- **Representative proof:** runnable changes exercised in a suitable fixture or harness with cases and results reported — read from change reports; add missing proof.
- **Setup drift:** drift between this repo’s configuration and tree — read from the setup check output; investigate drift before release.

## Tracks

- **Adaptable rigor:** fit the process to the work and project.
- **User control and ownership:** keep decisions explicit and project artifacts adaptable.
- **Portable building blocks:** work across harnesses and project types without vendor lock-in.
- **Demonstrated reliability:** test contracts and exercise workflows in representative use.
