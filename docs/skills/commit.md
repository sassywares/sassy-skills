# Commit: save a local change

## When to use it

Use **Commit** (`starcrew-commit`) when your edits are ready for local history. Choose Commit, Push, PR instead if you want to publish them for review.

## What you get

The commit hashes and subjects, with a final status check. Distinct changes in separate files can become separate commits. With nothing to save, the agent says so and stops.

## Try it

On the feature branch where the changes belong, ask your coding agent:

> Use starcrew-commit to commit the sign-in fix and its regression test on this branch. Leave the unrelated README edits out.

## What happens

Commit reads Git status, the diff, branch, recent messages and project rules. It checks the branch policy and writes an outcome-focused Conventional Commits message unless the project explicitly requires another format. It stages and commits named files, leaving unrelated staged files out.

## What changes and when it asks

Your request authorizes a **local commit**, not just a proposed message. Commit writes a temporary message file, updates the index and runs Git hooks. It works with whole files, so separate unrelated edits in the same file before asking.

Branch policy can keep the current branch or create one. A new branch can require a network fetch; if the base is inferred from the remote's default branch, you confirm it first. Commit never pushes or opens a PR.

## If it goes wrong

If the branch check stops the commit, confirm where the work belongs rather than guessing a shared base. At a workspace root, select the repository containing the change. For a failed hook, fix the reported issue and check the staged files before trying again; Commit won't bypass hooks.

## Related workflows and skills

- [Open or update a pull request](commit-push-pr.md)
- [Check the documentation before committing](docs.md)
