---
suite: sassy-skills
artifact: reference
generated_by: sassy-plan@0.18.0
---

# Revision format

Read this before opening, sealing, or reading a revision. `plan.md` is the current truth; `revisions/` is what it used to say and why it changed.

## When a revision exists

Every turn of feedback **after the confirmed read-back** opens exactly one revision — one file per turn, however many items that turn contains. A grill that has not been read back yet is not a revision: it is the draft still being written, and it appends to `plan.md` directly.

## The file

`revisions/R<nn>-<slug>.md`, beside `plan.md`.

- **`nn`** is two digits, contiguous from `01`, in creation order. Numbers are never reused, never renumbered, and never reordered, even after a withdrawal.
- **`slug`** is lowercase ASCII kebab, 2–3 words, naming what the turn changed: `surface-redesign`, `drop-forgot-password`.

```markdown
---
artifact: revision
r: 3
date: 2026-02-14
generated_by: sassy-plan@0.16.0
status: open
supersedes: []
phases: [P2]
commit: null
---

# R03 — the invite modal should show the workspace name

## Asked

> Verbatim, as the user said it. A paraphrase loses the branch the plan is
> supposed to be able to reopen, and it is the one thing a later reader
> cannot reconstruct.

## Items

- **R03.1 — amend · P2.** The modal shows the workspace name above the email field.
  - Superseded: none — this appends to P2's Done-when.
- **R03.2 — gap · P1.** The plan said invitations expire in 7 days; the code ships 14.
  - Recorded as a gap, not silently corrected: the plan was wrong and the correction is history.

## Recorded

- P2's Done-when gains "the modal names the workspace".
- P1's Decisions gains a line naming 14 days as the shipped value, quoting the old 7.
```

## The three classes

Every item names exactly one, and the class decides what it may touch:

| Class | Means | May do |
|---|---|---|
| `amend` | The outcome was right; the detail was not | Append to a phase's `Done when`, or add a line that quotes what it supersedes |
| `gap` | The plan and the code disagree | Record what the plan said and what the code does, on the owning phase; never silently rewrite the plan to match the code |
| `scope` | The work changed shape | Append a phase, or mark one `Withdrawn — R<nn>`; never delete a phase |

A phase marked withdrawn keeps its heading and gains `**Status:** Withdrawn — R<nn>` with the reason. Its work is not run, its history is not erased, and a later revision may reinstate it as a new phase with a note pointing back.

## What a revision costs

A revision is not a phase, and it does not repeat one. What it costs is decided by its items, not by the turn that asked for it:

- **Plan-only** — every item appends to a `Done when`, records a decision, or withdraws a phase, so applying it changes `plan.md` and this file and nothing else. No implementation runs and no quality agent reviews it: the revision is applied by the commit that lands those edits and sealed once that commit exists.
- **Anything else** — the items reach code, so the executor runs them at the tier its own files earn. An amendment touching only prose is a `surface` change and gets the reviewer alone; the moment an item touches a core-code path the tier is `logic`. A phase's declared tier does not descend to an amendment to it, so a sentence reworded inside a `logic` phase is still prose.

The class does not decide this. A `gap` can be either: recording that the code ships 14 days while the plan says 7 is plan-only bookkeeping, and changing the code to match the plan is work.

## Sealing

A revision is `open` while the work it asks for is not done, and sealed (`applied` or `dropped`) in **exactly one edit** that does all of:

1. sets `status`,
2. fills `commit` with the commit that applied it (`null` while open),
3. writes or finalises `## Recorded`,
4. replaces the `plan.md` line it changes — with the superseded text quoted here, never silently,
5. sets `plan.md`'s `updated` to today,
6. replaces that revision's row in `plan.md`'s `## Revisions` index.

**A sealed revision is never reopened and never edited.** A change to something a sealed revision decided is a new revision with `supersedes: [R03.2]` naming the item it replaces. That is the whole point of the log: the superseded item stays readable, in the file that recorded it, with the commit that applied it.

**`dropped`** is for an item the user withdrew before it was applied. It carries the reason and nothing else.

## Reading a plan's history

Read `plan.md` for what is true now. Read the index for the sequence. Open the revisions named on the line you are wondering about — not the whole folder: a line carries its revision number only when a revision is what put it there, so the absence of one means the line is original.

An executor never needs the whole log to run a phase. It needs the phase, and it needs the revision named on any line it is about to change.
