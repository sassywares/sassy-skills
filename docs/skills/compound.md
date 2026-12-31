# Compound: save the lesson behind a fix

## When to use it

Use **Compound** (`starcrew-compound`) after you've verified a solution and the final code doesn't explain why an obvious alternative failed. Use Docs to update instructions or teach the team how a feature works.

## What you get

One reusable note per run, or an explanation of why nothing warranted a note. The agent reports the file it created or updated, any glossary changes and whether it added a pointer for future agents.

## Try it

> Use starcrew-compound to record why replaying the webhook twice caused duplicate orders, what we verified about retries and how to avoid repeating the mistake.

## What happens

The agent compares the conversation with the implementation, tests and existing documentation. Would someone reading those files still be likely to repeat the mistake or redo the investigation? If so, it records the cause, solution and prevention for a bug, or when and how to apply a broader insight. It removes secrets and updates a matching note rather than duplicating it.

## What changes and when it asks

The request can write a note in the project's configured solutions folder and create or refine glossary entries. **Manual mode doesn't preview those edits.** By default, the agent asks before adding a one-line pointer to an existing project instruction file. In automatic mode, including after shipping approval, it can add that pointer without another question.

Compound doesn't change code, contact external services, commit or push.

## If it goes wrong

If the cause is still a hypothesis, verify it before asking again. If the lesson is already clear from the tests, no note is needed. If the project disables knowledge writing, Compound leaves the files alone.

## Related workflows and skills

- [Diagnose a failure](debug.md)
- [Update documentation or write a handbook](docs.md)
