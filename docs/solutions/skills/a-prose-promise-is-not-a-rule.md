---
title: A prose promise is not a rule — encode the invariant as a closed set of permitted operations and a refusal at every reader
category: skills
tags: [invariants, status, append-only, enforcement, refusal, draft, plan-format, goal-format]
created: 2026-11-29
---

## Context

`sassy-plan` and `sassy-goal` `mode:write` stopped holding the interview's decision
ledger in the conversation and started opening the plan or `goal.md` at its final
path as `status: draft`, appending a section as each branch settled. Two promises
came with that and were written the way the suite usually writes a rule — as
prose:

- "Append, never rewrite."
- "`sassy-ship` does not close it out twice."

A validator found both unenforced. Nothing limited which edits a run could make,
so "never rewrite" left the full-file rewrite inside the space of allowed
actions; and no reader refused a second close-out, so the only thing standing
between a shipped plan and a second `done` was the run remembering a sentence.

The same review rejected the obvious fix: a `sassy-plan mode:verify` gate that
would check the file. A gate a human has to remember to invoke is not a gate —
it is a second promise, and the run that forgot the first one will forget it too.
No `mode:verify` survives in `sassy-plan` or `sassy-goal`.

## Guidance

Describe the action space, not the intent, and put the refusal on a step every
run must traverse.

- **Enumerate the permitted operations, and make everything else out-of-bounds
  by omission.** `sassy-plan`'s `references/plan-format.md` and `sassy-goal`'s
  `references/goal-format.md` list exactly four: append a section, row, or
  decision; replace a single superseded line in the same turn the user reopens
  it; set `updated`; flip `status`. A rewrite is forbidden by not being on the
  list. This is the difference that mattered in practice: a model can follow an
  enumeration, but cannot reliably police a negative it has to infer for itself.
- **A refusal must sit on the path, not beside it.** Every reader of the status
  refuses what it must not accept, in its own first step: `sassy-work` and
  `sassy-lfg` read the plan's `status` as part of resolving plan input;
  `sassy-ship` refuses `draft` and reports an already-`done` plan as closed,
  naming the commit that closed it; `sassy-goal`'s `next`, `check`, and `close`
  read the goal's status before anything else, `next` deliberately before the
  `before_slice` hooks and the base check so a half-written goal can never fire
  a project's hook. The reader is the enforcement, so no one has to run a check.
- **A status needs one writer and one moment per transition, tabulated.** The
  first draft of the contract described each status by its *trigger* — "while
  being grilled", "after the read-back" — and produced three statements about
  when `draft` becomes `active` that could not all be true. The fix is a table
  (status, who sets it, what it means, who reads it) in both format references,
  which forces the flip onto a single writer at a single moment: `sassy-plan`
  immediately after the confirmed read-back, never mid-grill, never to unblock
  an executor.
- **Ordering is part of the rule.** "Check against the confirmed read-back, then
  flip" is enforceable only because both happen inside the same step; stated as
  two facts in two places they drift.

## Applicability

Any invariant a skill asserts about a document or a repository it edits: what may
be written, which status may move, who may move it. It does not turn judgment
rules into checklists — pushback quality, question order, and how to read a
user's hesitation have no mechanical test and stay prose on purpose. And when a
status genuinely has several legitimate writers, that is a signal to split it
into statuses each with one writer, not to loosen the table.
