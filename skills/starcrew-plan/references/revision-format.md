---
suite: sassy-skills
artifact: reference
generated_by: starcrew-plan@1.0.0
---

# Revision format

Read this before opening, interviewing, sealing, or reading a revision. `plan.md` (or `goal.md`) is the current truth; `revisions/` is what it used to say and why it changed.

## When a revision exists

Every turn of feedback **after** the confirmed read-back opens one or more revisions, one file per **coherent, independently decidable change**. Split a multi-change message into its separate decisions; keep related details of one decision together in one file. A single-change turn still opens one file.

- **Preserve the words.** Each file's `## Asked` quotes the exact words that ask for its change, verbatim — never a paraphrase. When one message opened several revisions, each also carries the full original message verbatim under `## Shared context`, so shared context travels with every independent record. A single-change revision may omit `## Shared context` when `## Asked` already holds the whole message.
- **Ask about grouping only when genuinely ambiguous.** If it is unclear whether two changes are one decision or two, show the proposed split and ask only about grouping. When the split is clear, open the separate records and proceed without asking permission.
- **Record before asking.** Open each newly recorded revision immediately, with `status: open`, `confirmed: false`, and `commit: null`, before interviewing or modifying the plan or goal. Original feedback is never held only in the conversation.
- **Legacy is still valid.** A revision written before splitting existed — one file per turn, without `## Shared context`, `## Interview`, `confirmed`, `depends_on`, or `blocked` — remains readable as a single-change revision. An absent `confirmed` on a legacy `open` revision reads as confirmed, because the old flow accepted feedback directly into the document. Never rewrite or migrate an old revision.

A grill that has not been read back yet is not a revision: it is the draft still being written, and it appends to the document directly.

## The file

`revisions/R<nn>-<slug>.md`, beside `plan.md` or `goal.md`.

- **`nn`** is two digits, contiguous from `01`, in creation order across the whole turn and its split revisions. Numbers are never reused, never renumbered, and never reordered, even after a withdrawal or drop.
- **`slug`** is lowercase ASCII kebab, 2–3 words, naming what the revision changed: `surface-redesign`, `drop-forgot-password`.

```markdown
---
artifact: revision
r: 3
date: 2026-02-14
generated_by: sassy-plan@0.16.0
status: open
confirmed: false
supersedes: []
depends_on: []
phases: [P2]
commit: null
---

# R03 — the invite modal should show the workspace name

## Asked

> Verbatim excerpt, exactly as the user asked for this change. A paraphrase
> loses the branch the plan is supposed to be able to reopen.

## Shared context

> The full original message, verbatim, when one message opened several
> revisions. Omit when `## Asked` already holds the whole message.

## Items

- **R03.1 — amend · P2.** The modal shows the workspace name above the email field.
  - Superseded: none — this appends to P2's Done-when.

## Interview

Only for a consequential revision. The change and its likely costs or
consequences, the recommendation, the unresolved choices, and every answer as
it arrives. Confirmation to amend is recorded here before the document changes;
a decline is recorded with its reason. A straightforward correction takes the
short path and leaves this section absent.

- **R03-Q1 — <unresolved choice>.** ... Recommendation: ... Costs: ...
  - Answer: ... (recorded; never re-asked on resume)

## Blocked

Only for a blocked revision: which declined revision blocks it and the
rescope-or-reconsider question. Sealed revisions leave this section absent.

## Recorded

Filled only when the revision is sealed. For `applied`: what changed in the
document and in the commit. For `dropped`: the reason and nothing else.
```

The legacy header keys are unchanged and remain compatible: `artifact`, `r`, `date`, `generated_by`, `status`, `supersedes`, `phases`, `commit`. `confirmed` and `depends_on` are written explicitly by new files: `confirmed: false` on opening and `confirmed: true` only when the revision is cleared for application, and `depends_on: []` when independent. Absent `confirmed` on a legacy `open` revision means confirmed; absent `depends_on` means no dependency (all legacy files).

## The three classes

Every item names exactly one, and the class decides what it may touch:

| Class | Means | May do |
|---|---|---|
| `amend` | The outcome was right; the detail was not | Append to a phase's `Done when`, or add a line that quotes what it supersedes; the named sketch-reference allowance below may advance a `## Sketches` link or amend approved requirements in text, quoting the old link/requirements |
| `gap` | The plan and the code disagree | Record what the plan said and what the code does, on the owning phase; never silently rewrite the plan to match the code |
| `scope` | The work changed shape | Append a phase, or mark one `Withdrawn — R<nn>`; never delete a phase |

In the applying edit, mark the phase's tracking row `Withdrawn — R<nn>` and keep its heading with a matching `**Status:**` and the reason. The plan format owns the verification rule; the heading note alone does not withdraw a phase. Keep its work and QA readable without running or passing them. A later revision may reinstate the work as a new phase with a note pointing back.

### Sketch references and approved requirements

A plan's `## Sketches` section is a reference-only visual aid (see `references/plan-format.md`). The only post-read-back edit outside a revision is `starcrew-plan mode:attach-sketch`'s first reference-only sketch link on an `active` plan: it appends the optional section and nothing else, as narrowly scoped in `references/plan-format.md`. Every other turn of feedback or edit is a revision — including any later link switch or annotation and any change to approved requirements — never a silent edit or reuse of that first-attachment entry. After the first reference-only attachment on an active plan, a revision is required to switch an approved board link or to change approved requirements in the plan text; the narrow first-attachment allowance bypasses no feedback, decision, scope, or requirement change.

- **Quote what changed.** An `amend` item advancing a board link quotes the old link and names the new relative `sketches/<file>.html`; an item changing approved requirements quotes the old requirements verbatim. The revision records the superseded text under `## Recorded`, and the original board stays immutable and readable at its original path — a revised board is a new file, never an overwrite.
- **Target.** A revision that changes only the visual reference names `plan` as its `phases` target (and `R<nn>.<m> — amend · plan`). One that changes a phase's approved requirements names that phase as usual.
- **Plan-only link history never triggers implementation.** A revision whose only items advance/annotate a `## Sketches` link and change no approved requirements is plan-only: applying it edits `plan.md` and this revision file only — no implementation cycle, no QA dispatch, no app changes. It still uses the normal revision lifecycle and quoting, so the approved link's history stays readable without becoming work. A revision that changes approved requirements is classified by its actual change as usual and is not automatically plan-only.

## Targeted interview and the short path

Before applying an item, classify the revision by its actual change, not by the phase's tier:

- **Straightforward correction** — a bounded fix that does not change an agreed decision, design, scope, or meaningful cost, does not add a dependency, and does not touch a `Done` phase. It takes the **short path**: the user already directed it, so record it — including `confirmed: true` — and apply it without another confirmation or a targeted interview. Do not invent friction for a correction.
- **Consequential amendment** — it changes an agreed decision, design, scope, or meaningful cost, adds a dependency, or changes a phase already `Done`. **Interview and confirm before applying**: present the change, its likely costs or consequences, and your recommendation; ask only the unresolved choices, never re-grill settled branches. Record the exchange in that revision's `## Interview`. Do not edit `plan.md` or `goal.md`, and do not implement, until the user confirms the amendment. On confirmation, set `confirmed: true` and record the confirmation in `## Interview` in the same edit, before the document changes. A declined amendment is `dropped` with the user's reason and leaves the document untouched.

**Confirmation is durable and single-writer.** `starcrew-plan` or `starcrew-goal` `mode:revise` is the only writer of `confirmed`; `starcrew-work`, `starcrew-goal mode:next`, and `mode:revise` read it. Never set `confirmed: true` from an inference, an unanswered interview, or a legacy file's absence of the key — write the key on every new revision.

**Answers stay with the revision.** A revision is its own interview record: an interrupted `open` interview resumes from its `## Interview`, continuing at the first unanswered choice and never re-asking what was already answered. When every choice has an answer but confirmation is not recorded, ask for confirmation next. An `open` revision with `confirmed: true` is already accepted and is not re-interviewed. Split revisions keep separate interviews, so confirming or dropping one never decides a sibling.

## Dependencies and independent outcomes

Each revision has its own lifecycle and outcome: one may be confirmed and applied while a sibling is still open, blocked, or dropped. Dropping one revision never drops or edits another, and plan and goal revisions live in their own artifact's `revisions/` with independent lifecycles — a goal revision never writes a slice plan's log, and a plan revision never writes a goal's log.

- **`depends_on`** is an optional list of revisions or items this one needs, e.g. `depends_on: [R02]` or `depends_on: [R02.1]`. Every name must exist in the same artifact's revision log. Absent means independent. A dependency is satisfied only by an actually applied prerequisite — its `applied` seal, applying commit, and (for an item ID) that item's applied outcome exist — never merely by acceptance, file presence, or a worker result. The applying commit and seal are what release a dependent to run.
- **A declined prerequisite blocks its dependent.** If a confirmed revision (or a legacy `open` revision with no `confirmed` key) depends on a revision that was dropped, set it to `status: blocked` with `commit: null`, explain the dependency in `## Blocked`, and ask whether to rescope it or reconsider the prerequisite. Never implement it and never silently drop it. It becomes `open` again only when the user rescopes it or reconsiders the prerequisite; it is sealed `dropped` only if the user withdraws it. A blocked or unconfirmed revision never executes, and a revision whose `depends_on` names an unconfirmed, blocked, or dropped revision waits until that prerequisite is resolved.

## What a revision costs

A revision is not a phase, and it does not repeat one. What it costs is decided by its items, not by the turn that asked for it:

- **Plan-only** — every item appends to a `Done when`, records a decision, withdraws a phase, or advances/annotates a `## Sketches` reference without changing approved requirements, so applying it changes the document and this file and nothing else. No implementation runs and no quality agent reviews it: the revision is applied by the commit that lands those edits and sealed once that commit exists.
- **Anything else** — the items reach code, and the executor classifies the **actual correction**, not the phase tier. `starcrew-work` schedules code-reaching revisions through its one scheduler in `references/revision-outcomes.md`: default one coherent confirmed revision per implementing worker/unit, with an explicit exception of 2–3 tiny ordinary low-risk revisions in the same area only when eligible, compatible, dependency-free, and non-conflicting, each with its own result; a hard cap of 3 revisions on any revision worker or fix brief (revisions only — one coherent revision's four or more items stay together); never bundling an unbounded, high-risk, or uncertain-risk revision with another. `starcrew-work` is the sole tiny-batch grouping owner; a direct unscheduled revision call keeps singleton units. It builds deterministic ready waves within the existing max-8 parallel ceiling only across proven disjoint repo-relative write scopes (otherwise serial), reserves each worker's boundary, forbids worker plan/revision edits, staging, committing, and per-revision worktrees, and waits for a prerequisite's applying commit and seal. A bounded correction to already-reviewed work takes `starcrew-cycle`'s focused correction path: an ordinary bounded fix uses one worker (compatible approved bounded fixes share one worker dispatch while keeping separate records and results; non-revision findings and QA corrections keep their batching), a high-risk or uncertain-risk fix — security, permissions, privacy, data loss, irreversible operations, or risk that cannot be established — gets a focused independent reviewer, and focused-review findings get at most one worker pass with no recursive review. If boundedness cannot be established, it runs the normal tiered cycle at the tier its own files earn: prose is `surface` and gets the reviewer alone, a core-code path is `logic`. A bounded correction needs no permission to use the focused path and reports its chosen path and reason at the next gate; one that changes an agreed decision, design, scope, or meaningful cost stops for the user as an expansion instead of being implemented on the fast path. A phase's declared tier does not descend to an amendment to it, so a sentence reworded inside a `logic` phase is still prose. Goal revisions are document-only through `starcrew-goal`'s modes and slice plans, never scheduled as a worker queue.

The class does not decide this. A `gap` can be either: recording that the code ships 14 days while the plan says 7 is plan-only bookkeeping, and changing the code to match the plan is work.

## Statuses and sealing

| Status | Meaning | `commit` | Document edit |
|---|---|---|---|
| `open` | Recorded; `confirmed: false` while an interview or confirmation is pending, `confirmed: true` once accepted and awaiting implementation (or a legacy `open` with no `confirmed` key, read as confirmed) | `null` | Only a straightforward correction or a confirmed consequential amendment (`confirmed: true`) may apply its lines |
| `blocked` | Accepted but its prerequisite was dropped; needs the user's rescope-or-reconsider decision. Never executable regardless of `confirmed` | `null` | None — never applied or silently dropped |
| `applied` | Sealed after the change was implemented | The applying commit | Its items were applied with the superseded text quoted |
| `dropped` | Sealed decline or withdrawal before application | `null` | None — the reason is recorded and nothing else |

A new revision opens `confirmed: false`. `confirmed: true` separates an accepted revision awaiting implementation from one still in interview or awaiting confirmation; plan and goal documents are never modified by an unconfirmed revision. A revision is `open` while the work it asks for is not done, and sealed (`applied` or `dropped`) in **exactly one edit**. `blocked` is not sealed; it stays readable until resolved to `open` or `dropped`.

Sealing `applied` in the single seal checkpoint after the applying commit does all of:

1. sets `status: applied`,
2. fills `commit` with the commit that applied it,
3. writes or finalises `## Recorded`, quoting the superseded `plan.md`/`goal.md` text never silently (the document-body edit itself landed in the applying commit),
4. sets the document's `updated` to today,
5. replaces that revision's row in the document's `## Revisions` index.

Sealing `dropped` in one edit sets `status: dropped`, keeps `commit: null`, writes the reason under `## Recorded`, updates its index row, and makes no document-body change other than `updated` and the index.

**Applying and sealing revisions.** A file cannot carry the hash of the commit that writes it, so a revision is never sealed inside its own applying commit. Apply the verified successful revision's exact attributable content first in an applying commit (message identifying the artifact path and revision, e.g. `Revision: <plan-or-goal-path> R<nn>`, because the same `Rxx` can exist across plans and goals), then make the single seal edit against that actual applying hash and commit it as a plan/revision-only seal checkpoint. Apply only verified successful revisions in deterministic order, stage only each revision's recorded paths/hunks, and keep failures, sibling records, and unowned edits out; shared document-only metadata (the plan/goal lines changed, its own index row, `Recorded`, `updated`) cannot leak another revision's record — serialize or hold if it cannot be split. Never seal a failure, never discard user edits, and hold only the failed/dirty revision, its dependents, and overlapping or unknown scopes while independent safe work continues. A dependent waits until both the applying commit and its seal exist. Honor `git.repo`: `none` has no commit and never applies, seals, or unblocks a dependent (preserve the no-persistence stop), while `workspace` commits in each affected repo and records the root through the existing snapshot format, sealing only after the complete attributable delivery — every affected repo's applying commit plus the root snapshot — exists, with a missing snapshot script or failed commit/snapshot reported as a named blocker.
**Plan-only revisions follow the same order without a cycle.** `starcrew-plan` remains the sole authority for approved document edits; the executor commits the exact document hunks `mode:revise` already made as the applying commit, then makes the single seal edit checkpoint naming that actual hash, with no worker or `starcrew-cycle`. An accepted plan-only pending revision on resume is persisted the same way — if its approved edits are absent, route back to `mode:revise` rather than authoring them. Seal content matches the current confirmed lines.
**Resume is path- and revision-scoped.** On resume, reconcile an interrupted apply or seal by matching commits to the artifact path plus revision identity, never bare `R<nn>` alone: a clean never-started revision with no applying commit is normal, not a hold. If the unique applying commit already exists with matching content, do not reapply or redispatch it — finish the seal referencing its actual hash and current confirmed lines; if a partial seal edit exists, verify every changed byte matches that single intended seal edit and commit it; if both exist, skip. If state cannot be reconciled — ambiguous or path-mismatched commits, conflicting content, partial/mismatched seal bytes, or unowned edits/residue — fail closed and report instead of reapplying or guessing, leaving the tree untouched. Do not invent a new status or frontmatter key for this; `open`/`applied`, `commit`, `Recorded`, `updated`, and the index carry it.

**A sealed revision is never reopened and never edited.** A change to something a sealed revision decided is a new revision with `supersedes: [R03.2]` naming the item it replaces. That is the whole point of the log: the superseded item stays readable, in the file that recorded it, with the commit that applied it.

## Reading history

Read the document for what is true now. Read the index for the sequence. Open the revisions named on the line you are wondering about — not the whole folder: a line carries its revision number only when a revision is what put it there, so the absence of one means the line is original.

An executor never needs the whole log to run a phase or slice. It needs the document, the revision named on any line it is about to change, and the status and confirmation of any revision handed to it. A `dropped`, `blocked`, or unconfirmed `open` (`confirmed: false`) revision is never implemented; an unconfirmed one waits for interview or confirmation through `starcrew-plan` (or `starcrew-goal`) `mode:revise`. A confirmed independent `open` revision may be implemented even while a sibling is unconfirmed, blocked, or dropped.
