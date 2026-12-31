# Overview: how does this project run?

## When to use it

Use **Overview** (`starcrew-overview`) before trying a command in an unfamiliar checkout. It tells you what the project's files support, not whether the app actually starts. If a known command fails, [investigate the failure](../workflows/investigate-a-bug.md) instead.

## What you get

A short inventory of the stack, task runner, install, start, stop and test commands, Compose and environment file paths, and whether there's a project configuration for the suite. Each known command comes with its source file. A missing answer is `unknown`, not a guess.

## Try it

Open the project in your coding agent and send:

> Explain how this project runs and show me where you found each command.

For one question, narrow the request: “Use starcrew-overview to find just the test command and its source.”

## What happens

Overview checks the files in the chosen folder. It uses the first recognized stack manifest, so a workspace root can give a different answer from an app inside it. A task declared in a `justfile` or `Makefile` can override a stack command. A Compose file can supply startup and shutdown commands when no higher-priority task declares them.

A command may follow from the type of manifest rather than appear literally in it. For example, `go.mod` identifies a Go module and supports the standard `go test ./...` command. Neither a declaration nor a convention proves the tests pass.

## What changes and when it asks

Nothing in the project changes. Your agent may ask to read files or run the suite's own inspector. Overview needs no project setup: it reads files without running project commands, installing dependencies, contacting a service or writing files. It reports an environment file's **path**, not its contents. You don't need to paste secrets. Starting the app or configuring the project is a separate decision.

## If it goes wrong

- **The agent can't find Overview:** check [installation and discovery](../../README.md#installation). If two copies compete, stop and resolve that before retrying.
- **Wrong stack or unexpected command:** confirm the folder and inspect the cited file. Ask again from the intended app directory, especially in a multi-app repo.
- **Unknown command:** check whether a supported manifest declares it. For example, a Node `scripts.dev` entry alone doesn't establish the project's startup command. Ask the project owner rather than guessing. Repeat the request if the files change.

## Related workflows and skills

- [Find out how to test a new checkout](../workflows/first-look.md)
- [Check or configure the suite with Setup](setup.md) · [Browse skill guides by task](README.md)
