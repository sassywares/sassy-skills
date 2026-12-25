---
artifact: revision
r: 2
date: 2026-12-25
status: open
confirmed: true
supersedes: [R01.1]
depends_on: []
phases: [P1, P3, P4]
commit: null
---

# R02 — Pair workspace lifecycle hooks

## Asked

> we should probably have a remove for the root as well, even if it does nothing, the idea being that the pair is always create/remove, never one

## Items

- **R02.1 — amend · P1, P3, P4.** A workspace root or repo-local scope declares both `create` and `remove`, or neither. When only one side has work to do, the other is an explicit no-op. Knit should use a no-op root `remove` alongside its root `create`, with a separate preview and approval for any live config transition.
  - Supersedes only R01.1's independent optional workspace hook declarations. Git ownership, opt-in member selection, root copy declarations, and standalone behavior remain unchanged.

## Interview

- **R02-Q1 — Where is the pair required?** Recommend requiring both or neither wherever a workspace declares lifecycle hooks (root or repo-local), leaving Git-only entries and standalone wrappers as they are. The narrower option is to add only the Knit root `remove` without changing validation. Existing managed groups pin hook paths; adding a path in primary config without a transition can block the retained pilot's resume and removal. Do not rewrite its lifecycle record or remove its checkouts to enforce the new rule.
  - **Confirmation:** “both, this is something that shouldn't really be omitted” — enforce pairing at both workspace scopes and provide the Knit root counterpart; live changes still require their separate preview and approval.
