# Validate: check the work against what you agreed

## When to use it

Use **Validate** (`starcrew-validate`) to see whether an implementation meets an accepted plan or explicit intent. For bugs or code quality outside that question, [review the diff](../workflows/review-changes.md). For behavior-preserving cleanup, use [Simplify](simplify.md).

## What you get

A grade such as **Conforms**, **Partial** or **Diverges**, with evidence and specific gaps. If it cannot find enough evidence, it reports **Blocked — insufficient grounding**. If you ask it to fix selected gaps, you also get what it closed and what stayed open, not a new grade.

## Try it

> Use starcrew-validate to check whether the invite flow creates just one membership when acceptance is retried. Report the evidence and any gaps without making changes (mode:return).

## What happens

Give the agent a plan and, if useful, the phase to check, or state the intended behavior yourself. It reads the intent and delegates the comparison with the implementation to a validator. You can narrow the code checked to a commit range. Active and completed plans can be checked; draft plans can't. A verified withdrawal removes those criteria from scope, rather than counting them as passed.

## What changes and when it asks

By default the agent reports gaps and asks which to close before editing. `mode:return` is report-only. Explicitly passing `mode:auto` selects all gaps for correction, but a fix that changes an agreed decision or adds meaningful cost still comes back to you. Fixes use a separate correction workflow and may run checks. Nothing is committed, pushed or sent to a pull request, and validation itself does not contact a tracker or PR host.

## If it goes wrong

If the validator is blocked, give it the specific missing evidence it asks for or confirm the intent first. If a selected gap stays open, use its reported reason to decide what to do next. The skill does not keep fixing or re-grading on its own.

## Related workflows and skills

- [Review existing changes](../workflows/review-changes.md)
- [Simplify without changing behavior](simplify.md)
