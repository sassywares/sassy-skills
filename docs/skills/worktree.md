# Worktree: give a branch its own checkout

## When to use it

Use **Worktree** (`starcrew-worktree`) to isolate a second line of work, or to see which managed checkouts already exist. Use [Work](work.md) to implement an agreed change; a checkout alone doesn't run an agent, test the app or ship anything.

## What you get

You can see which checkouts already exist without changing them, or get a separate folder for a branch without disturbing your current work. For a new checkout, Worktree confirms the folder path, branch and a name the project can use to keep its resources separate. In a workspace, you can see which repositories share the feature branch and which stay at their starting versions for support.

## Try it

> Use starcrew-worktree to list managed checkouts for this project. Show their state. Don't create or remove anything.

To create one, name the branch: “Use starcrew-worktree to create a separate checkout for feat/invite-copy.”

## What happens

The agent uses the suite's registered worktree tooling, not a hand-made clone. For creation it resolves the branch and starting point first. For a workspace, it shows you the working, supporting and excluded repos and waits for you to confirm the selection. Workspace runtime commands are separate and only run on request if supplied by the project.

## What changes and when it asks

List and workspace resume don't change files. Creation needs an explicit request or accepted offer; enabling worktrees in config is not consent. Creation writes checkout files and local Git state; authorized project scripts may prepare or tear down resources. The primary checkout is not switched. Git may need to fetch for the start point, and workspace removal may need live PR and branch evidence. Worktree itself doesn't commit, push or merge.

Workspace expansion, syncing copied root files and removal start with a read-only preview and need confirmation before applying. Removing several single-repo checkouts also requires confirmation of the named set. Agent-run creation, expansion and removal never ask for permissions in a terminal. If a required permission is missing, the agent pauses the affected work. Removal and automatic cleanup check permissions on the primary project or workspace. A CLI command you start independently can still prompt for permission.

Removal keeps the branch. A single-repo removal refuses dirty or unpushed work unless you explicitly ask to force past those checks; it never removes the main checkout. Workspace removal needs proof for the entire group and cannot be forced.

## If it goes wrong

If identity or preparation can't be verified, don't use the checkout as ready. Resume a workspace to verify it; if it is partial, retry with the original approved selection. If removal refuses, address the reported blocker rather than deleting the folder by hand. A failed teardown can leave resources even after a single-repo checkout is gone; check the reported stage before retrying.

## Related workflows and skills

- [Run an agreed plan or brief](work.md)
- [Find the project's run and test commands](overview.md)
