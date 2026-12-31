# Simplify: make changed code easier to keep

## When to use it

Use **Simplify** (`starcrew-simplify`) when recent code works but repeats itself, keeps unnecessary state, or does more work than it needs to. For bugs or regressions, [review the changes](../workflows/review-changes.md). To check that the implementation meets agreed requirements, use [Validate](validate.md).

## What you get

Findings grouped by reuse, clarity and efficiency, followed by a report of any fixes applied or skipped and the checks that ran. A shorter diff is not the goal: the same inputs must still produce the same outputs, errors and side effects.

## Try it

> Use starcrew-simplify on my current diff. Look for repeated logic in the invite flow and ask me before applying anything.

## What happens

The agent gives a dedicated simplifier the files, branch or pull request (PR) you named, or uses the current diff against the base branch. If you supply a plan, it uses that context to preserve settled design decisions. A separate correction workflow applies the selected findings and calls for focused independent review if a fix is high-risk or its risk is unclear.

## What changes and when it asks

By default, it reads first and waits for you to choose all, specific findings or none. Ask for `mode:return` to get a report only; explicitly passing `mode:auto` selects all findings without that picker, not permission to expand scope. Selected fixes edit the checkout and may run checks. They must preserve safety checks and must not weaken tests. A remote PR may require read access to its host; the skill never commits, pushes or opens a PR.

## If it goes wrong

- **Nothing in scope?** Give it the changed files or branch instead of widening the search by default.
- **A fix would change behavior or require a larger decision?** It is skipped or put back to you as a decision, not forced through as a cleanup. Review the remaining diff and the checks named in the report.

## Related workflows and skills

- [Review existing changes](../workflows/review-changes.md)
- [Validate against agreed intent](validate.md)
