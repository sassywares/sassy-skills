---
title: Recheck the requested action after permission review
category: skills
tags: [runtime, trust, worktrees]
created: 2026-12-31
---

## Context
A user reported approving a merge in a separate terminal, but the workflow could not verify a matching grant. Why the live record was missing is unknown. Setup also reported blocked cleanup in the linked checkout. Cleanup belongs to the primary checkout; that row said nothing about permission to merge.

Offline PTY tests exposed a separate input problem: a bare `3` timed out in the old prompt, while combined CRLF input or an invalid choice could cancel review. Those reproductions do not explain what happened in the live window.

## Guidance
Treat window exit and the user's report as reasons to recheck, not proof of permission. After human review, reload the saved record and reselect the exact request in the current scope. Verify its target and matching grant. Stop on missing, stale or changed evidence rather than inferring success or failure from setup's overall result.

The blocking `reviewAction` handoff runs nothing. `ready` means resume the workflow gates. Only after those gates pass, call `useAction` and execute only inside its verified callback.

## Applicability
For terminal review, accept one key per choice, keep the prompt open on unknown choices and require a fresh confirmation. Reject detectable paste and queued extra keys. A delayed, unmarked byte can look like a new keystroke; input filtering cannot prove who approved an action.
