# Docs: update instructions or hand a feature to the team

## When to use it

Use **Docs** (`starcrew-docs`) when a change may have invalidated what people read, or a teammate needs a guide to a substantial feature. Use Compound for a hard-won lesson that the implementation doesn't explain.

## What you get

A review returns a table of stale claims, corrections and outstanding items. A handbook request returns the path to one team reference, whether it was created or updated, and anything the agent couldn't verify.

## Try it

> Use starcrew-docs to review the changes on this branch. Correct any outdated setup instructions, defaults and examples, and tell me what still needs attention.

For a handover:

> Write a developer handbook for the new import pipeline. Explain what works today, how to check it and what's unfinished.

## What happens

Review is the default. The agent reads the named change and follows it to documents describing the affected behavior, even files outside the diff. A missing explanation of a new requirement counts as a problem, too.

For skill changes, the agent follows your project's rules for reader guides and workflows. It traces changes in helpers too, checks that examples work as described and that guides explain the outcome, edits and approval points. It checks the README for changes to first steps, navigation or promises.

If your project requires guide updates in the same commit, the agent checks each changing commit and compares any internal-only explanation with what that skill actually does. It reports missing history or unsupported exceptions for human review. These checks don't expand what the agent may edit.

For a handbook, the agent checks the plan or topic against the actual files. It updates an existing guide where possible and can skip a change too small to justify a handbook.

## What changes and when it asks

**Review can write immediately.** Expect targeted edits to affected project documents, not a preview awaiting individual approval. Strategy, generated files and documents owned elsewhere are reported rather than edited. Handbook mode writes only in the configured handbooks folder, leaving the plan and goal alone.

Local review needs no network access; a PR reference may require remote access. Docs doesn't edit source code, commit or push.

## If it goes wrong

For an unverified claim, provide the missing evidence or narrow the scope. If the implementation is wrong, route that to a code fix rather than changing the instructions to match the bug. Follow up on any documents named as needing a human.

## Related workflows and skills

- [Capture a lasting lesson](compound.md)
- [Save the documentation locally](commit.md)
