---
suite: sassy-skills
artifact: skill
generated_by: starcrew-handoff@1.0.0
name: starcrew-handoff
description: >-
  Hand work between sessions in any harness. mode:write (default) writes a
  self-contained handoff file under /tmp/sassywares and gives the user a
  command to continue in a fresh session; mode:read takes a handoff file,
  explains what was done, why, and where things stand, then asks what to do
  next. Use when the user asks to hand off or to pick up a handoff file — it is
  never proposed on the model's own initiative.
argument-hint: "[mode:write|read] [goal for the next session | handoff file path]"
---

# Starcrew Handoff

**Outcome:** in `write`, a handoff file a fresh session can act on with no access to this one, plus the continuation instruction rendered for the reader. In `read`, a grounded summary of that file — what was done, why, and the current state — and the user's choice of what happens next. This skill never starts or replaces a session; the user does.

**Harness.** Before asking for a decision, handing the user a command or creating a temp file, read the `starcrew-setup` skill's `references/harness.md`.

## Modes

| Mode | Load | It ends with |
|---|---|---|
| `write` (default) | `references/write.md` | a handoff file on disk and the continue instruction |
| `read` | `references/read.md` | a summary and a question to the user — nothing changed |

Resolve the mode: an explicit `mode:write` or `mode:read` wins. With no mode, an argument that is a path to an existing handoff file is `read`; anything else is `write`. Read the one reference for that mode **and only that one**.

## The handoff file

Written by `write`, parsed by `read`. Files live in `/tmp/sassywares/handoffs/`, named `<UTC timestamp>-<kebab-goal>.md`:

```md
# Handoff: <goal in one line>

- **Repo / cwd:** <absolute path> · **Branch:** <branch> @ <short sha> · **Written:** <ISO time>
- **Harness:** <the one that wrote this> · **Worktree:** <path, when the run was in one, else "main checkout">
- **Plan:** <plan path + next phase, or "none — brief below">

## Goal
What the next session must achieve, and its done-when.

## Done
What this session did, and why — the reasoning a reader cannot recover from the diff.

## State
What is finished, in progress, and untouched. Uncommitted work, if any, named by path.

## Decisions
Settled choices (`D1: …`) with the reason, so the next session does not reopen them.

## Key files
`path:line` — why it matters. Pointers, not contents.

## Next steps
1. The first concrete action, including the portable skill name and arguments when one applies — never a slash prefix or harness-specific command.

## Open questions and risks
Anything unresolved, and anything the next session must not do.
```

## Rules

- **Pointer-first.** Plan paths, phases, files, and decisions are named, not reproduced. The plan is the source of truth; the file points at it.
- **Outside the repo.** Handoff files live under `/tmp/sassywares/` only — never committed, never inside the working tree.
- **No secrets.** A handoff file never carries credentials, tokens, or unrelated personal data, and `read` never echoes one.
- **The user's call alone.** No skill in the plan → work → ship pipeline writes, offers, or suggests a handoff. Run this only when the user asks for one; a run that reaches a natural stopping point reports and ends there.
- **The skill does not switch sessions.** Never claim it did.
