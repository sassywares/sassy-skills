---
suite: sassy-skills
artifact: skill
generated_by: starcrew-strategy@1.0.0
name: starcrew-strategy
description: >-
  Write and revise a project's strategy — what the product is for, who it is for,
  and what it refuses — and judge whether work fits it. mode:write (default)
  grounds in the repo, shows a model to correct, interviews with pushback,
  stress-tests three to five metrics, and writes the strategy file one section at
  a time; mode:check gives a read-only fit verdict on a plan, goal, proposal, or
  diff and never writes. Use when asked for direction, positioning, what this
  product is for, to write or revise a strategy, or whether a piece of work is on
  strategy.
argument-hint: "[mode:write|check] [doc path] [section]"
---

# Starcrew Strategy

**Outcome:** one settled strategy document at the configured path — Purpose, Positioning, Users, Boundaries, Key metrics, Tracks — that a reader can take in under five minutes; and, in `mode:check`, a read-only verdict on whether a plan, goal, proposal, or diff fits it.

**The strategy is a question, never a veto.** A boundary it states changes what a run asks before it starts, and nothing a run does. The answer is always the user's.

**Direction only.** No roadmap, no dates, no feature list, no backlog, no status. A strategy that lists what is next has stopped being a strategy and become a plan that nothing owns.

**Config.** Use `--context strategy` with the connected `--run-id` when supplied, per the `starcrew-setup` skill’s `references/config.md` workflow contract. The file's path is `artifacts.strategy` — never assume `docs/strategy.md`, and never hardcode a path. The shared anchor rules — what counts as a conflict, the three outs, the override record, and the `draft` rule — live in the `starcrew-setup` skill's `references/anchors.md`; read it before offering an out.

**Harness.** Asking for a decision, loading another skill, dispatching an agent, and any command you hand the user follow the `starcrew-setup` skill's `references/harness.md`. Read it once per run, before the first of those.

## Modes

| Mode | Load | Runs | It ends with |
|---|---|---|---|
| `write` (default) | `references/write.md`, plus `references/strategy-format.md` for the format contract | no strategy on file, or a revision | the file written, or one section revised, `status: active` only after the read-back |
| `check` | `references/check.md`, plus `references/strategy-format.md` when it quotes the file | a plan, goal, proposal, or diff to test against the strategy | a verdict quoting the strategy line, and no file touched |

Resolve the mode: an explicit `mode:` token wins. With none, a question about whether something fits — "is this on strategy", "does this match the strategy" — is `check`; anything else is `write`. Read the one **mode** reference for that mode **and only that one** — `references/strategy-format.md` is the format contract, not a mode reference, and it comes with any run that writes, revises, or quotes the file.

`references/strategy-format.md` owns the six canonical section names, their locked order, the frontmatter, and the `draft`→`active` rule.

## Routing a `write` run

| The argument | It is |
|---|---|
| no file at `artifacts.strategy` | a new strategy — `write.md`, from the top |
| a file, no section | a revision, entered at the bare-invocation step in `write.md` |
| a section, with or without a doc path | a section revision — the section-argument contract in `write.md` |
| anything else after the path | a usage error: name the six canonical sections and stop |

A section name matches **case-insensitively against the six canonical headings and nothing else**; any other word is a usage error.

## Hard rules

| Rule | Requirement |
|------|-------------|
| Never a veto | A conflict is quoted from the file, then three outs are offered. No run blocks on the strategy, and no agent picks an out for the user. |
| Direction only | Nothing in the file schedules, lists, or tracks work. A date, a roadmap row, or a feature list is removed on sight. |
| One section at a time | A revision reopens exactly one canonical section and leaves every other byte of the file alone. |
| Grounded | Every user, metric, boundary, and product claim comes from the repo or from the user, with one exception: the model you show them before the interview, labelled as a guess. Never invent a command, a number, or a metric's source. |
| Draft is not settled | A `status: draft` strategy is reported as unsettled and never enforced — not by this skill, and not by a reader. |
| Five-minute read | If the file no longer reads inside five minutes, cut it. Detail belongs in the plan that the strategy guided. |
| Write boundary | `artifacts.strategy` (creating its directory when needed) and, only when no `README.md` exists at the project root, the seeded `README.md`. Nothing else: never `AGENTS.md`, plans, code, or an existing README. |

## Workflow

1. **Resolve the path.** `artifacts.strategy` from the config, or the doc path the user named. A path outside the project is a usage error — the strategy is the project's, not a machine's.
2. **Resolve the mode and the entry point** from the routing table above, and read that one reference. `references/strategy-format.md` comes with any run that touches the file's bytes.
3. **Do the run** the reference lays out.
4. **Report** in the reference's shape: the path, what changed, `status`, and what is not settled — plus, after a `write`, the one command that revises a section.
