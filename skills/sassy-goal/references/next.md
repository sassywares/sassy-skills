---
suite: sassy-skills
artifact: reference
generated_by: sassy-goal@0.19.0
---

# Mode: next — plan the next slice

**One slice in flight.** This mode starts exactly one slice by planning it. It never implements, never plans a second slice, and never runs work itself.

1. **Load the goal, and gate on its status first.** Read `goal.md`. `draft` → stop here, before the hooks, before the base check, and before the grill: the goal is still being written and nothing may slice it. Say so and give `sassy-goal <goal path> mode:write` to finish it. `done` → say so and stop; feedback goes through `mode:revise`, never a new slice. Read the goal revisions: an `open` revision with `confirmed: false` awaits its interview or confirmation through `mode:revise`, and a `blocked` revision awaits the rescope-or-reconsider decision for its dropped prerequisite. Neither is applied to `goal.md` and neither is ever implemented; a confirmed `open` revision (`confirmed: true`, or a legacy `open` with no `confirmed` key) is accepted and does not block. Name any unconfirmed or blocked revision and its pending question, but do not let an unrelated sibling stop a ready slice: proceed only when the picked slice and every goal gate are independent of those pending revisions; if the slice's shape or done-when is their target, stop and resolve them first. The draft gate comes first on purpose — a half-written goal must never fire a project's `before_slice` hook or plan a slice against itself. The run may still stand on the previous slice's branch here; step 6 settles the base.
2. **Nothing in flight.** Check staged and landed work per `plan-staging.md`. If any slice is `Planned` or `Shipped`, stop and name what is due: a `Planned` slice needs `sassy-work` on its plan, a `Shipped` slice needs `mode:check`. If a grill already opened a plan for a `Pending` slice, resume only that slice.
3. **Earlier slices merged.** Every `Done` slice's PR must be merged before the next slice starts, or the new slice is built on code that may still change. Dispatch a `worker` to check each PR with `gh pr view <url> --json state` and return the states. Under `commit.branch: current`, `git.repo: workspace`, or `git.repo: none` — or when a slice has no PR link — ask the user to confirm instead. Anything unmerged → stop and say which PR must merge first.
4. **Pick the slice.** The first `Pending` slice whose Depends are all `Done`. A `slice:<ID>` token overrides the pick, but its Depends must still be `Done`; a slice that is not `Pending` is a stop. No eligible slice → if every slice is `Done`, point at `mode:close`; otherwise report what blocks each `Pending` slice and stop.
5. **Run the `before_slice` hooks.** Resolve the staged slice path without creating it. No `hooks.goal.<goal-folder>.before_slice` entry resolves for this goal's folder — its full name, `<type>-<slug>` → skip in one line. Otherwise resolve them per the `sassy-setup` skill's `references/config.md` and run each in declared order, one `worker` each, briefed with the goal path and slug, the slice ID and title, the plan path that is about to be written, the base and head branches, and the previous slice's PR URL. They run **before** the base check on purpose: a hook may switch each repo to its base, pull, rebase, and migrate, so the base step verifies what the hooks left. A missing skill or a `blocked` result stops the run here, **before** the grill: report which entry stopped it and why, and the recovery — fix the hook, then re-run `mode:next`. No plan is written on an unprepared environment. A `needs-decision` result goes to the user, and the run stops there too.
6. **Verify a fresh base.** The slice's branch is cut later by `sassy-work`, and a run standing on a non-base branch would reuse it. Dispatch a probe `worker` to `git fetch` the remote, run the `sassy-setup` skill's `scripts/detect.sh --branch` (no `--policy`), and return `state`, `head`, and whether local `<head>` equals `<remote>/<head>`. `state` must be `on-base` and the two must match. `on-branch` (usually the previous slice's merged branch), `detached`, or a base behind or ahead of its remote → stop: tell the user to switch to the base and pull, and when hooks ran in step 5, name them as having left it that way. If the head changed since step 1, re-read `goal.md` and confirm the pick still holds. Under `commit.branch: current` this step does not apply.
7. **Plan it.** Prepare the staged parent per `plan-staging.md` (using the verified base's goal for a later slice). Load `sassy-plan` with:
   - **frame** = the slice's Ships, Scope, and Done when from `goal.md`
   - **settled** = the goal's Decisions and Constraints, and every Carry-forward entry — enter them in the ledger as settled with their provenance; never re-ask them
   - **context** = the goal path, the goal's Landscape and Coexistence rows for this slice's domains, and the Deferred items addressed to this slice
   - **`out:<staged goal folder>/NN-<slice-slug>`** — the slice's staging directory, whose plan is `NN-<slice-slug>/plan.md` — with `NN` from the slice ID
   - **frontmatter** — `type:<the goal's type>`, `goal:<path to goal.md, relative to the slice plan>`, `slice:S<n>`; the slice plan's `type` is what names its branch prefix

   `sassy-plan` grills the slice in full — this is where its detail gets decided — with the plan opened at `<out>/plan.md` as `draft`, appending each section as its branch settles and flipping it to `active` at the confirmed read-back; it skips its picker and returns the path. If a sketch is requested while planning the slice, `sassy-plan` routes to `sassy-sketch` with this slice plan path (`plan:<path>`), so any kept board saves beside this slice's `plan.md` under `sketches/` and lands with this slice — never at the goal folder root or standalone destination.

   **Interrupted run.** If the staged slice directory already holds a plan while the slice is still `Pending`, pass that plan's directory as `out:` and its path as the existing plan. Resume a `draft` in place; for an already `active` plan, skip the grill and record `Planned`. A resumed run re-fires the `before_slice` hooks, which is why they must be idempotent.
8. **Mark it `Planned` in the staged goal only.** Set the slice's row and its relative Plan link, and set `updated`. If the plan is still `draft`, stop without marking it. Write nothing to `artifacts.plans` and commit nothing. `sassy-work` lands the first goal with its slice; for a later slice, it lands the slice and applies the goal row in the chosen checkout.
9. **Hand over.** Report the plan path, name the hook outcome — `ran: <names>` or `none declared` — and print both instructions rendered per the `sassy-setup` skill's `references/harness.md`, then stop:

   ```text
   S<n> planned at <plan path>. Pick one:
   sassy-work <plan path>            — every phase, then ship
   sassy-work <plan path> mode:phase — one phase per session
   ```

   After `sassy-ship` closes the slice it prints the `mode:check` command.
