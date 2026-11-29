---
title: Write a transcript-derived artifact inline — the conversation is the one input a subagent cannot be given
category: skills
tags: [subagents, delegation, plan-format, goal-format, interview, ledger, compaction]
created: 2026-11-29
---

## Context

The suite is subagent-maximal by policy. `sassy-ship` states it plainly: the
orchestrator "delegates every heavy step (docs, tree reads, git, gh) to
subagents" and "never reads diffs, file contents, or the tree itself". So when
`sassy-plan` and `sassy-goal` `mode:write` moved the interview's ledger into the
draft plan or `goal.md`, delegating the section writes looked like the
consistent choice — and it would have destroyed the thing being transcribed.

## Guidance

Delegation is safe exactly when the subagent can read the same source the
orchestrator would. The tree, the plan file, `git` state, and `gh` output all
qualify. The conversation does not: it exists only in the orchestrator's context
and cannot be addressed from a fresh one.

- **A brief about the dialogue is a lossy copy of it.** The ledger's content is
  which branch settled, the user's own wording, which items were explicitly
  user-delegated, and each decision's provenance. Everything a worker could be
  handed is a summary of that — precisely the paraphrase the draft exists to
  prevent. The read-back would then confirm a text nobody wrote.
- **So the writers are the interview skills themselves.** `sassy-plan` creates
  the file at its framing step and appends each section as it closes;
  `sassy-goal`'s `mode:write` does the same for `goal.md`. Neither write step
  dispatches a worker, and that absence is the design, not an oversight.
- **Cadence belongs to the rule.** "In the same turn the user confirms it" is
  load-bearing: a batched write at the end of the grill is the same loss over a
  shorter window, because a compaction between turns erases what only the
  conversation held. One subagent per section would also lose the ordering that
  makes the file the ledger rather than a pile of appends.
- **This is not "orchestrators never write."** `sassy-plan` still dispatches
  `sassy-scout` for grounding and `sassy-goal` still dispatches probe workers for
  git and `gh` state; both read the tree, so a fresh context loses nothing.

## Applicability

Any artifact whose content *is* the dialogue: a plan, a goal, a learning, a
handoff. The test is not how heavy the write is but where its content comes
from — if the only place the content exists is the conversation, the orchestrator
writes it live. Writes derived from the tree or from live system state are
delegated as usual, and applying this rule to them would only cost context for
nothing.
