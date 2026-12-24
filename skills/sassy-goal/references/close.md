---
suite: sassy-skills
artifact: reference
generated_by: sassy-goal@0.19.4
---

# Mode: close — verify the whole goal

Runs on the last slice's branch after its `mode:check`, before its PR merges, so `status: done` rides in the last PR.

1. **Precondition.** Read `goal.md`. If its status is `draft`, stop: a goal that was never finished cannot be verified, and it goes back to `sassy-goal <goal path> mode:write`. If the goal is still in the project store, stop: only a landed goal can be closed, so point at work on its planned slice rather than validating or editing the staged goal. Every slice must be `Done`. Then dispatch a probe `worker` to return:
   - the `sassy-setup` skill's `scripts/detect.sh --branch` (no `--policy`) `state` and `head`;
   - `gh pr view <head> --json state,url` for the last slice's PR;
   - `gh pr view <url> --json state` for every earlier slice's PR link.

   Outside `commit.branch: current`, `state` must be `on-branch` (the last slice's branch) and its PR `OPEN`; every earlier PR must be `MERGED`. Under `commit.branch: current`, `git.repo: workspace`, or `git.repo: none` — or when a slice has no PR link — ask the user to confirm the merges instead. Anything else → stop and say what is due. If the last PR already merged, the status can no longer ride in it: cut a branch from the base, run `mode:close` there, and open a PR for it.
2. **Two read-only checks.** Dispatch both — in one turn when the harness documents parallel dispatch, otherwise sequentially; neither edits anything:
   - **Done when** — a `worker` that checks each goal Done-when item against the whole tree, including repo-wide checks, and returns pass / fail per item with `file:line` evidence.
   - **Roll-up** — a `worker` that reads `goal.md` and its slice plans and returns whether every slice is `Done` and every gap a carry-forward entry deferred landed in a later slice's plan or was explicitly accepted, naming each one that did not.
3. **Resolve every gap.** Present each failure with its evidence, and for each the user picks one:
   - **Fix on this branch** — load the `sassy-cycle` skill on corrections with the chosen gaps as findings and `goal.md` as the intent reference. It classifies each actual correction, batches compatible approved bounded fixes into one worker dispatch with separate outcomes, adds a focused independent reviewer for high-risk or uncertain risk, runs the normal cycle for a gap whose boundedness cannot be established, and returns `needs-decision` for any expansion to put to the user with nothing implemented. Report the chosen path and reason per gap; an open gap is reported, never re-reviewed recursively.
   - **Add a slice** — record the gap under Deferred in `goal.md` as *needs a new slice*. The user adds the slice with `sassy-goal <goal path> mode:revise`, which records the goal revision.
   - **Accept** — record it as a Decision with provenance: `D<n>: <gap> accepted unmet — <reason> (user-directed, over fixing)`. Never as an Assumption or a Carry-forward entry.

   Nothing is left unchosen. With mixed choices, run the chosen fixes first.
4. **Ask the one strategy question.** Read the project's strategy at the resolved `artifacts.strategy`, with the `sassy-setup` skill's `references/anchors.md`. Ask it once, and only once: *did this change what the product is for?* A `draft` strategy is reported as unsettled and answered from the user, never enforced; a missing file is a presence note. A yes is not an edit and not a block: offer a revision through `sassy-strategy`, naming the section or sections it would open, and record the answer. A no, a yes, or a declined offer all leave this step where it is and the close-out continues — the strategy is never a veto.
5. **Mark it `Done`** — only when no gap was sent to a new slice: set `status: done` in the frontmatter. If any was, the goal stays `active`.
6. **Persist** per the SKILL.md Persisting section, on this branch, so `goal.md` and any fixes merge with the last slice. Skip step 7 if this step failed.
7. **Run the `after_close` hooks.** No `hooks.goal.<goal-folder>.after_close` entry resolves for this goal's folder — its full name, `<type>-<slug>` → skip in one line. Otherwise resolve them per the `sassy-setup` skill's `references/config.md` and run each in declared order, one `worker` each: resolve each name from this run's project context through the configured root with `detect.sh --root <context> --project-skill <name>`, and give the worker that returned path to load and follow (never a personal or harness-discovered skill). The status is already persisted, so a blocked hook cannot rewrite it. Brief them with the goal path and slug, `goal_status` (`done`, or `active` when a gap went to a new slice), every slice's ID, status, and PR link, and the commit hash the persist step wrote, where it wrote one (per repo in a workspace, absent under `none`). A missing or unsafe skill, a resolution error naming the skill and boundary, or a `blocked` result → report `stopped at <name>`, keep everything already persisted, never retry on your own, and do not claim the close-out succeeded; the user re-runs the hook and continues. A `needs-decision` result goes to the user, and the run stops there too.
8. **Report** the goal path, each Done-when item with its result, the gaps fixed, accepted, or sent to a new slice, and the hook outcome — `ran: <names>`, `none declared`, or `stopped at <name>`. If the goal stayed `active`, give `sassy-goal <goal path> mode:revise` to add the slice as a goal revision, then `mode:next` once this PR merges. Otherwise the goal is closed when this PR merges. Persisting ran with `babysit:off`, so end with `sassy-babysit <PR url>`. Render every command handed to the user per the `sassy-setup` skill's `references/harness.md`.
