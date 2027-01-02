---
suite: sassy-skills
artifact: reference
generated_by: starcrew-strategy@1.0.0
---

# Mode: check — a read-only fit verdict

Read the shared sections in `SKILL.md` and `references/strategy-format.md` first.
This file is the judgement only: **check writes nothing** — no edit to the
strategy, no edit to the plan, goal, proposal, or diff it was handed, no commit.
A check that fixes "one stale line while it is there" has become a `write` run
nobody approved.

## 1. Resolve and read

1. The strategy file from `artifacts.strategy`, or one the user named. No file →
   the verdict is **no strategy on file**: report the configured path and the
   command that writes one, and stop. That is a valid answer, not an error, and
   never a reason to invent a strategy from the repo.
2. Read `status` before the body. `draft` (or a missing/unknown value) → the
   verdict is **unsettled**: report the path and that the document is not
   enforced, then stop. Do not quote a draft as binding and do not weigh the work
   against it — a draft is context, and enforcing it is how a half-written
   document starts blocking real work.
3. Read the work: the plan, the goal, the proposal, or the diff. For a diff, read
   what it changes, not its size. For a plan, its intent and its phases.

## 2. What can conflict

Only **Boundaries**, **Positioning**, and **Tracks** can conflict. What counts as a conflict is the `starcrew-setup` skill's `references/anchors.md`.

## 3. The verdict, then the outs

The output is the quoted line and the question, never a ruling:

```md
**Fit — fits | conflicts | unsettled**

- Strategy: "<verbatim line>" (Boundaries)
- The work: <one line — the request or diff hunk that meets it>
- Outs:
  1. Change the work — <what would no longer meet the line>
  2. Make it a track — a strategy revision that admits this direction
  3. Override — recorded in the plan with provenance, and the run continues
```

- Quote the line **verbatim**, with the section it came from. A paraphrase is a
  finding the user cannot check.
- Name the work concretely: the phase, the request, the file and hunk.
- Offer all three outs. Order them as above; never mark one as recommended
  unless the user asks which you would pick.
- **Never a veto, and never a silent pass.** The run continues either way: the
  obligation is to ask, the answer is the user's. Nothing about the strategy
  makes a run stop or fail.

Then the shared rules take over: taking *change the work* is the caller's edit,
*make it a track* is a `write` run's section revision, and *override* is recorded
in the plan per the `starcrew-setup` skill's `references/anchors.md` — check records
nothing itself.

## 4. A second override on the same boundary

When the work's plan already records an override of **this same line**, the
verdict is not another argument. State that it is the second one, and make
**exactly one** offer to revise the strategy:

> This is the second override of "<line>". The strategy may be the thing that is
> stale — want to revise Boundaries? **1** Revise · **2** Leave unchanged.

The offer, and what a declined one means, follow the "A second override on the
same boundary" rule in the `starcrew-setup` skill's `references/anchors.md`.

## 5. Report shape

Report the verdict block, and under it:

- **fits** — the nearest line the work does honour, in one clause, so the user can
  see what was checked.
- **conflicts** — the line, the three outs, and the one-sentence offer if it is a
  repeat.
- **unsettled** — the path, `status`, and the command that finishes the write.
- **no strategy on file** — the configured path and the write command.

End by naming what you did **not** check: a section you read but could not judge,
a diff whose intent is unclear, a proposal with no line to test against. Then
stop. Nothing is written, and no verdict is a veto.
