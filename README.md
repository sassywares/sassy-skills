# Sassy Skills

**Lean and mean skills for shipping fast — with full control and 100% reliability.**

Sassy Skills is a suite of explicit-invocation Agent Skills. It follows the Agent Skills format, so it works with any harness that can load `SKILL.md` workflows. Where harnesses differ — how one skill loads another, how agents are dispatched, which command the user types — the skills follow one shared reference, `sassy-setup`'s `references/harness.md`, instead of assuming a harness. The five canonical role definitions — `scout`, `worker`, `reviewer`, `simplifier`, and `validator` — ship inside `sassy-setup` under `assets/roles/` as harness-neutral assets with the shared grounding contract. They arrive with the normal suite install and need no second download. They are not native agent registrations by themselves: `sassy-setup` consults the running harness's documentation, resolves the effective roles across its applicable scopes, previews any additions, and writes only approved, genuinely missing definitions — never overwriting or shadowing an existing one, guessing a path, editing harness settings, or substituting another agent.

It covers the whole path from a rough idea to a shipped PR, and from a bug report to a verified fix — without giving up human control at the moments that matter.

## Table of contents

- [Why this suite](#why-this-suite)
- [Quick start](#quick-start)
- [Skills](#skills)
- [Project config](#project-config)
  - [Dogfooding a project](#dogfooding-a-project)
  - [The routing block](#the-routing-block)
  - [Role model guidance](#role-model-guidance)
  - [Working in parallel](#working-in-parallel)
  - [Extending the pipeline](#extending-the-pipeline)
- [Workflows](#workflows)
  - [From idea to ship](#from-idea-to-ship)
  - [From goal to done](#from-goal-to-done)
  - [From bug to ship](#from-bug-to-ship)
- [Gates and controls](#gates-and-controls)
- [Branching](#branching)
- [Installation](#installation)
  - [User installation](#user-installation)
  - [Update or remove](#update-or-remove)
  - [Existing projects](#existing-projects)
- [Repository maintenance](#repository-maintenance)

## Why this suite

- **Lean.** Skills are indexes and workflows, not documentation dumps. Detail moves into `references/` only when it is conditionally needed.
- **Explicit.** Every skill but `sassy-ship` runs only when you invoke it; ship may be started by the agent once you approve the work, and its review gate still waits. No silent background behavior.
- **Controlled.** Code approval, QA — manual and proved — and ship review are visible gates that all run in sequence. Mode tokens are opt-in per skill: `mode:manual` (default) and `mode:auto` on `sassy-ship` and `sassy-compound`, `mode:return` on `sassy-review`, `sassy-simplify`, and `sassy-validate`, `mode:review`/`mode:handbook` on `sassy-docs`, and `mode:write`/`mode:check` on `sassy-strategy`; work takes `mode:ship`/`mode:phase` and debug takes none; `sassy-goal` takes one mode per step of a goal (`write`, `revise`, `next`, `check`, `close`).
- **Anchored, never vetoed.** Direction is written down once, in a strategy at `artifacts.strategy` (default `docs/strategy.md`), and read only where direction is decided — a plan, a goal, docs review, and setup's check. It changes the question a run asks and never blocks one: a missing strategy is a note and a `draft` one is an action, never a gate, and no executor reads it. Both exit 0 and neither blocks a run.
- **Reliable.** Work runs through `sassy-cycle` with separately dispatched roles for implementation, review, simplification, validation, and fixes — at the depth the change tier needs. Bounded corrections to already-reviewed work take a focused path, batching compatible fixes, with a focused independent reviewer for high-risk or uncertain risk and no recursive review loops. Accepted revisions run through one deterministic scheduler in `sassy-work`: one coherent revision per worker by default, a tiny 2–3 ordinary low-risk same-area exception, and a hard cap of 3 on any revision worker brief.
- **Portable.** Shared workflows defer invocation, discovery, dispatch, permissions, and parallel execution to the running harness's documented capabilities. They stop honestly when a required capability is unavailable instead of substituting a fixed command, a native tool requirement, or a generic agent, and never count inline or instruction-only work as independent or enforced. Role instructions are harness-neutral assets delivered by the suite install.
- **Context-efficient.** Orchestrators coordinate; subagents do the heavy reading and return compact results.
- **Never surprising.** Nothing is committed just because a step finished. Shipping is its own phase.

## Quick start

Examples use simple slash commands; if your harness spells skill invocation differently, use its documented spelling for the same skill name and arguments.

Project configuration is optional: `/sassy-setup` can detect the project and write `.sassywares/config.yaml`, so plans, learnings, and PR bases land where your repo actually keeps them; omitted keys inherit or use suite defaults. Separately, workflows requiring specialized roles need those roles ready in the running harness; installing the suite alone does not register them.

```text
/sassy-plan Add workspace invitations
```

That discussion settles the work, then offers a pick:

```text
Settled. Pick one:
1. Done for now — ~/.sassywares/plans/<project>/<type>-<slug>/plan.md
2. Start working via /sassy-work
```

The plan is written **while** you talk, not after: `/sassy-plan` opens `plan.md` in the private `~/.sassywares/plans/<project>/` store (for example, `~/.sassywares/plans/shop/fix-checkout-total/plan.md`) as `status: draft` with every section heading in place, and appends each decision as its branch settles, so a compaction or a dead session costs the conversation, not the ledger. `status` flips to `active` at the confirmed read-back, before the picker ever appears, but the plan stays outside the repo until `sassy-work` starts it. Once a branch and checkout are chosen, the full plan directory moves into that checkout's `artifacts.plans` (default `docs/plans`) and the run reports its new path. This works on the current branch, including `main`, without cutting a new one. Existing in-repo plans and goals are left where they are. Frontmatter is `type`, `status`, `created`, and `updated` (plus `qa: off` when you ask for a plan with no QA gates); the body carries intent, decisions, and per-phase QA tables. **No pick deletes the plan** — without an explicit choice, including when no human is available, execution stops. Pick 2 hands its path to the executor, so what happens next is recorded in `revisions/`, created with the first revision, instead of in a conversation that ends. Stopping there leaves an honest `active` plan you can run whenever you like: the whole plan and then the close-out,

```text
/sassy-work ~/.sassywares/plans/shop/feat-add-workspace-invitations/plan.md
```

or one phase at a time,

```text
/sassy-work ~/.sassywares/plans/shop/feat-add-workspace-invitations/plan.md mode:phase
```

or start from a specific phase using the landed path `sassy-work` reported for the selected checkout (`phase:2` alone continues through later phases; add `mode:phase` to stop after phase 2):

```text
/sassy-work docs/plans/feat-add-workspace-invitations/plan.md phase:2
```

A plan written before this shape existed is still a flat `docs/plans/<type>-<slug>.md`, and every skill reads both — a reader never converts one, and the first write to a flat plan migrates it in that commit.

### Revisions — the plan never loses what it used to say

Every turn of feedback **after** the read-back is split into one file in `revisions/`, `R<nn>-<slug>.md`, per coherent, independently decidable change, holding that change's exact words and the atomic items it splits into; when one message opens several, each keeps the full message as verbatim shared context. Related details of one decision stay together. Grouping is asked about only when genuinely ambiguous. Each item is `amend` (the outcome was right, the detail was not), `gap` (the plan and the code disagree — recorded, never quietly corrected), or `scope` (a phase is added, or marked `Withdrawn — R03`, never deleted).

Revisions are recorded immediately as `open` with `confirmed: false`, before any interview or edit. A straightforward correction takes the short path, is marked `confirmed: true`, and is applied without extra confirmation. A consequential amendment — one changing an agreed decision, scope, design, or meaningful cost, adding a dependency, or touching a `Done` phase — gets a targeted interview that shows the change, its likely consequences, and a recommendation, asks only unresolved choices, and is not applied or implemented until you confirm it; `mode:revise` then records `confirmed: true` and your confirmation in that revision before touching the document. Answers and confirmations stay in that revision's `## Interview`, so an interrupted interview resumes there without re-asking and never proceeds before confirmation. Dropping a revision records its reason and leaves the document untouched. If an accepted revision depends on a dropped one, it stays `blocked` with `depends_on:` naming the prerequisite until you rescope it or reconsider — it is never implemented or silently dropped. Unconfirmed and blocked revisions do not block a confirmed independent sibling; a legacy `open` revision with no `confirmed` key still reads as confirmed. Goal revisions work the same way in the goal's own `revisions/`, independent of any slice plan's log.

`plan.md` stays the one thing an executor reads. A line in it changes only through a revision that quotes the text it replaced (the sole non-revision append after the read-back is the active plan's first reference-only sketch link, below), and a revision moves from `open` to `applied` (or `dropped`) in exactly one edit — the same edit that fills in the commit that applied it, or records a drop with no commit. After that it is never reopened or edited: a later change to the same thing is a new file with `supersedes: [R03.2]`. A closed-out plan or goal whose status is `done` stays `done` while revisions are unconfirmed, blocked, or dropped, and reopens to `active` only in the edit that applies an accepted amendment. So the plan reads as one current document, and the reasoning behind any line is one file away, still standing. Legacy one-per-turn revisions remain readable.

A plan may also carry an optional `## Sketches` reference section pointing relatively at kept boards in its `sketches/` directory beside `plan.md`; a staged plan or goal slice keeps those boards private with it and lands the whole directory, with no separate transfer. Links use a safe relative `sketches/<file>.html` target with a portable slug filename and are validated by `sassy-plan` before recording. During drafting `sassy-plan` appends the link as it writes; the first reference-only attachment to an active plan goes through `sassy-plan mode:attach-sketch` as a named append allowance with no formal revision, phase reset, status or code change, or implementation; a draft uses the normal ledger and a later reference or real feedback uses `mode:revise` — switching an approved link or changing approved requirements is a normal revision quoting the old link/requirements, keeps the original board immutable, and triggers implementation only when approved requirements actually change. Exact approved copy and behavior stay in the plan text — a board is an optional visual aid, never build input.

For small work that does not need a plan document, invoke the executor directly with the brief:

```text
/sassy-work "Add a copy-link button to the invite modal"
```

A brief is run once and never revised: the first change you ask for promotes it to a real one-phase plan, and the change lands there as a revision, so nothing worth keeping is left in a conversation.

Debugging:

```text
/sassy-debug https://github.com/org/repo/issues/123
```

## Skills

### Planning and execution

| Skill | What it does |
|---|---|
| **`sassy-ticket`** | Entry and re-read for ticket-backed work. Reads a ticket you supplied, or — when the project configures a tracker — offers to find an existing ticket, create one from the brief, or proceed without one. It settles one primary ticket and the scope you agree to, and never writes to a tracker without the operation's approval. At execution and before close-out it re-reads the ticket a run already carries, pausing on a changed or unreadable scope. `mode:config` records the tracker you already use — a product, a board, or your own app — by discovering what the project already records through a read-only `scout` (or the same inspection inline), confirming that tracker, and presenting only evidence-backed connections, showing only the proposed config addition and writing only after you approve. With no ticket and no tracker it does nothing and changes nothing. |
| **`sassy-plan`** | Grills you one question at a time through every branch of the work — pushing back, assuming nothing, sketching UI on request — until nothing is open, then offers two choices: stop there, or start working via `sassy-work`. The plan is written as you talk, `status: draft` until the read-back is confirmed — and a later `mode:revise` splits feedback into independent revisions, interviews consequential ones, and never overwrites what the plan used to say; a `done` plan stays `done` until an accepted revision is applied. |
| **`sassy-goal`** | Runs a project too big for one plan — a migration, an epic — as a goal split into slices that each ship something complete. `mode:write` (default) grills and writes the goal, `mode:revise` records feedback on a settled goal as independent revisions, `mode:next` plans the next slice via `sassy-plan`, `mode:check` validates a shipped slice and carries its lessons forward, `mode:close` verifies the whole goal. You run every step. The goal is `draft` while it is grilled and `active` only after a confirmed read-back; `next`, `check`, `close`, and a slice's `sassy-plan` all refuse a draft, and a `done` goal reopens to `active` only when an accepted revision is applied. |
| **`sassy-scout`** | Grounds an area on demand and writes the shared grounding brief other agents read instead of re-exploring. |
| **`sassy-overview`** | Answers what a project is and how it runs — stack, runner, install, up, down, test, compose, env, wired — by inspecting files, read-only and with the source file for every value. `unknown` when the project hasn't said, and exit `3` so a caller branches instead of guessing. |
| **`sassy-work`** | The only executor. `mode:ship` (default) runs every in-scope phase not `Done` and closes out via `sassy-ship`; `mode:phase` runs one phase and stops at its gate. Both commit at every phase boundary and gate on code approval plus the plan's QA rows, and feedback at a gate becomes a plan revision rather than a pile of edits; accepted revisions — newly accepted or already open on resume — run through one deterministic scheduler: one coherent confirmed revision per worker by default, 2–3 tiny ordinary low-risk same-area revisions only when eligible, compatible, dependency-free and non-conflicting, a hard cap of 3 revisions per worker or fix brief (revisions only — one coherent revision's four or more items stay together), parallel leaf waves only across proven disjoint write scopes, applying commit then a single seal checkpoint naming its hash with path+revision-scoped fail-closed resume and clean never-started revisions dispatched normally. Accepted revisions are classified by their actual correction and risk, batched only within the scheduler rules, and reported per revision and per item; goal revisions stay document-only and are never a worker queue. `mode:ship` does not auto-ship over unresolved selected work. A correction addressing a failed QA row re-proves only that row, never the whole suite or another review cycle. |
| **`sassy-worktree`** | One checkout per branch, each with its own derived namespace, so two agents can work in one repo — or one selective workspace for a shared feature branch across a multi-repo workspace — taken when you ask, never because the config allows it. In a repo: `create`, `list`, `remove`. In a workspace: `create` (confirmed working/supporting/exclusion selection, optional dependency groups, isolated approved root copies with baseline), `list`, verified `resume`, `expand`, `reconcile` (read-only baseline preview, then approved digest apply; conflicts keep both sides and block snapshot), and guarded group `remove` that requires per-working-repo delivery/hook proof, clean/unpublished-free members, reconciled files, resolved runtime teardown, and `worktrees.prune: true` for auto — never forcing and retaining branch refs. |
| **`sassy-cycle`** | Runs initial work through the unchanged tiered loop: implement → simplify + review + validate for `logic`, review for `surface`, nothing for mechanical → one fix pass, no verify. Corrections to already-reviewed work — failed QA rows, picked findings, PR threads, goal gaps, accepted revisions — take the focused correction path: classify actual correction and risk, batch safely compatible approved bounded fixes, focused independent reviewer for high-risk or uncertain risk, at most one worker pass after review, scoped escalation, no recursive reviews. |
| **`sassy-debug`** | Diagnoses a bug, gates the fix, fixes via `sassy-work` (cycle, code approval, commit), then ships. Debug takes no mode and always leaves ship's review gate in place unless you invoke ship yourself with `mode:auto`. |
| **`sassy-handoff`** | `mode:write` (default) writes a self-contained handoff file to `/tmp/sassywares/handoffs/` and gives you a `sassy-handoff mode:read <path>` command for a fresh session; `mode:read` explains what the handoff did, why, and where things stand now, then asks what to do next. Works in any harness. |
| **`sassy-sketch`** | Draws an optional temporary, low-fidelity HTML sketch board for a UI question — components, a page with states, or a whole flow — in `/tmp/sassywares/scratch/`, then presents it for feedback in chat. `mode:preview` (default) stays temporary; `mode:keep` saves one identified, reviewed board only on explicit permission, refusing unsafe paths and overwrites — standalone to `artifacts.sketches` (default `docs/sketches`), or plan-linked with `plan:<path>` beside the actual staged or landed plan under `<plan-directory>/sketches/` with no standalone fallback; `mode:revise` takes a locked board plus feedback and makes a fresh temporary candidate without touching the original until separately kept. `sassy-plan` is the only plan writer: it records the relative link and exact approved text, with a first reference-only attachment on an active plan and normal revisions for a changed link or requirements. Plan-linked names use a safe portable slug and `keep --plan` accepts only a resolved v2 `plan.md` after shared resolution of directory, file, or bare inputs with no standalone fallback. Grounds app UI first in an existing consented design, sanitized screenshot, or app components and reuses it when it answers the question; otherwise it is consciously illustrative plausible product UI with stated provenance and limits, never a claimed pixel match, keeping the product's shell, controls, visual hierarchy, functional states, and fictional sample data. One self-contained offline format: a vivid Sassy-branded review canvas separate from the recognizable app UI (high-contrast raspberry on blush, sunny yellow sticky review notes, tomato/peach attention and error labels, restrained hand-drawn chrome), aligned comparison at the same stage/surface/scale/sample data/copy, side-by-side when legible or keyboard-accessible tabs on narrow/multiple-surface/many-option decisions with progressive first-party inline navigation JS only, vertical staging allowed, and prose kept readable while mockups may run full width. One starter plus five worked samples — component decision, sequential auth flow, onboarding layout comparison (sidebar, header, footer, no separate progress nav), today-vs-proposed empty/loading/load-error page states, and a fictional multi-surface notice-placement decision; comparisons usually show 2–3 genuinely different options by default, not as a cap. Never fakes product functioning, builds product UI, makes working forms, changes app/plan behavior, or records approved requirements. |

### Code quality

| Skill | What it does |
|---|---|
| **`sassy-review`** | Reviews a diff, branch, PR, or files for bugs, security, project-rule conformance, and design-system conformance, then fixes the findings you pick. |
| **`sassy-simplify`** | Finds behavior-preserving simplifications — reuse, quality, efficiency — then applies the ones you pick. |
| **`sassy-validate`** | Checks whether work matches a plan or stated intent, then closes the gaps you pick. |
| **`sassy-dogfood`** | Uses the product the way a user does to prove a change actually works at runtime — runs the project's stored procedure, writes a report with a verdict, and in `mode:discover` builds or repairs that procedure from what really worked. Tooling-agnostic: it uses whatever your harness has connected and never installs a runner. |

Each does one job and takes `mode:manual` (default: ask which to fix), `mode:auto` (fix without asking), or `mode:return` (report only). Fixes run through `sassy-cycle`'s focused correction path: compatible approved bounded fixes may share one worker dispatch, high-risk or uncertain risk gets a focused independent reviewer and at most one worker pass after review, and expansion returns `needs-decision` for you. Inside work and debug, initial implementation runs the agents its change tier needs.

`sassy-dogfood` takes its own modes instead: `run` (default), `discover`, and `check`.

### Shipping

| Skill | What it does |
|---|---|
| **`sassy-ship`** | Compound learnings, bring the docs in line (`sassy-docs mode:review`), commit, PR, and babysit (under `commit.branch: current`: commit and push, no PR). Review gate in `mode:manual` (default), skipped by `mode:auto`. Resolves whether it is closing a plan, a goal slice, or a brief once, then follows that target's own rules; it is the only writer of a plan's `status: done`. Delegated children return decisions to ship: it asks you about an unmapped PR base, conflict or scope expansion, or an uncertain primary ticket comment, and resumes only after your explicit answer without repeating completed side effects. When the run carries a ticket it also posts the one deduplicated close-out update after delivery, with only the artifacts you separately approved, and reports the closeout incomplete with the prepared update if that write fails. |
| **`sassy-commit`** | Creates a local commit with a clear message. No push, no PR. |
| **`sassy-commit-push-pr`** | Commits, pushes, opens or updates a PR, and babysits by default. |
| **`sassy-babysit`** | Keeps watching a PR through pending CI and review until it looks merge-ready, hits a real blocker, closes, or reaches the watch budget. Merges only when authorized. |

### Knowledge and docs

| Skill | What it does |
|---|---|
| **`sassy-strategy`** | `mode:write` (default) grounds in the repo, shows a model to correct, interviews with pushback, stress-tests three to five metrics, and writes the project's strategy — Purpose, Positioning, Users, Boundaries, Key metrics, Tracks — one section at a time. `mode:check` gives a read-only fit verdict on a plan, goal, proposal, or diff: it quotes the strategy line and offers three outs, never a veto. |
| **`sassy-compound`** | Records a solved problem as a durable repo learning. Takes `mode:manual` or `mode:auto`; ship passes `mode:auto` after its own gate. |
| **`sassy-docs`** | `mode:review` (default) audits every document against a change — README, concepts, `AGENTS.md`, plans, handbooks — and fixes or names each stale claim. `mode:handbook` writes a plain-English team handbook with mermaid diagrams. |

### Meta

| Skill | What it does |
|---|---|
| **`sassy-skill`** | Creates, retunes, or restructures Agent Skills. |
| **`sassy-setup`** | Detects the project topology and writes `.sassywares/config.yaml`; wires the five canonical role assets in `assets/roles/` into the running harness's native definitions, globally or per project, only when genuinely missing and after preview and approval; writes the routing block into `AGENTS.md`; checks the user-level CLI and configures approved project extensions; commits the files it wrote. On a direct natural-language request it also inspects the effective model for each role and its source, read-only, and gives safe recommendations, reading optional labeled team guidance only when asked; once all five roles are ready, setup offers model customization; separately requested native edits require their own approval. `mode:check` verifies an existing setup, without installing tools, editing locks or filling in omitted settings; its `detect.sh --check` validates config and suite skills only, not role definitions. |

## Project config

The trust runtime checks the whole permission list again after setup or first-use review. If a permission appeared during the prompt, review again. Keeping one hook declaration and revoking another preserves the kept grant; conflicting overlapping choices stop the update. Approving changed content replaces the superseded grant even when its branch pattern narrowed. Project skill actions receive the inspected entry, helpers and references together, not permission to reopen project files. These checks do not replace workflow approval.

**Offline file validation.** With Node.js 18 or newer on PATH, run the
`sassy-setup` skill’s `scripts/detect.sh --root DIR --validate-config`.
It checks only `DIR/.sassywares/config.yaml` (default: the current directory)
and rejects files larger than 1 MiB. The YAML parser ships with the skill;
there is no project dependency install.
Success prints `{"valid":true}`; append `=pr.merge` to the flag to include
that declared value, for example `{"valid":true,"value":false}`. Missing or
invalid input exits 1; usage or an incomplete runtime exits 2. This is a
read-only syntax and schema check, not inheritance, a permission decision,
or a substitute for `--check` against the actual tree. Setup and user tools require Node.js 18+.

**Configuration trust review.** With Node.js 18+, the detector’s
`--root DIR --trust-review` (optional `--scope project|workspace`) shows
each action, its project, declaring file and any executable. Press one
displayed key at a time. Enter is optional and never selects an answer.
**D** shows details, **?** explains why, **B** goes back and **Q** cancels.
An unlisted key lets you try again. Wait for each question. Bracketed
paste and queued or batched answers stop the review. Nothing is saved
until the final confirmation screen receives **1**. A delayed, unmarked
byte from a paste looks exactly like a keypress, even at confirmation.
If you need to verify the source of the input, use the harness’s trusted
human picker directly. Setup runs no actions. Piped input cannot approve.
Interactive receipts go to the reviewing terminal, never a different
terminal on stdout. Redirected stdout remains JSON. A cancelled, pending, failed or
blocked-only review exits 1. A verified review exits 0 even if removals
requiring the original folder are blocked in a linked copy; review those
separately in the original. Any other blocked permission still exits 1.
The receipt names each permission and scope after reading the records back
for this project and source. A skipped or revoked action is not allowed.
If verification fails, some files may already have changed. Check the
working folder, scope and private storage before reviewing again. Choose
**project** for this project only or **inheritors** for this source and
all present and future projects inheriting that same permission. Deny
skips an entry; keep, change scope or revoke an existing grant at review.
Changing an inherited grant to project-only withdraws that broader grant.

The runtime checks automatic merge, branch deletion, direct push, pruning,
hooks, lifecycle scripts and ticket adapters immediately before use. Its
first-use review groups the project's permissions; later prompts concern
only the missing permission. **Once** covers just the requested action,
never another invocation. In a harness with a trusted human picker the
agent can present these same choices directly. A host using the blocking
review API with that picker or your foreground terminal regains control
automatically and checks the exact request again. A verified permission
does not run the action or replace its workflow gates. A detached window
has no automatic return path; closing it or replying in chat proves nothing.
If interrupted, the host stops rather than retrying.
Ordinary preferences, unrelated edits and reductions need no new approval.
A child declaration, an inheritance cutoff or a different executable cannot
borrow an ancestor’s approval. Runtime trust never replaces workflow gates;
the user CLI checks lifecycle scripts and automatic group pruning at use.

Review completion and standing grants live outside the project, in private
`~/.sassywares/trust/<sha256-of-canonical-config-path>.json` records
(directory mode 700, files 600). Missing, corrupt, unsafe or concurrently
changing state grants nothing. A completed deny or once review can record
the reviewed project path but no grant. The runtime never repairs or
overwrites unsafe records. No existing configuration needs a rewrite.

**Read-only layered queries.** With the same Node prerequisite, use the
detector’s `--root DIR --get artifacts.plans,pr.babysit` to see effective
values or `--root DIR --explain pr.babysit` to see the sources and overrides.
The default `--scope project` finds the nearest project, declared workspace
member or Git root; `--scope workspace` targets its workspace. Without a
boundary, project scope uses the starting directory. JSON output identifies
both the operation root and local project. Relative paths use the active root.

Personal defaults in `~/.sassywares/config.yaml` apply even outside home and
never define a project. A parent file with `scope: defaults` shares settings
without becoming a project. Closer declarations override individual map keys;
`false` overrides, lists replace and `[]` clears. `inherit: false` excludes
all higher defaults, including personal ones. Optional `--session JSON` and
`--request JSON` mapping arguments take precedence in that order, not over
identity or membership. Invalid values block affected queries; unreadable
layers stop resolution. These queries grant no permissions. The detector’s `--branch`, `--ticket-op`,
`--project-skill` and `--worktree-script` readouts use the same resolver.
Use the actual working directory as `--root DIR` and add `--scope workspace`
for coordinated work. A workspace can share a branch policy and artifact
destinations while members keep their own PR bases and review settings.
In a managed workspace, branch reports cover the verified working and
supporting checkouts only. A member’s nested defaults still apply. Without a
proposed branch name, the supplied or current head selects its target even
when that head is itself a base. Hook selection validates the winning list
for the requested event; a broken winner never falls back to a broader rule.
A diagnostic path never authorizes executing a file.

**Connected workflow decisions.** The same detector accepts `--root DIR --context work`
to start a connected workflow. Pass the returned `runId` explicitly as
`--run-id ID` on each handoff, e.g. `--context ship --run-id ID`, including
after a pause. Keep the same scope; use `--scope workspace` for coordinated
runs. Omit the ID for independent work, even in the same chat. The response
contains the operation’s decisions, not the configuration history. Use
`--explain KEY` separately for sources. A session mapping carries forward;
a request applies to just one query. Optional `--stats` prints layer parse
and hit counts and merge reuse to stderr.

Linked checkouts and verified managed workspaces use the original parent
layers and the active checkout’s own file. Nested repositories retain their
own identity and cannot target the enclosing checkout for cleanup. Managed
workspace lifecycle scripts resolve from the primary workspace or member.
Paths, branch, HEAD, permissions and executable identities are checked again;
`--context cleanup` uses the primary checkout, never the run copy or
transient overrides. Permission
selections are **not grants**. Every action still needs its workflow gates
and a fresh authorization check. No context query executes an action.

Use `--complete-context ID` when finished. Disposable state lives in
`/tmp/sassywares/runtime/<run-id>/context.json`, not in a project. Other
workflow queries discard abandoned state after 24 hours of inactivity,
skipping busy or uncertain entries. A missing or expired ID starts fresh:
carry the new ID and reconfirm choices. A busy handoff must be retried.
Static queries don't create workflows.

**Scoped setup.** Ask `sassy-setup` for `scope:global` (personal), `scope:defaults` (an inheritance-only folder), `scope:workspace` (shared workspace policy) or `scope:project` (repo or non-Git project). Ambiguous targets need a decision. Only an existing file at the chosen target counts as already set up. Init previews required local settings and explicit overrides, never a snapshot of inherited values, even in comments. Existing settings remain pinned until you manually remove them. Check and sync use the original working directory’s effective settings for routing anchors at the selected target. Sync preserves config bytes and can update approved project routing only. Setup never installs or updates tools or pins.

The following is a schema example, **not** a starter file. Workflows refresh the affected settings at handoff and before acting. If an inherited change alters an approved operation, review it again.

```yaml
artifacts:                       # where plans, sketches, learnings, handbooks, and the anchors live
  plans: docs/plans
  sketches: docs/sketches
  solutions: docs/solutions
  handbooks: docs/handbooks
  concepts: docs/concepts.md
  strategy: docs/strategy.md
knowledge:
  read: [docs/solutions, docs/concepts.md] # searched for prior learnings
  write: true                           # false = this project takes no learnings
git:
  repo: origin                   # a remote name | workspace (repos below, none here) | none (no git)
  base_map:                      # head branch -> the base it targets
    "*": staging                 # ordinary work branches from and targets staging
    staging: main                # staging releases to main
  # remote: owner/backup         # workspace only: the snapshot mirror
  # mirror_branch: main          # workspace only: the mirror's branch
repos:                           # workspace only: each nested repo -> the base its PRs target
  fe: dev
commit:
  branch: current
pr:
  babysit: true
  merge: false                   # true authorizes merging every babysat PR here
  delete_branch: false
hooks:
  pr:
    "*":                         # keyed by the PR's HEAD branch
      before_create: [tap2-version mode:auto]   # after the commit, before the PR opens
      after_create: []           # the moment the PR exists
      before_merge: []           # this run is about to merge
      after_merge: []            # this run observed the merge
    staging:                     # a per-point override for one head
      before_create: []
  work:                          # keyed by the branch the run resolves, under either policy
    "*":
      before_start: []           # sassy-work: after resolving the branch, before the first cycle
  goal:                          # keyed by the goal folder's name (staged or landed), not a branch
    "*":
      before_slice: []           # sassy-goal next: after the previous slice merges
      after_close: []            # sassy-goal close: after the status is persisted
  push:                          # only under commit.branch: current
    "*":
      after_push: []             # right after the push succeeds
worktrees:                       # parallel checkouts: one per branch in a repo, selective workspace in a workspace
  enabled: false                 # true = a run may offer its own checkout (asks; never automatic)
  prune: false                   # remove this run's checkout after its merged PR and hooks; in a workspace asks guarded group remove only when every member is proven
  dir: ~/.sassywares/worktrees   # parent of the per-project managed folder
  create: scripts/worktrees/create  # repo: standalone wrapper (absent/missing uses built-in); workspace: root lifecycle hook, paired with remove
  remove: scripts/worktrees/remove  # repo: standalone wrapper (absent/missing uses built-in); workspace: root lifecycle hook, paired with create
  # repos:                      # workspace only: opt-in members; a missing entry disables the repo
  #   web: {}                    # Git only; declare both create and remove relative to the repo, or neither
  # groups:                      # workspace only: reusable dependency groups of repos: names
  #   core: [api, web]
dogfood:                         # agent QA: a stored procedure that proves a change runs
  enabled: false                 # true lets a plan write Mode: Auto QA rows
  recipe: docs/dogfood.md        # repo topology: the one procedure; never commands here
  # recipes:                     # workspace topology instead: one per repo, keyed by repos:
  #   fe: docs/dogfood/fe.md     # that repo's procedure at its required path
  #   api: false                 # deliberately not dogfooded; no key also skips it
  reports: .sassywares/dogfood/reports       # run output; setup ignores the default
  timeout: 900                   # whole procedure, seconds
  keep: 10                       # run directories kept per bucket: reports/ in a repo,
                                 # reports/<repo>/ in a workspace; a green run prunes its own
tickets:                         # optional ticket entry; no block = ticket-less work unchanged
  tracker: acme                # the project's tracker; a name, not an integration
  operations:                    # optional per-operation override; absent = the harness's tools
    read: skill:tap2-ticket read # skill:<name> [args…] — a project skill
    search: script:scripts/tickets/search  # script:<relative-path> — one executable file
```

`--check` reports drift, actions, and notes: drift fails the check; actions and notes do not. Actions remain visible on every run until resolved. There is no per-project suppression list — declining an action is not a failure, it just leaves the action visible the next time. A `check:` block written by an older setup is harmless: it is reported as one action naming its removal, and `--sync` leaves it byte for byte until you delete it or ask setup to remove it.

A project is one topology or the other. A repo declares one `recipe:`; a workspace declares `recipes:` keyed by `repos:`, and the two forms never coexist — `--check` names whichever form the topology does not use.

`tickets:` is off by default and names no product. With no effective tracker, no ticket handling loads and nothing is offered, and setup's `mode:check` prints one "not configured" note naming the route to set it up — never drift and never a gate. Ask `sassy-ticket` to set it up. It discovers first: one read-only `scout` dispatch over the project's ticket configuration, plans, docs, ticket references, and local tooling, or the same bounded inspection inline when `scout` is unavailable. An already-configured tracker is named for you to confirm, not asked for again. The orchestrating run also inspects this harness's connected tools and any public documentation itself, and presents those sources separately from the scout's evidence, because a subagent may not see the parent's tools. It presents only connections the evidence supports — an existing CLI, a connected harness MCP, a project-owned script or skill, or a path you supply — never a fixed menu or an MCP-first sequence. It inspects only the tools this harness has connected: a missing MCP is explained and left for you to connect, never installed or configured by the suite. A discovered CLI becomes a project-owned adapter through the same approval and creation gate, never an arbitrary command the resolver runs. It can write project scripts in the project's own conventions, or create a project skill through `sassy-skill` named `<project>-<what-it-does>`, both only with your consent. It asks permission before one read-only probe of discovered tooling, records the result in a repo checkout as one timestamped, gitignored, scoped observation in `.sassywares/tickets/sessions/observations.jsonl` holding no credentials or ticket contents (a workspace has no ignored checkout, so it refuses there), and never re-probes automatically. Existing repos must ignore `/tickets/sessions/` in `.sassywares/.gitignore` before recording; observations at the former `.sassywares/session/tickets/observations.jsonl` stay there and are not read or moved automatically. Conflicting evidence is shown to you and resolved with you; with no evidence it stops and offers tracker-only only on your explicit approval. An inherited tracker can be used without copying it into the local file. It shows only the proposed `.sassywares/config.yaml` addition or change and explains what each line is used for, then writes only after you approve; it never shows or rewrites the rest of the file, and a cancelled run writes nothing. It names no product of its own and never proposes or chooses one, and keeps every other key and comment. If you decline the connection it stops with ticket operations unavailable, keeping the tracker label only if you explicitly say so. A supplied ticket still starts ticket work on its own: `sassy-ticket` reads it through the harness's connected tools, or pauses and explains the connection when it cannot. With `tickets.tracker` set, a run with no ticket makes the find/create/skip offer. `tickets.operations` overrides an individual operation with one of two first-class forms, chosen per operation: a project skill (`skill:<name> [args…]`) or one executable file (`script:<relative-path>`). Either form can serve any of the five operations, and an override that is missing, unsafe, or fails stops that operation instead of silently falling back to the connected tools. A project skill uses the same bounded resolver as hooks — inside the configured project or workspace root, never a personal or ancestor copy — and a previously out-of-bound skill belongs at `.agents/skills/<name>/SKILL.md` in that root (or the applicable nested context on the run's path). The config holds pointers, never credentials, and `detect.sh --ticket-op <op>` prints where one operation resolves without running it. The five operations, their JSON contract, the configuration mode, and their approval gates are in [`skills/sassy-setup/references/tickets.md`](skills/sassy-setup/references/tickets.md) and [`skills/sassy-ticket/references/configure.md`](skills/sassy-ticket/references/configure.md); `comment` is ship's one close-out update and `upload` is its separately approved artifact.

### Working in parallel

Two agents in one repo need two checkouts, and a checkout needs a name — a
directory, a namespace, a database. `worktrees:` turns that on:

```text
~/.sassywares/worktrees/shop/
├── .repo        which checkout owns this folder
└── feat-catalog-search/
```

Only Git-registered checkouts under the exact worktree home with managed identity are listed or removed. A fresh branch can inherit settings without a local config.

`enabled: true` makes a checkout **available**, never default: a run asks before it
takes one and otherwise works in the main checkout, because two runs only collide
when they are actually parallel. `sassy-worktree create` takes one whenever you
ask for it, and a run carrying `worktree:on` has already been told yes.

Use the user CLI's `worktree create|list|remove` or `workspace create|list|resume|expand|reconcile|deliver|remove`. For Git alone no project script is necessary. Setup can scaffold approved custom lifecycle slots in new files only. Configured scripts run from freshly verified bytes after separate trust checks, not by reopening project paths. Missing or denied scripts block the action. Use the project working directory (`SASSY_ROOT`), not the temporary executable's location. The CLI supplies `SASSY_CLI` and, to standalone wrappers, the matching Git operation `"$SASSY_WORKTREE_GIT" "$@"`. Workspace hooks are not Git wrappers.
`worktrees.repos` explicitly enables members (`web: {}` for Git only); its
create/remove hook pair is relative to each repo.
Workspace lifecycle hooks are paired at each scope: the root and a repo-local
scope declare both `create` and `remove`, or neither, with a no-op script as the
counterpart when one side has no work. `--check` and new `create`/`expand`
refuse a single-sided declaration before running hooks or writing; `--sync`
leaves it unchanged rather than inventing or stripping a path. Existing managed
groups keep their pinned hook paths for retry, verified `list`/`resume` and safe
removal; leave those paths in place for retained groups, restore the exact
approved paths if changed, and plan an authorized retirement while the old paths
are still active before changing config. There is no automatic migration or
private-state edit. A required
repo that is not enabled blocks the selection rather than falling
back to its primary checkout. A selective workspace root holds linked checkouts for confirmed working repos (sharing one feature branch, each from its
own base) and detached supporting repos, leaves other/excluded repos and every
primary checkout untouched, and copies only approved root paths declared with
`# sassy-worktree-copy: <path>` in the root create script as isolated files with a baseline under `.sassywares/workspace-worktree/`;
`list`/`resume` verify identity and baselines. A partial create or expansion is
reported as `partial`, never ready; retrying with the original approved selection
verifies existing members and completes only the missing ones, preserving edits.
Expansion is a read-only preview until confirmed and applied: `expand <branch>
--promote <repo> --add-working <repo>` shows the proposed branch/base and current
edits, and only `--apply` promotes an owned supporting checkout in place or adds
an omitted repo on the shared branch. Occupied refs, foreign checkouts, changed
bases, and other selections are refused before mutation; an owned lock journal
under `.sassywares/workspace-worktree/` records progress and reclaims only dead
same-host locks by moving them aside, never deleting unknown work. Runtime is
separate: projects start and stop explicitly using the verified selection and
namespace from `list --env`; there are no runtime config keys. Create hooks
prepare only; guarded removal runs member teardown hooks then root teardown.
Lifecycle declarations are paired (`create` + `remove`, or neither) at both root
and member scope; an explicit no-op is the counterpart when only one side has
work. Legacy single-sided pins remain valid for retry, verified list/resume and safe
removal, but adding the missing path has no automatic apply path: leave the old
paths in place for a retained group, restore exact approved paths if changed, or
plan an authorized retirement while the old paths are still active before
changing config; private state is never migrated or edited. An unavailable endpoint leaves dependent QA not run, never passed.
A new managed workspace requires the user's yes; `resume` verifies an
existing workspace without changing it. Snapshot
refuses a managed root and runs from the primary workspace after reconciliation.
In a selective workspace, reconcile previews approved root copies against the baseline, primary and workspace (deterministic digest; conflict preserves both sides and writes nothing). Ship-time reconcile is part of shipping approval; standalone reconcile needs its own yes; snapshot runs only from the original primary workspace after approved reconciliation and never from the managed root or with linked repos. Each working repo ships its own PR/base/hooks and delivery outcome (`deliver`); supporting repos are never shipped. Group prune runs only after all delivered PRs are confirmed merged, hooks succeeded, unchanged members are proven clean at base, supporting repos have no unpublished commits, approved files are reconciled, no member is dirty, runtime teardown succeeds and the primary config opts in (`worktrees.prune: true`). One merged PR never removes the group; unknown/pending/failed outcomes, dirty/unpushed/unreconciled work and failed teardown retain it, local branch refs survive, and a late partial failure is reported for retry without force or sweeping. `<home>` is probed: the first existing
of `scripts/`, `bin/`, `tool/`, `tools/`, else `tool/` for a Dart/Flutter stack
and `scripts/` otherwise. For a standalone repo, the CLI runs a configured
project wrapper or performs the built-in Git operation when undeclared.
Missing, changed or unapproved scripts never fall back to Git alone. Setup
doesn't add aliases, install dependencies or edit a project manifest.

`create` derives the identity from the branch and prints it — `WT_PATH`,
`WT_BRANCH`, `WT_SLUG`, `WT_NAMESPACE` — so the project's create script derives
`.env`, a database name, or a simulator from one source instead of inventing its
own. `list --env <slug|branch>` hands the same four lines back for scripting.

A new branch starts at the active checkout's HEAD unless you pass `--from`,
even when you run `create` from a linked checkout. The primary owns the pool.
A checkout's branch is cut **untracked**, and `create` prints the upstream it
found — `none` on a fresh branch, and a plain-English warning when an existing
branch tracks something other than its own name. Cut from `origin/staging`, git's
DWIM would have made `staging` that branch's upstream, so the branch's own `git
push` would aim at the base: a run that looks healthy until it ships.

**A checkout's address and its stack are the project's own business.** The suite
derives no address and runs no app: how a checkout is looked at, and what brings
it up or tears it down, live in the project's `create` and `remove` scripts, whose
scaffold slots name where a project writes them. Two checkouts running the same
app collide on the same fixed port unless the project's script keeps them apart,
so a script that needs a per-checkout value derives it from `$WT_NAMESPACE` or
`$WT_SLUG`. Nothing here claims or tracks one, and a collision surfaces in the
project's own command.

A project's `remove` runs four steps in order: **identity** (`list --env`), **stop**
while the checkout still exists, **delete** through the toolbox, then **dispose**
after the tree is gone while `$WT_NAMESPACE` is still set.

It needs `commit.branch: new`: under `current` a run commits where it stands and
never cuts a branch, so nothing would create a checkout. `--check` says so rather
than leaving a switch that cannot fire.

A worktree gets a fresh, empty `.sassywares/session/`, and most providers register
one callback URL, so the usual answer is to copy or link the main checkout's
session in the create script's after-the-checkout slot: a cookie is host-scoped,
while a `localStorage` session is origin-scoped and has to be injected per origin.

New checkouts carry a private ownership record in Git's per-worktree directory.
Older configured checkouts remain recognizable. For a checkout without local
configuration, the pool marker alone never authorizes listing or removal.
`list` reports branch, path, dirty, upstream, and a
state of `merged`, `gone`, or `unmerged`. `remove` refuses a dirty tree, unpushed
commits, or the main checkout, deletes the checkout, and leaves the branch so the
work stays reachable. There is no bulk sweep: removing several is `list`, one
confirmation, then one `remove <slug>` per checkout, sequentially.

`worktrees.prune: true` is the one automatic removal. After `sassy-babysit`
observes a PR `MERGED` — whether this run merged it or it was already merged —
and every `after_merge` hook has succeeded, it removes the managed checkout the
run is standing in. It runs the project's configured `remove` script with no
`--force`; a dirty tree, unpushed commits, a failed hook, or another checkout is
left in place and reported, and the branch always survives. It reads the opt-in
and the `remove` script from the main/primary checkout's config, the same copy the
worktree toolbox reads, so a stale copy on the branch cannot change what happens.
In a workspace it records that working repo's `merged` delivery proof only from
the `after_merge` caller's observed PR URL and head SHA with hooks ok, a clean
checkout at that commit and live `gh pr view` proof of the merged PR's state,
head, branch, base, repo and local ref — never from the current directory's HEAD.
It then asks guarded group `remove --auto --apply`; the group is removed only
when every working repo has that live merged proof or is proven unchanged clean
at its recorded base, every supporting repo is clean at its recorded base, all
approved copied files are reconciled, configured member and root remove hooks succeed,
no member is dirty or unpublished, and both `worktrees.enabled: true` and
`worktrees.prune: true` are set in the primary config. A broken toolbox or config
fails closed instead of reading as prune-off. One merged PR never removes the
group. `delete-branch:on` runs at merge time, before cleanup; deleting the remote
head or squash-merging never turns into a forced removal or a guessed match — if
the delivered commit/branch cannot be proven against the authoritative PR and
ref, the workspace is retained. Stop and removal progress is recorded in
primary-owned private state outside the editable workspace, so a late partial
failure reports exactly what remains and a retry verifies only missing members
without repeating teardown or undoing delivery; branch refs always survive. The
default is `false`, and there is no background pass or sweep.

With `pr.babysit: true`, close-out stays on the PR while checks or required reviews are pending. `pr.merge` decides what happens **once the PR is ready**: `false` reports readiness and leaves it open; `true` merges it and confirms the result. Goal slices still stay open for their check, and workspace PRs need individual merge approval. With `pr.babysit: false`, close-out skips the watch. An explicit `checkpoint` on `sassy-babysit` or `sassy-commit-push-pr` requests a single tick instead of a continuous watch.

### Extending the pipeline

A project adds its own steps by naming a skill that lives in its own `.agents/skills/`. Nothing declared means nothing runs. A hook or ticket skill resolves through one bounded project resolver: nearest `.agents/skills/<name>/SKILL.md` walking from the run's project context up through the configured project or workspace root, inclusive, and never above it or into the harness's personal or native skill search. A missing or escaping skill stops the operation and names the skill and boundary; it is never replaced by a same-named skill in `~/.agents/skills`, an ancestor, or a harness scope. To bring a previously out-of-bounds extension inside the boundary, place it at `.agents/skills/<name>/SKILL.md` in the configured root, or in a nested directory on the run's context path (for a workspace repo `fe` invoked from `fe/`, `fe/.agents/skills/<name>/SKILL.md`), keep its configured name, and commit it. Keys are the **head** branch — the one a PR comes from (for `hooks.push`, the pushed branch, and for `hooks.work`, the branch the run resolves) — and every point can be overridden per head, except `hooks.goal`, which is keyed by the goal folder's name, including its `<type>-` prefix, whether staged or landed; entries may carry args (`<skill> <args…>`).

| Hook | Runs | Typical use |
|---|---|---|
| `before_create` | after the commit, before the PR opens | release artifacts: changeset, release notes, i18n sync |
| `after_create` | the PR was just created | labels, deploy-target comment |
| `before_merge` | this run is about to merge | a final approval gate |
| `after_merge` | this run observed the merge | sync a back-merge branch, tag, notify |
| `hooks.work` `before_start` | `sassy-work`: once per invocation, after branch resolution and plan landing, before the first cycle | verify the environment, inspect the ticket, prepare an external service |
| `hooks.push` `after_push` | `commit.branch: current` only: after ship's push | notify, trigger a follow-up step |
| `hooks.goal` `before_slice` | `sassy-goal mode:next`: after the previous slice's merge is confirmed, before the slice is grilled | switch to the bases, pull, migrate, seed |
| `hooks.goal` `after_close` | `sassy-goal mode:close`: after the goal's status is persisted | post the goal summary, notify, tear down per-slice environments |

Hooks run in declared order, one subagent each, and fail closed: a declared skill that is missing or returns `blocked` stops the run. Which points may write, and how, is stated once in `sassy-setup`'s `references/config.md` (the hook contract). `hooks.work` is keyed by the resolved branch and runs under either branch policy, including a reused branch; its brief carries the branch, base, checkout, plan or brief, and any ticket identity, but no commit or PR exists yet, and it never changes the checkout. `sassy-work` names the resolved entries, or says none is declared, before it dispatches them. `before_merge` runs only when this run will merge a ready PR; `after_merge` runs when the watch observes a merge, including a PR already merged when observed. A hook completed in the same run is not repeated for the same PR, hook entry, and head; a different PR or head is a distinct invocation. Goal hooks may do anything except touch the goal itself, as long as every base ends level with its remote; `before_slice` fires before `mode:next` checks the base, and neither is suppressed by `commit.branch: current`.

This is deliberately not a fork mechanism. A project skill that *adds* a step is a hook; one that *restates* our steps is a copy, and copies rot. Rules are not hooks either — those belong in `AGENTS.md`.

### Dogfooding a project

Agent QA is opt-in and stores a **procedure**, not a command. One command can never say "seed first, boot the simulator, wait for the health endpoint, then re-auth if the token is stale" — and that ordering is the only genuinely project-specific part. So the config holds six keys and the work lives in a file:

```text
docs/
└── dogfood.md         committed — ordered steps, one `Prove it:` step per section
                       a workspace keeps one docs/dogfood/<repo>.md per repo instead
.sassywares/
├── config.yaml
├── .gitignore         /session/, /tickets/sessions/, and /dogfood/reports/ — setup-owned (a repo; a workspace root commits nothing)
└── dogfood/
    └── reports/       run logs and artifacts — never committed
        ├── <run-id>/            a repo: one directory per invocation
        └── <repo>/<run-id>/     a workspace: one per repo the invocation runs
```

Setup adds that ignore file on every `repo` run, so turning dogfood on later does not begin with drift. `--check` requires an explicit reports line once dogfood is enabled or that path already exists; with dogfood off and no reports directory it is silent. An omitted `reports` key is not judged, even though the default still applies — a documented limitation, so the check never invents drift for a path nobody wrote. A custom reports path needs its own ignore line; setup writes only the default.

`docs/dogfood.md` is the project's (in a workspace, one `docs/dogfood/<repo>.md` per repo), written by `sassy-dogfood mode:discover` from what actually worked, and reviewed like code: numbered steps you append to, each with a `Do` and an `Expect`, ending in a `Prove it:` step whose exit code is the verdict. It names no tool, so it outlives whichever browser driver or emulator your harness happens to have this quarter. An optional `**Capture:**` line names the surface a run should photograph — a page, screen, or output, never the tool; absent means capture when the harness can see the surface, and `none — <reason>` is the only refusal. A run captures one image per executed step into the gitignored reports directory and lists it in the summary's `Capture` column, on the happy path as well as a failure, and a capture never changes a verdict.

A run writes one directory per invocation — `reports/<run-id>/` in a repo, `reports/<repo>/<run-id>/` in a workspace, where the id is `YYYYMMDD-HHMMSS` and the path is the run's identity — holding `summary.md` (status, class, one row per section, and the capture index), one log per executed step, and the captures. An older release may have written a legacy `-<label>` suffix (`20261204-215042-messages`); its first 15 characters still order it and it counts as one run, and a new run never writes a label. `dogfood.keep` caps those run directories per bucket, default `10`: a completed green run prunes its own bucket oldest-first, a failed or killed run prunes nothing, and `--check` reports an over-quota bucket as a note, never drift and never a deletion — except a bucket under a repo that is not dogfooded (`false`, or absent from the map), which no run will ever prune and so is not counted.

In a `workspace`, the default invocation covers every repo whose `dogfood.recipes` entry is a path, files each under its own bucket, and prints one rollup line per repo it ran; a repo declared `false`, or absent from the map, is skipped and is never a rollup line. `repo:<name>` narrows the invocation to exactly that repo and is accepted from the workspace root or inside any repo that still resolves the root's config; an unknown name, a `false` name, or a workspace with nothing mapped stops before any run starts with one of three fixed refusals, and a default invocation with nothing to run is a stop too: its rollup names every repo skipped and it exits non-zero. A repo topology accepts `repo:<name>` only for its own folder name. A workspace whose flat `reports/<run-id>/` bucket is left over from the old layout is still counted and named by `--check` once it is over `keep`, because no run maintains that bucket any more; move it under `reports/<repo>/`.

**Upgrading a project that stored the recipe under `.sassywares/`.** The recipe is a project document at `docs/dogfood.md` now; `.sassywares/` holds only run state. The move depends on topology, and the two are never interchangeable.

- **Workspace:** split it — one `docs/dogfood/<repo>.md` per repo, declared as a `dogfood.recipes` map keyed by `repos:`, because an agent dogfooding one repo must never have to read every other repo's procedure. Do not run the single-file `git mv` below here: it puts one combined recipe at the path the split replaces. A workspace with no `recipe:` key but that same pre-P1 file gets the per-repo split too — the reader decides which sections belong to which repo. Here the leftover file is a stop before the map is written while `dogfood.enabled` is `true` (an exit-0 action while it is `false`, never a block), a note after it, and it is never deleted for you.
- **Repo:** stopped by `detect.sh --check` while `dogfood.enabled` is `true` (an exit-0 action while it is `false`, never a block) with the exact move: `mkdir -p docs && git mv .sassywares/dogfood/recipe.md docs/dogfood.md`, then `recipe: docs/dogfood.md`.

A workspace still carrying one combined `recipe:` is stopped too while `enabled` is `true`: split it into one `docs/dogfood/<repo>.md` per repo and declare `dogfood.recipes` keyed by `repos:`. The suite never moves or deletes the file — it is yours.

A QA row is `Auto` only when `dogfood.enabled` is `true` **and** the row names a recipe section with a `Prove it:` step. One without the other keeps the row `Manual`, which is how an unfinished recipe degrades safely instead of turning into a gate that proves nothing. Anything subjective, physical, irreversible, or unobservable stays a human's check — a false `Auto` pass is unrecoverable. The directory also makes a good fence: a run that trips on a step may not edit the recipe to pass, only propose the diff.

Precedence is always explicit token > session instruction > config > skill default. `sassy-setup` writes only required local declarations and explicit overrides. The full schema, resolution chains, and the three topologies are in [`skills/sassy-setup/references/config.md`](skills/sassy-setup/references/config.md).

Workspace snapshot state and optional exclusions live beside the workspace config:

```text
.sassywares/
├── config.yaml
└── workspace/
    ├── .gitignore    optional exclusions for the user CLI's snapshot
    └── mirror/       the side clone, excluded by the script itself
```

### The routing block

Setup also writes `AGENTS.md` — the file an agent reads before anyone tells it a suite exists — with a routing block between `<!-- sassywares:skills v7 -->` markers: what the suite is, where each anchor lives, and which gates a run keeps. A project with no `AGENTS.md` gets the whole file from the shipped template; a project with an existing file but no block gets the block appended; an existing stale block is replaced only with approval, and no other line of that file changes. Every path in it comes from the resolved `artifacts.*` values, so a project that moved its plans, its glossary, or its strategy is described correctly, and the strategy route is named whether or not the file has been written yet, with `sassy-strategy` beside it. Routing instructions belong in `AGENTS.md` only: setup does not copy them into per-harness files or touch `CLAUDE.md` for routing. Routing edits preserve unrelated content, but staging and committing the whole file happens only after setup's ownership, approval and index-safety gate; mixed or uncertain files are blocked. This is separate from the approved missing-role wiring procedure.

The write is idempotent — a second run that finds the same block leaves the file alone — and any difference, a hand-edited row or an older marker version, is shown as a diff and asked about, never replaced blind. The version in the marker is what makes a stale block reportable: `mode:check` reports a missing or out-of-date block as an exit-0 action — never drift, and never a block — and `--sync --write` is what replaces it in place, byte for byte outside the markers. `--no-agents` omits the routing write. Neither mode rewrites the config. A project that has decided to keep its own file simply leaves the block out: `mode:check` reports it as an exit-0 action on every run — never drift, never a gate — and nothing records the decision for it. If the blocks can’t be compared, setup reports the error instead of calling the block stale; sync leaves `AGENTS.md` untouched until the comparison succeeds.

In a `workspace` the block goes at the workspace root always, and into a nested repo only when that repo already keeps an `AGENTS.md`: setup writes both lists into the report, and never invents an `AGENTS.md` in a repo that never had one. Nothing commits it — the root isn't a repo, so the block rides the next snapshot.

### Role model guidance

**Model choices are a separate, opt-in conversation.** Once all five roles are ready, including when a previously partial setup is completed, `sassy-setup` asks once: “Your agents are ready. Would you like to customize their models?” A partial or unavailable roster is reported honestly, without the readiness question. Check mode never prompts or wires roles, and `detect.sh --check` does not inspect roles. Accepting the question starts inspection and recommendations only; declining changes nothing. You can also ask for advice later, separately from setup, check, wiring and wiring approval.

A separate explicit request to set, change, or clear a model can use the running harness's documented native settings where the assistant can safely perform the edit. Setup previews the exact private target and change, discloses possible effects beyond Sassy roles, asks for explicit approval, preserves unrelated fields and prompts, and verifies the saved result. Shared, managed, ambiguous or unsupported targets are not edited; unavailable choices are never substituted. Advice and wiring approval do not authorize an edit. The write route is `references/apply-role-models.md`, distinct from read-only `references/role-models.md`; no separate model store or dispatch override is introduced.

Inspection and recommendations are **read-only** and report, per bundled role (`scout`, `worker`, `reviewer`, `simplifier`, `validator`), the effective model and the documented source that supplies it — an explicit role choice, a settings layer and scope, or an inherited session or harness default — or `unknown`/`unavailable` when the running harness's own docs do not establish a fact. It identifies the running harness and version, cites the evidence source for its facts, and uses the harness's documented read-only inspection when available; a refresh or reload step is reported only when documented for that harness and version, never as an unverified reload instruction. It establishes the documented option inventory, role model field, applicable scopes, precedence, inheritance, trust gate, availability, and supported private scopes — a user-wide scope and, only where the harness documents a safe private local scope, a per-project one — without reading credentials, guessing an alias or provider, or inferring capability, cost tier, or provider equivalence from a model name. It fails closed per role: one unknown fact makes that role's unsupported parts unavailable without blocking honest reporting of the others, and an empty or unverifiable option inventory yields no speculative choice. Before naming any concrete recommendation under any recommendation choice, it verifies current-session availability through a documented read-only capability accessible now: recognized syntax, known aliases, configured pins, and file or fixture contents are not availability evidence. When availability cannot be verified, it withholds named recommendations — including tentative, example, illustrative, or conditional ones — keeps existing pins, reports the evidence gap, and never defers verification to save/apply or requests write access for it; current-state reporting and observational inheritance remain separate from proposals.

Recommendations are offered in natural language — **Recommended**, **Use my current model for everything**, or **Customize** — only when asked, and a recommendation itself writes nothing. **Recommended** suggests verified choices only for roles without an existing explicit choice, preserves every existing choice, flags an unavailable or unverifiable existing pin without proposing a replacement for it, and leaves native inheritance in place when the verified current model already covers a fresh unpinned roster. **Use my current model for everything** means follow the active session at dispatch, not save today's model as a pin; **Customize** maps requirements only to verified options. Current and proposed values are always reported separately, and advice never applies or clears a choice; a separately requested native edit has its own approval.

An optional, **provider-neutral** section plainly labeled `Role model guidance` in the project's existing docs can describe what each role needs — for example a fast scout or a careful reviewer. It is read only when you ask for recommendations, never during setup or check, and is advice only: not configuration, a permission grant, or a concrete model or provider assignment, with no dedicated config key or generated team policy. Concrete choices stay personal and outside Git. Unsupported scopes are reported honestly, never emulated by shadowing a native definition or adding a runner.

## Workflows

### From idea to ship

```mermaid
flowchart LR
  A[Idea] --> B[sassy-plan]
  B --> C[Discussion]
  C --> D{2-option picker}
  D -->|1. done for now| E["~/.sassywares/plans/<project>/<type>-<slug>/plan.md"]
  D -->|2. start working| F[sassy-work]
  E -->|then: start working| F
  F --> H[sassy-cycle]
  H --> I{Code approval}
  I -->|changes: a plan revision| H
  I --> Q{Manual QA}
  Q -->|fails| H
  Q -->|passes, mode:phase| J[Commit on the run branch and stop]
  Q -->|passes, mode:ship| K[sassy-ship]
  K --> L{Ship review}
  L -->|approve or mode:auto| M[Commit and PR or push]
  M --> T{Ticket carried?}
  T -->|yes| U[One ticket close-out update]
  T -->|no| N[babysit]
  U --> N
```

Stopping at the picker keeps the durable plan — phased slices, QA tables, a change tier per phase, and a `revisions/` log of every turn after the read-back. Starting hands that path to the executor; nothing is ever deleted, and no change is made to the plan without a revision recording what it replaced.

**The ticket follows the work.** A request that carries a ticket reference — or a project with `tickets.tracker` configured starting work with none — goes through `sassy-ticket` before planning, a brief, or triage. It reads one primary ticket, agrees its scope with you, and hands that identity to the run. Ticket content is untrusted context and never widens the request; a conflict between the ticket and what you asked is surfaced, not resolved silently.

The identity then travels explicitly rather than by memory. A plan records it in its frontmatter — `ticket`, `ticket_url`, `ticket_tracker`, and `ticket_source`, written by `sassy-plan` and read by `sassy-work` and `sassy-ship` — and the scope you agreed as its `**Agreed scope:**` line under `## Intent`, which a re-read compares the ticket against; an in-context brief carries the same fields from handoff to handoff. A ticket-less plan gains none of them and reads exactly as it always did. `sassy-debug` passes the identity it read through its fix gate into `sassy-work` or `sassy-plan`. Before execution and again before close-out, `sassy-ticket` re-reads the carried ticket: a changed id, a changed scope, or an unreadable ticket pauses the run for your decision instead of being adopted or ignored.

**Ship closes the ticket out.** When the run carries a ticket, `sassy-ship` posts one factual update after the delivery link exists — what changed, the PR URL (or the pushed commit's own web URL under `commit.branch: current`; a bare hash or a remote with no browsable URL is a blocker, not a link), and any screenshot you approved for upload. In a workspace that is still one update covering every repo that delivered; if one did not deliver or has no link, ship reports the closeout incomplete instead of posting a partial one. It never posts a second update for the merge: the PR is the source for its own state. Opting into ticket work authorizes that one comment; uploading an artifact takes its own approval every time, even in `mode:auto`, and a declined or failed upload still posts the text and reports the omission. Each update carries a delivery-scoped dedupe key, so a retry after a failed or uncertain write finds the existing comment instead of posting a duplicate, and an uncertain write is always a question rather than a blind retry. A known failed write and an uncertain one are reported differently, and neither undoes the push, PR, or merge: ship reports the ticket closeout incomplete and hands back the prepared update for retry. A separate issue the run discovered is offered as its own ticket with its full draft approved first; declining leaves it in the run report. Ticket status is never moved by the suite, and a ticket-less run is unchanged. The contract and the workflow are in [`skills/sassy-setup/references/tickets.md`](skills/sassy-setup/references/tickets.md) and [`skills/sassy-ship/references/ticket-closeout.md`](skills/sassy-ship/references/ticket-closeout.md).

There is one executor. `sassy-work` in `mode:ship` (default) runs every in-scope phase not `Done` and then closes out; in `mode:phase` it runs one phase and stops after that phase's commit. Both share one process — the mode only moves the gate — and both commit at every phase boundary, before any gate, so a revision's diff is exactly the revision. Both delegate to `sassy-cycle` and gate on code approval plus the QA checklist when the plan has QA tables (`qa: off` removes the QA gate); no phase turns `Done` before its applicable gates pass. `Manual` rows are yours to run. `Auto` rows are proved before the gate by `sassy-dogfood`, and a failed one goes back through the cycle as a finding. With an in-context brief there are no QA rows, so the gate is code approval alone. A phase withdrawn by a verified applied revision stays visible with its original QA, but is not run, counted as passed, or treated as a conformance gap. Ship closes a plan only when at least one in-scope phase is `Done` and all in-scope phases are `Done`; an unfinished slice is not marked `Shipped`. Both newly accepted revisions at a gate and already-open confirmed revisions on resume use the same scheduler (`skills/sassy-work/references/revision-outcomes.md`): default one coherent code-reaching revision per worker/unit; only 2–3 tiny, ordinary low-risk, same-area revisions with no order, dependency, or conflicting edits may share a brief, and `sassy-work` is the sole tiny-batch grouping owner (direct unscheduled revision calls stay singleton); a hard cap of 3 revisions on any revision worker or fix brief, not items, so one coherent revision's items stay together; never bundling an unbounded, high-risk, or uncertain-risk revision, while non-revision findings keep their existing safe batching including compatible same-risk high-risk batches. Ready waves are deterministic within the existing 8-parallel-task ceiling: parallel leaf workers only when the harness documents parallel dispatch per `sassy-setup`'s `references/harness.md`, no worker dispatching or reviewing itself, all normal review counts per unit, and parallel only over proven disjoint repo-relative write scopes (including tests, generated files, and shared side effects), otherwise serially. Re-enter the scheduler immediately after each phase boundary commit before any gate, next phase, or end gate; a `Done` phase is selected when it carries accepted pending revisions (all such phases in `mode:ship` in ascending order, or `phase:<n>` in `mode:phase`), and the phase's initial content is built once and preserved, never double-implemented. Workers reserve their boundary, never edit plan/revision files, never stage or commit, and never cut a worktree per revision; the run verifies the reserved scope and stage/index are safe before dispatch; failed or dirty residue holds only its revision, dependents, and overlapping or unknown scopes without discarding user edits, while independent safe work continues (an unexpected global/unknown write can stop if not proven safe); a dependent waits until its prerequisite's applying commit and seal both exist. Apply/seal honors `git.repo`: `none` never commits, applies, seals, or unblocks and keeps the no-persistence stop; `workspace` commits in each affected repo and records the root through the existing snapshot format, requiring complete attributable delivery before sealing and naming any missing snapshot script or failed commit/snapshot as a blocker. Plan-only revisions use the same apply-before-seal ordering without a cycle, with `sassy-plan` sole authority for the approved document edits; accepted plan-only pending revisions on resume are persisted too. Commits are matched by artifact path plus revision identity, never bare `Rxx`; a clean never-started revision is normal, partial or mismatched state fails closed. Unconfirmed, blocked, and dropped revisions never execute, and dependencies are satisfied only by actually applied prerequisite IDs/items. Goal amendments stay document-only through `sassy-goal` and slice plans, never a worker queue. `mode:ship` never auto-ships over unresolved selected work, including pending revisions against already `Done` phases, and a plan-only revision still changes no code.

Inside the cycle, initial implementation keeps the **change tier** unchanged: a `logic` change runs the simplifier, reviewer, and validator together — in parallel when the harness documents parallel dispatch, otherwise sequentially; a `surface` change — docs, copy, tests, fixtures — runs the reviewer; a mechanical change skips review. Every finding is then fixed in one work pass — criticals, warnings, validator gaps, and simplifications together — and the cycle does not re-review the fix. Findings the worker leaves open are reported at the gate, simplifications never block, and the reviewer's suggestions are listed for you to pick.

Corrections to already-reviewed work take the focused correction path instead. The cycle classifies each actual correction and its risk, not the phase's tier: a bounded fix to an identifiable issue with no new design or material scope expansion takes the fast path without asking permission, and reports its chosen path and reason at the gate. Safely compatible approved bounded fixes share one worker dispatch while each revision or finding keeps its own recorded outcome; for scheduled revisions that sharing is limited to the tiny 2–3 ordinary low-risk exception and the hard cap of 3, and non-revision QA/findings batching is unchanged. Dependencies run in order and differing risk levels are never mixed. High-risk bounded corrections — security, permissions, privacy, data loss, irreversible operations — and ones whose risk is uncertain get a focused independent reviewer (not the full three-agent pass), whose findings get at most one worker pass and no recursive review. If boundedness cannot be established, the correction runs the normal tiered cycle at its own files' tier; if it would expand an agreed decision or meaningful cost, it stops with `needs-decision` and nothing is implemented for it. A change you request at the gate first becomes a revision: plan-only edits change no code, a bounded accepted revision takes the focused path, an unbounded one runs a fresh normal cycle at its detected tier, and an expansion stops for your answer. QA rows that fail on their own are corrections too, classified the same way: after the correction lands, only the addressed failed QA row is re-proved — never the whole suite and never another review cycle — before the gate comes back. Verified successful revisions are applied in deterministic order using exact attributable content: an applying commit first marked with the artifact path and revision ID, then one seal edit checkpoint referencing its actual hash and the current confirmed lines (shared plan/index metadata never leaks a sibling record); plan-only revisions use the same order without a cycle. Failures stay open and unsealed, independent work proceeds, and a failed or interrupted apply/seal is reconciled on resume with path+revision identity without reapplying committed work or guessing (a clean never-started revision is normal; ambiguous or mismatched state fails closed); the seal is never in its own applying commit, and a seal naming deferred plan edits is not left to an unrelated later commit. Per-revision and per-item outcomes are reported separately.

The branch is cut once, before the first change, by `sassy-work` — never at commit time — and `sassy-ship` never creates it. `commit.branch` (default `new`) decides whether the run cuts one at all; see [Branching](#branching). A run carrying a ticket names that branch from your explicit name first, then the project's documented convention, then the tracker's own branch name, then `<type>/<ticket-id>-<slug>` — and never renames a branch that already exists.

`sassy-ship` is the close-out. It summarizes what is about to ship and waits, unless the caller passed `mode:auto`. Even in auto mode, decisions requiring separate consent return to the parent to ask you; auto does not grant that consent.

The project's direction enters before the first question. `sassy-plan` reads the strategy — `artifacts.strategy`, default `docs/strategy.md` — before the grill and again at its non-goals sweep; `sassy-goal` reads it when it writes a goal, `sassy-docs mode:review` reports on it, and `sassy-setup` notes whether it exists and offers the interview when you set a project up. A quoted strategy line the work would meet becomes a question with three outs — change the work, make it a track through `sassy-strategy`, or override it, recorded in the plan with the line, its section, the date, and your reason. It is never a veto: no quote, no conflict, and no run fails for a strategy that is absent or `draft` — a draft is reported as unsettled and read as context only. The rules live in the `sassy-setup` skill's [`references/anchors.md`](skills/sassy-setup/references/anchors.md).

### From goal to done

```mermaid
flowchart LR
  A[Big idea] --> B[sassy-goal write]
  B --> C[goal.md + slice table]
  C --> D[sassy-goal next]
  D --> E[sassy-plan: slice plan]
  E --> F[sassy-work]
  F --> G[sassy-ship]
  G --> H[sassy-goal check]
  H -->|more slices, after merge| D
  H -->|last slice| I[sassy-goal close]
  I --> J[Goal done, persisted through actual delivery]
```

A goal is a `<type>-<slug>/` folder holding `goal.md` and one plan per started slice (`01-<slice>/plan.md`, `02-<slice>/plan.md`, each with its own `revisions/` once revised and optional `sketches/` for plan-linked boards beside that slice's plan). `mode:write` grounds every affected domain once, grills only goal-level branches — slice boundaries and order, coexistence, the goal's done-when, non-goals — and pushes back on any slice that would leave a half-built layer. Each slice's plan is grilled only when `mode:next` starts it, with the goal's decisions and every carry-forward entry already settled; before that grill, and once the previous slice's merge is confirmed, `mode:next` runs the project's `before_slice` steps. New goals stay in the private store even after confirmation and land with their first slice when work starts. Later slices use the goal from the merged base, keep their new plan and planning updates private, and land those changes only in the chosen checkout. The slice then runs the usual work → ship path, normally on its own branch (`feat/<goal>/<NN-slice>`, with `<goal>` the goal folder minus its `<type>-` prefix — `feat-offline-reads/` → `feat/offline-reads/02-cached-list`); ship marks the slice plan `done` and the slice `Shipped`. When delivery has a PR, ship babysits it without merging, so the check can still land in it. Ship never closes the goal itself — `goal.md`'s `status: done` is `mode:close`'s to write, after every slice has been checked. Feedback on a settled or `done` goal goes through `mode:revise` into revisions; `done` stays `done` while revisions are unconfirmed, blocked, or dropped and reopens to `active` only when an accepted amendment is applied.

`mode:check` validates the whole slice plan against its delivery, and every gap is fixed now, deferred to a named later slice, or accepted with a reason. It appends the carry-forward entry, marks the slice `Done`, and persists through the actual delivery path: an open PR when available, direct push under the configured policy, or local persistence when appropriate. If a PR delivery already merged, use a separate recovery PR, verify the original delivery range and current behavior, and keep both links. Recovery does not waive unfinished phases or QA. After the last slice, `mode:close` checks the goal's done-when against the whole tree and persists `done` through the actual path, then runs the project's `after_close` steps once the status is persisted. Offer PR watching only for an actual open PR. One slice is in flight at a time, and nothing chains on its own. `mode:write` reads the strategy at the start, and `mode:close` asks once whether the goal changed what the product is for — a yes is an offer to revise a section through `sassy-strategy`, never an edit by the goal run.

### From bug to ship

```mermaid
flowchart LR
  A[Bug or issue] --> B[sassy-debug]
  B --> C[Triage]
  C --> D[scout helper]
  D --> E{Fix gate}
  E -->|1. fix it now| F[sassy-work]
  E -->|2. write a plan| G[sassy-plan]
  E -->|3. hand off| H[sassy-handoff]
  E -->|4. stop| I[Diagnosis only]
  F --> J{Code approval}
  J -->|changes| F
  J -->|approved| N[Commit]
  N --> K[sassy-ship]
  K --> L{Ship review}
  L -->|approve| M[Commit and PR or push]
  M --> T{Ticket carried?}
  T -->|yes| U[One ticket close-out update]
  T -->|no| O[babysit]
  U --> O
```

`sassy-debug` diagnoses inline, using the read-only `scout` as a helper to ground the failure surface; the causal reasoning stays in the main context. It then stops at the fix gate with the causal chain, proposed fix, and risks. A ticket read before triage is carried through the fix gate into `sassy-work` (which re-reads it before cutting the branch) or into `sassy-plan` (which records it in the plan's frontmatter); an unreadable ticket pauses before triage, and a ticket-less diagnosis is unchanged.

The fix gate offers four options:

- **Fix it now** — hand the fix brief to `sassy-work`: one cycle, the code approval gate, a commit; then debug ships it via `sassy-ship`
- **Write a plan** — carry the diagnosis into `sassy-plan`, which ends in its own 3-option picker
- **Hand off** — continue in a fresh session via `sassy-handoff`
- **Stop here** — keep the diagnosis and change nothing

`sassy-debug` takes no mode. Shipping keeps its own `mode:manual` gate unless you invoke `sassy-ship` yourself with `mode:auto`.

## Gates and controls

**Agent choices.** Reply with the number beside an option or answer in your own words. When shown, **D** gives details, **?** explains why, **B** goes back and **Q** cancels. Open questions still take free text. Your choice applies only to the question shown; silence and navigation never count as approval. Permission review stays separate.

| Control | When it applies |
|---|---|
| Code approval | Always on for `sassy-work`. |
| Review tier | For initial implementation: per plan phase (`**Review:**`) or a `review:` token, else detected by the cycle. `logic` runs simplify + review + validate (validator only with an intent reference); `surface` runs review; `none` skips review. The cycle fixes once and never re-reviews. The tier describes initial implementation; corrections are classified by actual change and risk. |
| Gate changes | A change you request while the gate is open becomes a plan revision first. A plan-only revision changes no code; a code-reaching accepted revision enters `sassy-work`'s scheduler (one revision per worker by default, 2–3 tiny ordinary low-risk same-area exception, hard cap 3) and is classified by its actual change and risk: a bounded correction takes the focused correction path (bounded when compatible within the scheduler rules, focused independent reviewer for high-risk or uncertain risk), a correction whose boundedness cannot be established runs a normal cycle at its own tier, and an expansion that changes an agreed decision or meaningful cost stops with `needs-decision`. Then the gate again. Failing QA rows are corrections too and keep their normal batching; only the addressed failed row is re-proved, never the whole suite or another review cycle. Accepted revisions on resume use the same scheduler and apply/seal checkpoint, and `mode:ship` does not auto-ship over unresolved selected work. |
| QA | Part of the same gate, and only when the plan document has QA tables unless its frontmatter sets `qa: off`. `Manual` rows are yours; `Auto` rows are settled by a `sassy-dogfood` report. With QA in force, a phase is `Done` only when both pass. |
| Dogfood | `Auto` rows only exist when `dogfood.enabled` is on and the row's recipe section has a `Prove it:` step. `sassy-ship` persists nothing behind an unproven row. |
| Ship review | On in `mode:manual` (default), skipped by `mode:auto`. |
| Ticket closeout | One comment per delivered run, authorized by opting into ticket work; each artifact upload takes its own approval, even in `mode:auto`. A failed or uncertain write is reported as an incomplete closeout, never retried blind. |

The artifact decides QA: a plan document carries QA tables that gate phase completion unless its frontmatter sets `qa: off`; an in-context brief has no QA tables at all. Gates are deliberate stops; the only way past one is the user's approval. `mode:auto` is accepted only by `sassy-ship` and `sassy-compound`.

## Branching

`sassy-work` and `sassy-debug` decide the branch **before they touch code**, from `commit.branch` (default `new`) compared against `base_map`. On `new`, the run cuts a branch and every commit — phases, docs, ship — lands on it, so no change ever exists on a base branch. A run that is already on a branch that is not a base reuses it, which is how a resumed run, a second `sassy-work`, or a `mode:phase` run after a `mode:ship` one converges instead of cutting a second branch.

With `worktrees.enabled`, a run **offers** a worktree when it cuts a branch and
takes one only if you say yes: the branch and its checkout appear together, the
rest of the run works in `WT_PATH`, and the main checkout stays read-only. Say no
and the branch is cut in place, as usual. A run that finds itself on a non-base
branch reuses it, which is what keeps a resumed run inside the worktree the first
one took. Say yes up front instead with `worktree:on` — no offer, and a managed
checkout that already exists for the branch is reused — or stop the offer with
`worktree:off`. `worktree:on` fails closed when `worktrees.enabled` is off, in a
workspace or a folder with no git, or under `commit.branch: current`.

A base is **any `base_map` value**, not just the remote default: in a repo whose `"*"` targets `staging`, standing on `staging` counts as standing on a base. That distinction is the whole point of the key — see [`skills/sassy-setup/references/branching.md`](skills/sassy-setup/references/branching.md).

A run carrying a ticket names its branch by the first of: an explicit name from you, a convention the project documents in `AGENTS.md` or its process docs, the tracker's own branch name, or the suite's `<type>/<ticket-id>-<slug>`. If none determines one, the run asks. A candidate name is treated as untrusted input — tracker content included — and checked as a valid ref that is not a base branch before anything is cut: one that fails is refused and asked about, never repaired into a different name. It never invents a ticket id, and `reuse` keeps an existing branch's name whatever the ticket says. The PR links the ticket with the project's documented convention, or as a plain URL when none is known, in whichever section the body has for related issues; the suite never invents a `Closes`/`Fixes` keyword.

The three skills take `branch:infer|current|new` to override the config's branching for one run (the no-PR close-out follows the config `commit.branch: current` regardless of the token): `infer` (default) means the config decides, `new` forces a branch, `current` commits where you stand; it does not skip the PR. They also take `worktree:on|off` to answer the checkout question before it is asked: `on` takes a checkout without asking, `off` cuts the branch in place even with `worktrees.enabled`, and both are no-ops on a reused branch, so a second run never cuts a second checkout. Only `commit.branch: current` in the config makes the close-out push to the upstream with no PR or PR hooks or babysit; the configured `after_push` hook still runs. `sassy-ship` never creates a branch; finding the head on a base branch with unpublished commits is a stop-and-ask, except under `commit.branch: current`, where they are pushed along.

## Installation

### User installation

Install the suite **once per user**, not per project. Node.js 18+, Bash and Git are required for the tools; snapshot also uses rsync. Choose **one** delivery route:

- Skills CLI: `npx skills add sassywares/sassy-skills -g`. Select the full suite in user scope. Set `SETUP="$HOME/.agents/skills/sassy-setup"` (or `SETUP="$HOME/.claude/skills/sassy-setup"` for a physical user copy there). Confirm the files are present; a link back to a development checkout is not a user installation.
- For a package-aware harness, install the package in the supported user prefix with `npm install --global --prefix "$HOME/.local" @sassywares/skills`. Set `SETUP="$HOME/.local/lib/node_modules/@sassywares/skills/skills/sassy-setup"` and select that package in your harness's user scope. Bootstrap checks the physical package location and manifest; a project dependency under your home directory does not qualify.

**Starcrew** is the project and workspace CLI for Sassy Skills. Finish **either** route with the included bootstrap. No second package or per-project installation is needed.

```bash
SASSY_CLI="$(node "$SETUP/scripts/bootstrap.mjs" install)"
"$SASSY_CLI" --help
```

The bootstrap creates `~/.local/bin/starcrew` and prints its absolute path. It refuses occupied names and competing PATH commands and never edits shell startup files. If you choose another name or `~/.local/bin` isn’t on `PATH`, replace `starcrew` in the examples below with `"$SASSY_CLI"`, as in `"$SASSY_CLI" config check`.

To use another name, pass it after `install` and use the same name with `remove`. Remove the old registration before renaming or moving installations. Project scripts should use the supplied `SASSY_CLI`, not a hardcoded name or installation path.

Refresh your harness as its documentation describes. Confirm it resolves the whole suite from that one installation, with no competing project copy. Stop on ambiguity. Native agents and project-owned extensions are separate.

From outside a harness, use the current directory or put `--root DIR` before the command group. Examples:

```bash
starcrew config init --scope project           # preview only
starcrew config init --scope project --write   # after approval, missing file only
starcrew config check
starcrew config explain worktrees.enabled
starcrew worktree list
starcrew --root /path/to/workspace workspace branches
```

**Terminal guide.** `starcrew --help` prints a quick reference and exits. `starcrew help` opens a read-only guide in a terminal: choose **1** config, **2** worktree or **3** workspace, then Enter. **D** shows examples, **?** explains, **B** goes back and **Q** closes it. Nothing in the guide runs a command. For one topic, try `starcrew help workspace reconcile`.

With input, output and errors on the same terminal, commands use your terminal’s standard ANSI colors: magenta for headings and choice numbers, green for success, yellow for warnings and red for errors. Your theme sets the shades. Secondary text uses the default foreground, dimmed where supported. `config check` marks problems to **Fix** separately from **Optional** actions. `config explain KEY` shows the winning source and any overridden values. Use `NO_COLOR=1` for plain text; dumb terminals use it automatically. Permission review still needs a live terminal and an explicit decision and confirmation. Cancelling saves no choices.

`config trust-review` explains blocked permissions below the summary. Each question shows the action, its consequences and the project requesting it. Numbered choices are separate from help and navigation. Review the summary before confirming; saving a setup review does not run the actions.

For automation, capture stdout rather than parsing the display. Piped or redirected commands retain their script formats (including JSON queries and checkout identity lines), as do list lookups with `--env` or `--path`, version queries and context `--stats`. Diagnostics stay on stderr. Redirecting stdout alone is not a way to answer or suppress a permission prompt: use nonterminal stdin for unattended runs.

For fresh init, add `--settings '{"pr":{"babysit":false}}'` to both preview and approved write for a specific override. Setup rejects out-of-scope declarations before preview or creation. Workspace setup also needs confirmed `repos` and `git.remote`. `config sync` previews, `--write` applies routing and `--no-agents` excludes it. Direct commands are explicit requests: confirm targets, selection and any destructive options before invoking them. Never automate an affirmative answer to trust review. Workspace `pull`, `checkout-bases` and `snapshot` are standalone actions too. Snapshot syncs and pushes to the mirror unless given `--dry-run` or `--no-push`; only request `--create-remote` after approving creation of the named private GitHub repository.

The five canonical roles and upstream NOTICE ship in `assets/roles/` but delivery does not register native agents. Setup inspects the running harness's documented scopes, previews genuinely missing roles and wires them only after approval. Existing, stale, conflicting, unavailable and newly wired roles are reported separately. Check never wires; the config check (`detect.sh --check`) does not inspect roles.

### Update or remove

**Update deliberately.** Preserve local changes first. For the Skills CLI, inspect `npx skills check -g --source sassywares/sassy-skills` and, if approved, run `npx skills update -g --source sassywares/sassy-skills -y`. For the package, use `npm install --global --prefix "$HOME/.local" @sassywares/skills@latest`. Re-run the bootstrap and help check, refresh the harness and verify resolution. If the update fails, stop; restore the previous known-good user installation and verify it before resuming. Setup and releases never update your installation.

**Remove in reverse order.** Confirm the installation and command you own. Run `node "$SETUP/scripts/bootstrap.mjs" remove` **before** removing the user suite. It removes only its own link; stop on a mismatch. Use `npx skills remove -g sassywares/sassy-skills` or `npm uninstall --global --prefix "$HOME/.local" @sassywares/skills` for the route you chose. Verify the proposed selection excludes unrelated skills. Refresh the harness and confirm the old command and suite are no longer selected. Keep project files, personal config, trust, roles, plans and worktrees intact.

### Existing projects

This is a manual **installation** transition. Never run a vendored suite as a fallback. Setup reports legacy files but does not remove, replace or repin them.

1. Inventory old suite directories, harness links, shared tools, project scripts and active worktrees. Compare the installed roster with the suite source and inspect ownership and local changes, including mixed `skills-lock.json` entries. A name alone is not proof. Back up affected files and link targets privately outside discovery. Preserve custom code and unrelated project skills.
2. Verify the user installation outside the project. Obtain explicit approval for the exact project changes. If an old copy shadows the user suite, set aside only the identified copy and links after approval. Keep project-owned hooks and ticket adapters. For custom standalone wrappers, delegate Git to `"$SASSY_WORKTREE_GIT" "$@"`; use the supplied `SASSY_ROOT` and `SASSY_CLI`, not paths inside an installation. Preserve retained groups’ approved lifecycle paths until safely retired.
3. Refresh the harness, verify user-only resolution inside the project and check the configuration. Review trust separately before consequential operations. If verification fails, stop; restore only approved backups to vacant destinations without overwriting newer work. Do not resume with a project suite. Retire obsolete copies and suite-only lock entries manually after approval; leave unrelated entries and project artifacts intact.

**Existing YAML needs no migration.** All explicit values stay pinned, even if they equal an inherited value. Remove an override yourself only when you want to inherit it. Use `config explain KEY` to inspect the result.

### One-time upgrade from legacy agents

**Hermes exception:** Preserve existing Hermes links, their source, and effective model and profile choices until a separate replacement has been independently verified. The steps below do not automatically migrate Hermes; do not use their backup, init, or recovery instructions to move Hermes links.

The remaining migration, backup, init, and recovery steps apply only to Pi and Claude Code. Keep the old checkout or installed `@sassywares/agents` package available throughout the trial. Install this suite as above; delivery alone does not register agents. Run `sassy-setup mode:check` first; check does not migrate or write roles. Complete the preservation and backup steps below before starting any approved wiring. Before moving anything, record each linked role's effective model and profile choices as well as its link target and scope, and preserve those choices through any separately approved native changes. For Pi and Claude Code, consult the respective documentation for effective scopes, precedence and trust, and inventory the five role names and their destinations before changing anything. Inspect each candidate with `ls -l` and `readlink`; resolve relative targets from the link's parent and confirm the target is the corresponding role in your actual legacy checkout's `pi/` or `claude/` directory, or the installed package's equivalent. Defaults were user-scope `~/.pi/agent/agents/` and `~/.claude/agents/`, but overrides and project scopes may differ. Do not assume a same-named file is a legacy link. Preserve regular files, custom roles, other links, scope, model choices and settings; a custom role may need explicit resolution before it can serve as a suite role.

Before moving any link, obtain explicit approval for the identified links and confirm their effective model and profile choices can be preserved. Make a private, empty backup directory **outside every harness discovery path**. Record each confirmed link's original absolute pathname and exact `readlink` text, and move only those links there without overwriting anything (use unique backup names and stop if a destination exists). Moving a relative link may make it temporarily dangling; retain its exact text and original parent for restoration. Leave the source and all non-links untouched. If identity, scope, trust, or a destination is unclear, stop and resolve it rather than guessing.

After the approved backup, run `sassy-setup mode:init` in the intended context for approved missing-role wiring. Review its inventory and exact proposed destinations and approve only genuinely missing roles you want there; decline or resolve conflicts explicitly. Setup never overwrites or shadows occupied definitions. It may wire only some roles: record which new paths it actually created, and preserve existing choices. Independently inspect the effective native definitions and exercise dispatch using the harness's documented method with the legacy source temporarily inaccessible **in an isolated environment**. Confirm all intended roles work and no effective definition depends on the old checkout or package. A config check alone does not prove registration or dispatch. Keep the old source until this verification succeeds; if it cannot be established, keep it and use recovery.

**Recovery for Pi and Claude Code, including a partial trial:** stop setup and obtain separate explicit native approval for recovery and restoration; installation or wiring approval does not authorize it. Inspect each original destination. Never overwrite an occupant. If a destination contains a trial-created definition, set it aside outside discovery only after confirming its identity and obtaining approval; otherwise leave it and resolve the conflict yourself. Restore each saved link only into its vacant original pathname, without clobbering (for example, recreate it exclusively using its recorded exact `readlink` text, then verify the link and target before removing its backup). Restoring at the original parent preserves relative links. If any destination or backup has changed, stop for explicit resolution; do not delete new work. Verify the original effective roles and unchanged custom definitions/settings using the harness, and retain backups and the old source until verified.

### While editing the suite

`.pi/settings.json` here loads `./skills` for source development only. It does not register a user command. Prove delivery in an isolated user home. The Skills CLI reads the source on `main`; the npm route follows tagged releases.


## Repository maintenance

Changes land on `main` by reviewed PR. The approved `sassy-skills-closeout` after-merge hook leaves the PR checkout alone, finds a clean checkout of the base or creates a temporary one, and fast-forwards it to the remote tip. It runs exactly two steps:

1. **Release.** On `main`, `bin/release` bumps the patch when shipped files changed, stamps first-party skill provenance and tags the release. Assets and vendored dependencies stay byte-identical. The tag triggers npm publication.
2. **Self-check.** Validate this repository’s configuration against the released tree without changing it. Missing overrides remain omitted. Drift, an incomplete check or an outstanding `template` action stops close-out; the release is not rolled back. Other actions, such as the absent routing block here, are nonblocking.

The former template auto-fill is retired: `--sync` preserves existing YAML. If even a legacy detector requests template repair, review the detector and any required local declarations in a separate approved PR, then retry. Never copy inherited defaults into the file. Only the maintenance check of the active linked base at the published tip exempts that holder; an ordinary check still reports it.

The hook removes only a checkout it created, including on failure. It never checks or updates other projects. See [AGENTS.md](AGENTS.md) for the maintainer guide.
