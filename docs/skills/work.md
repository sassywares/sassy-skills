# Work: run a plan you already agreed on

## When to use it

Use **Work** (`starcrew-work`) to implement an active plan or one settled brief. If requirements or trade-offs are still open, [plan the feature](../workflows/plan-and-deliver.md) first. For changes already made that only need a second look, [review the diff](../workflows/review-changes.md).

## What you get

Implementation and review delegated to the quality workflow, local checkpoints at phase boundaries, and a report with changes, findings and quality checks. By default (`mode:ship`), Work can implement and commit all remaining in-scope phases before asking you to approve the code and report applicable QA results at one final gate. It hands off to Ship only after acceptance and resolution of selected revisions. With `mode:phase`, you get that gate after one phase, then Work stops.

## Try it

> Use starcrew-work on docs/plans/feat-team-invites/plan.md in mode:phase. Run only the next unfinished phase, then stop; don't push or open a PR.

## What happens

Work reads the plan and relevant project rules, re-reads a linked ticket if there is one, and resolves the branch and checkout before implementing. It moves a staged plan into the chosen checkout and runs any authorized before-start hooks. Then it delegates implementation and checks. At the gate, you review the result; feedback on a plan is recorded as a revision, not folded silently into the checkpoint. An agreed brief runs once without a plan QA checklist; the first change request turns it into a one-phase plan.

## What changes and when it asks

Starting Work allows it to edit project files, record plan progress and commit each phase locally. A checkpoint is not approval. With `git.repo: none`, Work can't persist a checkpoint. It reports the uncommitted changes and stops before the gate, further phases or shipping. Applicable automated checks need passing evidence. A worktree is taken only when allowed and explicitly chosen.

Branch resolution may fetch from the Git remote; a linked ticket may require tracker access. One-phase mode does not ship. In the full run, Ship normally shows a separate delivery summary and waits for approval to push or open a pull request (PR). A project configured to push the current branch skips the PR. Approval of a phase is not permission to merge or delete a branch.

## If it goes wrong

A draft, closed or missing plan is not runnable as given. Correct the path or return to planning. If work stopped after a checkpoint, use the landed plan path and choose whether to resume at the gate or rerun the phase. A failed checkpoint, missing proof or unresolved selected revision cannot be waved through to shipping. Report manual results yourself; a check that fails again after correction is blocked.

## Related workflows and skills

- [Plan and deliver a feature](../workflows/plan-and-deliver.md)
- [Resume interrupted work](../workflows/resume-work.md)
- [Use a separate checkout](worktree.md)
