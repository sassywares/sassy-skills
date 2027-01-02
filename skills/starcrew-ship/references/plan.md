---
suite: sassy-skills
artifact: reference
generated_by: starcrew-ship@1.0.0
---

# Target: plan

A landed standalone plan — a plan in the delivery checkout with no `slice` or `goal` key, resolved per the `starcrew-setup` skill's `references/plan-resolution.md`. The shared write-back rule is in the body: `status: done` goes in the step 4 edit only when the phase completion rule in the body is met.

## Gate summary lines

- The plan path, and which it is: "every in-scope phase `Done`, so the close-out sets `status: done`" or "two of five in-scope phases `Done` — the plan stays `active` after this". Name withdrawn phases separately, never as passes.
- That no goal is involved. A reader who has been shipping slices expects a `goal.md` write; say plainly that this plan has none.

## Step 4

Name the plan file in the commit brief. The `status` change is a file edit and `starcrew-commit` stages named files only, so a commit that stages the code without it leaves the plan `active` after the work is closed — which the next reader correctly reads as unfinished work.

## Babysit

Ordinary: forward the caller's `merge:on|off` and `delete-branch:on|off`, else `pr.merge` and `pr.delete_branch`. A standalone plan has no downstream verification to protect, so an auto-merge needs no override here.

## Closing report

One line each: plan path and its new status, commit hash, the docs step 3 wrote, the PR URL or the pushed hash with "no PR — hooks.pr.* skipped", the babysit status, and — when the run carried a ticket — the closeout result, with the prepared update only when it is incomplete.
