# Handoff: pick up work in a fresh session

## When to use it

Use **Handoff** (`starcrew-handoff`) when another session needs context that isn't in the diff: why a decision was made, which test is missing, or what must stay untouched. If the plan and checkout already tell the whole story, follow the [resume workflow](../workflows/resume-work.md) with those records instead.

## What you get

A small local note with the work goal, branch and commit, outstanding work, decisions, pointers to key files, and options for what to do next. You get a path and a continuation instruction for the current coding harness; the note itself can be used in another harness that can read the file.

## Try it

> Use starcrew-handoff to write a note for a fresh session. Include why invitations only count after acceptance and which tests are still missing. Don't start the next task.

In the fresh session, ask Handoff to read the returned path and compare it with the checkout.

## What happens

Writing captures the session only when you ask. If the continuation goal isn't clear, it asks rather than choosing one. Reading checks the note against the local checkout, branch, commit, outstanding edits and plan progress. It reports what moved, then asks what you want to do. The note is context, not permission to act.

## What changes and when it asks

Writing saves the note under `/tmp/sassywares/handoffs/`, outside the repo. It may bring an existing progress record up to date before saving; it doesn't implement the next step. The note contains no secrets. Reading is local and read-only until you choose an action. Handoff itself doesn't commit, push, open a PR, contact a service, or switch sessions. You start the fresh session yourself.

## If it goes wrong

- **Missing or unreadable note:** Locate the right file or use the saved plan and checkout to recover. Temporary files may not survive a cleanup or move to another machine.
- **Checkout drift:** Check the reported branch, commit and edits before choosing a next step. Don't treat the note as newer than the tree or as approval to overwrite it.

## Related workflows and skills

- [Pick up interrupted work](../workflows/resume-work.md)
- [Write a plan](plan.md)
