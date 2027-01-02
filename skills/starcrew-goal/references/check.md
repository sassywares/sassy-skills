---
suite: sassy-skills
artifact: reference
generated_by: starcrew-goal@1.0.0
---

# Mode: check — validate a shipped slice and carry it forward

Normally runs on the slice branch after `starcrew-ship` and before the PR merges. For a delivery PR that already merged, use the recovery below.

1. **Precondition.** Read `goal.md`. If its status is `draft`, stop: a goal still being written has no shipped slice to check, and it goes back to `starcrew-goal <goal path> mode:write`. If the goal is still in the project store, stop: only a landed goal has a shipped slice to check, so point at work on its planned slice rather than validating or editing the staged goal. Then find the slice (`slice:<ID>`, else the one `Shipped`). It must be `Shipped`, its plan must not be `draft`, and it must meet the phase completion rule in the `starcrew-plan` skill's `references/plan-format.md`. Report sealed withdrawals separately from QA passes. Otherwise stop and say what is due — unfinished phases need `starcrew-work`, an unshipped slice needs `starcrew-ship`, and an invalid withdrawal needs reconciliation.

   Resolve topology and delivery first. Under `git.repo: none`, do not probe Git, a remote, or a PR. Under `commit.branch: current`, use Git for the direct-push delivery but do not probe a PR. For PR delivery, dispatch a probe `worker` to run the `starcrew-setup` skill's `scripts/detect.sh --branch` (no `--policy`), returning `state` and `head`, and `gh pr view <head> --json state,url,baseRefName`:
   - `state` must be `on-branch` — the slice branch. Anything else → stop and tell the user to check out the slice branch.
   - The PR must be `OPEN`. Already merged → stop on that branch and use the recovery below. Closed unmerged → stop and ask what happened.
   Under `git.repo: workspace`, resolve the applicable delivery path separately for each affected working repo and perform only its applicable probes.
2. **Find the range.** For an ordinary PR, the probe worker also returns `git merge-base <remote>/<baseRefName> HEAD`. For already-merged recovery, use the original delivery range below, not the recovery branch's merge-base. For a direct push, ask the user for the commit the slice started from and verify the range against Git. In a workspace, establish each affected working repo's applicable delivery range separately. Under `git.repo: none`, do not invent a range; establish available non-Git evidence of the slice's changes instead. If the applicable range or evidence cannot be established, stop and report what is missing.
3. **Validate.** Load the `starcrew-validate` skill with `mode:return`, the slice plan path with no phase (the whole plan), and `range:<merge-base>..HEAD` for the ordinary check or the verified original delivery range for already-merged recovery; for a direct push use its verified range. Under `git.repo: none`, provide the available non-Git evidence without a range; if it cannot ground validation, stop rather than infer a pass. In a workspace, make one call per affected repo, each with its own range. A `Blocked — insufficient grounding` grade stops the check: report what it needs.
4. **Resolve every gap.** On `Conforms`, there are none. Otherwise present each gap with its evidence, and for each the user picks one:
   - **Fix now** — collected and closed together: load the `starcrew-cycle` skill on corrections with the chosen gaps as findings and the slice plan as the intent reference. It classifies each actual correction, batches compatible approved bounded fixes into one worker dispatch with separate outcomes, adds a focused independent reviewer for high-risk or uncertain risk, runs the normal cycle for a gap whose boundedness cannot be established, and returns `needs-decision` for any expansion to put to the user with nothing implemented. A gap still open after its one work pass (or focused review) goes back to the user to defer or accept; do not launch a recursive review loop. Report the chosen path and reason per gap.
   - **Defer to a later slice** — the user names one that is still `Pending`. Add the gap to that slice's Scope or Done when in `goal.md`; it also goes in this slice's carry-forward entry. On the last slice there is nothing to defer to: only fix or accept.
   - **Accept** — with the user's reason, recorded in the carry-forward entry.

   The slice cannot turn `Done` while any gap is unchosen. Never pick for the user.
5. **Carry forward.** Append one entry for this slice to Carry-forward per `references/goal-format.md`: what changed versus the plan, new decisions or constraints (they bind later slices), impact on later slices, and each gap deferred (with its slice) or accepted (with its reason). Never edit an earlier entry. An accepted goal revision stays document-only here too; changes that need future work go to the next slice's plan, never to a `goal.md` worker queue.
6. **Mark it `Done`** in the slice table, and add the delivery PR link to its Plan cell when one exists (step 1's `url` in the ordinary case; the original merged delivery in recovery). Never invent a link for PR-less delivery.
7. **Persist** per the SKILL.md Persisting section and report the actual result — commits and pushes, workspace snapshot, or uncommitted changes under `none`, as applicable.
8. **Next instructions**, rendered per the `starcrew-setup` skill's `references/harness.md`:
   - The last slice → `starcrew-goal <goal path> mode:close`, before an open delivery or recovery PR merges where applicable.
   - Otherwise → `starcrew-goal <goal path> mode:next`, once any required delivery or recovery PR has merged.

   Persisting ran with `babysit:off`: offer `starcrew-babysit <PR url>` only for an actual open PR updated by persistence. Never watch a direct push, a no-repo run, or the already-merged original delivery; an actual open recovery PR remains eligible.

## Already-merged recovery

For PR delivery, identify the slice (`slice:<ID>`) and the original merged PR explicitly. Recover on a dedicated branch from the current base. Do not waive step 1: if the slice is still `Planned` or its plan has unfinished phases, finish the real work/QA and run `starcrew-ship` on the recovery branch first. The recovery PR must be open against that same repository and base, and its published head commit must match the recovery checkout's `HEAD` before `mode:check` proceeds. Do not reopen the original PR or retroactively claim it passed.

Verify that the original PR delivered that slice into the base and that its merge is an ancestor of both the refreshed remote base and the recovery head. Verify the original delivered range from the PR and Git history; a merge commit uses its verified base parent through the merge commit. If the original delivery or its boundaries are unclear, stop rather than guessing. For step 3, validate the original delivery against the current in-scope plan and require evidence that its relevant behavior still holds at the recovery head. Validate relevant later changes and recovery fixes separately; an evidence-only recovery diff is not evidence that the feature shipped. Keep both PR links and the original delivery range in Carry-forward. Push the check only to the recovery PR and do not start the next slice until that PR merges.
