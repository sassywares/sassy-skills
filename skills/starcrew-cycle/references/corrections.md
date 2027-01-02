---
suite: sassy-skills
artifact: reference
generated_by: starcrew-cycle@1.0.0
---

# Focused corrections

Read this only when the cycle input is corrections to already-reviewed work — failing QA rows, picked review/validation/simplifier findings, PR threads, goal gaps, or accepted plan/goal revisions that reach code. Initial implementation keeps the tiered pass in `SKILL.md`, unchanged. Corrections never use the full three-agent initial pass unless this reference escalates them to a normal cycle.

## Classify each correction before dispatching

Every correction gets its own classification and reported outcome, even when several share a worker dispatch.

- **Bounded correction** — an identifiable issue in already-reviewed work with no new design and no material expansion of agreed scope. A prose reword in a `logic` phase is still a bounded prose correction; an item reaching a core-code path is still bounded when it fixes that issue. Classify the **actual correction**, not the original phase tier or the turn that asked for it.
- **Not bounded** — when boundedness cannot be established, do not guess. Run that correction through the normal cycle (the initial tiered path in `SKILL.md`, with its tier detected from the correction's own files, never inherited from the phase). It is a new unit of work, not a fast-path correction.
- **Expansion stop** — if the correction would change an agreed decision, introduce a new design, or add meaningful cost or material scope, stop before editing or dispatching a worker. Return `needs-decision` naming the decision, scope, or cost that needs the user's approval; the caller puts the question to the user (recording a revision if it is plan feedback). Never implement expansion on the fast path, and never silently widen a bounded correction.
- **Risk** — classify each bounded correction as `ordinary`, `high`, or `uncertain`:
  - **high** — it touches security, permissions, privacy, data loss, or irreversible operations (including migrations, destructive commands, credential or authorization logic).
  - **uncertain** — risk cannot be established with confidence. Treat uncertain as high-risk: it gets a focused independent reviewer.
  - **ordinary** — clearly bounded low-risk fixes with no such surface.

A bounded correction needs no permission to use the fast path: choose the path, proceed, and report the chosen path and its reason at the next gate.

## Safe batching

Batch approved bounded fixes when they are safely compatible, so one worker dispatch carries all of them while every correction keeps its own record and result.

- **Revision units come from the scheduler.** `starcrew-work`'s revision scheduler (`references/revision-outcomes.md` in that skill) is the sole tiny-batch grouping owner and decides revision grouping before dispatch. A revision worker brief defaults to one coherent confirmed code-reaching revision; only an explicitly scheduled tiny batch of 2–3 eligible ordinary low-risk same-area revisions with no order, dependencies, or conflicting edits may share it. No revision worker brief — implementing or fix — may carry more than three revisions; this caps revisions only, so one coherent revision with four or more items remains one unit with all its items together. A fix brief addresses only its own unit's findings, never another revision unit. Never bundle an unbounded, high-risk, or uncertain-risk revision with another revision. Revisions arriving in a direct, unscheduled call stay singleton units — dispatch one per worker and refuse to widen them into a tiny batch yourself. Non-revision findings and QA corrections keep the batching rules here unchanged, including compatible same-risk high-risk or uncertain batches; the scheduler's revision-only limits do not apply to them.
- **Approved only.** Batch only accepted corrections — confirmed revisions (`confirmed: true`, or a legacy `open` without the key) that are not blocked, dropped, or waiting on an unresolved prerequisite, or findings the caller/user chose. Never batch unconfirmed, blocked, or dropped work.
- **Compatible means independent and non-conflicting.** Group corrections when their prerequisites are already resolved, they have no dependency or ordering between them, they do not require overlapping or competing edits, and they share the same escalation class (all ordinary, or a compatible high-risk batch). A dependent correction waits until its prerequisite is applied and then runs in its order; never reorder dependencies to make a batch.
- **Respect differing risks.** Never mix ordinary low-risk corrections with high-risk or uncertain-risk ones in one dispatch. High-risk and uncertain corrections get focused independent review; compatible ones may share a worker and a focused reviewer only when their risk surface is the same and the reviewer reports per correction. Otherwise dispatch them separately.
- **Preserve separate outcomes.** The worker receives every item labeled with its finding or revision ID and reports each `fixed`, `applied`, `not fixed`, or `skipped` with a reason. One batch result never collapses two revisions into one outcome, and one correction's failure or expansion never seals, drops, or hides another. If a worker discovers an item needs expansion, stop that item and report `needs-decision` for it; keep its unapproved expansion out of the tree and report any other item separately.
- **Scoped while siblings edit.** Each worker, reviewer, and fix brief receives only its own unit's paths, hunks, and diff even while unrelated units have edited other scopes. A reviewer or fix pass reviews and fixes its unit's scoped bits independently; it never absorbs sibling work or lets another unit's dirty edits block that scoped review or fix, and it is never the same worker that implemented the unit.

## Dispatch and review

The path is determined by the classification, with no permission gate for a bounded correction:

1. **Ordinary bounded batch — one worker dispatch.** Dispatch one `worker` with every compatible ordinary bounded correction, their scope hints, and the worker brief constraints from `SKILL.md`. Do not dispatch the simplifier, validator, or reviewer on this path. The worker applies the fixes and reports each item, files changed, and runtime behavior.

2. **High-risk or uncertain bounded correction — worker then focused independent reviewer.** Dispatch the worker for the correction (or a compatible same-risk batch), then dispatch the `reviewer` as a **focused independent reviewer** — a separate agent from the implementing worker, never the worker reviewing itself. Brief it only on the correction's issue, its diff/scope, and the applicable risk lenses (security, permissions, privacy, data loss, irreversible operations, and the correctness of the fix), not a full-codebase audit, a simplification pass, or a validator conformance pass. This is not the three-agent `logic` pass: no simplifier, and no validator. A batch may share one focused reviewer when compatible, with findings reported per correction.

3. **Focused reviewer findings — at most one worker pass, no recursive loop.** If the focused reviewer raises criticals or warnings, dispatch at most one `worker` pass to address them, with the findings labeled per correction. The worker reports each finding fixed or open with a reason. Never dispatch the reviewer again to verify that pass, never add the simplifier or validator, and never start another review cycle over it. Report unresolved findings as open to the caller; the loop stops there even if something remains.

4. **Escalation and reporting.** If boundedness turns out not established, escalate that correction to the normal cycle path and say so. If the worker discovers a high-risk or uncertain-risk surface during an ordinary correction, escalate it to the focused independent reviewer before reporting it done — the worker already dispatched is the first worker on that path, so the ceiling is 3 total including it, not 1 plus 3. If the worker discovers expansion that changes an agreed decision or meaningful cost, stop and return `needs-decision` — do not implement the expansion. Report the chosen path, the reason, any escalation, and every correction's outcome at the next gate; never ask permission to use the fast path for a bounded correction.

## Failed QA addressed by a correction

Re-proving a failed QA row is the caller's step, not another review cycle. When a correction addresses a failed QA check:

- After the correction lands, the caller re-runs **only the addressed failed QA check** — the named recipe section/Prove-it step for an `Auto` row, or asks the user to recheck that specific `Manual` row — to establish whether it now passes.
- Do not re-run the whole QA suite and do not dispatch another review cycle or quality agent to prove a QA fix. A row that still fails after the correction follows the caller's failure rule (for `starcrew-work`, a row failing twice is `Blocked`).
- The cycle never marks a QA row `Done`; it lists the addressed failed rows under `QA to re-prove` so the caller knows exactly what to check.

## Dispatch budget

These are agent-dispatch ceilings for the representative paths. They are counts only — no time or cost target. Parallel dispatch applies only when the harness documents it; otherwise run the same dispatches sequentially without changing the counts or claiming parallel execution. Batched corrections share the worker dispatch while keeping per-correction results. These ceilings are unchanged for revision units too: the scheduler's hard cap of 3 revisions per brief is a revision-count cap, not an item cap or extra dispatch, and a focused-review fix brief stays inside its unit and never pulls in another revision unit.

| Path | Agents dispatched | Max dispatches |
|---|---|---|
| Initial `logic` with intent (unchanged) | worker, then simplifier + reviewer + validator (together when the harness documents it, otherwise sequentially), then at most one fix worker | 5 |
| Initial `logic` without intent (unchanged) | worker, then simplifier + reviewer (together when the harness documents it, otherwise sequentially; validator skipped), then at most one fix worker | 4 |
| Initial `surface` (unchanged) | worker, then reviewer, then at most one fix worker | 3 |
| Initial `none` (unchanged) | worker only | 1 |
| Ordinary bounded correction(s) | one worker for a compatible batch; no reviewer, simplifier, or validator | 1 per batch |
| High-risk or uncertain bounded correction | worker, one focused independent reviewer, at most one worker pass after findings; no simplifier or validator | 3 per correction or compatible same-risk batch |
| Ordinary correction escalated to focused review after its worker finds high or uncertain risk | the initial worker already dispatched, then one focused independent reviewer, then at most one worker pass after findings; no simplifier or validator | 3 total including the initial worker |
| Expansion changing an agreed decision or meaningful cost | no implementation or review dispatch; stop and ask (`needs-decision`) | 0 |
| Not bounded (boundedness cannot be established) | normal cycle path at the tier detected from its files | same as that tier's initial ceiling |
| Failed QA addressed by correction | correction's own path above, then caller re-proves only that failed check | no extra quality-agent dispatch |

## Structured result

Use the result fields in `SKILL.md`, filling `Corrections` with one entry per finding, QA row, or revision:

```text
Corrections:
- R02: bounded; risk ordinary; outcome fixed; reason: ...
- R03: bounded; risk high; outcome fixed then reviewer finding fixed; reason: security path ...
- R04: expansion; outcome needs-decision; reason: changes the agreed scope ...
```

`Dispatches` counts the actual worker, reviewer, simplifier, and validator dispatches. `Path` is `focused-correction` for the fast path, `normal-cycle` when a correction was escalated for uncertain boundedness, and `initial` for the tiered path. `QA to re-prove` lists only failed QA rows this cycle addressed, or `none`. For scheduled revisions, report each revision and item outcome separately and include each revision's reserved write scope and any `needs-decision` or held outcome; the cycle never applies, commits, seals, or edits plan/revision files, which stays with the caller's apply-then-seal checkpoint.
