---
title: Separate "accepted" from "not yet sealed" — one open status cannot drive both resumption and execution
category: skills
tags: [revisions, state-machine, confirmation, resumability, deadlock, single-writer]
created: 2026-12-22
---

## Context

Plan and goal revisions gained targeted interviews for consequential
amendments. A revision is recorded **before** asking anything: it opens as
`status: open` with `confirmed: false` (`skills/sassy-plan/references/revision-format.md:17`),
stays `open` through the interview, and remains `open` after acceptance while
awaiting implementation, until it is sealed `applied` or `dropped`. The old
per-turn flow accepted feedback directly into the document, so `open` used to
mean accepted as well as unsealed.

Review caught the resulting deadlock: an `open` status alone cannot tell a
reader whether an interrupted revision still needs interview/confirmation or is
accepted and ready to implement. Treating every `open` revision as needing an
interview re-interviews accepted work and never lets it reach implementation;
treating every `open` revision as executable applies unconfirmed amendments or
implements an unconfirmed one. Both actions violate the contract.

## Guidance

Keep lifecycle and eligibility as separate explicit facts on the record.

- **Lifecycle status answers "is this record finished?"** `open`, `blocked`,
  `applied`, `dropped`; sealing to `applied` or `dropped` happens in exactly one
  edit (`revision-format.md:127-132`). `open` deliberately covers both
  unconfirmed and accepted-but-unbuilt work — that is not a missing status, it
  is the lifecycle stage.
- **Confirmation answers "may this be applied or implemented?"** A separate
  `confirmed: false | true` key, written explicitly: `false` on open, `true` only
  when cleared for application (`revision-format.md:82,103`). Acceptance and
  completion are orthogonal: an accepted revision is still `open`; a `blocked`
  revision is non-executable regardless of confirmation (`revision-format.md:128`).
- **Give each fact one writer and named readers.** `sassy-plan`/`sassy-goal`
  `mode:revise` is the only writer of `confirmed`; `sassy-work`,
  `sassy-goal mode:next`, and `mode:revise` read it (`revision-format.md:103`).
  An executor requires a confirmed, non-blocked, non-dropped revision with its
  dependencies satisfied, not merely `status: open`
  (`skills/sassy-work/SKILL.md:57`, `revision-format.md:151`).
- **Resume from the exact state, not from status.** An unconfirmed revision with
  unanswered choices continues at the first unanswered choice; when every
  choice is answered but confirmation is absent, ask for confirmation; a
  confirmed `open` revision is accepted and is never re-interviewed
  (`revision-format.md:105`). Answers stay in that revision's record, so
  resumption re-reads them rather than re-asking.
- **Legacy absence is a compatibility rule with a narrow scope.** An absent
  `confirmed` on an old `open` revision reads as confirmed only because the old
  flow accepted feedback directly; new files always write the key, and readers
  never infer `true` from silence on a new record (`revision-format.md:18,82`).
- **Independent records stay independent.** One revision's confirmation or
  block gates another only through an explicit `depends_on`
  (`revision-format.md:109,112`); conflating states into one global gate would
  recreate the same deadlock across siblings.

## Applicability

Any workflow record where the two questions differ: *has this been approved?*
and *is this finished?* — revisions awaiting confirmation, plans that are
`active` but not shipped, goals held `done` while revisions are pending, tickets
approved but not yet delivered. It applies when an action is gated by approval
and the same record remains live until completion; a single field is safe only
when every record in a given status has the same next action.

It does not mean adding a boolean to every status. If the state that differs
has its own next action and its own transition writer, a distinct status (such
as `blocked`, which waits for a rescope-or-reconsider decision rather than
implementation) is the cleaner encoding; the point is to never let one field
mean two different next actions, and to never infer eligibility from the absence
of transition evidence.
