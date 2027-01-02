# Commit, Push, PR: publish changes for review

## When to use it

Use **Commit, Push, PR** (`starcrew-commit-push-pr`) to open or update a GitHub pull request for one repository, or just to draft its description. Use Commit for a local save or Babysit to follow an existing PR without starting another publishing run.

## What you get

A PR URL and, by default, the outcome of the watch. A description-only request returns proposed text instead.

## Try it

> Use starcrew-commit-push-pr to publish this feature branch and open or update its PR. Use babysit:off so I can take it from there.

For text only:

> Draft a clearer description for this branch's PR. Show me the text without applying it.

## What happens

The agent reads the local diff, history and branch settings, contacts GitHub to check for an existing PR and looks for a project template. It normally reuses a feature branch. From a base branch or detached checkout it can create a branch. If the target base comes from probing the remote's default branch, you must confirm it.

## What changes and when it asks

The full request authorizes local commits, a push and creating or editing the PR. Before pushing, approved project hooks may add commits, and any required checks must cover the exact commit being sent. Post-creation hooks run only for a new PR. Keeping the current branch does **not** skip publication.

Unless disabled, the watch can make and push further fixes. Merge and branch deletion have separate settings and permissions. Description-only work skips committing, pushing and watching; the agent applies the description on GitHub only if you ask.

## If it goes wrong

A failed GitHub lookup means the PR's existence is unknown. Restore access before retrying. If a hook or check blocks delivery, inspect the branch and remote first: a commit, push or PR may already exist.

## Related workflows and skills

- [Save changes locally](commit.md)
- [Watch the PR and control merging](babysit.md)
