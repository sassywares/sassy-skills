# Debug: trace a failure before changing code

## When to use it

Use **Debug** (`starcrew-debug`) for a reproducible bug, unexpected output or failing test. If you're looking for proof that a known fix works in the running product, use Dogfood instead.

## What you get

A diagnosis connecting the trigger to the symptom, file and line evidence, confidence, recommended tests and a proposed fix with its risks. Gaps in the evidence should be visible.

## Try it

> Use starcrew-debug to investigate why a second click on Pay creates a second order in our local test checkout. I expected one order. Show me the cause before changing anything.

## What happens

The agent checks the expected behavior, searches past project learnings, reads relevant code and tries to reproduce the failure. It tests one explanation at a time. A supplied ticket or configured tracker can bring in a ticket read or offer; an error message alone is enough to begin.

## What changes and when it asks

Diagnosis can run tests and may contact a tracker or services needed for reproduction. Use safe test data. Debug doesn't change code or create a branch during diagnosis. Even if you asked for a fix, you choose what happens next:

1. **Fix it now:** Work resolves the checkout, starts with a regression test and runs the fix through Cycle. Work commits a local checkpoint, then asks you to approve the code.
2. **Write a plan:** take the diagnosis into planning.
3. **Hand off:** write a handoff for a fresh session.
4. **Stop here:** keep just the diagnosis.

After a committed fix, Ship presents a separate summary for approval. Approved steps can update documentation, commit, push and open or update a PR for monitoring. A direct-push project can push without a PR. Debug itself never commits.

## If it goes wrong

If a ticket can't be read, restore access or explicitly choose to continue without it. If the agent can't confirm the cause, supply a smaller reproduction or choose diagnosis only. A blocked fix doesn't ship.

## Related workflows and skills

- [Investigate a bug from symptom to decision](../workflows/investigate-a-bug.md)
- [How Cycle reviews the fix](cycle.md)
- [Save a verified lesson](compound.md)
