# Review: find problems in existing changes

## When to use it

Use **Review** (`starcrew-review`) to find bugs, regressions, security issues, or departures from project rules and design conventions. For “does this satisfy the plan?”, ask for validation instead. For simpler code that keeps the same behavior, ask for simplification.

## What you get

Findings ranked by severity with evidence, plus a report of which rules and design checks applied. If you choose fixes, the result separates what changed from what remains open and why.

## Try it

> Use starcrew-review on my current branch against its base. Pay particular attention to who can accept an invitation. Show your findings and ask before changing anything.

## What happens

Name a PR, branch, or files; otherwise Review uses the current diff against the base. An independent reviewer checks the scope. The default is to show the findings and ask which to fix. Request `mode:return` for findings only. If you explicitly request `mode:auto`, it fixes Critical and Warning findings without the selection question and reports Suggestions without fixing them.

## What changes and when it asks

Review reads the diff and relevant rules and design references. Looking up a PR may contact its host. Report-only review doesn't edit files. Approved corrections can edit the reviewed scope, and high-risk or uncertain ones get focused independent review. If a correction changes an agreed decision or meaningful cost, Review asks before proceeding even in auto mode. It leaves fixes uncommitted and doesn't push, open, update, or merge a PR.

## If it goes wrong

Give the exact target or base if the scope is ambiguous. If a correction remains open after its allowed pass, Review reports it rather than scheduling another review loop. Inspect that result before choosing narrower follow-up work.

## Related workflows and skills

- [Review existing changes](../workflows/review-changes.md)
- [Investigate a reproducible bug](../workflows/investigate-a-bug.md)
- [Ship approved work](ship.md)
