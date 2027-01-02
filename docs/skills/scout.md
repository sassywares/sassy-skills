# Scout: gather evidence once for other agents

## When to use it

**Scout** (`starcrew-scout`) is an orchestration step inside workflows such as planning, fixes, and reviews. A caller uses it when more than one agent needs the same evidence about a specific part of the project. If you just want to know how to start or test a checkout, use [Overview](overview.md).

## What you get

The agents working on your request can use the same evidence without each repeating the search. Scout gives them a summary and the path to a shared brief covering relevant files, project patterns, constraints and lessons from earlier work. It isn't a design recommendation or a plan.

## What happens

The calling workflow asks the scout role one bounded question spanning the areas it needs. The scout reads local files, applicable project knowledge and relevant local history. It writes one brief per checkout so other agents can check its scope and freshness before trusting it.

## What changes and when it asks

The only write is the temporary brief under `/tmp/sassywares/grounding/`, outside the repo. Another scout run in the same checkout replaces it. Scout doesn't change project files or Git state, contact a remote, or approve anything on your behalf. The calling workflow still owns any decisions and approvals.

## If it goes wrong

A missing, unsafe, or stale brief isn't evidence. After edits or commits, the caller needs fresh grounding rather than reusing the old file. If the role or a safe brief location is unavailable, expect the caller to report that limit, not claim scouting succeeded.

## Related workflows and skills

- [Write a plan](plan.md)
- [Review existing changes](review.md)
- [Find project commands with Overview](overview.md)
