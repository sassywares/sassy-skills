---
suite: sassy-skills
artifact: reference
generated_by: sassy-goal@0.18.0
---

# Mode: write — grill and write the goal

**Documents only.** This mode writes or revises `goal.md`. It never writes a slice plan, cuts a branch, edits code, or commits.

**Read the anchor first.** Before the first question, read the `sassy-setup` skill's `references/anchors.md` and the project's strategy at the resolved `artifacts.strategy`. It changes the questions this pass asks and nothing else: a missing file is a presence note, a `draft` is reported as unsettled and never enforced, and a quoted conflict is a question with the three outs, never a veto on the goal.

## New goal (the argument is an idea)

1. **Frame, then create the file.** Restate the goal in one or two sentences — the outcome and why it needs more than one plan. Ask the user to confirm or correct it, and what they are already thinking. On the confirmed frame, pick `<type>` and `<slug>` per `references/goal-format.md` and create staged `<type>-<slug>/goal.md` per `plan-staging.md`: frontmatter with `status: draft`, `created` and `updated` today, and every section heading from the template, empty — each slice row `Pending`, Carry-forward's one-line note in place. Create it before the first branch question. The file is the ledger; a ledger that lives only in the conversation is what a compaction erases, and this is the mode where that costs the most.
2. **Ground once, broadly.** Use `sassy-scout` on every domain the goal touches, in one run. Its brief feeds Landscape — what changes per domain, where (with `file:line` citations), and the blast radius — and seeds Risks and Coexistence. Do not re-scout per slice here; each slice's grill grounds its own detail.
3. **Grill, bounded to the goal.** Read the `sassy-plan` skill's `references/interview.md` and follow it — the ledger, one question per turn with your recommendation, pushback, the read-back — but walk only goal-level branches:
   - the domains in scope, and the non-goals
   - slice boundaries and their order (Depends)
   - coexistence: how the app runs mid-goal, old and new side by side, which flags
   - the goal's Done when, including repo-wide checks (e.g. "no HTTP client imports left")
   - decisions that bind more than one slice

   Anything a single slice can settle alone — UI states, a table's columns, a helper's shape — goes to Deferred as *to S<n>'s grill*, with the user's agreement. Run the coverage sweep only against these goal-level rows; the rest are N/A until their slice starts.

   **Append as you settle.** After each branch closes, write it into its section in the same turn the user confirms it: a decision to Decisions with its provenance, a non-goal to Constraints, a slice to both Slice tracking and Slices, a deferral to Deferred, an assumption to Assumptions. Never batch them for the end, and never restate a section that is already written — you are growing the file, not regenerating it.
4. **Push back on incomplete slices.** Every slice must ship a working outcome on its own. A "schema first, API next, UI last" cut is the half-built layer this skill exists to prevent: challenge it with the evidence and offer a vertical re-cut (e.g. "one screen end to end on the new store"). Concede only to an argument or the user's explicit call, and record that call as `user-directed`.
5. **Read back from the file.** Show the whole ledger — decisions, constraints, the slice list with Ships / Depends, deferred items, assumptions — with an empty Open bucket, and take it from `goal.md` rather than from memory. That is what writing as you go buys: the text the user confirms is already the text the file holds. A correction reopens that branch, and it replaces that line in the same edit, never alongside it.
6. **Settle — and only then flip.** Check the file against the confirmed read-back before touching its status: every decision present with its provenance, no Open item anywhere, a line for every coverage-sweep area that applies, every slice carrying Ships and Depends. Then set `status: active` and `updated` to today in the same edit. That flip is the only thing that makes the goal sliceable, so it comes after the check, never before it — and never mid-grill to unlock a slice.

## Existing goal (the argument is a goal folder or `goal.md`)

1. Read `goal.md`, and let its status decide the run. `draft` → an earlier run stopped mid-grill: resume at its first empty section, and re-ask nothing it already settled. `active` → an ordinary revision, and it stays `active`. `done` → say so and stop, unless the user asks to reopen it, in which case the first edit sets `status: active`.
2. Ask what changed, then grill **only the delta** with the same protocol: re-cut, add, drop, or reorder slices, or change a goal-level decision, Done-when item, or constraint. Everything else already in `goal.md` is settled ground.
3. Keep history intact. `Done` slices, their plans, and every Carry-forward entry stay exactly as written. A `Planned` or `Shipped` slice is in flight: changing it is a contradiction to raise with the user, never a silent edit. New slices take the next free ID, so existing plan filenames never move.
4. Apply the same pushback on incomplete slices, read back the delta from the file, then update `goal.md` in place — appending and replacing single lines, never rewriting the file.

## End

Report the absolute path of `goal.md`, the slice table, and the next command in the harness's syntax:

```text
Goal written to <absolute path>. Start the first slice:
/sassy-goal <goal path> mode:next
```

Stop there. Do not plan the first slice in this run.
