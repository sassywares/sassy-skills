# Find out how to test a new checkout

You've opened an unfamiliar service. Before installing dependencies or letting a project script run, you want to know **which test command the team uses and why**. Start with [Overview](../skills/overview.md), not project setup. You can stop with an answer and an unchanged checkout.

## Ask your coding agent

Open the directory containing the service, then send:

> Explain how this project runs and show me where you found each command.

## Check the evidence

Suppose the service has a `go.mod` and a `Makefile` with a `test:` target. The module identifies Go, but the explicit target takes precedence. Look for `make test` backed by that `Makefile`. Read the target before deciding whether to run it: it may prepare a database or call another script. Overview hasn't run it or verified your environment.

If there's no declared startup task or Compose file, a startup answer of `unknown` is useful too. Don't substitute the test target for a startup command.

## Decide what happens next

- **Wrong directory?** If the sources belong to another app, switch to the service folder and ask again. If a command has no source, ask for the evidence or treat it as unknown.
- **Missing evidence?** Check the team's instructions or ask the maintainer. Don't share environment values or credentials in chat.
- **Enough information?** Stop here. There is no plan, configuration change, commit or saved report to resume. To pick up later, repeat the request against the current files.
- **Ready to run a test?** Decide separately whether the target and its side effects are acceptable. Running it is outside Overview. If a test you've run fails, see [bug investigation](../reference.md#from-bug-to-ship).

The path is the same for other stacks: choose a folder, ask Overview, inspect the source, then decide whether to act.

```mermaid
flowchart LR
  A[Choose the app folder] --> B[Ask Overview]
  B --> C{Source found?}
  C -->|Yes| D[Inspect the declaration]
  C -->|No| E[Check the folder or ask the team]
  D --> F[Decide separately whether to run it]
```
