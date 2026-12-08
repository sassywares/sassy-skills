---
title: Ask the project before you ask the user — evidence sets the question, and a question asked first becomes a menu
category: skills
tags: [discovery, evidence, onboarding, interview, ticket-setup, scout, consent]
created: 2026-12-08
---

## Context

`sassy-ticket` `mode:config` originally opened by asking how the project should
connect to its tracker, offering four connection kinds in a table (the
connection-first decision, plan D37). The setup run that followed made the cost
visible: **a run asked whether a tracker existed while the project already had one
configured in `.sassywares/config.yaml`**
(`docs/plans/feat-ticket-workflow/plan.md:66`). Every question the repo
could answer was work moved onto the person, and the four-row table read as a
product menu.

R05 replaced it with discovery-first (`plan.md:56`, D41), and R06 made that
discovery a scoped read (D51, same file). The result is
`skills/sassy-ticket/references/configure.md`: read-only discovery before any
tracker question, an already-configured tracker named for confirmation, evidence-
backed connection options, and one open question only in the no-evidence state.

## Guidance

A configuration flow's first act is a read, not a question.

- **Enumerate the surfaces, and read them read-only.** Ticket setup looks at the
  project's config, plans, project docs, ticket references, and local tooling
  (`configure.md:23-25`). Naming the surfaces is what keeps discovery bounded and
  keeps it from turning into an ad hoc scan; making it read-only is what lets it
  run before consent, because it cannot change the thing it is inspecting.
- **When the project records an answer, name it and ask for confirmation.** "This
  project records `acme` as its tracker. Is that the tracker this setup should
  configure?" (`configure.md:77`). This is not the same question as "which
  tracker do you want": it surfaces the evidence, so a conflict becomes visible
  instead of silently overridden.
- **The open question survives only for the no-evidence state.** "Which tracker
  or issue system does this project already use?" is allowed at exactly one point
  (`configure.md:86`) and is never the fallback for a read that failed or a
  surface nobody checked.
- **A question asked before checking anchors the answer.** A menu narrows what
  the person can say to the options on it, and it collapses the difference
  between what the project does and what the user would like — the two things a
  setup run has to keep apart. The connection question got the same treatment:
  once a tracker is confirmed, only evidence-supported connections are offered,
  with no fixed menu and no MCP-first order (`configure.md:102`).
- **Missing evidence is not permission to choose.** The flow stops and offers
  tracker-only configuration only after an explicit approval; it never infers a
  product from connected tools, the repo, or a previous run.
- **Delegating the read changes who reads, not the order or the consent.** One
  scoped `scout` dispatch is the evidence base, and the same bounded inspection
  inline is its fallback — both still write nothing and still leave the decision
  with the user.

The rule generalizes to the rest of the suite because the mistake was not specific
to tickets: it was an onboarding flow asking the user for a fact it could read.

## Applicability

Any skill that configures or interviews: setup's init questions, strategy
positioning, skill placement, a plan's framing. Apply it where the answer lives in
the tree — config, docs, manifests, git state, an existing adapter.

It does not apply where the only source is the human: goals, priorities,
preferences, scope, and a tracker the project has never used are asked, not
inferred. The test is *where the answer exists*, not whether asking is cheap.

Enforcement is textual on purpose here — an ordering rule between a read and a
question has no mechanical gate, so `tests/ticket-config.sh` asserts the order and
the confirmation wording in the reference as the contract, and `--scaffold`
builds the fixture and `HARNESS.md` for a representative harness run that
exercises it.
