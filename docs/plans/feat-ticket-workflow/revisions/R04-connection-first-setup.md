---
artifact: revision
r: 4
date: 2026-12-07
status: applied
supersedes: []
phases: [P1]
commit: 3379d4d
---

# R04 — Make ticket setup connection-first and preview only the config addition

## Asked

**Turn 1**

> So two things. The first one being that when we suggest the user or when the user mentions the name of the tracker, whether that be an enterprise product or just some random project they have, anything, we don't really know what it is because we don't keep a record or check what the product they mentioned is. So we ask them, hey, should we set up overrides and scripts and all that for you? Or do you want, or do you have them? And if you do, please provide us the path. What we should do here is we would really just ask them how do they want us or the project to connect to their tracker and they can provide us a way and we can provide them options. The first option, which is the obvious one, is the MCP. The second one would be scripts. And then the third one is a skill. And then instead of asking them what tools they need or all that, we don't need to do that because that is only going to overwhelm them. So we offer an MCP, and then let's say that they say that they say linear. Now linear has an MCP, and we will check that, hey, you have the linear MCP installed in this harness. We're good. Okay, and if you don't, then hey, we can install linear harness. Okay, we can't. That is done. If the user denies installing the MCP and just says that I just leave it. Okay, fine. The tracker is still linear and we'll just ignore it because they don't want to pursue it any further. But if they say that, for instance, they say that they have a custom project that doesn't have an MCP. Well then how do they want to connect it? Connect to it. Maybe they want scripts, maybe they want a skill. We ask them these questions and if they say yeah I'll need some scripts. We write down those scripts for them. If they say yeah I'll need a skill we use the skill creator that we have already and we create the skill for them. The skill creation guidelines we have are always the same, which is that their project, the name of their project, suffix by what the scale actually does. So for example in type 2 workspace it would be type 2 followed by what the scale is

**Turn 2**

> should only explain to them and instead of you know going ahead on its own and then the other thing is that once we have everything in place we offer them hey this is what your config is going to look like and then we show them their entire config we don't need to do that we only need to tell them hey this is what we're going to add to your config and this will be used in this and this way

## Items

- **R04.1 — amend · P1.** Ticket setup is connection-first: for a tracker the user has named or chosen, it asks how the user wants the project to connect — a harness MCP, project-owned scripts, or a project skill — and accepts an integration path the user supplies. It does not ask the user to enumerate tools or ticket operations, because that only overwhelms them; per-operation overrides remain available for a project that raises them, and no tracker product is recommended or chosen.
  - Superseded: none — this appends D37 and narrows the setup conversation, while D17's per-operation overrides and D30's no-product-recommendation rule stay in force.
- **R04.2 — amend · P1.** When the chosen connection is an MCP, check whether that tracker's MCP is present in the current harness. If it is absent, explain how the harness connects or installs it and leave that action to the user; never install or configure a harness MCP automatically. If the user declines to pursue the connection, stop setup and leave ticket operations unavailable, retaining the chosen tracker only when the user explicitly approves keeping it.
  - Superseded: none — this appends D38 and keeps D3, D9, D10 and D36's approval gate.
- **R04.3 — amend · P1.** A scripts connection is written as project-owned scripts; a skill connection is created through `sassy-skill` as a project-purpose-named skill, `<project>-<what-it-does>` (for example `type-2-<purpose>`), with the project's conventions and approval gates in force.
  - Superseded: none — this appends D39 and extends D16's project-owned skill/script pointers to their creation.
- **R04.4 — amend · P1.** The configuration preview shows only the config addition or change being proposed and explains what it will be used for and where, never the project's entire config; the write happens only after the user approves that preview.
  - Superseded: none — D36's preview clause is narrowed, not replaced: "it previews the `.sassywares/config.yaml` change and writes only after approval". D36's approval-before-write gate stands; only the preview scope becomes the proposed addition or change.
- **R04.5 — amend · P1.** P1's QA gains a connection-first check and a creation-and-preview check, so the conversation shape and the preview scope are verified rather than assumed.
  - Superseded: none — this appends QA rows P1-Q4 and P1-Q5.

## Recorded

- P1's Work gains R04 and its Done-when gains the connection-first, harness-MCP, stop-retention, script/skill-creation, and config-addition-preview requirements.
- P1's QA gains P1-Q4 (connection choice, harness MCP absence, explicit stop retention) and P1-Q5 (script or `<project>-<what-it-does>` skill creation, addition-only preview, approval before write).
- No existing decision is deleted or replaced: D1–D36 remain in force. D37–D40 append the new setup behavior, and D17 (per-operation overrides), D30 (no tracker recommendations), and D36 (explicit approval and chosen tracker) are preserved.
- Sealed in `3379d4d`, the commit that applied R04.3–R04.5. R04.1 and R04.2 were applied there and later superseded by R05, which stays readable.
