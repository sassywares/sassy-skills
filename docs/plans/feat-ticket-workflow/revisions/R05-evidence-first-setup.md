---
artifact: revision
r: 5
date: 2026-12-07
status: open
supersedes: [R04.1, R04.2]
phases: [P1]
commit: null
---

# R05 — Ground ticket setup in evidence, not a fixed connection menu

## Asked

**Turn 1**

> I want you to push back when I come back with something. There is something that we just did that we should have really thought about. And I want us to think about it again. So the idea that I had was that we were presenting information to the user that wasn't really helpful. Hey, do you want to set up five of these tools? Or do you have an existing setup that you want us to use? That is not exactly how built at them. What is helpful to them is that we offer them: hey, you said that you want to use X for ticketing or issue tracking. So, how do you want to connect to X and the first step should have been to really do a check, do a grounding right after that, right after, or maybe even before that, before they mention what they need, they say that, hey, or maybe even before asking them for a product, we should do a grounding and check. Maybe their project already uses something. Are we doing that? I'm not sure. If we're already doing that, we're good. Skip this. Then once they mention a product, we should check if tools against that product already exist. And then if tools exist, we can say, hey, a CLI against this product exists, or an MCP exists, but then if it doesn't, then we can offer them to set something up for them, and hard coding MCP. I don't know if that is the right approach. I don't think we should hard code anything. We should give them the options of: hey, do you want us to set up scripts? Or, hey, do you want us to check against what is the best way for us to use this tool, and I think that would be the ideal way because what if the tool doesn't have an MCP? Or what if the tool doesn't allow direct connection and only allows a CLI? It's all dependent on the tool, and we just made something that we shouldn't have done. So let's revert this revision and really think about it all over again

**Turn 2**

> yes, public docs, and then for whether the existing tooling works or not maybe we can probe once and verify that it works and then store it

**Turn 3**

> yes

**Turn 4**

> yes

**Turn 5**

> yes

**Turn 6**

> yes

**Turn 7**

> yes

**Turn 8**

> yes

## Items

- **R05.1 — amend · P1.** Ticket setup runs read-only discovery before asking for a tracker: it checks the project's config, plans and ticket references, project docs, and local tooling evidence, and skips the tracker question when the project already uses an integration. The suite never presents a provider menu or chooses a tracker for the user; when local evidence is insufficient it may read public documentation to ground the tracker the user names. Once a tracker is named, setup presents only connection options supported by evidence for that product — an existing CLI, an existing harness MCP, a project-owned skill/script, or a path the user supplies — and never a fixed connection menu or a hardcoded MCP-first sequence. With no evidence it offers to investigate or set something up rather than assuming MCP, and a product with no MCP or direct connection is considered on its evidenced merits. R04.3's creation gates still apply.
  - Superseded: **R04.1** and **R04.2** — the fixed connection menu (`harness MCP, project-owned scripts, a project skill, or an integration path the user supplies`) and the MCP-first check. This item replaces that order with discovery first and evidenced options after the tracker is named. R04.3–R04.5 stand.
- **R05.2 — amend · P1.** Before one read-only probe of existing tooling, setup asks the user's permission; with approval it performs exactly one probe to verify whether the tooling works, and runs no further probe without a new approval. It stores the result as one timestamped observation in a local, gitignored history scoped to the tracker, harness, and account or workspace where identifiable, holding no credentials and no ticket contents. The observation is evidence, not proof that the tooling still works; the history is append-only, setup never re-probes automatically, and a re-probe happens only on the user's request or to diagnose a failure.
  - Superseded: none — this adds the probe and its storage to P1's setup work, narrowing R04.2's MCP check rather than restoring it.
- **R05.3 — amend · P1.** When discovery evidence conflicts, setup shows the conflicting evidence to the user, asks which tracker they intend, and requires approval before changing the config. When no evidence exists for a named tracker, setup stops and offers tracker-only configuration — retaining the tracker with no connection — only after explicit approval; it never invents an integration or falls back to an unconfigured generic tool.
  - Superseded: none — this extends P1's failure paths.
- **R05.4 — amend · P1.** A CLI integration is created as a project-owned, approved adapter (script or skill) under the existing creation gates; the existing generic resolver continues to run only configured operations, and setup never executes an arbitrary discovered CLI through the resolver. Setup never installs or configures a harness MCP automatically: a missing MCP is explained and that action stays the user's.
  - Superseded: none — this keeps D38's no-install rule while removing its MCP-first sequence, and preserves D39's creation gate and the existing generic resolver.
- **R05.5 — amend · P1.** R04.4's preview is retained unchanged: the configuration preview shows only the config addition or change being proposed and explains what it will be used for and where, never the project's entire config, and writes only after the user approves that preview.
  - Superseded: none — retained as-is.
- **R05.6 — amend · P1.** P1's QA is amended so it verifies discovery, evidenced options, probe permission and storage, conflicting and missing evidence, the CLI adapter, and the retained addition-only preview instead of the superseded connection menu.
  - Superseded: the P1-Q4 row quoted under "Superseded plan text"; P1-Q5 is retained and P1-Q6/P1-Q7 are appended.

## Superseded plan text

The exact plan text these items replace, kept here so the prior plan remains readable:

**D37**

> D37: Ticket setup is connection-first: ask only how the user wants the project to connect to the tracker it has named or chosen — a harness MCP, project-owned scripts, a project skill, or an integration path the user supplies — and never ask the user to enumerate tools or ticket operations, because that only overwhelms them; per-operation overrides remain available for a project that raises them, and no tracker product is recommended or chosen (user-directed).

**D38**

> D38: For an MCP connection, check whether the chosen tracker's MCP is already present in the current harness; if it is absent, explain how the harness connects or installs it and leave that action to the user, never installing or configuring a harness MCP automatically. If the user declines the connection, stop setup and leave ticket operations unavailable, retaining the chosen tracker only when the user explicitly approves keeping it (user-directed).

**Constraint**

> - Connection setup never enumerates tools or operations as a questionnaire, never installs or configures a harness MCP automatically, and retains a chosen tracker on a stop only with explicit approval (D37–D40).

**P1 Work — R04**

> - R04: Make setup connection-first — ask only how the project should connect to the chosen tracker (harness MCP, project-owned scripts, a project skill, or the user's own path), check the harness for a chosen MCP and explain rather than auto-install it, allow an approved stop that retains the chosen tracker, create scripts or a `<project>-<what-it-does>` skill through `sassy-skill`, and show only the proposed config addition/change with its use before writing (D37–D40).

**P1 Done when — final sentence**

> Ticket setup asks how the project should connect — harness MCP, project-owned scripts, or a project skill, or a path the user supplies — without enumerating tools or operations; it checks the harness for a chosen MCP and never installs it automatically, keeps a chosen tracker on an approved stop, creates project scripts or a `<project>-<what-it-does>` skill through `sassy-skill`, and previews only the proposed config addition or change with its use before writing (D37–D40).

**P1-Q4**

> | P1-Q4 | In a fixture, name a tracker and confirm setup asks how the project should connect (MCP, scripts, skill, or a supplied path) without enumerating tools or operations; with no harness MCP, confirm it explains the connection and installs nothing, and declining retains the tracker only after explicit approval. | Manual | Pending | |

## Recorded

- D37 and D38 are marked superseded by R05 and D41–D50 are added: discovery before asking; no provider menu or suite-chosen tracker, with public docs only when local evidence is insufficient; evidenced connection options after the tracker is named; permission before one read-only probe; a timestamped, local, gitignored, scoped observation with no credentials or ticket contents that is evidence rather than proof; history only with no automatic re-probe; conflicting evidence shown and resolved with the user; missing evidence stopping with tracker-only offered only after explicit approval; a CLI integration as a project-owned approved adapter with the existing generic resolver kept to configured operations; and no automatic harness MCP installation.
- P1's Work replaces the R04 line with a narrowed R04 and appends R05; P1's Done-when replaces its final sentence with the evidence-first behavior; the connection-setup constraint is replaced and a discovery constraint is appended.
- P1's QA replaces P1-Q4 and appends P1-Q6 and P1-Q7; P1-Q5 is retained, so creation and the addition-only preview remain covered. R04.4's preview is retained unchanged, and R04.3's creation gate is preserved.
- Attribution: Turn 1 asked for the rethink and the discovery-first, evidenced-options direction; Turn 2 approved public docs and one verifying probe with storage; Turns 3–7 each answered `yes` to, in order, permission before one read-only probe, local gitignored timestamped scoped nonsecret storage, history only with no automatic re-probe (ask on user request or diagnosis), a project-owned CLI adapter under user approval without generic-resolver arbitrary execution, and an unknown custom tracker stopping with tracker-only offered after approval; Turn 8 answered `yes` to showing conflicting evidence, asking the intended tracker, and approving config changes.
- Nothing is deleted: R04.1 and R04.2 remain readable in R04, the superseded plan lines are quoted above, and the revision stays `open` until implementation and its commit.
