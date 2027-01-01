# Cycle: how a change gets implemented and reviewed

## When to use it

**Cycle** (`starcrew-cycle`) is an internal step, not a separate task you need to start. Work uses it to implement a brief. Review and Babysit use it to address findings. If you need to find the cause of a bug first, start with Debug.

## What you get

You can tell which issues the change fixes and which still need a decision. The report your workflow receives lists the changed files, checks that ran, open issues, suggestions and any checks you need to repeat. A completed cycle isn't a shipping decision.

## What happens

A worker reads the relevant files and brief, makes the change and runs targeted tests. For new work, the depth of review depends on what changed:

- **Core code:** simplification and review, plus validation against a plan or diagnosis when supplied.
- **Documentation, copy or tests alone:** review only.
- **Purely mechanical changes:** no additional review agent.

For corrections to reviewed work, the actual fix determines the risk. A small, well-defined correction can go straight to a worker. High or uncertain risk requires a focused independent reviewer. If the limits of the fix are unclear, the normal review process applies. After review there's at most one fix pass, not another review loop.

## What changes and when it asks

Workers can edit files and run project tests within the agreed scope. Cycle doesn't require a remote service, publish results, commit or push. Test commands can have their own service dependencies. Reviewer suggestions stay yours to choose. A new design, wider scope or meaningful extra cost goes back to you before that work proceeds.

## If it goes wrong

Look for the unresolved finding or missing capability in the calling workflow's report. Decide whether to approve a proposed expansion or keep the original scope. If a failed QA check was addressed, the caller repeats that specific check or asks you to confirm it manually. Cycle never marks it passed.

## Related workflows and skills

- [Investigate a bug](../workflows/investigate-a-bug.md)
- [Watch a pull request](babysit.md)
- [Check the running product](dogfood.md)
