---
suite: sassy-skills
artifact: skill
generated_by: starcrew-docs@1.0.0
name: starcrew-docs
description: >-
  Keep a project's documents true after the code moves, and write the team's
  handover handbooks. mode:review (default) finds every document a change
  invalidated — README, concepts, AGENTS.md, plans, handbooks — reports what is
  stale, and fixes it; mode:handbook writes a plain-English, self-contained
  developer handbook handing a feature to the team. Use when a feature lands,
  when docs may be outdated, before a close-out, or when asked for a handbook,
  handover notes, or a team reference.
argument-hint: "[mode:review|handbook] [plan path, topic, branch, or file list]"
---

# Starcrew Docs

**Outcome:** `mode:review` — every document the named scope invalidated either corrected or named as outstanding, with the stale claim quoted. `mode:handbook` — one team-readable handbook under the configured handbooks path that any teammate can follow without knowing which agent, skill, or setup produced the work.

**Documents, not code.** This skill never changes behavior. A code fix it uncovers is reported, and belongs to `starcrew-cycle` through the caller.

**Config.** Use `--context docs` with the connected `--run-id` when supplied, per the `starcrew-setup` skill’s `references/config.md` workflow contract. Handbooks land in `artifacts.handbooks`; the review's document set starts from `artifacts.*` and `knowledge.read`.

**Harness.** Asking for a decision, loading another skill, dispatching an agent, and any command you hand the user follow the `starcrew-setup` skill's `references/harness.md`. Read it once per run, before the first of those.

## Modes

| Mode | Load | Runs | It ends with |
|---|---|---|---|
| `review` (default) | `references/review.md` | after work lands, before a close-out, or on any request to check the docs | a verdict table, every stale claim fixed or named |
| `handbook` | `references/handbook.md` | a feature that needs a human handover, or a direct request | one handbook created or updated, with its absolute path |

Omitted, detect the mode from the request: an ask for a handbook, handover, or team reference is `handbook`; anything that reads like "are the docs still right" is `review`. Read the one reference for that mode **and only that one**, and `references/handbook-format.md` only when you are writing a handbook.

## Hard rules

| Rule | Requirement |
|------|-------------|
| Truth over coverage | A document that is silent about a user-visible change it covers is as stale as one that is wrong. Follow the project's guide and workflow ownership rules. Fix or name gaps within the caller's approval and write limits. |
| Never rewrite | Fix the claim, not the document. Every edit is the smallest one that makes the sentence true, and provenance in a learning or decision survives it. |
| Fix or name | Nothing stale leaves the run unaccounted for: it is fixed, or it is reported with its file, line, and what is wrong. |
| Grounded | Paths, types, commands, and behaviors match the tree you can read now. Soften or drop a claim you cannot verify, and say which. |
| No behavior changes | A source file is never edited here. Report the fix and let the caller route it. |
| Handbook has no toolchain | Never name skills, slash-commands, agents, or "run X then Y" recipes in a handbook. Say what to check in the app or in code. |
| One handbook per topic | Update the existing one rather than spawning a near-duplicate. |
| Honest status | In any document this skill writes: distinguish **done**, **in progress**, and **still to do**. Never write as if unfinished work shipped. |

## Locations

```text
<artifacts.handbooks>/<kebab-topic>-handbook.md
```

No dates in the filename, and an existing handbook keeps its name when updated. `mode:review` edits documents where they live; its write boundary is every document the scope invalidated, and no source file.

## Non-goals

Not durable gotcha learnings (`starcrew-compound`), not implementation plans (`starcrew-plan`), and not shipping code.
