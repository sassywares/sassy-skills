---
suite: sassy-skills
artifact: reference
generated_by: starcrew-setup@1.0.0
---

# Strategy anchor

The project's strategy is the one document that says what the product is for,
who it is for, and what it refuses. It is read where **direction** is decided —
`starcrew-plan`, `starcrew-goal`, `starcrew-docs mode:review`, and `starcrew-setup
mode:check` — and never by an executor: `starcrew-work`, `starcrew-review`,
`starcrew-ship`, `starcrew-debug`, `starcrew-commit`, `starcrew-commit-push-pr`,
`starcrew-babysit`, `starcrew-worktree`, and `starcrew-handoff` do not load it, because by
the time work is running the direction is settled and re-litigating it mid-run is
how a boundary becomes a veto.

It is written and revised only by `starcrew-strategy`. A reader quotes it, asks
about it, and reports on it; it never edits it.

## Where it lives

`artifacts.strategy`, resolved per [`config.md`](config.md) — default
`docs/strategy.md`. **Never a literal path.** A project that moved the file is
still correct, and a reader that opens `docs/strategy.md` without asking the
config is reading a file that may no longer be the anchor.

The format — six sections, their locked order, `status: draft|active` — is the
`starcrew-strategy` skill's `references/strategy-format.md`. A reader needs its
section names, not its rules: **Purpose, Positioning, Users, Boundaries, Key
metrics, Tracks**, and of those only Boundaries, Positioning, and Tracks can
conflict.

**A missing file is not a failure.** Report it as a presence note with the command
that writes one (`starcrew-strategy`), and carry on. A project that has not written
a strategy has not broken anything, and no check, plan, or goal turns red for
being unwired.

## What counts as a conflict

Only a **quoted line** in one of these three:

| Section | Conflicts when |
|---|---|
| Boundaries | the work is one of the changes the document says to resist, or meets the `_Resist a change when:_` line |
| Positioning | the work would make the product the thing the positioning says it is not |
| Tracks | the work contradicts a direction the project says it is deliberately pursuing |

Purpose and Users never conflict on their own: they are why the product exists and
who for, so they change the question rather than forbidding an answer. Reading
them as boundaries turns a direction into a cage, and a strategy that forbids
everything is one nobody revises.

If you cannot quote the strategy line, there is no conflict. "This feels
off-strategy" is not a finding, a stale impression is not a finding, and a
boundary the plan already overrode once is not a conflict again unless the
strategy has changed since.

## The three outs

A conflict is a **question, never a veto**: the run continues, and the user
answers. Present all three every time, in this order.

1. **Change the work** — the request, phase, or slice is reshaped or dropped so it
   no longer meets the line. The caller's edit; the run's own work continues in
   the same run.
2. **Make it a track** — the strategy is the thing that is out of date, and the
   direction is admitted as a revision. Only `starcrew-strategy` writes it, through
   its section contract, in its own run: cite `starcrew-strategy`, never draft the
   section yourself.
3. **Override** — the user decides the work proceeds against the line, and the
   decision is recorded. See below.

Never pick one for the user, never mark one as the answer unless asked, and never
soften the question into a note that carries no decision: a boundary the run
mentions and then steps over silently is worse than one it never read.

## Override and its record

An override is the user's decision, recorded **in the artifact the work lives in**
— the plan's Decisions or Constraints (or `goal.md`'s cross-slice decisions, or
the brief's settled decisions) — with provenance, so a later reader can tell it
apart from a decision that was made freely:

- the strategy line, quoted;
- the section it came from;
- the date;
- the user's reason, or `no reason given`.

Nothing is written to the strategy file. An override never edits the anchor; it
records that this run knowingly went around it. An agent never overrides on its
own, and never records one as if the user had agreed when they only declined to
choose.

**A second override on the same boundary earns exactly one offer to revise.** When
the same line has been overridden before — in this plan, or in a plan since the
strategy's `updated` — say that it is the second one and offer, once, to revise
that section through `starcrew-strategy`. A declined offer is final: further
overrides are recorded and reported without comment. The repetition is evidence
the document may be stale, not evidence the work is wrong, and the only way to
settle that is the user's answer.

## `draft` is not settled

`status: draft` — or a missing or unrecognized value, which reads as `draft` —
means the document is still being written. Readers:

- report it as **unsettled**, naming the path and the command that finishes it;
- treat its content as context, never as a rule: no conflict is raised from a
  draft, no non-goal is pre-filled from it, no override is offered against it;
- never enforce it, and never block on it — a draft that stops a plan is a draft
  that will not get finished.

Only the confirmed read-back at the end of a `write` run flips it to `active`,
and only then does it start changing the questions a run asks.

## Who reads it, and what each reports

| Reader | Reads it | Reports |
|---|---|---|
| `starcrew-plan` | before the grill, and again at its non-goals sweep | a quoted conflict with the three outs; Boundaries pre-fills the non-goals row |
| `starcrew-goal` | `mode:write` at the start, and one question at `mode:close` ("did this change what the product is for? **1** Yes · **2** No.") | the revision offer for a yes — close's question is yes/no, not a conflict |
| `starcrew-docs mode:review` | whether the strategy is stale against the change | a report-only row, naming `starcrew-strategy`: a `draft`, an `updated` far behind the work, or a Track with no commits behind it |
| `starcrew-setup mode:check` | presence, and the frontmatter `status` when the file exists | an action for `draft` or no `status`, a note for an absent file; never drift, never a failure |

Every reader here is read-only toward the strategy. The document moves only when
the user runs `starcrew-strategy`, which is the one thing that keeps the anchor worth
quoting.
