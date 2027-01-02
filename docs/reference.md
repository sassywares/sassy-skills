# Starcrew skill and workflow reference

- [Why this suite](#why-this-suite)
- [Quick start](#quick-start)
- [Skills](#skills)
- [Workflows](#workflows)
  - [From idea to ship](#from-idea-to-ship)
  - [From goal to done](#from-goal-to-done)
  - [From bug to ship](#from-bug-to-ship)
- [Gates and controls](#gates-and-controls)
- [Branching](#branching)
- [Configuration, permissions and extensions](configuration.md)
- [Terminal commands](terminal.md)
- [First run and installation](../README.md#installation)

## Why this suite

Starcrew uses the Agent Skills format. Your coding agent (sometimes called a harness) must support `SKILL.md` workflows and the capabilities each job needs. Where harnesses differ — how one skill loads another, how agents are dispatched, which command the user types — the skills follow one shared reference, `starcrew-setup`'s `references/harness.md`, instead of assuming a harness. The five canonical role definitions — `scout`, `worker`, `reviewer`, `simplifier`, and `validator` — ship inside `starcrew-setup` under `assets/roles/` as harness-neutral assets with the shared grounding contract. They arrive with the normal suite install and need no second download. They are not native agent registrations by themselves: `starcrew-setup` consults the running harness's documentation, resolves the effective roles across its applicable scopes, previews any additions, and writes only approved, genuinely missing definitions — never overwriting or shadowing an existing one, guessing a path, editing harness settings, or substituting another agent.

It covers the whole path from a rough idea to a shipped PR, and from a bug report to a verified fix — without giving up human control at the moments that matter.

- **Lean.** Skills are indexes and workflows, not documentation dumps. Detail moves into `references/` only when it is conditionally needed.
- **Explicit.** Choose whether to start work. Skills can invoke other skills within the workflow you chose; for example, running a whole plan includes close-out after you accept the work. Ship review still waits by default.
- **Controlled.** Code approval, QA — manual and proved — and ship review are visible gates that all run in sequence. Mode tokens are opt-in per skill: `mode:manual` (default) and `mode:auto` on `starcrew-ship` and `starcrew-compound`, `mode:return` on `starcrew-review`, `starcrew-simplify`, and `starcrew-validate`, `mode:review`/`mode:handbook` on `starcrew-docs`, and `mode:write`/`mode:check` on `starcrew-strategy`; work takes `mode:ship`/`mode:phase` and debug takes none; `starcrew-goal` takes one mode per step of a goal (`write`, `revise`, `next`, `check`, `close`).
- **Anchored, never vetoed.** Direction is written down once, in a strategy at `artifacts.strategy` (default `docs/strategy.md`), and read only where direction is decided — a plan, a goal, docs review, and setup's check. It changes the question a run asks and never blocks one: a missing strategy is a note and a `draft` one is an action, never a gate, and no executor reads it. Both exit 0 and neither blocks a run.
- **Reliable.** Work runs through `starcrew-cycle` with separately dispatched roles for implementation, review, simplification, validation, and fixes — at the depth the change tier needs. Bounded corrections to already-reviewed work take a focused path, batching compatible fixes, with a focused independent reviewer for high-risk or uncertain risk and no recursive review loops. Accepted revisions run through one deterministic scheduler in `starcrew-work`: one coherent revision per worker by default, a tiny 2–3 ordinary low-risk same-area exception, and a hard cap of 3 on any revision worker brief.
- **Portable.** Shared workflows defer invocation, discovery, dispatch, permissions, and parallel execution to the running harness's documented capabilities. They stop honestly when a required capability is unavailable instead of substituting a fixed command, a native tool requirement, or a generic agent, and never count inline or instruction-only work as independent or enforced. Role instructions are harness-neutral assets delivered by the suite install.
- **Context-efficient.** Orchestrators coordinate; subagents do the heavy reading and return compact results.
- **Checkpoints and acceptance are separate.** Work on a Git branch commits a checkpoint at each phase boundary **before** the approval gate. That does not mean you accepted or shipped it.

## Quick start

Examples show requests to your coding agent, **not shell commands**. If your harness uses different invocation syntax, follow its documentation for the same skill names and arguments.

Project configuration is optional: `/starcrew-setup` can detect the project and write `.sassywares/config.yaml`, so plans, learnings, and PR bases land where your repo actually keeps them; omitted keys inherit or use suite defaults. Separately, workflows requiring specialized roles need those roles ready in the running harness; installing the suite alone does not register them.

```text
/starcrew-plan Add workspace invitations
```

That discussion settles the work, then offers a pick:

```text
Settled. Pick one:
1. Done for now — ~/.sassywares/plans/<project>/<type>-<slug>/plan.md
2. Start working via /starcrew-work
```

The plan is written **while** you talk, not after: `/starcrew-plan` opens `plan.md` in the private `~/.sassywares/plans/<project>/` store (for example, `~/.sassywares/plans/shop/fix-checkout-total/plan.md`) as `status: draft` with every section heading in place, and appends each decision as its branch settles, so a compaction or a dead session costs the conversation, not the ledger. `status` flips to `active` at the confirmed read-back, before the picker ever appears, but the plan stays outside the repo until `starcrew-work` starts it. Once a branch and checkout are chosen, the full plan directory moves into that checkout's `artifacts.plans` (default `docs/plans`) and the run reports its new path. This works on the current branch, including `main`, without cutting a new one. Existing in-repo plans and goals are left where they are. Frontmatter is `type`, `status`, `created`, and `updated` (plus `qa: off` when you ask for a plan with no QA gates); the body carries intent, decisions, and per-phase QA tables. **No pick deletes the plan** — without an explicit choice, including when no human is available, execution stops. Pick 2 hands its path to the executor, so what happens next is recorded in `revisions/`, created with the first revision, instead of in a conversation that ends. Stopping there leaves an honest `active` plan you can run whenever you like: the whole plan and then the close-out,

```text
/starcrew-work ~/.sassywares/plans/shop/feat-add-workspace-invitations/plan.md
```

or one phase at a time,

```text
/starcrew-work ~/.sassywares/plans/shop/feat-add-workspace-invitations/plan.md mode:phase
```

or start from a specific phase using the landed path `starcrew-work` reported for the selected checkout (`phase:2` alone continues through later phases; add `mode:phase` to stop after phase 2):

```text
/starcrew-work docs/plans/feat-add-workspace-invitations/plan.md phase:2
```

A plan written before this shape existed is still a flat `docs/plans/<type>-<slug>.md`, and every skill reads both — a reader never converts one, and the first write to a flat plan migrates it in that commit.

### Revisions — the plan never loses what it used to say

Every turn of feedback **after** the read-back is split into one file in `revisions/`, `R<nn>-<slug>.md`, per coherent, independently decidable change, holding that change's exact words and the atomic items it splits into; when one message opens several, each keeps the full message as verbatim shared context. Related details of one decision stay together. Grouping is asked about only when genuinely ambiguous. Each item is `amend` (the outcome was right, the detail was not), `gap` (the plan and the code disagree — recorded, never quietly corrected), or `scope` (a phase is added, or marked `Withdrawn — R03`, never deleted).

Revisions are recorded immediately as `open` with `confirmed: false`, before any interview or edit. A straightforward correction takes the short path, is marked `confirmed: true`, and is applied without extra confirmation. A consequential amendment — one changing an agreed decision, scope, design, or meaningful cost, adding a dependency, or touching a `Done` phase — gets a targeted interview that shows the change, its likely consequences, and a recommendation, asks only unresolved choices, and is not applied or implemented until you confirm it; `mode:revise` then records `confirmed: true` and your confirmation in that revision before touching the document. Answers and confirmations stay in that revision's `## Interview`, so an interrupted interview resumes there without re-asking and never proceeds before confirmation. Dropping a revision records its reason and leaves the document untouched. If an accepted revision depends on a dropped one, it stays `blocked` with `depends_on:` naming the prerequisite until you rescope it or reconsider — it is never implemented or silently dropped. Unconfirmed and blocked revisions do not block a confirmed independent sibling; a legacy `open` revision with no `confirmed` key still reads as confirmed. Goal revisions work the same way in the goal's own `revisions/`, independent of any slice plan's log.

`plan.md` stays the one thing an executor reads. A line in it changes only through a revision that quotes the text it replaced (the sole non-revision append after the read-back is the active plan's first reference-only sketch link, below), and a revision moves from `open` to `applied` (or `dropped`) in exactly one edit — the same edit that fills in the commit that applied it, or records a drop with no commit. After that it is never reopened or edited: a later change to the same thing is a new file with `supersedes: [R03.2]`. A closed-out plan or goal whose status is `done` stays `done` while revisions are unconfirmed, blocked, or dropped, and reopens to `active` only in the edit that applies an accepted amendment. So the plan reads as one current document, and the reasoning behind any line is one file away, still standing. Legacy one-per-turn revisions remain readable.

A plan may also carry an optional `## Sketches` reference section pointing relatively at kept boards in its `sketches/` directory beside `plan.md`; a staged plan or goal slice keeps those boards private with it and lands the whole directory, with no separate transfer. Links use a safe relative `sketches/<file>.html` target with a portable slug filename and are validated by `starcrew-plan` before recording. During drafting `starcrew-plan` appends the link as it writes; the first reference-only attachment to an active plan goes through `starcrew-plan mode:attach-sketch` as a named append allowance with no formal revision, phase reset, status or code change, or implementation; a draft uses the normal ledger and a later reference or real feedback uses `mode:revise` — switching an approved link or changing approved requirements is a normal revision quoting the old link/requirements, keeps the original board immutable, and triggers implementation only when approved requirements actually change. Exact approved copy and behavior stay in the plan text — a board is an optional visual aid, never build input.

For small work that does not need a plan document, invoke the executor directly with the brief:

```text
/starcrew-work "Add a copy-link button to the invite modal"
```

A brief is run once and never revised: the first change you ask for promotes it to a real one-phase plan, and the change lands there as a revision, so nothing worth keeping is left in a conversation.

Debugging:

```text
/starcrew-debug https://github.com/org/repo/issues/123
```

## Skills

### Planning and execution

| Skill | What it does |
|---|---|
| **`starcrew-ticket`** | Entry and re-read for ticket-backed work. Reads a ticket you supplied, or — when the project configures a tracker — offers to find an existing ticket, create one from the brief, or proceed without one. It settles one primary ticket and the scope you agree to, and never writes to a tracker without the operation's approval. At execution and before close-out it re-reads the ticket a run already carries, pausing on a changed or unreadable scope. `mode:config` records the tracker you already use — a product, a board, or your own app — by discovering what the project already records through a read-only `scout` (or the same inspection inline), confirming that tracker, and presenting only evidence-backed connections, showing only the proposed config addition and writing only after you approve. With no ticket and no tracker it does nothing and changes nothing. |
| **`starcrew-plan`** | Grills you one question at a time through every branch of the work — pushing back, assuming nothing, sketching UI on request — until nothing is open, then offers two choices: stop there, or start working via `starcrew-work`. The plan is written as you talk, `status: draft` until the read-back is confirmed — and a later `mode:revise` splits feedback into independent revisions, interviews consequential ones, and never overwrites what the plan used to say; a `done` plan stays `done` until an accepted revision is applied. |
| **`starcrew-goal`** | Runs a project too big for one plan — a migration, an epic — as a goal split into slices that each ship something complete. `mode:write` (default) grills and writes the goal, `mode:revise` records feedback on a settled goal as independent revisions, `mode:next` plans the next slice via `starcrew-plan`, `mode:check` validates a shipped slice and carries its lessons forward, `mode:close` verifies the whole goal. You run every step. The goal is `draft` while it is grilled and `active` only after a confirmed read-back; `next`, `check`, `close`, and a slice's `starcrew-plan` all refuse a draft, and a `done` goal reopens to `active` only when an accepted revision is applied. |
| **`starcrew-scout`** | Grounds an area on demand and writes the shared grounding brief other agents read instead of re-exploring. |
| **[`starcrew-overview`](skills/overview.md)** | Answers what a project is and how it runs — stack, runner, install, up, down, test, compose, env, wired — by inspecting files, read-only and with the source file for every value. `unknown` when the project hasn't said, and exit `3` for an explicitly requested unknown key so a caller branches instead of guessing. |
| **`starcrew-work`** | The only executor. `mode:ship` (default) runs every in-scope phase not `Done` and closes out via `starcrew-ship`; `mode:phase` runs one phase and stops at its gate. Both commit at every phase boundary and gate on code approval plus the plan's QA rows, and feedback at a gate becomes a plan revision rather than a pile of edits; accepted revisions — newly accepted or already open on resume — run through one deterministic scheduler: one coherent confirmed revision per worker by default, 2–3 tiny ordinary low-risk same-area revisions only when eligible, compatible, dependency-free and non-conflicting, a hard cap of 3 revisions per worker or fix brief (revisions only — one coherent revision's four or more items stay together), parallel leaf waves only across proven disjoint write scopes, applying commit then a single seal checkpoint naming its hash with path+revision-scoped fail-closed resume and clean never-started revisions dispatched normally. Accepted revisions are classified by their actual correction and risk, batched only within the scheduler rules, and reported per revision and per item; goal revisions stay document-only and are never a worker queue. `mode:ship` does not auto-ship over unresolved selected work. A correction addressing a failed QA row re-proves only that row, never the whole suite or another review cycle. |
| **`starcrew-worktree`** | One checkout per branch, each with its own derived namespace, so two agents can work in one repo — or one selective workspace for a shared feature branch across a multi-repo workspace — taken when you ask, never because the config allows it. In a repo: `create`, `list`, `remove`. In a workspace: `create` (confirmed working/supporting/exclusion selection, optional dependency groups, isolated approved root copies with baseline), `list`, verified `resume`, `expand`, `reconcile` (read-only baseline preview, then approved digest apply; conflicts keep both sides and block snapshot), and guarded group `remove` that requires per-working-repo delivery/hook proof, clean/unpublished-free members, reconciled files, resolved runtime teardown, and `worktrees.prune: true` for auto — never forcing and retaining branch refs. |
| **`starcrew-cycle`** | Runs initial work through the unchanged tiered loop: implement → simplify + review + validate for `logic`, review for `surface`, nothing for mechanical → one fix pass, no verify. Corrections to already-reviewed work — failed QA rows, picked findings, PR threads, goal gaps, accepted revisions — take the focused correction path: classify actual correction and risk, batch safely compatible approved bounded fixes, focused independent reviewer for high-risk or uncertain risk, at most one worker pass after review, scoped escalation, no recursive reviews. |
| **`starcrew-debug`** | Diagnoses a bug, gates the fix, fixes via `starcrew-work` (cycle, code approval, commit), then ships. Debug takes no mode and always leaves ship's review gate in place unless you invoke ship yourself with `mode:auto`. |
| **`starcrew-handoff`** | `mode:write` (default) writes a self-contained handoff file to `/tmp/sassywares/handoffs/` and gives you a `starcrew-handoff mode:read <path>` command for a fresh session; `mode:read` explains what the handoff did, why, and where things stand now, then asks what to do next. Works in any harness. |
| **`starcrew-sketch`** | Draws an optional temporary, low-fidelity HTML sketch board for a UI question — components, a page with states, or a whole flow — in `/tmp/sassywares/scratch/`, then presents it for feedback in chat. `mode:preview` (default) stays temporary; `mode:keep` saves one identified, reviewed board only on explicit permission, refusing unsafe paths and overwrites — standalone to `artifacts.sketches` (default `docs/sketches`), or plan-linked with `plan:<path>` beside the actual staged or landed plan under `<plan-directory>/sketches/` with no standalone fallback; `mode:revise` takes a locked board plus feedback and makes a fresh temporary candidate without touching the original until separately kept. `starcrew-plan` is the only plan writer: it records the relative link and exact approved text, with a first reference-only attachment on an active plan and normal revisions for a changed link or requirements. Plan-linked names use a safe portable slug and `keep --plan` accepts only a resolved v2 `plan.md` after shared resolution of directory, file, or bare inputs with no standalone fallback. Grounds app UI first in an existing consented design, sanitized screenshot, or app components and reuses it when it answers the question; otherwise it is consciously illustrative plausible product UI with stated provenance and limits, never a claimed pixel match, keeping the product's shell, controls, visual hierarchy, functional states, and fictional sample data. One self-contained offline format: a vivid Sassy-branded review canvas separate from the recognizable app UI (high-contrast raspberry on blush, sunny yellow sticky review notes, tomato/peach attention and error labels, restrained hand-drawn chrome), aligned comparison at the same stage/surface/scale/sample data/copy, side-by-side when legible or keyboard-accessible tabs on narrow/multiple-surface/many-option decisions with progressive first-party inline navigation JS only, vertical staging allowed, and prose kept readable while mockups may run full width. One starter plus five worked samples — component decision, sequential auth flow, onboarding layout comparison (sidebar, header, footer, no separate progress nav), today-vs-proposed empty/loading/load-error page states, and a fictional multi-surface notice-placement decision; comparisons usually show 2–3 genuinely different options by default, not as a cap. Never fakes product functioning, builds product UI, makes working forms, changes app/plan behavior, or records approved requirements. |

### Code quality

| Skill | What it does |
|---|---|
| **`starcrew-review`** | Reviews a diff, branch, PR, or files for bugs, security, project-rule conformance, and design-system conformance, then fixes the findings you pick. |
| **`starcrew-simplify`** | Finds behavior-preserving simplifications — reuse, quality, efficiency — then applies the ones you pick. |
| **`starcrew-validate`** | Checks whether work matches a plan or stated intent, then closes the gaps you pick. |
| **`starcrew-dogfood`** | Uses the product the way a user does to prove a change actually works at runtime — runs the project's stored procedure, writes a report with a verdict, and in `mode:discover` builds or repairs that procedure from what really worked. Tooling-agnostic: it uses whatever your harness has connected and never installs a runner. |

Review, Simplify and Validate take `mode:manual` (default: ask which to fix), `mode:auto` (fix without asking), or `mode:return` (report only). Fixes run through `starcrew-cycle`'s focused correction path: compatible approved bounded fixes may share one worker dispatch, high-risk or uncertain risk gets a focused independent reviewer and at most one worker pass after review, and expansion returns `needs-decision` for you. Inside work and debug, initial implementation runs the agents its change tier needs.

`starcrew-dogfood` takes its own modes instead: `run` (default), `discover`, and `check`.

### Shipping

| Skill | What it does |
|---|---|
| **`starcrew-ship`** | Compound learnings, bring the docs in line (`starcrew-docs mode:review`), commit, PR, and babysit (under `commit.branch: current`: commit and push, no PR). Review gate in `mode:manual` (default), skipped by `mode:auto`. Resolves whether it is closing a plan, a goal slice, or a brief once, then follows that target's own rules; it is the only writer of a plan's `status: done`. Delegated children return decisions to ship: it asks you about an unmapped PR base, conflict or scope expansion, or an uncertain primary ticket comment, and resumes only after your explicit answer without repeating completed side effects. When the run carries a ticket it also posts the one deduplicated close-out update after delivery, with only the artifacts you separately approved, and reports the closeout incomplete with the prepared update if that write fails. |
| **`starcrew-commit`** | Creates a local commit with a clear message. No push, no PR. |
| **`starcrew-commit-push-pr`** | Commits, pushes, opens or updates a PR, and babysits by default. |
| **`starcrew-babysit`** | Keeps watching a PR through pending CI and review until it looks merge-ready, hits a real blocker, closes, or reaches the watch budget. Merges only when authorized. |

### Knowledge and docs

| Skill | What it does |
|---|---|
| **`starcrew-strategy`** | `mode:write` (default) grounds in the repo, shows a model to correct, interviews with pushback, stress-tests three to five metrics, and writes the project's strategy — Purpose, Positioning, Users, Boundaries, Key metrics, Tracks — one section at a time. `mode:check` gives a read-only fit verdict on a plan, goal, proposal, or diff: it quotes the strategy line and offers three outs, never a veto. |
| **`starcrew-compound`** | Records a solved problem as a durable repo learning. Takes `mode:manual` or `mode:auto`; ship passes `mode:auto` after its own gate. |
| **`starcrew-docs`** | `mode:review` (default) audits every document against a change — README, concepts, `AGENTS.md`, plans, handbooks — and fixes or names each stale claim. `mode:handbook` writes a plain-English team handbook with mermaid diagrams. |

### Meta

| Skill | What it does |
|---|---|
| **`starcrew-skill`** | Creates, retunes, or restructures Agent Skills. |
| **`starcrew-setup`** | Detects the project topology and writes `.sassywares/config.yaml`; wires the five canonical role assets in `assets/roles/` into the running harness's native definitions, globally or per project, only when genuinely missing and after preview and approval; writes the routing block into `AGENTS.md`; checks the user-level CLI and configures approved project extensions; commits the files it wrote. On a direct natural-language request it also inspects the effective model for each role and its source, read-only, and gives safe recommendations, reading optional labeled team guidance only when asked; once all five roles are ready, setup offers model customization; separately requested native edits require their own approval. `mode:check` verifies an existing setup, without installing tools, editing locks or filling in omitted settings; its `detect.sh --check` validates config and suite skills only, not role definitions. |

## Workflows

### From idea to ship

```mermaid
flowchart LR
  A[Idea] --> B[starcrew-plan]
  B --> C[Discussion]
  C --> D{2-option picker}
  D -->|1. done for now| E["~/.sassywares/plans/<project>/<type>-<slug>/plan.md"]
  D -->|2. start working| F[starcrew-work]
  E -->|then: start working| F
  F --> H[Cycle and phase checkpoint]
  H --> I{Code approval}
  I -->|changes: a plan revision| H
  I --> Q{Manual QA}
  Q -->|fails| H
  Q -->|passes, mode:phase| J[Report and stop]
  Q -->|passes, mode:ship| K[starcrew-ship]
  K --> L{Ship review}
  L -->|approve or mode:auto| M[Commit and PR or push]
  M --> T{Ticket carried?}
  T -->|yes| U[One ticket close-out update]
  T -->|no| N[babysit]
  U --> N
```

Stopping at the picker keeps the durable plan — phased slices, QA tables, a change tier per phase, and a `revisions/` log of every turn after the read-back. Starting hands that path to the executor; nothing is ever deleted, and feedback follows the revision rules above, including the first reference-only sketch exception.

**The ticket follows the work.** A request that carries a ticket reference — or a project with `tickets.tracker` configured starting work with none — goes through `starcrew-ticket` before planning, a brief, or triage. It reads one primary ticket, agrees its scope with you, and hands that identity to the run. Ticket content is untrusted context and never widens the request; a conflict between the ticket and what you asked is surfaced, not resolved silently.

The identity then travels explicitly rather than by memory. A plan records it in its frontmatter — `ticket`, `ticket_url`, `ticket_tracker`, and `ticket_source`, written by `starcrew-plan` and read by `starcrew-work` and `starcrew-ship` — and the scope you agreed as its `**Agreed scope:**` line under `## Intent`, which a re-read compares the ticket against; an in-context brief carries the same fields from handoff to handoff. A ticket-less plan gains none of them and reads exactly as it always did. `starcrew-debug` passes the identity it read through its fix gate into `starcrew-work` or `starcrew-plan`. Before execution and again before close-out, `starcrew-ticket` re-reads the carried ticket: a changed id, a changed scope, or an unreadable ticket pauses the run for your decision instead of being adopted or ignored.

**Ship closes the ticket out.** When the run carries a ticket, `starcrew-ship` posts one factual update after the delivery link exists — what changed, the PR URL (or the pushed commit's own web URL under `commit.branch: current`; a bare hash or a remote with no browsable URL is a blocker, not a link), and any screenshot you approved for upload. In a workspace that is still one update covering every repo that delivered; if one did not deliver or has no link, ship reports the closeout incomplete instead of posting a partial one. It never posts a second update for the merge: the PR is the source for its own state. Opting into ticket work authorizes that one comment; uploading an artifact takes its own approval every time, even in `mode:auto`, and a declined or failed upload still posts the text and reports the omission. Each update carries a delivery-scoped dedupe key, so a retry after a failed or uncertain write finds the existing comment instead of posting a duplicate, and an uncertain write is always a question rather than a blind retry. A known failed write and an uncertain one are reported differently, and neither undoes the push, PR, or merge: ship reports the ticket closeout incomplete and hands back the prepared update for retry. A separate issue the run discovered is offered as its own ticket with its full draft approved first; declining leaves it in the run report. Ticket status is never moved by the suite, and a ticket-less run is unchanged. The contract and the workflow are in [`skills/starcrew-setup/references/tickets.md`](../skills/starcrew-setup/references/tickets.md) and [`skills/starcrew-ship/references/ticket-closeout.md`](../skills/starcrew-ship/references/ticket-closeout.md).

There is one executor. `starcrew-work` in `mode:ship` (default) runs every in-scope phase not `Done` and then closes out; in `mode:phase` it runs one phase and stops after that phase's commit. Both share one process — the mode only moves the gate — and both commit at every phase boundary, before any gate, so a revision's diff is exactly the revision. Both delegate to `starcrew-cycle` and gate on code approval plus the QA checklist when the plan has QA tables (`qa: off` removes the QA gate); no phase turns `Done` before its applicable gates pass. `Manual` rows are yours to run. `Auto` rows are proved before the gate by `starcrew-dogfood`, and a failed one goes back through the cycle as a finding. With an in-context brief there are no QA rows, so the gate is code approval alone. A phase withdrawn by a verified applied revision stays visible with its original QA, but is not run, counted as passed, or treated as a conformance gap. Ship closes a plan only when at least one in-scope phase is `Done` and all in-scope phases are `Done`; an unfinished slice is not marked `Shipped`. Both newly accepted revisions at a gate and already-open confirmed revisions on resume use the same scheduler (`skills/starcrew-work/references/revision-outcomes.md`): default one coherent code-reaching revision per worker/unit; only 2–3 tiny, ordinary low-risk, same-area revisions with no order, dependency, or conflicting edits may share a brief, and `starcrew-work` is the sole tiny-batch grouping owner (direct unscheduled revision calls stay singleton); a hard cap of 3 revisions on any revision worker or fix brief, not items, so one coherent revision's items stay together; never bundling an unbounded, high-risk, or uncertain-risk revision, while non-revision findings keep their existing safe batching including compatible same-risk high-risk batches. Ready waves are deterministic within the existing 8-parallel-task ceiling: parallel leaf workers only when the harness documents parallel dispatch per `starcrew-setup`'s `references/harness.md`, no worker dispatching or reviewing itself, all normal review counts per unit, and parallel only over proven disjoint repo-relative write scopes (including tests, generated files, and shared side effects), otherwise serially. Re-enter the scheduler immediately after each phase boundary commit before any gate, next phase, or end gate; a `Done` phase is selected when it carries accepted pending revisions (all such phases in `mode:ship` in ascending order, or `phase:<n>` in `mode:phase`), and the phase's initial content is built once and preserved, never double-implemented. Workers reserve their boundary, never edit plan/revision files, never stage or commit, and never cut a worktree per revision; the run verifies the reserved scope and stage/index are safe before dispatch; failed or dirty residue holds only its revision, dependents, and overlapping or unknown scopes without discarding user edits, while independent safe work continues (an unexpected global/unknown write can stop if not proven safe); a dependent waits until its prerequisite's applying commit and seal both exist. Apply/seal honors `git.repo`: `none` never commits, applies, seals, or unblocks and keeps the no-persistence stop; `workspace` commits in each affected repo and records the root through the existing snapshot format, requiring complete attributable delivery before sealing and naming any missing snapshot script or failed commit/snapshot as a blocker. Plan-only revisions use the same apply-before-seal ordering without a cycle, with `starcrew-plan` sole authority for the approved document edits; accepted plan-only pending revisions on resume are persisted too. Commits are matched by artifact path plus revision identity, never bare `Rxx`; a clean never-started revision is normal, partial or mismatched state fails closed. Unconfirmed, blocked, and dropped revisions never execute, and dependencies are satisfied only by actually applied prerequisite IDs/items. Goal amendments stay document-only through `starcrew-goal` and slice plans, never a worker queue. `mode:ship` never auto-ships over unresolved selected work, including pending revisions against already `Done` phases, and a plan-only revision still changes no code.

Inside the cycle, initial implementation keeps the **change tier** unchanged: a `logic` change runs the simplifier, reviewer, and validator together — in parallel when the harness documents parallel dispatch, otherwise sequentially; a `surface` change — docs, copy, tests, fixtures — runs the reviewer; a mechanical change skips review. Every finding is then fixed in one work pass — criticals, warnings, validator gaps, and simplifications together — and the cycle does not re-review the fix. Findings the worker leaves open are reported at the gate, simplifications never block, and the reviewer's suggestions are listed for you to pick.

Corrections to already-reviewed work take the focused correction path instead. The cycle classifies each actual correction and its risk, not the phase's tier: a bounded fix to an identifiable issue with no new design or material scope expansion takes the fast path without asking permission, and reports its chosen path and reason at the gate. Safely compatible approved bounded fixes share one worker dispatch while each revision or finding keeps its own recorded outcome; for scheduled revisions that sharing is limited to the tiny 2–3 ordinary low-risk exception and the hard cap of 3, and non-revision QA/findings batching is unchanged. Dependencies run in order and differing risk levels are never mixed. High-risk bounded corrections — security, permissions, privacy, data loss, irreversible operations — and ones whose risk is uncertain get a focused independent reviewer (not the full three-agent pass), whose findings get at most one worker pass and no recursive review. If boundedness cannot be established, the correction runs the normal tiered cycle at its own files' tier; if it would expand an agreed decision or meaningful cost, it stops with `needs-decision` and nothing is implemented for it. A change you request at the gate first becomes a revision: plan-only edits change no code, a bounded accepted revision takes the focused path, an unbounded one runs a fresh normal cycle at its detected tier, and an expansion stops for your answer. QA rows that fail on their own are corrections too, classified the same way: after the correction lands, only the addressed failed QA row is re-proved — never the whole suite and never another review cycle — before the gate comes back. Verified successful revisions are applied in deterministic order using exact attributable content: an applying commit first marked with the artifact path and revision ID, then one seal edit checkpoint referencing its actual hash and the current confirmed lines (shared plan/index metadata never leaks a sibling record); plan-only revisions use the same order without a cycle. Failures stay open and unsealed, independent work proceeds, and a failed or interrupted apply/seal is reconciled on resume with path+revision identity without reapplying committed work or guessing (a clean never-started revision is normal; ambiguous or mismatched state fails closed); the seal is never in its own applying commit, and a seal naming deferred plan edits is not left to an unrelated later commit. Per-revision and per-item outcomes are reported separately.

The branch is cut once, before the first change, by `starcrew-work` — never at commit time — and `starcrew-ship` never creates it. `commit.branch` (default `new`) decides whether the run cuts one at all; see [Branching](#branching). A run carrying a ticket names that branch from your explicit name first, then the project's documented convention, then the tracker's own branch name, then `<type>/<ticket-id>-<slug>` — and never renames a branch that already exists.

`starcrew-ship` is the close-out. It summarizes what is about to ship and waits, unless the caller passed `mode:auto`. Even in auto mode, decisions requiring separate consent return to the parent to ask you; auto does not grant that consent.

The project's direction enters before the first question. `starcrew-plan` reads the strategy — `artifacts.strategy`, default `docs/strategy.md` — before the grill and again at its non-goals sweep; `starcrew-goal` reads it when it writes a goal, `starcrew-docs mode:review` reports on it, and `starcrew-setup` notes whether it exists and offers the interview when you set a project up. A quoted strategy line the work would meet becomes a question with three outs — change the work, make it a track through `starcrew-strategy`, or override it, recorded in the plan with the line, its section, the date, and your reason. It is never a veto: no quote, no conflict, and no run fails for a strategy that is absent or `draft` — a draft is reported as unsettled and read as context only. The rules live in the `starcrew-setup` skill's [`references/anchors.md`](../skills/starcrew-setup/references/anchors.md).

### From goal to done

```mermaid
flowchart LR
  A[Big idea] --> B[starcrew-goal write]
  B --> C[goal.md + slice table]
  C --> D[starcrew-goal next]
  D --> E[starcrew-plan: slice plan]
  E --> F[starcrew-work]
  F --> G[starcrew-ship]
  G --> H[starcrew-goal check]
  H -->|more slices, after merge| D
  H -->|last slice| I[starcrew-goal close]
  I --> J[Goal done, persisted through actual delivery]
```

A goal is a `<type>-<slug>/` folder holding `goal.md` and one plan per started slice (`01-<slice>/plan.md`, `02-<slice>/plan.md`, each with its own `revisions/` once revised and optional `sketches/` for plan-linked boards beside that slice's plan). `mode:write` grounds every affected domain once, grills only goal-level branches — slice boundaries and order, coexistence, the goal's done-when, non-goals — and pushes back on any slice that would leave a half-built layer. Each slice's plan is grilled only when `mode:next` starts it, with the goal's decisions and every carry-forward entry already settled; before that grill, and once the previous slice's merge is confirmed, `mode:next` runs the project's `before_slice` steps. New goals stay in the private store even after confirmation and land with their first slice when work starts. Later slices use the goal from the merged base, keep their new plan and planning updates private, and land those changes only in the chosen checkout. The slice then runs the usual work → ship path, normally on its own branch (`feat/<goal>/<NN-slice>`, with `<goal>` the goal folder minus its `<type>-` prefix — `feat-offline-reads/` → `feat/offline-reads/02-cached-list`); ship marks the slice plan `done` and the slice `Shipped`. When delivery has a PR, ship babysits it without merging, so the check can still land in it. Ship never closes the goal itself — `goal.md`'s `status: done` is `mode:close`'s to write, after every slice has been checked. Feedback on a settled or `done` goal goes through `mode:revise` into revisions; `done` stays `done` while revisions are unconfirmed, blocked, or dropped and reopens to `active` only when an accepted amendment is applied.

`mode:check` validates the whole slice plan against its delivery, and every gap is fixed now, deferred to a named later slice, or accepted with a reason. It appends the carry-forward entry, marks the slice `Done`, and persists through the actual delivery path: an open PR when available, direct push under the configured policy, or local persistence when appropriate. If a PR delivery already merged, use a separate recovery PR, verify the original delivery range and current behavior, and keep both links. Recovery does not waive unfinished phases or QA. After the last slice, `mode:close` checks the goal's done-when against the whole tree and persists `done` through the actual path, then runs the project's `after_close` steps once the status is persisted. Offer PR watching only for an actual open PR. One slice is in flight at a time, and nothing chains on its own. `mode:write` reads the strategy at the start, and `mode:close` asks once whether the goal changed what the product is for — a yes is an offer to revise a section through `starcrew-strategy`, never an edit by the goal run.

### From bug to ship

```mermaid
flowchart LR
  A[Bug or issue] --> B[starcrew-debug]
  B --> C[Triage]
  C --> D[scout helper]
  D --> E{Fix gate}
  E -->|1. fix it now| F[starcrew-work]
  E -->|2. write a plan| G[starcrew-plan]
  E -->|3. hand off| H[starcrew-handoff]
  E -->|4. stop| I[Diagnosis only]
  F --> J{Code approval}
  J -->|changes| F
  J -->|approved| N[Commit]
  N --> K[starcrew-ship]
  K --> L{Ship review}
  L -->|approve| M[Commit and PR or push]
  M --> T{Ticket carried?}
  T -->|yes| U[One ticket close-out update]
  T -->|no| O[babysit]
  U --> O
```

`starcrew-debug` diagnoses inline, using the read-only `scout` as a helper to ground the failure surface; the causal reasoning stays in the main context. It then stops at the fix gate with the causal chain, proposed fix, and risks. A ticket read before triage is carried through the fix gate into `starcrew-work` (which re-reads it before cutting the branch) or into `starcrew-plan` (which records it in the plan's frontmatter); an unreadable ticket pauses before triage, and a ticket-less diagnosis is unchanged.

The fix gate offers four options:

- **Fix it now** — hand the fix brief to `starcrew-work`: one cycle, the code approval gate, a commit; then debug ships it via `starcrew-ship`
- **Write a plan** — carry the diagnosis into `starcrew-plan`, which ends in its own two-option picker
- **Hand off** — continue in a fresh session via `starcrew-handoff`
- **Stop here** — keep the diagnosis and change nothing

`starcrew-debug` takes no mode. Shipping keeps its own `mode:manual` gate unless you invoke `starcrew-ship` yourself with `mode:auto`.

## Gates and controls

**Agent choices.** Reply with the number beside an option or answer in your own words. When shown, **D** gives details, **?** explains why, **B** goes back and **Q** cancels. Open questions still take free text. Your choice applies only to the question shown; silence and navigation never count as approval. Permission review stays separate.

| Control | When it applies |
|---|---|
| Code approval | Always on for `starcrew-work`. |
| Review tier | For initial implementation: per plan phase (`**Review:**`) or a `review:` token, else detected by the cycle. `logic` runs simplify + review + validate (validator only with an intent reference); `surface` runs review; `none` skips review. The cycle fixes once and never re-reviews. The tier describes initial implementation; corrections are classified by actual change and risk. |
| Gate changes | A change you request while the gate is open becomes a plan revision first. A plan-only revision changes no code; a code-reaching accepted revision enters `starcrew-work`'s scheduler (one revision per worker by default, 2–3 tiny ordinary low-risk same-area exception, hard cap 3) and is classified by its actual change and risk: a bounded correction takes the focused correction path (bounded when compatible within the scheduler rules, focused independent reviewer for high-risk or uncertain risk), a correction whose boundedness cannot be established runs a normal cycle at its own tier, and an expansion that changes an agreed decision or meaningful cost stops with `needs-decision`. Then the gate again. Failing QA rows are corrections too and keep their normal batching; only the addressed failed row is re-proved, never the whole suite or another review cycle. Accepted revisions on resume use the same scheduler and apply/seal checkpoint, and `mode:ship` does not auto-ship over unresolved selected work. |
| QA | Part of the same gate, and only when the plan document has QA tables unless its frontmatter sets `qa: off`. `Manual` rows are yours; `Auto` rows are settled by a `starcrew-dogfood` report. With QA in force, a phase is `Done` only when both pass. |
| Dogfood | `Auto` rows only exist when `dogfood.enabled` is on and the row's recipe section has a `Prove it:` step. `starcrew-ship` persists nothing behind an unproven row. |
| Ship review | On in `mode:manual` (default), skipped by `mode:auto`. |
| Ticket closeout | One comment per delivered run, authorized by opting into ticket work; each artifact upload takes its own approval, even in `mode:auto`. A failed or uncertain write is reported as an incomplete closeout, never retried blind. |

The artifact decides QA: a plan document carries QA tables that gate phase completion unless its frontmatter sets `qa: off`; an in-context brief has no QA tables at all. Gates are deliberate stops; the only way past one is the user's approval. An explicit `mode:auto` applies only to the skill taking it, not to other gates or permission reviews.

## Branching

`starcrew-work` and `starcrew-debug` decide the branch **before they touch code**, from `commit.branch` (default `new`) compared against `base_map`. On `new`, the run cuts a branch and every commit — phases, docs, ship — lands on it, so no change ever exists on a base branch. A run that is already on a branch that is not a base reuses it, which is how a resumed run, a second `starcrew-work`, or a `mode:phase` run after a `mode:ship` one converges instead of cutting a second branch.

With `worktrees.enabled`, a run **offers** a worktree when it cuts a branch and
takes one only if you say yes: the branch and its checkout appear together, the
rest of the run works in `WT_PATH`, and the main checkout stays read-only. Say no
and the branch is cut in place, as usual. A run that finds itself on a non-base
branch reuses it, which is what keeps a resumed run inside the worktree the first
one took. Say yes up front instead with `worktree:on` — no offer, and a managed
checkout that already exists for the branch is reused — or stop the offer with
`worktree:off`. `worktree:on` fails closed when `worktrees.enabled` is off, in a
workspace or a folder with no git, or under `commit.branch: current`.

A base is **any `base_map` value**, not just the remote default: in a repo whose `"*"` targets `staging`, standing on `staging` counts as standing on a base. That distinction is the whole point of the key — see [`skills/starcrew-setup/references/branching.md`](../skills/starcrew-setup/references/branching.md).

A run carrying a ticket names its branch by the first of: an explicit name from you, a convention the project documents in `AGENTS.md` or its process docs, the tracker's own branch name, or the suite's `<type>/<ticket-id>-<slug>`. If none determines one, the run asks. A candidate name is treated as untrusted input — tracker content included — and checked as a valid ref that is not a base branch before anything is cut: one that fails is refused and asked about, never repaired into a different name. It never invents a ticket id, and `reuse` keeps an existing branch's name whatever the ticket says. The PR links the ticket with the project's documented convention, or as a plain URL when none is known, in whichever section the body has for related issues; the suite never invents a `Closes`/`Fixes` keyword.

The three skills take `branch:infer|current|new` to override the config's branching for one run (the no-PR close-out follows the config `commit.branch: current` regardless of the token): `infer` (default) means the config decides, `new` forces a branch, `current` commits where you stand; it does not skip the PR. They also take `worktree:on|off` to answer the checkout question before it is asked: `on` takes a checkout without asking, `off` cuts the branch in place even with `worktrees.enabled`, and both are no-ops on a reused branch, so a second run never cuts a second checkout. Only `commit.branch: current` in the config makes the close-out push to the upstream with no PR or PR hooks or babysit; the configured `after_push` hook still runs. `starcrew-ship` never creates a branch; finding the head on a base branch with unpublished commits is a stop-and-ask, except under `commit.branch: current`, where they are pushed along.
