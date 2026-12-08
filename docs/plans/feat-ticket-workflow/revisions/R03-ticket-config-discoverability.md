---
artifact: revision
r: 3
date: 2026-12-07
status: applied
supersedes: []
phases: [P1]
commit: aff21f5
---

# R03 — Make ticket configuration discoverable and explicitly configurable

## Asked

> This is what the setup with mode:check returns right now
>
> ```
> Checked /private/tmp/sassywares/scratch/ticket-workflow-qa/app, a single Git repository. The default artifact
>  locations are:
>
>  - Glossary: docs/concepts.md (artifacts.concepts)
>  - Strategy: docs/strategy.md (artifacts.strategy)
>  - Plans: docs/plans (artifacts.plans)
>  - Solutions: docs/solutions (artifacts.solutions)
>  - Handbooks: docs/handbooks (artifacts.handbooks)
>
>  Broken
>
>  - The project’s suite skills in .agents/skills/ have no skills-lock.json, so their project-scope pin cannot
>    be verified. Want me to restore the pin?
>
>  Needs your call
>
>  - None reported.
>
>  Just so you know
>
>  - The project-scope suite is present; the user-scope suite is missing sassy-ticket. All five pi agents are
>    present in user scope.
>  - Agent QA is off; its default recipe, docs/dogfood.md, does not exist.
>  - No project worktree scripts are configured.
>  - The config records template and AGENTS.md routing-block findings as accepted; the check stopped before
>    confirming whether those acceptances still apply.
>  - Nothing was committed because the check found a broken pin; the working tree was clean.
>
>  The check found one broken pin and left the project unchanged; use /reload in pi to refresh skills and
>  agents.
> ```
>
> I like it, but maybe we should have a line with just that you can set ticket/issue tracking up via sassy-ticket similar to how you could do strategy
>
> Then we can add modes to sassy-ticket that help us differentiate between and achieve this?
>
> we don't help you choose a tracker, we only work with what you have chosen, that's what we do

## Items

- **R03.1 — amend · P1.** `sassy-setup`'s check reports ticket configuration in a nonblocking "just so you know" line, the way it already points at the strategy, so a project can discover that ticket/issue tracking is configured (or not) without that line becoming drift or a gate. The line states only the project's current state and the `sassy-ticket` route to set it up; the check never recommends or chooses a tracker.
  - Superseded: none — it extends P1's existing setup/check behavior (R01.2, R02.1).
- **R03.2 — amend · P1.** `sassy-ticket` gains an explicit configuration mode for a tracker the user has already chosen: it captures that choice, the operations the project allows, and any generic-tool or project skill/script overrides; it shows the exact `.sassywares/config.yaml` change and writes only after user preview and approval. It never proposes, ranks, or selects a tracker product, and a ticket-less project that leaves this unset keeps working unchanged.
  - Superseded: none — it adds the configuration entry surface P1's per-operation override work (D16–D18) implies.

## Recorded

- P1's Work gains R03's lines and its Done-when gains the discoverability and explicit-configuration requirements: the setup check surfaces ticket configuration as a note (never drift), `sassy-ticket` has a mode that writes the user's chosen tracker setup only after a preview-and-approval gate, and an unconfigured ticket-less run is unchanged.
- The tracker-agnostic rule is unchanged and reinforced: the suite works with the tracker the user already chose and never helps choose one (D9, D10, D30).
- Sealed in `aff21f5`, the commit that applied it.
