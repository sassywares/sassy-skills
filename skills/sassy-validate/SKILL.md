---
suite: sassy-skills
artifact: skill
generated_by: sassy-validate@0.17.0
name: sassy-validate
description: >-
  Check whether implemented work matches what a plan or stated intent expected,
  then close the gaps you pick. Runs the validator and closes gaps through
  sassy-cycle. mode:manual (default) asks which to close, mode:auto closes all,
  mode:return only reports. Use when asked to verify conformance to a plan or
  intent. Leaves changes uncommitted.
argument-hint: "[plan path [+ phase], or the intent to validate against] [range:<base>..<head>] [mode:manual|auto|return]"
---

# Sassy Validate

**Outcome:** a grounded conformance judgment against an intent, and — unless `mode:return` — the chosen gaps closed in one work pass; everything left uncommitted.

**Validate only.** Code quality and bugs are `sassy-review`; simplification is `sassy-simplify`.

**Orchestrator only.** Never edit code yourself. The `validator` finds gaps; `sassy-cycle` closes them in one work pass.

**This skill needs an intent.** Validation without something to validate against is meaningless. If the user gave no plan path or intent, ask for one before doing anything.

**Harness.** Loading another skill, dispatching an agent, and any command you hand the user follow the `sassy-setup` skill's `references/harness.md`. Read it once per run, before the first of those.

## Modes

| Mode | Behavior |
|------|----------|
| `mode:manual` (default) | Present the gaps, ask which to close, close those. |
| `mode:auto` | Close every gap without asking. |
| `mode:return` | Return the grade and gaps and change nothing — for a caller that owns the fix. |

Use the mode the caller passed; never pick one yourself.

## Workflow

1. **Intent.** Resolve the reference: a plan path plus phase (preferred), a plan path with no phase — the whole plan — or an explicit intent the user states. A plan path resolves per the `sassy-setup` skill's `references/plan-resolution.md`, so a directory and a legacy flat file both work. If none exists, ask and stop. When the reference is a plan, read its frontmatter `status` first: `draft` → refuse, because a plan still being written has nothing implemented to validate against, and send the user back to `sassy-plan`. `active` and `done` both validate normally — a closed-out plan is exactly what a conformance check is for — and a plan with no `status` key counts as `active` (`sassy-plan`'s `references/plan-format.md` owns that rule).
2. **Validate.** Dispatch the `validator` with that intent reference. When the caller passed `range:<base>..<head>`, hand it to the validator as the commit range to validate; otherwise the validator scopes the work itself.
3. **Return.** In `mode:return`, return the validator's grade, evidence, and gaps as-is and stop.
4. **Conforms?** If the grade is `Conforms`, report it and stop. If `Blocked — insufficient grounding`, report what it needs and stop — do not guess.
5. **Choose.** On `Partial` or `Diverges`, in `mode:manual` present the `Gaps` and ask which to close: all / specific / none. In `mode:auto`, take all.
6. **Close.** Load the `sassy-cycle` skill on rework with the chosen gaps as findings and the same intent reference. It closes them in one work pass and reports each closed or open; there is no re-grade.
7. **Report.** What was closed, what remains and why; leave it uncommitted.

## Hard rules

| Rule | Requirement |
|------|-------------|
| Intent required | Never validate without a plan, a plan phase, or an explicit intent. |
| Orchestrator only | Never edit code. The `validator` judges, `sassy-cycle` closes. |
| Ask first | In `mode:manual`, never change code before the user picks. |
| Gap-bound | Close only the chosen gaps. |
| Uncommitted | Never commit, push, or open a PR. |

## Failure handling

The grade is `Blocked — insufficient grounding` → treat it as a real blocker; report exactly what it asked to inspect and stop. The cycle returns a gap open after its one work pass → report it with its reason.
