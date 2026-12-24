---
suite: sassy-skills
artifact: skill
generated_by: sassy-ship@0.19.4
name: sassy-ship
description: >-
  Close out approved work: capture learnings, bring the docs in line with the
  change, then commit, open a PR, and babysit it (under
  `commit.branch: current`, commit and push only). Every heavy step is
  delegated to subagents. Default `mode:manual` presents a shipping summary and
  waits before anything is written, committed, pushed, or opened. `mode:auto`
  runs the close-out with no review.
argument-hint: "<plan path or topic> [steps:compound,docs,commit,pr,babysit] [base:<branch>] [merge:on|off] [delete-branch:on|off] [mode:manual|auto]"
---

# Sassy Ship

**Outcome:** qualifying learnings captured, the project's docs brought in line with the change, the change committed — or snapshotted, in a workspace — a PR opened or updated, and the PR babysat to looks-merge-ready or blocked. Under `commit.branch: current` there is no PR: the commit is pushed to the checked-out branch's upstream and the close-out ends there.

**Modes.** `mode:manual` (default) reviews the whole close-out before any side effect; `mode:auto` is pre-authorized and skips that review. Never toggle it on your own.

**Config.** Resolve `.sassywares/config.yaml` (nearest, walking up) per the `sassy-setup` skill's `references/config.md`. Precedence: explicit token > session instruction > config > skill default. `pr.babysit`, `pr.merge`, and `pr.delete_branch` seed the close-out; `git.repo` decides whether this run commits, snapshots, or refuses; `hooks.pr.*` adds project steps to the PR pipeline. `commit.branch: current` replaces the PR pipeline with a push; see Current policy below.

**Current policy.** `commit.branch: current` in the config is an explicit opt-in to work landing where it stands. Under it the close-out commits on the checked-out branch and pushes it to its upstream, base branch included, and skips the PR entirely: no `sassy-commit-push-pr`, no `hooks.pr.*`, no babysit, no merge. `hooks.push.after_push` still runs. A user-typed `branch:current` token keeps its usual meaning (commit on the checked-out branch) and does not suppress the PR; neither does the `branch:current` ship forwards to `sassy-commit`.

**How to obtain it.** Before the gate, in both `mode:manual` and `mode:auto`, dispatch one dedicated probe `worker`: run the `sassy-setup` skill's `scripts/detect.sh --branch` with **no `--policy`** and return `configured`, `head`, and the upstream (or that none is set). `configured: current` means the current policy applies. Never take the policy from the commit worker: it runs with the forwarded `branch:current` and always reports `policy: current`.

**Subagent-maximal by design.** The orchestrator delegates every heavy step (docs, tree reads, git, gh) to subagents and only receives compact summaries. It never reads diffs, file contents, or the tree itself.

**Harness.** Loading another skill, dispatching an agent, and any command you hand the user follow the `sassy-setup` skill's `references/harness.md`. Read it once per run, before the first of those.

**Ticket identity.** A run may carry one ticket: a plan's `ticket`, `ticket_url`, `ticket_tracker`, and `ticket_source` frontmatter keys plus its `**Agreed scope:**` line, or the five fields the caller passed for a brief. Before the review gate, load the `sassy-ticket` skill's `references/reread.md` with it and take its answer into the gate summary — the ticket, its URL, and the agreed scope. A conflict or an unreadable ticket pauses the close-out before anything is committed, pushed, or opened (D25). With no identity, the close-out is unchanged and nothing ticket-related is added to the summary. The branch already carries the name it was cut with, and the PR will link the ticket per `sassy-commit-push-pr`; ship neither renames a branch nor invents a closing keyword.

**Ticket closeout.** Ship owns the one ticket update: after step 5 has produced a PR URL or pushed commit, step 6 loads `references/ticket-closeout.md` and posts one factual summary, deduplicated, with the delivery link and only the artifacts the user separately approved. The PR is the source for its own state, so a later merge is never posted as a second update. A failed or uncertain write leaves the delivery exactly as it is and reports the ticket closeout incomplete with the prepared update for retry. With no identity, step 6 does not run.

## Target — resolve it once

A staged plan is not a delivery target. Resolve it as a plan, never a brief: send a `draft` back to `sassy-plan` and an `active` plan to `sassy-work` to land it in the selected checkout.

What is being closed out is decided once, at the start, and every later step takes the answer from here instead of re-deriving it: the gate's summary, the commit's file list, the babysit overrides, and the closing report all differ by target, and deciding them separately is how they drift apart.

| Target | Detected by | Read | Writes back |
|---|---|---|---|
| Brief or topic | the argument is a brief or topic, not a plan path or a staged plan, per the `sassy-setup` skill's `references/plan-resolution.md` | `references/brief.md` | nothing |
| Plan | a resolved plan with no `slice`/`goal` frontmatter keys | `references/plan.md` | the plan's `status: done` |
| Slice | a plan whose frontmatter carries `slice` and `goal` | `references/slice.md` | `status: done`, and that slice → `Shipped` in the parent `goal.md` |

The frontmatter keys are the answer; the directory convention — a plan inside a goal folder — is only the fallback for a plan written before those keys existed. The caller never has to declare the target, and a `kind:` token is not a thing this skill accepts. Read exactly one of those three references, and only that one.

**What a document target writes back.** The close-out sets the plan's `status: done` in the same edit that step 4 commits, so the status is part of that commit and lands in history beside the work it closes. It is written before the commit runs, so that commit carries it. A commit or snapshot that fails leaves the edit uncommitted on disk: report the failure, stop, and never report the plan as closed on a commit that did not land — the on-disk `done` is a leftover to be re-committed by the next run, not a state to trust. Ship is the sole writer of `done`, not of the key. It writes it only when every phase row in the plan's tracking table is `Done`: a mid-plan close-out — two phases shipped of five — leaves the plan `active`, which is the honest reading. The precondition comes from the table, never from the caller's say-so. A plan whose phases are all `Done` but which was never closed out therefore stays `active` until someone ships it, and the next `sassy-ship` closes it out.

**Never close out a draft.** `status: draft` means the plan is still being grilled. Refuse in one line and send the user back to `sassy-plan`. Ship never writes `active`, and never finishes a half-written plan. A plan with no `status` key predates the contract and counts as `active`, a rule `sassy-plan`'s `references/plan-format.md` owns. A plan already `status: done` is not closed out twice: report it as already closed and stop, naming the commit that closed it. The one exception is a slice whose plan is `done` but whose `goal.md` row has not reached `Shipped` — an interrupted close-out — where ship writes only that slice row and stops, since the plan half already landed.

## Steps (in order)

1. **Review gate.** In `mode:manual` only: present a compact shipping summary — the plan or topic, the changes from the cycle results, the docs the close-out expects to write, **each dogfood run it relies on named with its repo and run id — `reports/<repo>/<run-id>/` in a workspace, `<run-id>/` in a repo, never one anonymous report directory** — the branch/PR target, the ticket identity and its re-read result when the run carries one — including that opting into the ticket run authorizes **one** close-out comment after delivery, and naming any artifact that will need its own upload approval — the babysit options, the target's own summary lines from its reference — for a slice, the `goal.md` change (slice → `Shipped`) and that babysit will not merge — and **the hooks resolved for this run's head — point, skill, and args — or that none are declared** — and wait. Under `commit.branch: current`, state instead "commit + push to `<head>`, no PR", that no PR, babysit, merge, or `hooks.pr.*` (`before_create`, `after_create`, `before_merge`, `after_merge`) will run, and **the `hooks.push.after_push` entries resolved for `<head>` — skill and args — or that none are declared**. In `mode:auto`, skip this gate.
2. **Compound (conditional).** If the work produced a qualifying learning, dispatch a `worker` whose task is: *load the `sassy-compound` skill and follow it with `mode:auto`* — with a compact learnings brief (the solved problems, root causes, and solutions taken from the cycle results, not from re-reading the tree). It always gets `mode:auto` because ship's own gate already covered the approval. Skip cleanly when nothing qualifies, and skip entirely when `knowledge.write` is `false`.
3. **Docs.** Dispatch a `worker` whose task is: *load the `sassy-docs` skill and follow it in `mode:review`* — with the target path or topic, the change summary taken from the cycle results rather than re-read from the tree, the document set from `artifacts.*`, and this run's scope. It reports every stale claim, fixes it, and writes a handbook when the change is independent enough that a teammate would need a handover. It always gets the change summary: an auditor re-deriving the change from the tree disagrees with the document for the wrong reason. Skip cleanly when the change is trivially small and touches no documented surface, and skip entirely when the caller's `steps:` omits `docs`.
4. **Commit or snapshot.** After the review gate — never before it — the docs and any remaining code become durable.

   **Before anything is persisted, check the plan's `Auto` QA rows.** If the plan carries any and one is not `Done` from a passing `sassy-dogfood` report, stop here: report the outstanding rows, each run's path named with its repo, and what it would take to prove them. Ship never commits, pushes, or opens a PR behind an unproven automated row, and never runs the recipe itself — proving is `sassy-work`'s step, and re-running it here would let a red row reach a commit by being retried instead of fixed. A brief and a plan with only `Manual` rows skip this entirely.
   - **`git.repo` is a remote.** Dispatch a `worker`: *load the `sassy-commit` skill and follow it with `branch:current`*, naming that the commit must include the plan and its `status` change, any new solutions docs, the concepts file, `AGENTS.md`, and any doc step 3 wrote — resolved from `artifacts.*`, never hardcoded. The branch already exists: `sassy-work` cut it before the first change, so the docs belong on it with the phase commits. It returns the hash and subject.

     **Ship never creates the branch.** Outside `commit.branch: current`, a head on a base branch with unpublished commits is a mis-run — `sassy-work` was supposed to cut before touching code. Ask the commit worker to return `state` and `unpublished` from the `sassy-setup` skill's `scripts/detect.sh --branch`, and stop and ask if they show a base with a non-zero count. Never relocate commits silently, never push to the base. Under `commit.branch: current` this check does not fire: unpublished commits on the head are simply pushed along with the close-out commit.
   - **`git.repo: workspace`.** Commit code inside each affected repo on the run's shared branch — cut once at the start of the run, `branch:current` from then on — then run `.sassywares/workspace/snapshot`. The snapshot is the workspace's commit and it runs every time, right after approval. A missing or outdated `.sassywares/workspace/snapshot` is a blocker: report it and say to run `sassy-setup`.
   - **`git.repo: none`.** No commit exists here. Report that the work is not persisted and stop.
5. **PR, or push.** Under `commit.branch: current` in a `remote` repo, skip the PR: dispatch a `worker` to push the head to its upstream with `git push` (upstream set), or `git push -u <remote> <head>` when the head has no upstream — never force. On a non-fast-forward rejection, stop and report; fetching or rebasing is a stop-and-ask. Return the pushed hash and `<head>`. In a workspace, push each affected repo in `repos` order, stop at the first rejection, and return a per-repo table (pushed / rejected / not attempted); `hooks.push` is not run there — it is defined for a single `remote` repo only. Otherwise, in a `remote` repo, dispatch a `worker`: *load the `sassy-commit-push-pr` skill and follow it with `branch:current` and `babysit:off`, forwarding `base:<branch>` when the caller supplied one* (step 7 owns the babysit). It returns the PR URL. In a `workspace`, open one PR per affected repo — the same branch name in each, `--base` from that repo's own `base_map` when it carries a `.sassywares/config.yaml`, else its `repos` entry — and return a table. A touched repo missing from `repos`, or a base that cannot be resolved, is a stop-and-ask, never a guess. `none` opens nothing. The PR URL or the pushed commit's web URL is what step 6 links; a pushed hash with no browsable URL is a blocker for the ticket update, not a link. The push hooks wait for step 7.

   **The PR body carries the ticket.** When the run carries an identity, pass it with the PR worker's brief so `sassy-commit-push-pr` writes the `Related` line per the project's convention, or as a plain link when none is known. Ship never adds a closing keyword itself and never edits the ticket.

   **The PR step owns the PR hooks.** `before_create` and `after_create` run inside `sassy-commit-push-pr`, once per PR; ship neither runs nor repeats them.
6. **Ticket closeout (conditional).** Only when the run carries an identity. Dispatch a `worker`: *load this skill's `references/ticket-closeout.md` and follow it*, briefed with the five ticket fields, the agreed scope, the commit, the PR URL or the pushed commit's web URL (or that no URL exists), the change summary from the cycle results, any artifact the run can offer for upload, and any separate follow-up the run discovered. It posts at most one deduplicated update, asks before any upload, never moves ticket status, and returns the compact closeout result — plus the prepared body when the closeout is incomplete. A workspace update covers every repo that delivered; if step 5 stopped before all of them delivered or any delivered repo has no web URL, post nothing and report the closeout incomplete rather than a partial update. A failed or uncertain write never undoes the commit, push, PR, or merge; report the closeout incomplete and hand the prepared update back to the user. This step runs before the push hooks and babysit, so a blocked hook or babysit can never suppress the factual update. With no identity, skip it.
7. **Hooks and babysit.** Under `commit.branch: current`, run the resolved `hooks.push.after_push` entries (see below) — an up-to-date push counts as successful, so they run then too — and end the close-out; there is no babysit. Otherwise, with `pr.babysit` (default `true`), dispatch a `worker`: *load the `sassy-babysit` skill and follow it for the PR just created, one checkpoint*, forwarding any `merge:on|off` and `delete-branch:on|off` the caller supplied, else `pr.merge` and `pr.delete_branch`. It reports looks-ready or blocked. For a continuous watch, tell the user to run `sassy-babysit` in-session. No ticket update follows a merge.

   **Push hooks.** Resolve `hooks.push.after_push` for the pushed head per `references/config.md` in the `sassy-setup` skill; empty means skip. Run each entry in declared order, one `worker` each: resolve each name from this run's project context through the configured root with `detect.sh --root <context> --project-skill <name>` and give the worker that returned path to load and follow with the entry's args — never a personal or harness-discovered skill — briefed with the standard hook brief from `references/config.md` plus the pushed hash and upstream. A missing or unsafe skill or resolution error naming the skill and boundary, or a `blocked` result, stops the close-out and is reported; `needs-decision` is surfaced to the user and the close-out stops there, as with babysit and `sassy-commit-push-pr`. What an `after_push` hook may write is the contract in the same reference. The final report says "no PR — hooks.pr.* skipped" plus the push-hook outcome (ran: <names> / none declared / stopped at <name>), in `mode:auto` too.

   **One PR per run.** Babysitting a workspace fan-out means one `sassy-babysit` run per PR, and a fan-out is never auto-merged: `pr.merge` and `pr.merge:on` apply to a single-PR run only. A multi-repo merge needs an explicit per-PR say-so.

## Rules

| Rule | Requirement |
|------|-------------|
| Unproven rows stop the close-out | A plan's `Auto` QA row that is not `Done` from a passing dogfood report stops ship before anything is persisted. Ship never runs the recipe itself. A workspace cover is N runs: each is named with its repo and run id, never quoted as one report path. |
| Review gate | `mode:manual` (default) presents the summary and waits before any write, commit, push, or PR. |
| No review | `mode:auto` runs the close-out with no approval gate. Never toggled by the skill. |
| All-or-nothing gate | In `mode:manual`, nothing is written until the gate is answered. |
| Delegate everything | The orchestrator runs no git, gh, or file work itself. |
| Conditional docs | Compound is skipped when nothing qualifies. Docs always runs `sassy-docs` in `mode:review`, and is skipped only for a change that touches no documented surface. |
| One target | The target is resolved once, from the plan's frontmatter, and its reference is the only one read. Never re-decide it mid-run, and never ask the caller to declare it. |
| Never close out a draft | A `draft` plan is refused and sent back to `sassy-plan`. `done` is written only when every phase row is `Done`, in the step 4 edit so it is part of that commit. |
| Docs in the commit | New docs and pointer lines ship in the same change. |
| One branch | The branch is cut once, before the first change, by `sassy-work` (unless `commit.branch: current`). Ship and its docs commit land on it. |
| Never create the branch | Ship never cuts a branch. Outside `commit.branch: current`, a head on a base branch with unpublished commits is a stop-and-ask, decided from the commit worker's `state` and `unpublished`. |
| Never default | Never push directly to the repo base branch — except under `commit.branch: current`, an explicit opt-in, where ship pushes the checked-out branch (base or not) to its upstream, never forced. |
| Current policy | `commit.branch: current` means commit + push, no PR: no `sassy-commit-push-pr`, no `hooks.pr.*`, no babysit, no merge; `hooks.push.after_push` still runs (step 7). A non-fast-forward push is a stop-and-report; in a workspace the push stops at the first rejected repo. |
| Snapshot after approval | In a workspace, the snapshot runs every time, immediately after the commit approval — never before it, never skipped. |
| One PR per run | `pr.babysit` and `pr.merge` are single-PR. A fan-out gets one babysit run per PR and no automatic merge. |
| Hooks are visible | The gate names every hook this run will trigger, `hooks.push` entries included. A hook that runs unseen is a side effect nobody approved. |
| Ticket identity is re-read, never rewritten | A carried ticket is re-read before the gate and named there; a conflict or unreadable ticket pauses the close-out. Ship invents no closing keyword, edits no ticket scope, and moves no status. |
| One ticket update | A run with an identity posts at most one close-out update, after the delivery link exists and before push hooks or babysit. It links the PR or the pushed commit, never claims a merge, and no later merge session posts another. |
| Dedupe before every write | The update carries a delivery-scoped dedupe key and marker; an existing match is reported, not reposted. A first post with no comment listing is allowed; a retry without the dedupe check is not. |
| Uncertain is not a retry | A missing or unparseable result means the comment may exist. Ask, and reuse the same dedupe key on any retry. Never post twice in one run on a guess. |
| Uploads are separately approved | Every artifact has its own approval, even under `mode:auto`. Declined, unsupported, or failed uploads post the text update and are reported as omitted. |
| Incomplete is reported | A failed, uncertain, or unreadable-ticket post leaves the commit, push, PR, and merge untouched, reports the ticket closeout incomplete, and hands back the prepared update for retry. |
| Follow-up needs its own draft | A discovered separate issue is offered as its own ticket only with a full draft and approval; declining or failing changes nothing about the delivery. |
| One owner per hook | `before_create` and `after_create` belong to `sassy-commit-push-pr`; `before_merge` and `after_merge` belong to `sassy-babysit`; `after_push` belongs to ship (step 7). Ship never re-runs the first four. |
| Compact I/O | Receive hashes, URLs, and one-line statuses only; never paste diffs. |

## Context and token discipline

- Hand each subagent a short brief plus the path of the skill to follow; the subagent reads the skill and the tree in its own context.
- Return only the PR URL (or the pushed hash and "no PR — hooks.pr.* skipped"), commit hash, doc paths, a one-line babysit status, and the one-line ticket closeout result when the run carried an identity. The prepared update is included only when the closeout is incomplete.