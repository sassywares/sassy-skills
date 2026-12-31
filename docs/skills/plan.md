# Plan: decide what to build before starting

## When to use it

Use **Plan** (`starcrew-plan`) when a change needs decisions about scope, behavior, phases, or proof. Use [Goal](goal.md) if the work is better split across separate deliveries, each useful on its own.

## What you get

A `plan.md` that records the intent, agreed decisions, constraints, implementation phases and checks. It distinguishes confirmed choices from assumptions or explicit deferrals, so the next session can start from the same decisions.

## Try it

> Use starcrew-plan to scope team invitations. Help me decide when a seat becomes billable and how we'll prove that retrying acceptance doesn't bill twice. Stop after planning.

## What happens

Plan reads relevant project files and existing guidance before asking questions. It recommends an answer one decision at a time and writes the draft as you go. Confirm the read-back to make it active. Then explicitly choose to keep the plan or start Work. No answer means no implementation, even if the plan is already active. For a goal slice, Goal makes the handoff instead.

After confirmation, feedback goes into separate revisions. Plan can record unconfirmed feedback, but doesn't apply it without confirmation. If you're only adding the first reference to an already saved sketch on an active plan, a separate attachment step can record the link without changing requirements.

## What changes and when it asks

New drafts are written in a private project store, outside the checkout. Updates to existing plans and their revision records can change documents in the checkout. Legacy flat plans may require a format-migration commit on a write path. New planning itself doesn't commit, push, or edit product code; Work lands the plan after resolving the branch and checkout and has its own approval steps. If you use a tracker ticket, the ticket workflow may contact the tracker; creating a ticket needs separate approval.

## If it goes wrong

- **Interrupted interview:** Give Plan the draft path and resume at the first unsettled section. A draft cannot be executed.
- **Plan path moved:** Once Work lands the plan, use the path in the chosen checkout, not the old private path. Submit changes as revisions rather than rewriting settled decisions.

## Related workflows and skills

- [Plan and deliver a feature](../workflows/plan-and-deliver.md)
- [Coordinate multiple deliveries with Goal](goal.md)
- [Pick up interrupted work](../workflows/resume-work.md)
