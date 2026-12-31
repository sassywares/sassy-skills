# Ship: deliver approved work

## When to use it

Use **Ship** (`starcrew-ship`) when implementation and acceptance checks are complete. Work can call it at the end of a full plan, or you can ask for it after finishing phases separately. If the change still needs implementation or proof, return to Work. For an already-open PR you only want monitored, ask for babysitting instead.

## What you get

A commit and a PR link, or a pushed commit with no PR under the project's direct-push policy, plus the actual status of docs, hooks and any PR watch. Without Git, Ship cannot persist the work. A PR link is not evidence of a merge.

## Try it

> Use starcrew-ship on this completed plan from the current feature branch. Show the shipping summary and wait for my approval before writing, committing or pushing. Don't merge.

## What happens

Ship identifies the plan, goal slice, or completed brief and checks the delivery context. A plan must have completed its in-scope phases; unproven automated checks block delivery, and Ship won't rerun them to get a pass. After approval it can update docs, capture useful learnings, and commit the finished plan and remaining changes on the existing branch. It then pushes and opens or updates the PR. A workspace can snapshot its root and deliver separately for each affected working repo. Direct push skips the PR and its hooks and may run an authorized post-push hook instead.

## What changes and when it asks

Default manual mode waits before any writes, commits, pushes, or PR changes. Preflight can read Git state and contact a tracker to re-read a linked ticket. Explicit auto mode skips the shipping summary approval, not separate permissions, trust checks, or decisions required by the workflow.

**Check the branch before approving delivery.** With `commit.branch: current` in the project config, Ship can push the checked-out branch directly to its upstream, **even if it's the base branch**. A `branch:current` token for one run chooses where to commit; it doesn't enable direct push or skip the PR.

Opting into ticket-backed work authorizes Ship to post one deduplicated comment after delivery, linking the PR or pushed commit. It doesn't change ticket status or post again at merge. Each upload and each follow-up ticket requires separate explicit approval, even in auto mode. Without an answer, Ship skips that write.

Under PR delivery, Ship can watch checks and reviews in the foreground. Merge requires its own resolved permission; multiple workspace PRs need per-PR authorization. For a goal slice, Ship marks it `Shipped` and leaves the PR unmerged for Goal to check.

## If it goes wrong

- **Draft, unfinished QA, or wrong branch:** Finish the missing step or choose the correct delivery checkout. Ship doesn't cut a branch or force a push.
- **Partial delivery:** Keep any commits and PRs already made. If a commit or snapshot failed, an on-disk `done` label doesn't prove delivery. If only the watch stopped, resume it with the existing PR link.
- **Uncertain ticket update:** Keep the prepared update and use the same deduplication key on an authorized retry. Don't start over or post again on a guess.

## Related workflows and skills

- [Plan and deliver a feature](../workflows/plan-and-deliver.md)
- [Check and close a goal's slices](goal.md)
- [Pick up interrupted work](../workflows/resume-work.md)
