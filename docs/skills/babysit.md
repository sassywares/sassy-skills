# Babysit: keep an open pull request moving

## When to use it

Use **Babysit** (`starcrew-babysit`) to follow one GitHub or GitHub Enterprise pull request through feedback and checks. For a one-time explanation of a failing test, use Debug instead. A watch is **not read-only**, even for one checkpoint.

## What you get

A status (merged, closed, looks merge-ready, blocked or paused), the evidence behind it, and a recap of replies, fixes, pushes and outstanding decisions.

## Try it

> Use starcrew-babysit on the open PR for this branch. Watch continuously, handle feedback and checks, and leave the merge to me. Use merge:off and delete-branch:off.

## What happens

The agent uses the GitHub CLI to follow the same PR in the foreground. It reads comments, unresolved threads and check results, then checks whether the branch needs updating. A new commit invalidates earlier check results. Pending checks and reviews normally mean keep watching. Ask for `checkpoint` for one pass without waiting.

## What changes and when it asks

- The watch can reply on GitHub, rerun a flaky check, update a behind branch, edit files, commit fixes and push them. It asks about conflicts or changes beyond the agreed scope.
- Merge and remote branch deletion have separate permissions. Both default to off unless directed or configured otherwise. A workspace needs explicit merge approval per PR. Deletion requires a confirmed merge and never applies to a fork's branch.
- An authorized merge requires fresh readiness checks and successful pre-merge hooks. Even if someone else merges, post-merge hooks can run. After they succeed, trusted cleanup settings may remove the eligible managed checkout. Automatic cleanup never prompts in a terminal. If prune or teardown lacks permission on the primary project or workspace, cleanup pauses and reports what remains; the merge stands.

## If it goes wrong

For a blocked fix, check push access and make sure the PR branch has a clean checkout. For an API error, restore GitHub access; missing results don't mean green. Resume a paused watch with the same PR URL and your merge and deletion choices.

## Related workflows and skills

- [Open or update a pull request](commit-push-pr.md)
- [How Cycle handles fixes](cycle.md)
- [Diagnose a failure](debug.md)
