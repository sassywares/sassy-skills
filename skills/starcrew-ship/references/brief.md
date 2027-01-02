---
suite: sassy-skills
artifact: reference
generated_by: starcrew-ship@1.0.0
---

# Target: brief

The argument is a topic or a settled brief, not a plan file. Nothing is written back: there is no document to close out. Writing one now — after the work, from memory — is exactly the plan the run deliberately did without.

## Gate summary lines

- The topic, and that no plan is being closed out, so no `status` moves.
- The change summary taken from the cycle results.

## Step 4

Nothing to name for a target. The commit carries the code plus whatever the close-out wrote on its own — docs, learnings, concepts, `AGENTS.md` — and contains no plan path.

## Babysit

Ordinary: the caller's `merge:on|off` and `delete-branch:on|off`, else `pr.merge` and `pr.delete_branch`. No downstream check waits on the PR, so an auto-merge needs no special casing.

## Closing report

The topic, commit hash, the docs step 3 wrote, the PR URL or the pushed hash with "no PR — hooks.pr.* skipped", the babysit status, and — when the run carried a ticket — the one-line closeout result, with the prepared update only when it is incomplete. Say **no plan — brief close-out** in one line, so the reader knows why no status moved rather than assuming one was forgotten.
