# Sassy Skills — Concepts

## Source of truth

The repo's `skills/` directory is the only copy of the skills. Consumers install from it in explicit project (`-p`) scope, which vendors the files and pins content hashes in `skills-lock.json`, or global (`-g`) scope, into `~/.agents/skills/`. Agent-specific links or copies depend on installer selection and mode. See README.md's Installation section.

## Consumer project

A project or workspace that uses the suite. The close-out's sync step handles consumers registered in `.sassywares/consumers` in two ways: a **vendored consumer** has its own `.agents/skills/` copy and a pin in `skills-lock.json`, so the sync mirrors the roster, repins it, and pushes to the registered branch when skills change. A **check-only consumer** registers its setup for a read-only check after each merge, without needing a root Git repository or a vendored suite. Neither kind has its setup auto-updated; findings are reported against the consumer by name.

## Skill

A directory containing `SKILL.md`, discovered by a harness from a project skills directory, a user skills directory, or an installed package. Skills are explicit workflows, not always-on instructions. The model may invoke any of them, and the user can invoke one directly through their harness; the `sassy-setup` skill's `references/harness.md` explains how a run consults that harness's documented invocation instead of assuming one.

## Module

One file under `skills/sassy-setup/scripts/lib/`, one per `detect.sh` mode (`check`, `branch`, `sync`, `worktree`, `ticket`, `project`) or per shared surface (`common`, `yaml`, `agents-md`, `proposal`). The entry point owns the help header, the argument parse, the guards, the bootstrap paths, the `load` list, and the dispatch, and it is the only file that sets a shell option; a module defines functions at source time and reads the bootstrap paths rather than recomputing them. Each module is loaded by name with the one function its caller is about to use (`load check.sh mode_check`), so a half-copied skill exits 2 naming the file instead of running on with undefined functions.

## Write boundary

The exact set of paths a skill's run may create or edit, and so the exact set its commit step may stage — stated as a hard rule in the skill's `SKILL.md` and repeated as its commit file list. It names every surface the skill owns by name, which is why deleting a config key has to reach it: a body still naming a removed file is a boundary that commits or reports something no longer real.

## Agent

A specialized subagent such as `scout`, `worker`, `reviewer`, `simplifier`, or `validator`. Their five canonical role definitions ship inside `sassy-setup` at `assets/roles/` as harness-neutral assets delivered by the normal suite install; they are not native registrations by themselves. Setup consults the running harness's documentation, resolves each role across its applicable scopes and trust, and previews native definitions it proposes to add. Only an explicitly approved, genuinely missing role is written; existing, stale, conflicting, and unavailable roles are reported distinctly and left unchanged, and check mode never wires. Skills then dispatch a resolved role by name and report honestly when the harness cannot provide independent context or enforced access. Role inspection is separate from the config check (`detect.sh --check`), which validates config and suite skills only and does not inspect roles. A valid unrelated project lock without suite pins or vendored suite is not itself a suite installation or drift; required role readiness remains separate from optional project configuration.

- **Native role wiring** — the conversion of a bundled canonical role into a native definition in a running harness's documented format and scope, previewed with its exact destination and contents, written only after explicit approval and only when the name is genuinely missing across every applicable scope. A role occupied at higher precedence, a custom definition, an unresolved scope or trust gate, or a format that requires an unestablished model or provider is not missing: it is reported as conflicting or unavailable and nothing is written or overwritten.
- **Dispatch boundary** — the one shared rule across skills: the suite supplies the canonical role instructions, task brief, and expected result; the running harness supplies its documented dispatch mechanism and any compatible alternative. The role is loaded once (directly by the harness, or as a single embedded copy in a native definition when that is the only documented route), never pasted again into the brief. The caller passes the grounding brief's path rather than its contents. Independent context and enforced access are separate documented properties; an instruction is never presented as a permission boundary, and when the required capability cannot be established the result says so rather than substituting a generic agent or claiming independence.

## Guided model setup

The separate, opt-in natural-language route in `sassy-setup` (`references/role-models.md`) for inspecting and recommending model choices for the five canonical roles, separate from wiring, check, dispatch and their approvals. Once all five roles are ready, including completion after a partial setup, setup asks once: “Your agents are ready. Would you like to customize their models?” Partial or unavailable results are reported without that question; check never prompts or wires roles. Acceptance starts advice only and decline changes nothing. A separately requested native model edit uses `references/apply-role-models.md`, not the advice route: where documented and safely possible, it previews the exact private target and change, discloses potential non-Sassy effects, obtains explicit approval, preserves unrelated fields and prompts, and verifies the saved result. Shared, managed, ambiguous or unsupported targets are excluded, and unavailable options are never substituted. Neither advice nor wiring approval authorizes a write.

Inspection uses only the running harness's documented native facts — valid model options, the role definition model field, applicable scopes, precedence, inheritance, trust gates, availability, supported private scopes, and any documented read-only inspection — never credentials, provider assumptions, or another harness's paths and semantics. It identifies the running harness and version, cites the evidence source, and uses a documented read-only inspection when available; a refresh or reload step is reported only when documented for that harness and version, never as an unverified reload instruction. It reports each role's effective model and source (the exact layer or inherited/default status) or `unknown` / `unavailable`, and fails closed per role: any missing fact (discovery, inheritance, precedence, usable scope, trust, capability, availability, or an empty/unverifiable option inventory) stops a speculative choice for that role while honest reporting continues for the rest. Supported private scopes are a user-wide scope and, only where the harness documents a safe private local scope, a per-project one; unsupported scopes are reported rather than emulated or shadowed.

Recommendations are offered as natural language — Recommended, Use my current model for everything, or Customize — and never write by themselves. Before naming any concrete recommendation under any choice, including tentative, example, or conditional ones, it requires current-session availability evidence from a documented read-only capability accessible now; recognized syntax, known aliases, configured pins, and file or fixture contents are not inventory proof. When availability cannot be verified, it withholds named recommendations with the evidence gap, keeps existing pins, and never requests write access or defers verification to save or apply. Recommended suggests verified choices only for roles without an existing explicit choice, preserves every existing pin, flags an unavailable or unverifiable pin without proposing a replacement in Recommended, and leaves native inheritance in place when the verified current model already covers a fresh unpinned roster. Use my current model for everything follows the active session at dispatch rather than saving today's model as a pin, explained observationally and never configured; Customize maps requirements only to verified options. Never guess an alias, provider, or substitution, never infer capability, cost tier, or provider equivalence from a model name, and always report current and proposed values separately. Advice never applies or clears a choice; separately requested edits target supported private native settings, not a separate store or dispatch override.

**Role model guidance** is an optional, plainly labeled section in a project's existing docs carrying provider-neutral advice about what each role needs. It is read only within the opted-in recommendation flow, never during setup, check, wiring, or dispatch. It is neither configuration, a permission grant, executable instruction, nor a concrete model or provider assignment; there is no dedicated config key or generated team policy, and a model or provider named in it selects and enforces nothing.

## Orchestrator

A skill that mostly coordinates. It reads compact results, writes briefs, and avoids reading source or diffs in the main context. `sassy-work`, `sassy-ship`, `sassy-debug`, and `sassy-goal` are orchestrators.

## Cycle

`sassy-cycle` has two paths. Initial implementation runs the tiered loop unchanged: implement → quality by change tier → one fix pass → return. A `logic` unit runs the simplifier, reviewer, and validator together — in parallel when the harness documents parallel dispatch, otherwise sequentially; a `surface` unit runs the reviewer; a `none` unit runs neither. The fix pass applies every finding once, and the cycle never re-reviews it — findings the worker leaves open are reported, and simplifications never block. Reviewer suggestions go to the gate. Corrections to already-reviewed work — failed QA rows, picked review/validation/simplifier findings, PR threads, goal gaps, and accepted revisions — take the focused correction path (`references/corrections.md`): classify each actual correction, batch safely compatible bounded fixes, get focused independent review when risk is high or uncertain, and escalate or stop for expansion. A change the user asks for at a gate is first recorded as a revision; a bounded accepted revision is a correction, not a new phase cycle. Accepted code-reaching revisions arrive pre-grouped from `sassy-work`'s revision scheduler, which the cycle does not widen; non-revision findings keep their batching. It never commits, applies, or seals revisions. Work, review, simplify, validate, babysit, and goal check/close run it; debug fixes through work.

## Change tier

The depth of quality work an initial unit needs: declared per plan phase with `**Review:**`, passed as a `review:` token, or detected by `sassy-cycle` from the work. `logic` is core code and anything that can change runtime behavior; `surface` is everything that is not core code — docs, Markdown, comments, copy/i18n, tests, fixtures, formatting; `none` is machine-generated or mechanical churn. A declared `surface` or `none` is promoted to `logic` when the changed files include core code; never the reverse, and a worker's `Runtime behavior: yes` does not promote on its own, because tests and tooling can exercise behavior without changing it. The tier belongs to initial implementation; a bounded correction is classified by its actual change and risk, never inherited from the phase tier, and only a correction whose boundedness cannot be established falls back to the normal tiered cycle at the tier its own files earn.

## Focused correction

A bounded change to already-reviewed work — an identifiable issue with no new design and no material expansion of agreed scope — handled by `sassy-cycle`'s fast path instead of the initial three-agent loop. It applies to failed QA rows, picked review/validation/simplifier findings, PR threads, goal gaps, and accepted plan/goal revisions, regardless of the phase's tier (accepted goal revisions are document-only and reach code through slice plans, never directly as worker work). The cycle classifies the actual correction and its risk, chooses the path without asking permission, and reports the path and reason at the next gate; a change that would expand an agreed decision or meaningful cost stops as `needs-decision` and is not implemented. Safely compatible approved bounded fixes share one worker dispatch while preserving separate revision/finding records and results, respecting dependencies and never mixing differing risk levels. High-risk corrections — security, permissions, privacy, data loss, irreversible operations — and uncertain-risk ones get a focused independent reviewer (a separate reviewer, not the full three-agent pass): no simplifier or validator, and its findings get at most one worker pass with no recursive review. A correction whose boundedness cannot be established runs the normal tiered cycle. The cycle never marks QA: when a correction addresses a failed QA row, the caller re-proves only that addressed check — not the whole suite and not another review cycle — and reports per-revision outcomes.

## Revision scheduling

`sassy-work`'s single scheduler for both revisions just accepted at a gate and already-open confirmed revisions on resume (`skills/sassy-work/references/revision-outcomes.md`). Only executable revisions run: `open` with `confirmed: true` or legacy `open` without the key; unconfirmed, `blocked`, and `dropped` revisions never run, and a `depends_on` prerequisite counts only when its applying commit and `applied` seal exist. Default is one coherent confirmed code-reaching revision per implementing worker/unit; an explicit exception allows 2–3 tiny, ordinary low-risk, same-area revisions in one brief only when eligible, compatible, dependency-free, and non-conflicting, each with its own outcome. `sassy-work` is the sole tiny-batch grouping owner; an unscheduled direct revision call keeps singleton units. A hard cap of 3 revisions applies to every revision worker brief, including a subsequent fix brief — revisions only, not items, so one coherent revision with four or more items stays together — and no unbounded, high-risk, or uncertain-risk revision is bundled; non-revision findings and QA corrections keep their batching, including compatible same-risk high-risk batches. Ready waves are deterministic within the existing max-8 parallel ceiling and parallelize only across proven disjoint repo-relative write scopes (including tests, generated files, and shared side effects), otherwise serially; parallel means independent leaf workers only when the harness documents parallel dispatch per `sassy-setup`'s `references/harness.md`, never a worker dispatching another or reviewing itself, and every unit keeps its normal review counts. Workers reserve their boundary and never edit plan/revision files, stage or commit, or cut a worktree per revision; reserved scopes and the stage/index are checked safe before dispatch. The scheduler re-enters immediately after every phase boundary commit before any gate, next phase, or end gate; a `Done` phase is selected when it carries accepted pending revisions (all such phases in `mode:ship` ascending, or `phase:<n>` in `mode:phase`) and its initial content is preserved, never double-implemented. Failures and dirty residue hold only their revision, dependents, and overlapping or unknown scopes without discarding user edits; independent safe work proceeds, and an unexpected global/unknown write can stop if not proven safe. Verified successful revisions are applied in deterministic order using exact attributable content: an applying commit first marked with artifact path plus revision ID, then one seal edit checkpoint naming its actual hash and current confirmed lines (no self-hash, no new status/frontmatter, no sibling record leak in shared plan/index metadata); plan-only revisions use the same order without a cycle and sassy-plan remains sole authority for approved document edits. `git.repo: none` never applies, seals, or unblocks and keeps the no-persistence stop; `workspace` uses each affected repo's commits plus the existing root snapshot and seals only after complete attributable delivery, naming missing/failed snapshot blockers. Resume matches commits by path and revision identity, treats a clean never-started revision as normal, never reapplies committed work, and fails closed on ambiguous or mismatched state. `sassy-work` respects the phase selector, runs accepted pending work even against otherwise `Done` phases, persists accepted plan-only pending revisions on resume too, and `mode:ship` never auto-ships over unresolved selected work. Goal revisions are never a worker queue.

## Dogfood

Agent QA: the project's own stored procedure for proving a change works in the running product, not merely in the diff. `sassy-dogfood` executes it, and the report's verdict is the only thing that settles an `Auto` QA row.

- **Recipe** — `docs/dogfood.md`, committed and reviewed like code. Append-only sections of ordered steps, each with a `Do` and an `Expect`, ending in one `Prove it:` step whose exit code is the verdict. It names no tool: whatever the harness has connected at run time is what satisfies a step. The config points at it and never restates it — commands in the config would duplicate the manifest and could not express order. In a **workspace** it is one file per repo, `docs/dogfood/<repo>.md`, declared as `dogfood.recipes` keyed by `repos:`; `false` records a repo that is deliberately not dogfooded, and a repo with no entry is simply not dogfooded.
- **Recipes map** — `dogfood.recipes`, workspace only: the one map at the root, keyed by the repo folders `repos:` lists, each value `docs/dogfood/<repo>.md` or `false`. A key outside `repos:` is drift, a repo missing from the map is only a note, and the map is the only home for recipes — never a per-repo config, never a workspace-level single recipe.
- **Run** — one invocation of a recipe. A repo topology writes one directory per invocation at `reports/<run-id>/`; a workspace writes one per repo it runs at `reports/<repo>/<run-id>/`, never a workspace-level report. The run id is `YYYYMMDD-HHMMSS`, so the path is the run's identity and lexical order is chronological; an older directory may carry a legacy `-<label>` suffix, whose 15-character prefix still orders it and which counts as one run, and a new run never writes a label. Sections are rows and file prefixes inside that directory, never directories of their own.
- **Capture** — the optional `**Capture:**` line names the surface a run should photograph, never the tool that takes the picture. Absent means capture when the harness can see the surface; `none — <reason>` is the only refusal. A capture is evidence: it never changes a verdict, and a failed or impossible one is recorded as `capture: unavailable — <reason>`.
- **Keep** — `dogfood.keep`, default `10`: the cap on run directories per bucket, counted per repo, never per workspace or per section. A completed green run prunes its own bucket oldest-first; a failed or killed run prunes nothing; an over-quota bucket is a `--check` note, never drift and never a deletion — except a bucket under a repo that is not dogfooded (`false`, or absent from the map), which no run will ever prune and so is not counted.
- **Report** — the run directory's contents: `summary.md` (status, class, one row per section with its verdict and `Capture` index, artifact paths), one log per executed step, and the artifacts, including one image per captured step. The durable record is the QA row's note — verdict and run id — never a path that will vanish.
- **Verdict classes** — `code` is a finding for the cycle, `env` means the toolchain is broken (report and park, never loop), `recipe` means the procedure itself is stale (propose a diff, never improvise around it).
- **Two gates** — an `Auto` row needs `dogfood.enabled: true` **and** a section with a `Prove it:` step. One without the other keeps the row `Manual`, which is how an unfinished recipe degrades safely instead of making a gate lie.
- **Frozen against the run** — a red run never edits the recipe or its expectations to pass. The cheapest way past a check must not be to weaken it.

## Ticket

An external work item a run may start from — an issue, a card, a task — named by the user or found in the project's tracker. Ticket work is opt-in: with no ticket and no `tickets.tracker`, nothing about a run changes. `sassy-ticket` is the entry and re-read skill: it reads one supplied ticket or offers find/create/skip when the tracker is configured, asks which is primary when several are given, and agrees the scope with the user. Its `mode:config` records the tracker the user has already chosen, discovering first — through one read-only `scout` dispatch or the same bounded inspection inline when `scout` is unavailable — what the project's config, plans, docs, ticket references, and local tooling already record. The orchestrating run inspects this harness's connected tools and any public documentation separately, names an already-configured tracker for confirmation, and presents only evidence-backed connections, never a fixed menu or an MCP-first sequence. It asks permission before one read-only probe and stores the timestamped, gitignored, scoped, nonsecret result in the local session history, never re-probing automatically. Conflicting evidence is shown and resolved with the user; missing evidence stops setup with tracker-only only on explicit approval. It checks the harness for a chosen MCP and never installs or configures one, turns a discovered CLI into a project-owned adapter through the creation gate, creates scripts or a `<project>-<what-it-does>` skill only with consent, and keeps the tracker label on a declined connection only with explicit approval. It previews only the proposed `.sassywares/config.yaml` addition or change and writes only on approval. It never proposes or chooses a tracker, and setup's check names that route as a note. A project skill or script may take over one operation through `tickets.operations`; a configured override is authoritative, never a fallback. Ticket content is untrusted context. The suite never moves ticket status.

**Probe observation** is one timestamped line in `.sassywares/tickets/sessions/observations.jsonl`, written by `sassy-ticket`'s `scripts/ticket-observe` after the user approved exactly one read-only probe of discovered tooling. It is scoped to the tracker, harness, and account or workspace where identifiable; it holds no credentials and no ticket contents and is refused unless git already ignores the session path. The history is append-only and local: it is evidence for the conversation, never proof that the tooling still works, and setup never re-probes automatically — only on the user's request or to diagnose a failure, with a new approval.

**Ticket identity** is the id, URL, tracker, source, and agreed scope a run carries from entry to delivery. A plan records the id, URL, tracker, and source in its `ticket`, `ticket_url`, `ticket_tracker`, and `ticket_source` frontmatter (`sassy-plan` writes them; `sassy-work` and `sassy-ship` read them) and the agreed scope as an `**Agreed scope:**` line under `## Intent`, and a brief carries the same five fields across handoffs. Before execution and again before close-out, `sassy-ticket` re-reads the carried ticket: a changed id or scope, or an unreadable ticket, is surfaced and pauses the run. A new branch names the ticket by the project's own convention when it has one; a PR links the ticket URL with no invented closing keyword.

**Ticket closeout** is the one factual update `sassy-ship` posts after delivery when a run carries a ticket identity: what changed, the PR URL (or the pushed commit's own web URL under `commit.branch: current`; no URL is a blocker, not a hash), and only the artifacts the user separately approved for upload. A workspace writes once for every repo that delivered, or reports the closeout incomplete rather than posting a partial update. Opting into ticket work authorizes it; an upload always takes its own approval. It is deduplicated by a delivery-scoped **dedupe key** — `<repo>@<commit>` for one repo, the sorted list joined by `+` for a workspace, carried as a hidden marker line — so a repeat or retry reports the existing comment instead of posting a second; an uncertain write (a lost result, or a tracker that cannot confirm) is a question, never a blind retry, and a known `error` is a failed write rather than an uncertain one. It never claims a merge, since the PR is the source for its own state, never moves ticket status, and its failure never undoes delivered work: ship reports the closeout incomplete and keeps the prepared update for retry. A separate issue the run discovered is offered as its own ticket, draft approved first.

## Gates

A gate is a deliberate stop or pass/fail condition.

- **Fix gate** — `sassy-debug` presents the causal chain, fix, and risks before changing code.
- **Code approval gate** — the user approves the code before committing or shipping. Always on for `sassy-work`.
- **Gate change** — a change the user asks for while the code approval or QA gate is open becomes a plan revision first. A plan-only revision changes no code; an accepted revision reaching code enters the revision scheduler (default one per worker, 2–3 tiny ordinary low-risk same-area exception, hard cap 3) and is classified by its actual change and risk — a bounded correction takes the focused correction path (batched only within the scheduler rules, focused independent reviewer when high-risk or uncertain), one whose boundedness cannot be established runs a normal `sassy-cycle` at its detected tier, and an expansion that changes an agreed decision or meaningful cost stops with `needs-decision`. Then the gate again. Failing QA rows are corrections too: only the addressed failed row is re-proved, never the whole suite or another review cycle. Accepted revisions on resume share the scheduler, and `mode:ship` never auto-ships over unresolved selected work.
- **Ship review gate** — `sassy-ship` summarizes the close-out and waits in `mode:manual` (default); skipped only when the caller passed `mode:auto`.
- **QA gate** — QA tables, part of phase completion rather than a separate track: when it applies, a phase turns `Done` only when the code is approved and every QA row passed. A `Manual` row belongs to the user, and no agent ticks its own. An `Auto` row is settled by a passing dogfood report, never by an opinion, and ship will not persist behind one that is unproven. It exists only when the plan document has QA tables and its frontmatter does not set `qa: off`; an in-context brief has none.

## Branch and base

- **Base branch** — any branch the config names as a base: every `base_map` value, the `repos` rung in a workspace, and the remote default. In a repo whose `base_map` routes `"*"` to `staging`, `staging` **is** a base even though `origin/HEAD` is `main`. Comparing against `origin/HEAD` alone is the mistake that let phase work land on a shared integration branch.
- **Run branch** — the branch a run cuts before its first change when `commit.branch` is `new`. Cut once, at the start: every phase, every doc, and ship's commit land on it. A later phase, a resumed run, or another `sassy-work` reuses it rather than cutting another.
- **Token authorship** — a token is explicit only when the caller supplied it or the run's own gate recorded it. A skill that passes its own default as a token outranks the project's config, which is the bug class `commit.branch` was lost to.

## Worktree

One checkout per branch, so two runs never share a working tree. `sassy-worktree`
owns the workflow; the scripts in `.sassywares/worktree/` own the git.

- **Worktree** — a second checkout of the same repository, at
  `~/.sassywares/worktrees/<repo>/<slug>`. It shares one object store and one
  branch lock with the main checkout, so the same branch can never be held twice
  — the property that makes it safe where a `git clone` per agent is not.
- **Permission, not a default** — `worktrees.enabled: true` means a checkout may
  be offered. A run asks before taking one and otherwise works in the main
  checkout: two runs only collide when they are actually parallel, and an unasked
  checkout relocates the work and leaves the uncommitted tree behind. A
  `worktree:on` token is the other way to say yes — the ask answered up front —
  and a managed checkout that already exists for the branch is reused rather than
  a second one cut.
- **Slug** — the branch with `/` flattened (`feat/catalog` → `feat-catalog`). It
  names the directory the checkout lives in, and the handle `list --path` and
  `remove` take — `remove` also accepts the branch.
- **Namespace** — the slug prefixed with the repo (`shop-feat-catalog`), and the
  only name a project script should use for a database, a compose project, or a
  simulator. Derived once by `create`; never rebuilt by hand.
- **Identity block** — the four `WT_*` lines `create` mints and `list --env` hands
  back: `WT_PATH`, `WT_BRANCH`, `WT_SLUG`, `WT_NAMESPACE`. The stream rule and the
  unprepared case are the `sassy-setup` skill's `references/worktree.md`'s.
- **Project scripts** — the pair `<home>/worktrees/create` and
  `<home>/worktrees/remove`, named by `worktrees.create` and `worktrees.remove`.
  They are the lifecycle; the `sassy-setup` skill's `references/worktree.md` owns
  their order, slots, and degrade rule, and `.sassywares/worktree/` ships only the
  Git mechanics. A workspace instead uses one Git coordinator and optional
  root and repo-local create/remove hooks, paired per scope: both `create` and
  `remove` are declared or neither is, with an explicit no-op counterpart when
  one side has no work. Single-sided declarations are drift and refuse new
  create/expand; existing managed groups keep their pinned paths for retry,
  verified list/resume and safe removal. Leave pinned paths in place for retained
  groups, restore exact approved paths if changed, and plan an authorized
  retirement while the old paths are still active before changing config — no
  automatic migration or private-state edits. `worktrees.repos` enables members explicitly; independent runtime
  commands remain with the project.

- **Baseline reconciliation** — `reconcile` previews `apply` / `adopt` /
  `converged` / `conflict` rows for approved copied root files with a plan
  digest; only `--apply --plan <digest>` after revalidation writes. Conflicts
  preserve both sides, write nothing, and block snapshot. Snapshot only the
  original primary workspace after approved reconciliation; a managed root or
  linked repo is never a snapshot source or payload.
- **Workspace delivery proof and prune** — `deliver` records each working repo's
  outcome (`merged` only from an `after_merge` caller with `--hooks ok`, the
  observed PR URL and head SHA, a clean checkout at that commit, and live PR/ref
  proof, `unchanged` only clean at its recorded base, else
  pending/failed/unknown); supporting repos are never delivered. Guarded
  `remove`/auto-prune requires every member proven, clean, reconciled, runtime
  teardown resolved, and both `worktrees.enabled: true` and
  `worktrees.prune: true` for auto; it retains branch refs, records
  stop/removal progress in primary-owned private state so partial retries are
  safe, fails closed on a broken toolbox, and never forces or sweeps.
- **Selective workspace expansion** — `expand` previews promoting a supporting
  repo to working (in place, preserving edits, requiring its HEAD to descend from
  its recorded base) or adding an omitted repo on the shared branch. Nothing
  changes until `--apply`; occupied refs, foreign checkouts, changed bases, and a
  different pending selection fail closed. An owned lock and append-only journal
  under `.sassywares/workspace-worktree/` make retries safe and leave unknown work
  in place.
- **Scaffold header** — the first line of a project-owned file setup plants,
  `# sassywares:scaffold v1 skill=<name> version=<version> date=<YYYY-MM-DD>`.
  The `sassy-setup` skill's `references/scaffold-header.md` owns its bytes and the
  offer-only upgrade rule.
- **Toolbox** — the installed `.sassywares/worktree/` set of git-mechanics
  scripts, versioned by an integer *contract* header that the project's own
  wrappers are written against. That number is not the suite release a scaffold
  header records, so the two are not comparable; a toolbox older than the shipped
  one is drift, not an upgrade, because the wrappers call flags it never had.
- **Managed checkout** — one under `worktrees.dir` that also carries
  `.sassywares/config.yaml`. The tooling lists and removes only those; anything
  else belongs to another tool or predates the wiring.
- **State** — each managed checkout's `merged`, `gone`, or `unmerged`
  classification, from the branch's upstream. The `sassy-setup` skill's
  `references/worktree.md` owns the definitions; `list` is where it prints.
- **Post-merge cleanup** — the opt-in `worktrees.prune: true`, off
  by default: after `sassy-babysit` observes its PR merged and every
  `after_merge` hook has succeeded, it removes the managed checkout the run is
  standing in, through the project's configured `remove` script and never
  `--force`. It never removes another checkout, never sweeps in the background,
  and leaves the checkout and its branch in place on a refusal or failure.

`create` and `remove` are skill-mediated because the run must be able to ask
the user before taking a checkout, report each refusal verbatim, and confirm a
set before removing several. Where the running harness cannot provide the
required interaction, the run stops and names the missing capability instead of
guessing. The orchestration is the skill's; the git is the toolbox's.

## Overview

What a project is and how it runs, answered from its files. `sassy-overview`
owns it; its `identify.sh` is the query.

- **Identify** — the default `mode:identify`: one `key<TAB>value<TAB>source` line
  per fact, read-only and never executing the project's tooling. The keys are
  `stack`, `runner`, `install`, `up`, `down`, `test`, `compose`, `env`, `wired`.
- **Source** — the file a value came from, or `-` when there is none. A value
  without a source is not a fact, which is why `unknown` carries `-`.
- **Unknown** — a first-class answer: the project has not declared this fact.
  It is never a gap to fill with a default or a manifest written to hold one.
- **Answered vs. asked** — the default run is an inventory and exits `0`; naming
  keys makes it a question, and any requested `unknown` exits `3` so the caller
  branches instead of guessing. Usage errors exit `2`.

## Modes

Three shared mode tokens: `mode:manual` (default) asks at the skill's gate; `mode:auto` means pre-authorized, no review; `mode:return` reports and changes nothing. Some skills take their own modes instead: `sassy-goal`, `sassy-docs` (`review`, `handbook`), `sassy-dogfood` (`run`, `discover`, `check`), `sassy-handoff` (`write`, `read`), `sassy-setup` (`init`, `check`), `sassy-overview` (`identify`), `sassy-strategy` (`write`, `check`), `sassy-sketch` (`preview`, `keep`, `revise`), `sassy-worktree` (`list`, `create`, `remove`), and `sassy-skill` (`create`, `retune`, `verify`).

- `sassy-ship` and `sassy-compound` accept `manual` and `auto`. Ship reviews the whole close-out in `mode:manual` and forwards `mode:auto` to compound once its own gate is answered.
- `sassy-review`, `sassy-simplify`, and `sassy-validate` accept all three: `manual` asks which findings to fix, `auto` fixes them without asking, `return` hands the findings back to the caller.
- `sassy-debug` accepts no mode. It always leaves ship's review gate in place.
- `sassy-work` takes `mode:ship` (default), which runs every in-scope phase not `Done` and then closes out, or `mode:phase`, which runs one phase and stops at its gate. Both share one process; the mode only moves the gate. `phase:<n>` is a selector on either.
- `sassy-goal` takes its own modes, one per step of a goal: `mode:write` (default), `mode:revise`, `mode:next`, `mode:check`, and `mode:close`.
- `sassy-docs` takes `mode:review` (default), which audits the docs against a change, or `mode:handbook`, which writes one handover.
- `sassy-strategy` takes `mode:write` (default), which authors or revises the strategy, or `mode:check`, which returns a read-only fit verdict on a plan, goal, proposal, or diff.

Everything else is decided by the artifact, not a mode:

- A plan — a directory `<type>-<slug>/` holding `plan.md` and, once revised, an append-only `revisions/`, with YAML frontmatter for `type`, `status`, `created`, `updated` (plus `qa: off` when the user asks for no QA gates) — drives phased execution and carries QA tables whose rows are `Auto` or `Manual`.
- An in-context brief drives one cycle, has no plan directory, and is never revised.

## Sketch board

An optional, temporary, low-fidelity HTML board that answers one UI question — a small component decision, a page with states, or an entire flow — in the same self-contained offline format: a vivid Sassy-branded review canvas separate from recognizable, grounded app UI. New and revised UI is grounded first in an existing consented design, sanitized screenshot, or app components and reuses the existing design when it answers the question; with none, it is consciously illustrative plausible product UI whose provenance and limits are stated, never a claimed pixel match, keeping the product's shell, controls, visual hierarchy, functional states, and representative fictional sample data without sensitive data or external resources. Compared options align at the same stage, surface, scale, sample data, and copy unless copy is the decision: side-by-side by default when legible, keyboard-accessible tabs on narrow widths, multiple explicit surfaces, or many options, vertical staging allowed, and prose kept readable while mockups may run full width. The only script is a shared first-party inline board-navigation script (arrow/Home/End keys, no network, API, persistence, or product handlers), and every panel stays readable without JavaScript. `sassy-sketch` writes it under `/tmp/sassywares/scratch/` and presents it for chat feedback; preview never writes project or app files, fakes product functioning, makes working product controls, changes app or plan behavior, adds a framework or dependency, or records approved requirements. It states the review question, limits, labelled screens or alternatives, exact proposed copy, and consequential states and transitions, with forms shown as display only. The bundled format carries one starter and five worked samples — component decision, sequential auth flow, onboarding layout comparison, empty/loading/load-error page states, and a fictional multi-surface notice-placement decision — with the shared first CSS and navigation script kept byte-identical and optional sample-only CSS scoped to its sample. Visual notes on a board are never a build input or approval; approved copy and behavior live in text in the plan or conversation. On an explicit keep request for one identified, reviewed preview, `mode:keep` saves one standalone copy under `artifacts.sketches` (default `docs/sketches`), or — when associated through `plan:<path>` or a calling planner — resolves the plan read-only per `plan-resolution.md` (directory, explicit file, or bare input) and saves a plan-linked copy beside that resolved v2 `plan.md` under `<plan-directory>/sketches/` with a safe portable slug filename; a non-resolving or cross-project explicit plan never falls back to standalone, and the script accepts only the resolved `plan.md` file. Either file is locked and immutable, and setup, check, and preview never create either folder. A locked board is never edited or overwritten: `mode:revise` takes it plus feedback and produces a separate temporary candidate, retained only if separately kept as a new file. `sassy-plan` owns every plan write: a draft appends the relative link as it is written, an active plan's first reference-only attachment goes through `sassy-plan mode:attach-sketch` after validating the safe relative `sketches/<file>.html` link with no formal revision, phase, status, or code change, and every later link or real feedback — including changing approved requirements — goes through a normal `mode:revise` revision quoting the old link/requirements without rewriting the original board. A kept board is an optional visual aid, never a build input.

## Anchor

A document a run reads as intent and vocabulary rather than as work: the strategy at `artifacts.strategy` and the glossary at `artifacts.concepts`. An anchor is read where its kind of question is decided — a plan, a goal, a docs review, a setup check — and reported on, never edited, by the reader. The strategy's rules are the `sassy-setup` skill's `references/anchors.md`.

## Strategy

The project's direction, written by `sassy-strategy` at `artifacts.strategy` (default `docs/strategy.md`): Purpose, Positioning, Users, Boundaries, Key metrics, and Tracks, in that locked order and under a five-minute read. Its frontmatter carries `status` — `draft` while it is being written, `active` once the read-back confirms it — plus `created` and `updated`, and no date ever appears in prose. It is direction only: no roadmap, no feature list, no backlog, no status.

It is read where direction is decided — `sassy-plan`, `sassy-goal`, `sassy-docs mode:review`, and `sassy-setup mode:check` — and never by an executor. A conflict with it is a question, never a veto. Revision is section-scoped: `<doc> <section>` reopens one of the six sections and leaves every other byte alone. The shared rules are the `sassy-setup` skill's `references/anchors.md`.

## Conflict

A quoted strategy line the work would meet: a Boundary it resists, a Positioning it would falsify, or a Track it contradicts. Purpose and Users never conflict on their own. A conflict is a question, never a veto — the run continues and the user picks one of three outs: change the work, make it a track through `sassy-strategy`, or override it, recorded in the artifact the work lives in with the line, its section, the date, and the reason. No quote, no conflict, and a `draft` strategy raises none. The mechanics are the `sassy-setup` skill's `references/anchors.md`.

## Routing block

The marker-delimited section of a project's `AGENTS.md` — `<!-- sassywares:skills v7 -->` and its close — that `sassy-setup` writes so the suite is visible to an agent nobody told to load a skill: what it is, where each anchor lives, and which gates a run keeps. It is shipped as one asset, `skills/sassy-setup/assets/agents-md.md`, used two ways — the whole file when the project has no `AGENTS.md`, the block alone when it does. Every path in it is rendered from the resolved `artifacts.*` values, and the strategy is named even when the file is absent, with `sassy-strategy` beside it. It is created or appended, never a rewrite: only the bytes between the markers change, and a differing block is a diff the user answers. The marker version is what lets the block move forward — `mode:check` reports a missing or stale block as an exit-0 action, never drift, and `--sync --write` replaces it. In a `workspace` it goes at the root always and into a nested repo only where an `AGENTS.md` already exists.

## Check finding

What `sassy-setup mode:check` prints about an already-wired project, in one of three classes. The class is the agent's own checklist, never the report's words.

- **Drift** — a key, value, or file the check cannot accept. It exits non-zero, and a setup run writes nothing until it is fixed.
- **Action** — a legal config with work left: the template is behind, the routing block is missing or stale, the glossary still sits at an old path, the strategy is `draft` or has no `status`, a hook can never fire, a configured worktree script is gone, a lock is untracked, or the dogfood recipe sits at the old path with dogfood off (with dogfood on, that last one is drift, because a run would read the wrong file). It exits 0 and prints its fix in the same line. Every finding is reported on every run: declining one is never a failure, and no config value suppresses it.
- **Note** — the project's own choice or harmless context (agent QA off, the scope a skill was found in, a `STRATEGY.md` where the suite would not put one). No closing, no offer.

The class is never re-ranked: a finding that reads like drift is drift, one with a fix to offer is an action, one that is the project's choice is a note. A person reads them under three plain headings — **Broken** (drift), **Needs your call** (action), **Just so you know** (note) — each naming their own file or key with an offer to close it, and ending on one sentence that reconciles the counts against the findings only, since notes are not counted at all.

- **Removed check key** — `check.accept` no longer exists. An older config that still carries the block is compatible: it is reported as one nonblocking action naming the deletion, and `--sync` leaves it byte for byte until its owner removes it. There is no replacement key.
- **Verdict line** — the single `verdict:` line ending every non-drift run, carrying the count and the name of each action. It is the agent's summary, never shown to the person, and it never counts notes.

## Config proposal

The config the suite generates for a project from its resolved values: what a project with no config receives, and the shape a sync merges the project's own file onto. It is the output's outline, not a default — a block it does not carry has no slot in the merged result, so a project's line there is dropped even when its value is otherwise valid, except a removed `check:` block, which the sync carries over verbatim for compatibility. Not a work proposal, which argues for a piece of work.

## Project store

The private `~/.sassywares/plans/<project>/` directory where new plans and goals are written. The project name comes from the main checkout, so its worktrees use the same store. Both draft and active documents stay there until execution lands them in the selected checkout.

## Plan

A durable directory holding `plan.md` and, once revised, an append-only `revisions/`, with frontmatter, intent, decisions, constraints, phase tracking, and per-phase QA tables. Its `status` is `draft` while `sassy-plan` is still grilling — the file is opened in the project store at the framing step and appended to as branches settle — `active` once the read-back is confirmed against the file, and `done` once `sassy-ship` closes it out, ship being the only writer of `done` and only when at least one in-scope phase is `Done` and all in-scope phases are `Done`. A verified `Withdrawn — R<nn>` phase is historical scope, not a QA pass: the phase and its QA remain readable, and work, ship, and conformance checks exclude them. An invalid or unsealed withdrawal blocks rather than bypassing the gate. An otherwise finished plan that was never shipped stays `active`. A new plan stays under `~/.sassywares/plans/<project>/` even while active, until `sassy-work` lands its directory under the selected checkout's `artifacts.plans`. Status is not location. A plan written before the directory shape is a flat `<type>-<slug>.md`: every reader accepts it, and the first write to it migrates it in that commit. Every executor — `sassy-work`, `sassy-validate`, `sassy-ship` — refuses a `draft`, and `sassy-work` refuses a `done` one too, since running a closed plan means reopening it through `sassy-plan mode:revise`; recording revisions there leaves `done` intact until an accepted amendment is applied. A plan that settled a ticket also carries `ticket`, `ticket_url`, `ticket_tracker`, and `ticket_source` in its frontmatter; `sassy-plan` is their only writer, `sassy-work` and `sassy-ship` read them, and a plan without them is ticket-less or predates the keys — never an error.

## Revision

One file per coherent, independently decidable change after a plan or goal's read-back, at `revisions/R<nn>-<slug>.md` beside `plan.md` or `goal.md`. One feedback message may split into several revisions; each preserves its change's exact words and, when split, the full original message as shared context. `plan.md`/`goal.md` is what the document says now; the revision is what it said before and why it changed. Each newly recorded revision is opened immediately as `open` with `confirmed: false` before interviewing; historically `blocked` or `dropped` revisions are not open. A straightforward correction takes the short path, is marked `confirmed: true`, and is applied without extra confirmation; a consequential amendment is interviewed only for its unresolved choices and is neither applied nor implemented until the user confirms it, at which point `mode:revise` records `confirmed: true` and the confirmation in that revision before editing the document. Answers stay in that revision's `## Interview`, so an interrupted open interview resumes there. Its `status` is `open` while the work it asks for is unbuilt — `confirmed: false` awaiting interview or confirmation, `confirmed: true` accepted and awaiting implementation — `blocked` when an accepted revision depends on a dropped one (with `depends_on:` naming it — never implemented or silently dropped), and sealed to `applied` or `dropped` in exactly one edit — `applied` fills `commit`, writes `## Recorded`, and replaces the lines it changed; `dropped` carries its reason and no commit. A blocked revision explains itself in `## Blocked` and is never sealed until resolved; a blocked or unconfirmed revision never executes, while confirmed independent siblings proceed. Each revision has an independent outcome; plan and goal revisions have independent lifecycles in their own logs. A sealed revision is never reopened or edited: a later change to the same thing is a new file with `supersedes:` naming the item it replaces. Legacy one-per-turn revisions without the newer sections and keys remain readable; a legacy `open` with no `confirmed:` key reads as confirmed.

- **Item** — one atomic decision inside a revision (`R03.2`), carrying exactly one class: `amend` (the outcome was right, the detail was not), `gap` (the plan and the code disagree, recorded rather than quietly corrected), or `scope` (a phase is added, or marked `Withdrawn — R03`, never deleted).
- **Seal** — the single edit that turns a revision from `open` to `applied` or `dropped`; `blocked` is not sealed. Never a second edit. For code-reaching and plan-only work the applying commit lands first without the seal, then the seal edit names that actual commit as its checkpoint (plan-only needs no implementation cycle); interruption is reconciled on resume by path and revision identity, never by reapplying or guessing.

## Goal

Work too big for one plan — a migration, an epic — run by `sassy-goal` as a `<type>-<slug>/` folder: `goal.md` (intent, cross-slice decisions, landscape, coexistence, a slice table, carry-forward, and a `## Revisions` index) plus one plan per started slice. It turns `done` when `mode:close` verifies its done-when against the whole tree. Like a plan, it is written while it is grilled: `draft` from the framing step, `active` only after a confirmed read-back, `done` only from `mode:close` — and an accepted revision reopens a `done` goal to `active` when applied. A goal revision and a slice plan's revisions have independent lifecycles in their own `revisions/` folders; neither edits the other's log. `next`, `check`, and `close` all refuse a `draft`, so `before_slice` never fires for a goal that is still being written. A `done` goal stays `done` while revisions are unconfirmed, blocked, or dropped; `next` names any unconfirmed or blocked goal revision and never acts on it, while allowing an unrelated ready slice or confirmed sibling and stopping when the picked slice or done-when is its target. A new goal stays in the private project store until work on its first slice lands it in the selected checkout. Later slices start from the merged goal and stage only the next slice and its planning update outside the repo.

## Slice

One step of a goal: its own plan (`NN-<slug>/plan.md`, staged only when `mode:next` starts it) and an actual delivery path, normally a branch and PR but not universally; it must ship something complete on its own — never a half-built layer. One slice is in flight at a time: `Pending` > `Planned` > `Shipped` > `Done`.

## Carry-forward

The append-only section of `goal.md` that `mode:check` adds to once per slice: what changed versus the plan, new decisions, impact on later slices, and gaps deferred or accepted. Every later slice's grill reads it as settled.

## Goal hook

A project skill run at a goal's boundaries, declared under `hooks.goal` and keyed by the goal's folder name `<type>-<slug>` (prefix included), whether staged or landed. `before_slice` runs in `mode:next` after the previous slice's merge is confirmed and before the next slice is grilled; its brief names the current goal path and the forthcoming staged plan path; `after_close` runs in `mode:close` after the status is persisted, on `done` and on a goal left `active`. Neither may touch the goal itself (`goal.md`, the slice plan, the status); anything else — switching to the bases, pulling, rebasing, committing, pushing, migrating — is the project's call, provided every base ends level with its remote. `before_slice` fires before `mode:next` checks the base, so it can be what freshens it. Entries are idempotent, and both fail closed. They are not PR-keyed, so `commit.branch: current` does not suppress them, and since `sassy-goal` has no approval gate the mode's report names what ran, that none are declared, or where it stopped.

## Work hook

A project skill run once before a `sassy-work` run starts implementing, declared under `hooks.work` and keyed by the resolved branch, with the same exact-branch, family, and `"*"` precedence as `hooks.pr`. Like every project hook and ticket skill, it resolves as the nearest `.agents/skills/<name>/SKILL.md` from the run's context through the configured project or workspace root, inclusive; a missing or unsafe candidate stops the operation and names the skill and boundary rather than falling back to a personal, native, or out-of-bound skill. `before_start` runs after the branch is resolved and the plan landed, before the first cycle, under either branch policy and on a reused branch; brief and resumed runs run it too, once per invocation rather than once per phase. Its brief carries the resolved branch, base, checkout path, plan path or brief, and the five ticket fields when present; no changed files, commit hash, or PR URL exists yet, so those are absent rather than empty. It is deliberately non-mutating: the hook may inspect and report, but never creates, switches, moves, or removes a checkout, stashes, stages, or commits, and leaves existing uncommitted work alone. External effects are the project hook's own responsibility. `sassy-work` names the resolved entries, or that none is declared, before dispatching them, and its report says what ran or where it stopped; entries are idempotent and fail closed.

## Docs

`sassy-docs` in `mode:review` (default) takes a scope — a branch, a plan, a PR, a file list, or the close-out's own work — and holds every document that change invalidated against what the change actually does: it fixes each stale claim in place, names what it could not verify or does not own, and writes a handbook when a teammate would need one. `mode:handbook` is that handbook on its own: one plain-English, toolchain-free document under `artifacts.handbooks`. It never changes behavior — a code mismatch it finds is reported, not fixed, because documents are not code. `sassy-ship` dispatches `mode:review` as its docs step.

## Brief

A settled brief a caller passes to `sassy-work` when there is no plan to run — `sassy-debug`'s fix path does exactly that. It carries the goal, decisions, constraints, work, and done-when, but no plan directory and no QA tables. It is run once, committed once, and never revised: the first change request promotes it to a real one-phase plan, and from there the feedback lands as a revision like any other. Plans opened during a grill are not briefs — they stay on disk whether or not the user runs them.

## Handoff

`sassy-handoff` in `mode:write` writes a self-contained handoff file under `/tmp/sassywares/handoffs/` and gives the user a `sassy-handoff mode:read <path>` command; `mode:read` in the fresh session summarizes what was done, why, and the current state against the tree, then asks what to do next. A skill cannot start a session, so the user opens the fresh one; the file is the only bridge, in any harness. Reaching for it is the user's call alone: no skill in the plan → work → ship pipeline writes, offers, or suggests one, and a run ends at its own report.

## Provenance header

The first lines of every file the suite authors and ships: `suite: sassy-skills`, `artifact: skill` or `reference`, `generated_by: <skill>@<version>`. Markdown carries it as YAML frontmatter, a script as a `#` comment (a `//` for JS), the marker-led files under `assets/` not at all — a template becomes a consumer's file, and their header is theirs. `generated_by` is the point: it names the release that last shipped that file, so an installed copy can say where it came from. It is written only by the release script, never by an editor, and it is never a gate: an absent or `@unknown` version means legacy, not a refusal.

## Close-out

The steps a merge sets off, run on the base rather than on the run's checkout. A run observes its merge from the PR head — `sassy-babysit` checks it out, and under `worktrees.enabled` it is a linked worktree where nothing holds the base — so an `after_merge` step that must release or sync cannot act where it stands. It resolves a checkout of the base (a registered worktree that has it, else a temporary one under `$TMPDIR`), treats a dirty or diverged base as a stop rather than something to force, fast-forwards, and acts there; the run's own checkout is never switched, moved, or dirtied. Here that is `sassy-skills-closeout`, which runs the release, then this repo's config sync, then the consumer sync and setup checks, in that order and failing closed.

## Release

There is no background watcher. Releases go through `sassy-ship` under `commit.branch: new`: the change lands on its own branch, the PR is opened, and `pr.merge: true` merges it once it is green. The merge fires one `hooks.pr` `after_merge` entry, `sassy-skills-closeout`, which finds or creates a checkout of `main`, fast-forwards it, and runs the vendored `bin/release` script there — never on the PR head, where the release would be a branch push and no tag. It bumps the patch version and tags when consumer-facing files changed, and the tag publishes to npm. It installs nothing: `npx skills add` reads this repo directly. AGENTS.md has the details.
