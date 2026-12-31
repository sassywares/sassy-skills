---
title: Keep project identity stable across inheritance cutoffs and linked checkouts
category: skills
tags: [configuration, discovery, worktrees, workspaces]
created: 2026-12-30
---

## Problem
A workspace listed `app` as a member, but `app` had neither a Git root nor its own config. A defaults-only `inherit: false` in `app/src` meant that starting deeper in `src` could move the project's artifact root. In a linked checkout, starting inside a nested Git project could instead import settings from the directory housing the checkout.

## Root cause
Both failures came from treating one upward walk as the answer to three questions: which settings apply, which project owns the work, and which parent to visit next. Stopping at the cutoff got the settings right but missed the workspace's evidence that `app` was a project. Walking physical parents to compensate could cross into an unrelated worktree pool. A nested Git root identifies the inner project; it does not cancel the enclosing checkout's change of parent.

## Solution
In `skills/sassy-setup/scripts/runtime/discovery.mjs:82–114`, when discovery hits a cutoff before it has identified the project root, `boundaryOnly` lets discovery keep looking for the root and immediate workspace membership without adding excluded layers to `found`. The workspace can identify `app` without supplying any of its settings.

At the verified checkout boundary, change the **next parent**, not the project directory:

```js
dir = dirname(dir === activeMove?.active ? activeMove.primary : dir);
```

Ordinary artifact paths stay in the active tree. Destructive cleanup is a separate decision: use the verified primary, never the editable copy, and refuse to target an enclosing checkout from a nested repository (`discovery.mjs:69–80`).

## Prevention
Test both identity and values. In `tests/runtime-resolution.mjs`, compare starts at different depths under the same cutoff: the member and artifact base must agree and excluded settings must stay out. In `tests/runtime-context.mjs`, give the physical and logical parents different settings, then check the linked checkout and its nested project. Assert the active destination separately from primary-only cleanup. Matching values alone would have missed the moved artifact root.
