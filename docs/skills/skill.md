# Skill: turn a repeatable workflow into an Agent Skill

## When to use it

Use **Skill** (`starcrew-skill`) to make a repeatable task discoverable by your coding agent, fix a named problem with an existing skill, or check one without editing it. It does not build extensions, packages or prompt templates. For a one-off task, ask the agent directly instead.

## What you get

A new `SKILL.md` and any references its different outcomes need, the smallest edit that fixes a named problem, or a verification report with evidence and anything it could not check.

## Try it

> Use starcrew-skill to create a project skill that summarizes release-note candidates from selected commits. It should trigger when teammates ask for release-note candidates. It should report in chat without editing files or publishing anything.

## What happens

Creation settles what the skill does, what request should trigger it, and whether it belongs to the project or just to you. The agent asks before writing if any of that is unclear. Retuning reads the existing skill and fixes only the failure you named. Verification checks the skill's name, description, references and routing, then checks discovery and runs it when the harness can do so within the permitted scope.

Before a project skill change is committed, the agent checks your project's documentation rules. It identifies the reader guide for changed behavior and the workflows affected by a changed handoff. If your project requires updates in the same commit, it flags anything missing. For internal-only changes, it gives a separate explanation for each skill when required. README changes are limited to first steps, navigation or promises.

## What changes and when it asks

Creating or retuning can write skill files in the chosen scope. A project skill is committed locally; a personal skill is written in place. Skill authoring does not push or publish. The guide check grants no additional permission to edit or commit. Verification edits and commits nothing. Reload and discovery follow your own agent's documentation. A live check is not permission to run unrelated project commands, use a service or exercise writes in a target skill; the report should name what could not be checked safely.

## If it goes wrong

If the skill is missing or skipped, check the harness's documented scope, trust and reload steps, then look for a name mismatch or load warning. If the skill loads but triggers at the wrong moment, name the request that misfires and ask for a retune. A report of an untested behavior is not a pass.

## Related workflows and skills

- [Find the project's documented workflow](overview.md)
- [Configure the project's ticket workflow](ticket.md)
