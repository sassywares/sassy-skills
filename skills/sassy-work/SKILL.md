---
suite: sassy-skills
artifact: skill
generated_by: sassy-work@0.19.0
name: sassy-work
description: >-
  Run a sassy plan — every phase then ship by default, or one phase at a time
  with mode:phase — or one settled in-context brief. Delegates each phase to
  sassy-cycle, commits at every phase boundary, gates on code approval plus QA,
  turns feedback into a plan revision, and closes out via sassy-ship. The
  orchestrator only coordinates.
argument-hint: "<plan path | brief> [mode:ship|phase] [phase:<n>] [branch:infer|current|new] [worktree:on|off] [review:logic|surface|none]"
---

# Sassy Work

**Outcome:** every phase not `Done` run through `sassy-cycle`, each committed at its boundary, gated on code approval plus its QA rows — and in `mode:ship`, closed out by `sassy-ship`. Feedback at a gate becomes a revision on the plan, never a pile of edits on a dirty tree.

## Modes

| Mode | Runs | Gates | Ends with |
|---|---|---|---|
| `mode:ship` *(default)* | every phase not `Done`, in order | once, after the last phase | `sassy-ship` |
| `mode:phase` | one phase — the first not `Done`, or the one `phase:<n>` names | after that phase | a report |

Both modes run **one process**; only the gate's position differs. `phase:<n>` is a selector, never a stopping mode: `mode:ship phase:2` starts at 2 and runs to the end, `mode:phase phase:2` runs phase 2 alone.

**The orchestrator does not do work.** Read the plan, dispatch `sassy-cycle`, dispatch the commits, follow `sassy-plan mode:revise` when a gate sends something back, and report. Never read source or edit code.

**Config.** Resolve `.sassywares/config.yaml` (nearest, walking up) per the `sassy-setup` skill's `references/config.md`. Precedence: explicit token > session instruction > config > skill default. `git.repo` decides what a phase commit does, `artifacts.plans` decides where the plan lands for execution, `commit.branch` decides whether this run needs its own branch, and a `worktree:on|off` token answers the checkout question `branching.md` asks at step 6. The token outranks config but never widens what `worktrees.enabled` allows.

**Ticket identity.** A run may carry one ticket, from a plan's `ticket`, `ticket_url`, `ticket_tracker`, and `ticket_source` frontmatter keys or from the five fields `sassy-ticket` returned for a brief. Before the branch is resolved, load the `sassy-ticket` skill's `references/reread.md` with that identity: it re-reads the ticket, compares its id and scope with what the run carries, and pauses on a changed or unreadable ticket. Its optional `branch` field — the tracker's own name — goes straight to `branching.md`, which validates it and any ticket id as a non-base ref before either can name a branch. Then name the branch per `branching.md`; a ticket can decide the name, never an existing branch's name. With no ticket identity, do nothing different.

The identity follows the run to the close-out: pass it, with the agreed scope, to `sassy-ship`. Posting a ticket update is not this skill's step and is not implied by carrying the identity.

**Harness.** Loading another skill, dispatching an agent, and any command you hand the user follow the `sassy-setup` skill's `references/harness.md`. Read it once per run, before the first of those.

## Input

- **Plan input** — a staged or repo plan path, resolved per the `sassy-setup` skill's `references/plan-resolution.md`: a directory whose `plan.md` is the plan, or a legacy flat `.md` file. Both shapes are legal forever, so never refuse one for being flat and never migrate it just to read it. Read the frontmatter `status` first: `draft` → refuse and send the user back to `sassy-plan`; `done` → refuse, because running a closed plan means reopening it through `sassy-plan`; `active` → run; no `status` key → run, since it counts as `active` (`sassy-plan`'s `references/plan-format.md` owns that rule). Take `mode:` and an optional `phase:<n>`.
- **Writing a plan is a write path.** Marking a phase `In progress` or `Done`, recording a QA result, or sealing a revision migrates a legacy flat plan first — `git mv` into `<type>-<slug>/plan.md`, no other line changed; create `revisions/` only when opening a revision — in the same commit as the write, per `plan-resolution.md`.
- **Brief input** — anything else. One settled brief, run once, never revised (see **Brief input**).
- **Ticket entry on a brief.** Before the branch is resolved, a supplied ticket reference — or a configured `tickets.tracker` with no ticket supplied — enters through the `sassy-ticket` skill: it reads or offers a ticket and returns its identity and agreed scope. With neither, run the brief exactly as usual and make no offer. A plan input does not re-offer; its ticket was settled where the plan was made, and its frontmatter is the record.

If an explicit plan path does not resolve, stop and report it; don't silently treat a stale staging path as a brief or create a replacement plan.

## Review tier

A phase's `**Review:**` line names its change tier — `logic`, `surface`, or `none` — per the `sassy-plan` skill's `references/plan-format.md`. Pass it to `sassy-cycle`. A `review:` token overrides it; without either, the cycle detects the tier from the work. The tier decides the quality agents, so it is never a reason to skip the gate.

A **revision** inherits no tier from the phase it amends. When its items reach code, `sassy-cycle` classifies the actual correction rather than the phase tier: a bounded correction takes the focused correction path (ordinary fixes use one worker, a compatible batch shares one; high-risk or uncertain risk gets a focused independent reviewer); if boundedness cannot be established it runs the normal cycle at the tier its own files earn, so a reworded `Done when` in a `logic` phase is `surface` — the reviewer alone — while an item that reaches a core-code path is `logic`. The phase's tier describes building the phase, not amending it.

## The process

**A commit lands at every phase boundary, before any gate.** That is what makes a revision's diff exactly the revision: feedback always arrives on a clean tree.

1. **Load.** Read the plan and its Phase tracking table; read only the current phase's section. Resolve `mode`. Read the plan's revisions: an `open` revision with `confirmed: true` — or a legacy `open` with no `confirmed:` key — is accepted and executable once its `depends_on` prerequisites are applied or otherwise satisfied; an `open` revision with `confirmed: false` awaits its interview or confirmation through `sassy-plan mode:revise`; a `blocked` revision awaits the rescope-or-reconsider decision for its dropped prerequisite; a `dropped` revision is history only. Name any unconfirmed, blocked, or unresolved-dependency revision and its pending question, but never implement it and do not let an unrelated sibling stop ordinary phase work or a confirmed independent revision. For a staged slice, check the parent goal's status, the slice row, and any goal revision touching that slice per `plan-staging.md` before resolving the branch; a `draft` goal, a settled `done` goal, and the one-slice-in-flight gate still stop the run. If the selected phase is already `Done`, skip to the next (or stop, in `mode:phase`). If it is `In progress`, an earlier run was interrupted — ask once whether to resume at the gate or re-run its cycle, and take the answer.
2. **Re-read the ticket, then resolve the branch — before touching code.** If the run carries a ticket identity, follow `sassy-ticket`'s `references/reread.md` now: an unchanged ticket continues, and a conflict or unreadable ticket pauses here rather than mid-phase. Then follow the `sassy-setup` skill's `references/branching.md` with this run's `branch:` and `worktree:` tokens. Cut it now, not at commit time. In `mode:ship` the branch is cut once and every phase commits onto it. `stop-and-ask` stops the run here. When the decision took a checkout, every brief dispatched from here names its absolute `WT_PATH` (or `WW_PATH` for a selective workspace, with each selected repo under it) and every dogfood run uses that path and `WT_NAMESPACE`. For a workspace with `worktrees.enabled: true`, decline/`worktree:off` continues in the primary checkouts; an accepted offer uses the confirmed working/supporting/exclusion selection, runs the workspace toolbox’s `create`, and verifies the identity before any plan landing or cycle. A partial or drifted workspace stops here rather than being reported ready.
   **Land or rebind the plan once, before the cycle.** Follow the `sassy-setup` skill's `references/plan-staging.md` in the selected checkout. This applies to the branch chosen by policy as well as an explicit current-branch choice, even on `main`. A refusal or collision stops before implementation. From here on, use and report the landed plan path; later phases do not repeat the transfer.
   **Before-start hooks.** Once per invocation, after branch resolution and plan landing, resolve `hooks.work.<head>.before_start` per the `sassy-setup` skill's `references/config.md`, before the first cycle. Name the resolved entries in order, with their args — or say none is declared — before dispatching anything, so the steps are visible before they run. Then dispatch one `worker` per entry, sequentially: load the named project skill and follow it with its verbatim args and the before-start brief from that reference. This applies to created, reused, and current branches. Stop before implementation on `blocked`, a missing skill, or `needs-decision`; report the result. No entries means no action.
3. **Run the cycle.** Set the phase `In progress`, then load `sassy-cycle` with: work brief = the phase's goal, work items, and `Done when`; intent reference = the plan path and phase; review tier as above. On `blocked`, set the phase `Blocked` and stop.
4. **Commit the boundary.** The cycle's `done` is the boundary: commit the phase's code and the plan's status edit via `sassy-commit` (`branch:current`), naming the phase in the subject (`feat(auth): sign-in pages (P2)`), per `git.repo`:
   - **A remote** — dispatch a `worker`: *load the `sassy-commit` skill and follow it with `branch:current`*, naming the phase's code, the plan update, and any goal files landed with this phase. It returns the hash and subject.
   - **`workspace`** — a `worker` per affected working repo commits on the run's shared branch; supporting repos are never committed or shipped. A root snapshot is taken only from the original primary workspace, never from a selective/managed root (which refuses) and never with linked repos in the payload. In a selective workspace, reuse the approved reconciliation preview/apply at ship time rather than bypassing it: unreconciled copied root files stay pending for standalone or ship approval and block snapshot. In the primary workspace, `.sassywares/workspace/snapshot` records the plan, QA results, and docs at the root as before. A missing snapshot script or reconcile helper is a blocker: say to run `sassy-setup`.
   - **`none`** — nothing is persisted; report that and stop. Nothing follows an uncommitted phase.

   A boundary commit is a **checkpoint, not an acceptance**. It records what was built; whether it is accepted is the gate's decision, and `Done` is the gate's word alone.
5. **`mode:phase` — prove and gate now.** Prove the phase's `Auto` rows with `sassy-dogfood` in `mode:run` (a `failed` verdict is a failed QA row → the focused correction rule under **Resolving the gate**, never a blind re-run of the phase's initial cycle; a `class: env` verdict stops the run with the toolchain named). Then present the gate below. `mode:ship` skips this step and continues to step 1 for the next phase.
6. **`mode:ship` — the end gate.** After the last phase, prove every `Auto` row across every phase that changed, then present one gate carrying all of them.

## The gate

Report: the plan and mode, the branch and its start point, each phase's status, what changed per phase, findings raised and what each single fix pass did with them (self-reported — the cycle does not re-review), the simplifications applied or skipped, the validator grade (or that it did not run), the reviewer summary, and the reviewers' suggestions as options the user may pick. For every accepted revision or QA correction, report the path the cycle chose and its reason — focused correction (ordinary, or high-risk/uncertain with a focused independent reviewer) or normal cycle — its risk, any escalation or `needs-decision`, and its own outcome even when revisions shared one worker batch; report focused-reviewer findings and anything left open. List the failed QA rows addressed and re-proved (only those rows, never a whole-suite claim). Then give the QA checklist verbatim — row ID, check, `Mode`, for `Manual` how to run it and what passing looks like, for `Auto` the verdict and run id — with unreported rows `Pending`. Ask for both decisions: code approval (or the changes wanted, including any suggestions picked) and the result per `Manual` row. Wait.

Read the plan's `qa` key: `qa: off` means no QA gate, and no key means every phase's table is part of it. Never invent, enable, or disable QA. A plan's `Auto` rows exist only because `dogfood.enabled` is `true` and the row names a recipe section with a `Prove it:` step, per the `sassy-setup` skill's `references/dogfood.md`. Never edit the recipe to turn a red run green — propose the diff and ask.

## Resolving the gate

- **Code approved and every QA row passes** → write the QA results (`Manual` with the user's notes, `Auto` with the verdict and run id) and the phases' `Done` in one plan edit; commit that plan-only edit with the next boundary commit, or on its own (`chore(plan): P<n> done`) when the run ends here. In `mode:ship`, continue to the close-out; in `mode:phase`, report and stop.
- **Code approved, `Manual` rows pending** → tick nothing, mark nothing `Done`, commit nothing further. Report which rows are outstanding and the command that resumes (`sassy-work <plan> mode:phase`).
- **Changes requested** → **go through the plan, not around it.** Load `sassy-plan <plan path> mode:revise` with the user's words verbatim. It splits one message into one revision per coherent, independently decidable change, opens each as `open` before asking anything, interviews and confirms consequential amendments before applying them, and returns every revision path with its status and outcome. Never answer for the user. Act only on accepted revisions — `confirmed: true`, or a legacy `open` without a `confirmed:` key — whose dependencies are resolved and which are not blocked or dropped; leave an unconfirmed `open` or blocked revision untouched and report its pending question. Then act on each accepted revision independently — never on the message as a whole — and split on what that revision's items touch, never on how small the turn felt:
  - **Plan files only** — the revision's items append to a `Done when`, record a decision, withdraw a phase, or advance/annotate a `## Sketches` reference without changing approved requirements, so `mode:revise` already made every edit there is once confirmed (or on the short path). Commit `plan.md` with that revision and return to the gate. No cycle runs: there is nothing to implement, and reviewing the revision against itself proves nothing. The seal follows in the next commit that touches the plan — the gate's `Done` edit or the close-out — naming the commit that applied it, because a file cannot carry the hash of the commit that writes it.
  - **Anything else** — the revision's items reach code. Pass all accepted code-reaching revisions together as corrections to `sassy-cycle`, each labeled with its revision ID and the plan as intent reference, with **no inherited tier** (see Review tier above). The cycle classifies each actual correction: a bounded correction takes the focused correction path without asking permission, compatible approved bounded fixes share one worker dispatch while each revision keeps its own record and result, dependencies run in order, differing risk levels are never mixed, and high-risk or uncertain risk gets a focused independent reviewer; a correction whose boundedness cannot be established runs the normal cycle at the tier its own files earn; one that expands an agreed decision or meaningful cost returns `needs-decision` and is not implemented. Commit the applied code with those revisions — sealing each applied revision in the same commit, with its own recorded result even when batched — and return to the gate. A `needs-decision` revision stays unapplied and open: put its scope, decision, or cost question to the user and implement nothing for it.
  - **Unconfirmed, dropped, or blocked** — an `open` revision with `confirmed: false` is not accepted yet: leave its document lines untouched and report its interview or confirmation question. A `dropped` revision is history only: implement nothing and leave its document lines untouched. An accepted revision whose `depends_on` includes a dropped revision is `blocked`: implement nothing, explain the dependency, and put the rescope-or-reconsider question to the user. Never silently drop it, widen it, or implement around it; a confirmed revision whose prerequisite is unconfirmed or otherwise unresolved waits rather than executing out of order.

  An unconfirmed, dropped, or blocked sibling never blocks a confirmed revision that does not depend on it; each revision carries its own outcome. Nothing is ever edited straight into the working tree, and no change is made without a revision saying what it replaced.
- **A QA row fails, with no change requested** → load `sassy-cycle` on corrections with the failing rows as findings and the phase and plan as the intent reference. It classifies them as bounded corrections, batches compatible ones, adds a focused independent reviewer for high-risk or uncertain risk, and reports any expansion as `needs-decision` (stop and ask; implement nothing). On `done`, re-prove **only the addressed failed QA row(s)** — the named recipe section/check for an `Auto` row, or ask the user only for that `Manual` row — and present the gate again. Do not re-run the whole QA suite and do not dispatch another review cycle to prove a QA fix; the cycle's result lists the addressed rows under `QA to re-prove`. A row failing twice is `Blocked` with the reason and stops the run.

Change requests have no cap — each one is the user's call. A revision that changes a phase already `Done` is also the user's call: put that one question to them rather than reopening it yourself.

## Close-out

In `mode:ship`, on both gates passing, load the `sassy-ship` skill and follow it. Do only the close-out steps the user approves. Babysit options (`merge:on|off`, `delete-branch:on|off`) are forwarded to `sassy-babysit` through `sassy-ship`. The branch from step 2 already carries the work, so ship commits and opens the PR on it and never creates one. Under `commit.branch: current`, ship pushes the checked-out branch to its upstream and skips the PR, `hooks.pr.*`, babysit, and merge. Pass the run's five ticket fields — id, URL, source, tracker, and agreed scope — so ship re-reads it before its gate and links it in the PR.

## Brief input

When the argument is not a plan path, it is one settled brief — one cycle, not several.

1. Enter ticket work first when the brief carries a ticket reference or the project has `tickets.tracker` configured, per **Ticket entry on a brief** above, and keep the five returned fields as the run's identity. Re-read it per **Ticket identity**, then resolve the branch and run the before-start hooks exactly as a plan path does, before the cycle runs.
2. Run one `sassy-cycle` with the brief as the work brief, its decisions and done-when as the intent reference, and this run's `review:` token as the tier.
3. Commit at the boundary, with the brief's outcome as the subject.
4. Present the code approval gate — no QA checklist, because a brief has no plan. Approve → `mode:ship` closes out through `sassy-ship`, `mode:phase` reports and stops.
5. **A brief is never revised.** Its first change request **promotes it to a plan**: open a one-phase plan through `sassy-plan` in the project store, holding the already settled brief as P1, `status: active`. Follow `plan-staging.md` to land it in the checkout already chosen in step 1, without a second branch decision. Then use the landed path to record the request as `R01` with `sassy-plan mode:revise`. From that point it is a plan like any other, and the promotion is reported rather than assumed. This is why a brief leaves no directory behind: nothing throwaway becomes a ledger, and nothing gets revised without one.

## Hard rules

| Rule | Requirement |
|------|-------------|
| Orchestrator only | Delegate all implementation and quality work to `sassy-cycle`. |
| Ticket identity is explicit | Carry all five fields — id, URL, source, tracker, and agreed scope — in run context, or as the plan's frontmatter keys plus its `**Agreed scope:**` line; re-read at execution and hand it to ship. Never reconstruct it from a branch or a pasted body. |
| Ticket-less is unchanged | With no identity, no re-read, no branch rule, and no PR line load: the run behaves exactly as before. |
| Branch before code | Resolve the branch per the `sassy-setup` skill's `references/branching.md` before the cycle runs. A base branch is used only when the current-branch policy chose it. |
| Before-start hooks | Run resolved `hooks.work` before the first cycle on every invocation, including brief and resumed runs; report what ran or where it stopped. |
| Checkout from the branch decision | When the decision took a checkout, every brief names the absolute `WT_PATH` or `WW_PATH`, and the primary checkouts stay read-only; `branching.md` owns that contract. A declined workspace offer changes nothing. |
| Commit at every boundary | Commit each phase before any gate. A checkpoint is never an acceptance; in a selective workspace, commit each working repo on the shared branch and never snapshot the selective root or reconcile without approval. |
| Gate before `Done` | Never mark a phase `Done` before the user approves the code and every QA row for it is `Done`. |
| Revisions, not edits | Feedback after the read-back goes through `sassy-plan mode:revise`, split into one revision per coherent change; a replaced line is quoted in the revision that replaced it. Only confirmed revisions are applied or implemented; dropped, blocked, and unconfirmed revisions are never implemented. |
| Focused corrections by actual change | Classify code-reaching revisions and QA findings by the actual correction and risk, never by the phase tier. Batch only safely compatible approved bounded fixes with dependencies and differing risks respected; preserve each revision's own record and result. High-risk or uncertain risk gets a focused independent reviewer; expansion stops with `needs-decision`; there are no recursive review loops. |
| QA rows follow their mode | Tick a `Manual` row only from the user's explicit confirmation, an `Auto` row only from a passing dogfood report; keep unreported rows `Pending`; a failed row is a correction. Re-prove only the addressed failed row(s), never the whole suite or another review cycle. |
| Modes are not scopes | `mode:ship` and `mode:phase` decide where the run stops. Neither ever widens what the plan asked for. |
| One process | There is one executor. No second skill, alias, or copied step list runs a plan. |
| Handing off is the user's | Never write a handoff or suggest one. The run ends at its report. |

## Failure handling

- A revision is `blocked` by a dropped prerequisite, is `open` with `confirmed: false` awaiting interview/confirmation, or depends on an unresolved prerequisite → implement nothing for it, report the revision status and the question the user must answer, and continue only with independent revisions that are confirmed. A legacy `open` revision without a `confirmed:` key counts as confirmed.
- `sassy-cycle` returns `blocked` → mark the phase `Blocked`, stop, report the findings and diagnostic.
- `sassy-cycle` returns `needs-decision` → stop, report the decision, scope, or cost the revision expansion needs, and wait for the user; implement nothing for that revision.
- `sassy-commit` fails or leaves the phase uncommitted → stop and report; never gate, revise, or close out on top of uncommitted work.
- QA stays pending, or a row fails twice → keep the phase `In progress` (or `Blocked` with the reason) and report. Never commit a pass you did not hear or prove.
- The validator returns **Blocked — insufficient grounding** → a real blocker; do not advance.
- Ambiguous or unsafe failure → stop and ask.
