---
suite: sassy-skills
artifact: skill
generated_by: starcrew-scout@1.0.0
name: starcrew-scout
description: >-
  Scout an area of the repo on demand and write the shared grounding brief other
  agents read, so nothing downstream re-explores the same code. Returns a short
  gist plus the brief path, never a wall of file contents. Use when a plan, fix,
  or review needs verified project evidence before it starts.
argument-hint: "[the area or question to ground]"
---

# Starcrew Scout

**Outcome:** a grounding brief on disk for the area you asked about, and a 3–5 line gist back in this context. Nothing else.

**Orchestrator only.** Do not read the repo yourself. One `scout` dispatch per run: the brief is one file per worktree, so a second scout replaces the first one's brief. When several areas matter, scope them into that one dispatch.

**Harness.** Asking for a decision, loading another skill, dispatching an agent, and any command you hand the user follow the `starcrew-setup` skill's `references/harness.md`. Read it once per run, before the first of those.

## When to use

- Before planning a change, to ground files, patterns, prior art, and any prior learning already written about the area.
- Before a fix, to ground the failure surface once instead of twice.
- Before a review of unfamiliar code, when the diff alone is not enough.
- Whenever more than one agent is about to explore the same area.

## Workflow

1. **Scope.** Reduce the request to the question the brief will answer, in one line — naming every area downstream needs, since there is only one brief.
2. **Dispatch `scout`** with that scope, what the caller intends to do with it, and the paths or areas you already suspect. The brief also carries matching docs from the project's knowledge paths (pass only `knowledge.read` from `--context scout` with the connected `--run-id` when supplied per the `starcrew-setup` skill’s `references/config.md`) — pass that section on to the caller rather than dropping it.
3. **Keep the gist.** Read the returned gist; do not pull the brief's bulk into this context.
4. **Report the brief path** to the caller, so downstream agents read it instead of scouting again.

## The brief

The scout writes it under `/tmp/sassywares/grounding/`, keyed by the worktree root. The shared grounding contract — path, safety guards, freshness rule (including the non-Git `written` rule), and brief format — lives in the `starcrew-setup` skill's `references/harness.md` and the canonical `scout` role asset. Never use a harness-scoped or legacy grounding folder; every role and skill shares this one location.

Keyed by the checkout root, not the repository, so a worktree on its own branch gets its own brief and the main checkout keeps the one it had.

A missing, unsafe, or stale brief is reported honestly; never consume one. After any commit or edit, re-scout.

## Hard rules

| Rule | Requirement |
|------|-------------|
| One brief | One dispatch, one brief per worktree. Cover every area the work needs in its scope; never run scouts side by side. |
| Gist only | Return the gist and the brief path. Never paste the brief. |
| No edits | Scouting is read-only. It never changes code or commits. |
| Learnings are listed, not judged | Prior learnings come back as path and title. The consumer decides whether one applies; scout never ranks or recommends them. |
| Fresh or re-scout | A stale brief is worse than none. Check the header before reusing it. |
