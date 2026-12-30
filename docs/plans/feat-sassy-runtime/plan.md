---
type: feat
status: active
created: 2026-12-29
updated: 2026-12-31
---

# Sassy Runtime — shared configuration decisions

## Intent
Let people set personal defaults, share settings across a workspace and override individual values in a repository. Give each skill just the decisions it needs without asking the model to read and reconcile the hierarchy again.

## Decisions
- D1: Keep the work in one phased plan, not a multi-slice goal (user-directed: “I'd keep it a plan”).
- D2: Use shared local decision logic rather than teaching each skill to merge files independently (user-approved: avoid repeated model context and reasoning).
- D3: Separate personal defaults from project identity. The existing walk stops at the nearest file and derives the root from its location, which can turn the home directory into a project (from code: `skills/sassy-setup/scripts/detect.sh:173–197`; reproduced with a disposable home and Git repo).
- D4: Discover applicable parent configurations automatically at arbitrary depth, with an explicit way to stop inheritance for isolation (user-directed: A over a fixed three-level hierarchy or manually maintained parent links).
- D5: Deep-merge inheritable maps by key. Omit a key to inherit; set a concrete value (including `false`) to override it without affecting siblings. Use the suite default when no applicable layer supplies a value. No special per-key `default` or `!reset` syntax (user-directed: prefer explicit values over tracking a potentially changing suite default).
- D6: Treat inheritable lists as whole values. An omitted list inherits; an explicit list replaces the parent list, and `[]` clears it. No append or deduplication (user-directed: A over automatic or opt-in append).
- D7: Resolve inherited relative paths against the active project root, not the directory declaring the value. Inherit a convention like `docs/plans`, not a shared physical location (user-directed: A over source-relative paths or explicit ancestor anchors).
- D8: Identify the active project from the run’s working path and operation scope, independently of configuration discovery. A run in `backend/` can target that project without a local config and inherit applicable settings from above; an explicitly workspace-wide operation targets the workspace. Neither Git nor the nearest config alone determines scope (user-directed: C to preserve workspace operations and config-less projects).
- D9: For local work, walk up from the working directory to the nearest recognized project boundary (workspace member root, project configuration or Git root); fall back to the starting directory when none exists. A run from `backend/src/services/` in the `backend` repo uses `backend/`, not `services/`, as its project root (user-directed: B over literal cwd or mandatory explicit configuration).
- D10: Support explicitly declared inheritance-only configurations. An organizational folder such as `Clients/` can supply shared defaults without establishing a project boundary or requiring workspace tooling. Detect ordinary boundaries automatically where reliable (user-directed: B over treating every config as a project or inferring inheritance-only intent from directory contents).
- D11: `inherit: false` cuts off every ancestor configuration, including personal defaults. Start from suite defaults and this layer; descendants can still inherit from it. The cutoff controls the declaring layer, not a boolean passed down to each child (user-directed: A over keeping global defaults or excluding selected sections).
- D12: Inherited settings can grant standing permissions only when the user explicitly trusts their source. A trusted personal config can grant them across projects; an arbitrary ancestor cannot. Preserve existing approval gates (user-directed: C over unrestricted inheritance or mandatory project-by-project opt-in).
- D13: Remember explicitly approved permissions per trusted source in private user-owned state under `~/.sassywares/`, never in the granting config. Re-approve additions or expansions, including new or changed hook executables, not unrelated edits or reductions. A project cannot trust itself (user-directed: C over location-only trust or re-approving every file edit).
- D14: Keep personal settings in `~/.sassywares/config.yaml`. Store runtime trust separately in `~/.sassywares/trust/<source-id>.json`, one record per canonical absolute config path, keyed by its hash. Record schema version, canonical source, approval time, approved permissions and hook event, resolved target identity and content digest. Check source identity and effective grants, not just the filename. Require private permissions, atomic updates and concurrency protection; missing or corrupt state grants nothing (user-approved over a single shared registry or SQLite).
- D15: Use YAML for human-authored configuration, JSON for runtime-managed durable state, Markdown for readable artifacts and `/tmp/sassywares/` for disposable runtime data. Preserve existing plans, worktrees and unrelated directories. No database, daemon or additional installation (user-approved).
- D16: Offer a consolidated trust review during setup and request missing or expanded permissions on demand only when an operation needs them. At use, offer Always allow (persist for that source and scope), Allow once (current operation only), or Deny (skip the action). Without approval, withhold the consequential action; continue unrelated work where safe (user-directed: C over setup-only or on-demand-only review).
- D17: For each persistent grant, let the user choose this project only or the declaring configuration and all present and future projects inheriting that permission. Record the selected scope and project identity where applicable in the source record. A grant never crosses `inherit: false`, covers a new child permission or authorizes a changed executable (user-directed: C over automatic descendant trust or mandatory project-by-project approval).
- D18: Existing configurations remain valid without a rewrite or mandatory setup. Ordinary operations continue; if no trust review has occurred, the first consequential operation requiring trust presents a consolidated review of the project's permissions. Never grandfather approvals; one-time consent is not a persistent grant. Subsequent checks follow D16 (user-directed: C over automatic trust or an upfront review for every project).
- D19: Explicitly classify every supported key in the runtime schema by the effect it can authorize. Preferences (artifact and knowledge paths, timeouts, branch naming, babysitting, worktree availability) need no trust grant. Automatic merging, branch deletion, worktree pruning, direct pushes and executable extensions (hooks, lifecycle scripts, ticket adapters) require trust. Unknown keys grant nothing; require classification for new keys before shipping (user-directed: A over heuristic classification or a safe-list default).
- D20: Bundle a dedicated modular runtime under `skills/sassy-setup/scripts/runtime/` for context, configuration, schema, inheritance, trust and decisions. Preserve `detect.sh` as the backward-compatible entry point. Test modules independently and ship them with the suite (user-directed: B over expanding the detector in place or creating a separately distributed package).
- D21: Implement the shared runtime in native Node.js modules behind the Bash entry point. Node is a documented prerequisite for the runtime, unlike the optional Node checks today (`skills/sassy-setup/scripts/lib/check.sh:125–132`). No compile step or separate runtime package installation (user-directed: B over Bash-only or Python, qualifying D15's installation constraint).
- D22: Bundle a pinned, licensed, proven YAML parser inside the runtime with a documented update procedure. Require strict parsing, reject duplicate keys and disallow executable tags. Support offline directory-copy and package installations without consumer dependency installation (user-directed: A over npm-only resolution or maintaining a custom parser).
- D23: Offer a hybrid interface through `detect.sh`: `--context <operation>` returns compact resolved decisions for normal workflows, `--get <keys>` returns requested effective values, and `--explain <key>` shows provenance and inheritance on demand. Skills do not reimplement resolution or infer permission from raw settings (user-directed: C over configuration-only or decision-only queries).
- D24: Resolve once per run and reuse through a lightweight context ID backed by `/tmp/sassywares/runtime/<run-id>/context.json`. Invalidate when relevant inputs change; revalidate dynamic Git state, approvals and consequential permissions before acting. Return only relevant decisions to skills and task-specific inputs to subagents (user-directed: C over stateless re-resolution or persistent cross-session caching).
- D25: Tap2 ticket re-reads illustrate context pressure only, not a priority or separate acceptance case. Do not build skill-loading deduplication or ticket-specific caching, or assume lower billed cost from smaller context (user clarification).
- D26: Keep the operation interface lightweight. Add compact routing instructions to operation contexts where useful; skills retain workflow execution and judgment. No general workflow engine (user-directed: keep routing, avoid overengineering).
- D27: A run is one explicitly connected workflow. Propagate the context ID across skill handoffs and approval pauses; start fresh for independent workflows, even in the same conversation. Never infer continuity from chat history (user-directed: C over per-invocation or conversation-wide lifetime).
- D28: Across linked checkouts and managed workspace worktrees, retain the workflow and logical project identities, applicable decisions, preferences and user choices. Refresh checkout-specific paths, Git state, branch and configuration, and revalidate permissions and executable identities. Never treat cached checkout state as authoritative (user-directed: C over a new context per checkout or unchanged reuse).
- D29: Use verified logical ancestry for linked and managed workspace checkouts. Recover the original project's applicable parent layers, then apply the active checkout's own config. Do not inherit from unrelated physical worktree parents or freeze a configuration snapshot. Preserve primary-checkout authority for destructive cleanup (`docs/solutions/skills/a-teardown-of-the-runs-own-checkout-reads-the-authoritative-copy.md:2`) (user-directed: B over physical ancestry or snapshot inheritance).
- D30: Setup writes only required local settings and explicit overrides, with concise comments and illustrative commented examples. Never copy inherited values into the config as active defaults or snapshot comments. Use `--explain` for current effective values and provenance (user-directed: C over bare minimal files or a commented snapshot of inherited settings).
- D31: Leave existing configs untouched by migration. All explicit values remain pinned, even when equal to a parent value. Users manually remove overrides to resume inheritance. No automatic pruning or guided migration (user-directed: A over automatic or setup-assisted removal).
- D32: Setup detects the likely configuration scope, asks if ambiguous, and honors explicit `scope:global|defaults|workspace|project` or equivalent natural language. An inherited config alone must not block creating a local one (user-directed: C over explicit-only or automatic-only scope selection).
- D33: Report invalid inherited settings and block operations that depend on them, without silently substituting an ancestor value or default. Unrelated operations may continue. Stop when an applicable configuration is structurally unreadable and safe resolution is impossible. Setup reports all configuration errors regardless of operation (user-directed: C over global failure or ignoring invalid values).
- D34: Define decision ownership by operation scope in the schema. Coordinated operations use workspace policy for shared decisions such as branch strategy; repository decisions such as target base honor local overrides. Independent repository runs use their own effective policy. Surface incompatible requirements or permissions before execution, never silently overriding them (user-directed: C over blanket workspace or repository precedence; current shared-branch rule: `skills/sassy-setup/references/config.md:315–322`).
- D35: Build and verify in phases but release all configuration consumers together. Inventory skill instructions, scripts and installed tooling; route configuration resolution through the shared runtime while keeping existing commands compatible. Do not ship a partial migration or retain a competing resolver (user-directed: B over gradual adoption across releases or a dual-resolution bridge).
- D36: Adopt a user-level install-once model, not per-project distribution of shared scripts. Keep reusable suite-owned skills, the runtime and generic tooling at the user level. Projects retain project-specific configuration, custom scripts, extensions and artifacts; setup configures repo, workspace or non-Git use without copying shared tooling. Update installation guidance accordingly (user-directed: avoid duplicated suite-owned files across projects).
- D37: Support only user-level suite installations going forward, with no transition period for running vendored suite copies. Document a deliberate, explicitly approved transition for existing installations; never delete existing files automatically. Keep project-owned skills and extensions distinct from suite copies. This changes installation compatibility, not D31's no-migration rule for config values (user-directed: A over temporary or indefinite dual support).
- D38: Consumer synchronization and monitoring are personal laptop helpers, not suite or repository responsibilities. Remove the consumer registry, consumer-specific automation and post-merge consumer step from this repository's maintained workflow; do not replace them with check-only monitoring or automatic global updates. Keep release and repository self-check distinct from personal automation (user-directed clarification).
- D39: Retire the consumer helper completely, including its registry, sync and repinning scripts, consumer-only tests, documentation and state tracking. Do not move it to personal tooling. Remove consumer dependencies from shared tests while retaining release and self-check coverage; do not modify any consumer checkout (user-directed: “remove it” over preserving a personal copy).
- D40: Use the eight phases below, each with acceptance criteria and regression proof, in this single plan and release together (user-approved).
- D41: QA rows are Manual because `.sassywares/config.yaml:115–116` disables dogfood. Offline fixture evidence complements rather than replaces human confirmation (from code).
- D42: Provide one thin global CLI for people and project scripts, not direct installation paths or per-project forwarding scripts. Keep the command name in one replaceable definition, separate from stable subcommands and internal runtime calls. `sassy` was illustrative, not the chosen name. Do not hardcode a provisional name in generated integrations or require a project to be rewritten for the final choice (user-directed: A with naming deferred until before shipping).
- D43: Provision the CLI alongside the user-level skills in one installation flow, not as a separate package or during per-project setup. If the delivery method does not register executables, include an explicit user-level bootstrap in the installation guide. Never silently edit shell configuration (user-directed: A over a separate CLI package or setup-managed installation).
- D44: Delete a completed workflow's disposable context immediately. During normal runtime use, opportunistically remove abandoned contexts after 24 hours of inactivity, never active workflows. No background cleaner. Resume an expired workflow with fresh resolution and permission checks. Never clean plans, persistent trust or unrelated data (user-directed: C over completion-only or expiry-only cleanup).

## Constraints
- Keep configuration processing out of model context; pass compact resolved decisions downstream.
- Active project boundaries (`docs/strategy.md`, Boundaries, lines 24–27). Node runs the suite, not the target application. Preserve these limits in the user-level model:
  - “Never start consequential end-to-end work without the user explicitly choosing it; retain the controls agreed for that workflow.”
  - “Do not require a particular harness, model, model provider, language, audience, or project architecture.”
  - “Keep suite skills updateable as a baseline; let projects extend them through project-owned building blocks.”
  - “Keep project-created artifacts under the user’s control and provide extension points where project-specific behavior belongs.”
- No automatic config migration, project tool deletion, project stack requirement, background service, second config engine, ticket-specific optimization, live consumer operations or intermediate releases. Preserve the project's existing gates, including for direct CLI calls.
- Prove runnable changes with disposable fixtures, never personal settings or real remotes. Run offline checks and record human QA separately. This is a local runtime and CLI; no new graphical interface, localization surface or hosted service.

## Deferred
- F1: The user will choose the final public CLI name before shipping. Development proceeds under a replaceable working name. Final naming and verification of the actual command are release gates, not permission to rename existing skills or storage paths.

## Assumptions

## Phase tracking

| Phase | Goal | Status |
|-------|------|--------|
| P1 | Runtime and schema | Done |
| P2 | Discovery and inheritance | Done |
| P3 | Trust and approvals | Done |
| P4 | Workflow contexts and checkout continuity | Done |
| P5 | Global tooling and scoped setup | Done |
| P6 | Migrate all configuration callers | Done |
| P7 | Release workflow and installation guidance | Done |
| P8 | Integrated release proof | Done |

## Phases

### P1 — Runtime and schema

**Goal:** Make one strict configuration reader available through the existing detector.

**Why this slice:** Prove the packaged reader works offline before adding inheritance.

**Review:** logic

**Work (vertical):**
- Inventory config keys, readers, writers and existing mode contracts. Build the modular Node runtime, guarded Bash bridge and typed schema (defaults, shapes, scope ownership, inheritance and explicit trust class). Keep detection and legacy flag contracts testable.
- Bundle the parser and license; document provenance and update checks. Exercise actual skill-directory and package delivery, comments, quoted keys, block and inline lists, unsupported tags, duplicate keys, and missing prerequisites.

**Done when:** A packaged runtime validates a single config offline; malformed input and missing prerequisites produce actionable failures. A new unclassified key fails the schema test.

#### QA — P1 (Manual)

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P1-Q1 | Using a disposable user installation offline, query a known value in a valid project. It matches the file with no project dependency install. | Manual | Done | User approved manual QA, 2026-12-30. |
| P1-Q2 | Repeat with a duplicate key and then without Node. Each failure identifies the problem and leaves the project unchanged. | Manual | Done | User approved manual QA, 2026-12-30. |

### P2 — Discovery and inheritance

**Goal:** Resolve effective values and explain where they came from for a given operation and path.

**Why this slice:** Prove project identity and layered settings independently of workflow caching.

**Review:** logic

**Work (vertical):**
- Implement D3–D11 and D33–D34 across personal, defaults-only, workspace, repository and non-Git roots. Preserve explicit request and session precedence. Keep scope declarations, topology and membership distinct from inheritable preferences.
- Expose `--get` and `--explain`; keep provenance for overrides and cutoffs. Exercise different depths, missing layers, active-root path containment, shared and local policy conflicts, and partial vs structural errors.

**Done when:** The same effective values and sources are obtained from a project root and its subdirectories. A home config alone never makes home the project. No unrelated ancestor grants authority.

#### QA — P2 (Manual)

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P2-Q1 | From a nested repo directory, inspect a parent map with one child override and an empty list. Verify sibling values survive, the list clears and relative paths use the repo. | Manual | Done | User approved manual QA, 2026-12-30. |
| P2-Q2 | Set `inherit: false` in an intermediate layer. Verify higher settings disappear, descendants still inherit that layer, and a workspace operation identifies the workspace. | Manual | Done | User approved manual QA, 2026-12-30. |

### P3 — Trust and approvals

**Goal:** Authorize only explicitly approved consequential effects.

**Why this slice:** Test grants against harmless fixture actions before any real caller depends on them.

**Review:** logic

**Work (vertical):**
- Implement D12–D19 with private source records, validated ownership, atomic concurrent updates and a pre-action check of effective source, scope and target. Separate permission to use a config from the workflow's own approval gates.
- Exercise setup review and first-use review, one-time consent, denial, changed permissions, executable substitutions, concurrent approval changes, isolation and missing, corrupt or unsafe records. Use fake hooks and remotes only.

**Done when:** Approved scope is enforced at use; no stale record or changed executable authorizes an action. Ordinary edits do not prompt and one-time grants cannot be replayed.

**R02.1 — Phase 1 release requirement:** Guide permission requests in the agent with short labeled choices, the action and scope, optional explanations and agent-handled execution. Demonstrate a trusted human choice and refused, stale, cancelled and unavailable UI paths. Never simulate consent or collapse trust and workflow approvals. Provide a usable terminal alternative. Offer numbered actions; D details, ? why, B back, Q cancel as applicable.

#### QA — P3 (Manual)

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P3-Q1 | Allow a harmless fixture hook once, then request it again. It needs approval again; denying leaves its log unchanged. | Manual | Done | User approved manual QA, 2026-12-30. |
| P3-Q2 | Persist a project-only grant and try a sibling. Verify it is not covered. Approve descendants, change the target content and confirm the changed hook cannot run unattended. | Manual | Done | User approved manual QA, 2026-12-30. |

### P4 — Workflow contexts and checkout continuity

**Goal:** Return compact operation decisions while explicitly sharing one context across a workflow.

**Why this slice:** Exercise the performance benefit and revalidation together, including checkout changes.

**Review:** logic

**Work (vertical):**
- Implement `--context` and the disposable workflow store per D23–D29. Keep decision output separate from optional explanations. Bind reuse to the workflow and verified project, never to a bare path or chat. Treat cached data as non-authoritative.
- Implement D44 with private, ownership-checked and symlink-safe run directories and race-safe liveness checks. Recheck inactivity and ownership before deletion; skip uncertain or active entries. Test completion, interruption, concurrent use, expired resume and unrelated files with a controlled clock.
- Exercise unchanged reuse, newly added, removed and changed layers, interrupted handoffs, separate concurrent workflows, linked checkouts and managed workspace moves. Verify logical ancestry, dynamic Git and trust rechecks, and primary-only cleanup authority.

**Done when:** A connected handoff reuses unchanged resolution; changed inputs refresh the affected result. Independent runs cannot reuse each other's authority. No shared decision executes the workflow itself.

#### QA — P4 (Manual)

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P4-Q1 | Pause and resume a fixture workflow. Confirm the context continues, a separate workflow gets a different ID, and an edited parent changes the next applicable decision. | Manual | Done | User approved manual QA, 2026-12-30. |
| P4-Q2 | Move to a linked checkout outside the workspace. Confirm inherited conventions survive, paths and branch refresh, and unrelated physical parents are ignored. | Manual | Done | User approved manual QA, 2026-12-30. |
| P4-Q3 | In an isolated fixture, complete one workflow, keep another active and age an abandoned one past 24 hours. Trigger normal runtime use. Only the active context survives; resuming the expired run resolves afresh and trust and plans are unchanged. | Manual | Done | User approved manual QA, 2026-12-30. |

### P5 — Global tooling and scoped setup

**Goal:** Configure any supported project from a single user installation without copying generic scripts.

**Why this slice:** Prove standalone commands and project-owned extensions still work before switching all callers.

**Review:** logic

**Work (vertical):**
- Verify executable registration in both user-level distribution routes. Provision one CLI alongside the skills (D43), with an explicit bootstrap where needed. Prove installation, update and removal in an isolated home without altering shell configuration or clobbering existing commands.
- Add the thin user-level CLI (D42) for worktree, workspace and config operations. Exercise two different test command names against the same implementation, including standalone use outside a harness. Detect naming collisions without overwriting unrelated commands.
- Apply D30–D32 and D36–D37. Resolve shared tools from the user installation. Separate tool location from the target project. Adapt worktree, workspace, snapshot and lifecycle entry points, scaffolds and checks; preserve custom code, pinned active groups and project-specific state.
- Exercise fresh, repeated and declined setup across all four scopes; preserve explicit values, unrelated locks and extensions. Remove project-suite installation and pinning from setup. Diagnose legacy or missing tooling without deleting files or silently switching to a project copy.

**Done when:** A single user install serves repo, workspace and non-Git projects. Setup writes only approved project-specific material; inherited values are not frozen. Standalone fixture commands target the intended checkout.

**R03.1 — Phase 1 release requirement:** Design the human experience first. Make every public CLI command useful to people, including help, results, empty states, errors and recovery. Offer short number or letter choices, including for direct trust review, without manual challenge strings or serialized records as the human interface. Verify readable terminal and accessible plain-text use while preserving machine contracts, noninteractive safety and both installation routes. Use numbers for actions and letters for navigation, including D details, ? why, B back and Q cancel where applicable.

**R05.1 — Phase 1 release requirement:** Show a color-aware Starcrew permission heading and counts, then explain each blocked item inline in plain language. Separate the action and consequences, project and source, numbered decisions, and secondary keys with blank lines. Explain project tasks where relevant; no release-specific preamble, unexplained cleanup jargon or guessed behavior. Retain a readable plain version, exact scope and target, consent semantics and machine output.

**R06.1 — Phase 1 release requirement:** Use the terminal’s standard magenta, green, yellow and red for branding, success, warnings and errors. Dim secondary text using the default foreground. Do not select fixed shades or override the background. Preserve plain and machine output, including `NO_COLOR` and dumb terminals.

#### QA — P5 (Manual)

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P5-Q1 | Configure a fresh repo and workspace from one disposable user installation. Inspect the results: no vendored suite or generic toolbox; local overrides remain minimal. | Manual | Done | User approved manual QA, 2026-12-30. |
| P5-Q2 | Repeat with an existing project hook, explicit config and unrelated lock. Decline changes and confirm all three are preserved. | Manual | Done | User approved manual QA, 2026-12-30. |
| P5-Q3 | In an isolated home, follow the global installation instructions, then run CLI help from outside a project. Check that no separate package or project setup was needed, the CLI resolves once and shell startup files are unchanged. | Manual | Done | User approved manual QA, 2026-12-30. |

### P6 — Migrate all configuration callers

**Goal:** Give skills and tools a single source of configuration decisions.

**Why this slice:** Prove consistent behavior at every handoff rather than just testing the resolver.

**Review:** logic

**Work (vertical):**
- Close the P1 inventory across skills, references, roles, config writers, templates, detector modes and standalone tools. Replace private discovery and merge logic with shared calls; distinguish editing a declared source file from reading effective values.
- Pass compact decisions and explicit context IDs across workflows. Keep project extension lookup bounded and ticket freshness checks intact. Verify check, sync and setup agree without materializing inherited defaults. Update affected documentation and regression fixtures alongside each behavior change.

**Done when:** Every inventory entry has a tested route through the runtime or a documented non-resolution purpose. No independent hierarchy resolver remains. Legacy detector modes agree with the new queries.

**R04.1 — Phase 1 release requirement:** Across all agent-facing workflows, present human choices with short numbered actions, letters for navigation (D details, ? why, B back, Q cancel when applicable), accept the displayed key or an unambiguous natural-language answer, and act on the chosen option without making users retype commands. Preserve genuine free input, separate gates, action binding, cancellation and explicit human consent.

#### QA — P6 (Manual)

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P6-Q1 | In a disposable workspace compare branch decisions, ticket routing and artifact destinations from direct and coordinated operations. Confirm differences match their declared scope. | Manual | Done | User approved manual QA, 2026-12-30. |
| P6-Q2 | Change an inherited setting between handoffs. Verify the next affected skill honors it without asking the agent to merge configs or bypassing approval. | Manual | Done | User approved manual QA, 2026-12-30. |

### P7 — Release workflow and installation guidance

**Goal:** Remove personal consumer automation and document the coordinated change.

**Why this slice:** Prove the remaining close-out is independent of any laptop registry.

**Review:** logic

**Work (vertical):**
- Remove the registry, sync and repinning helpers, state tracking and consumer-only fixtures. Update shared test isolation, close-out references and assertions. Preserve release, base resolution, config self-check and disposal of temporary checkouts. Do not run against real consumers.
- Align README installation, update, transition and removal guidance, glossary, maintainer instructions and package checks with global-only delivery. Distinguish manual installation transition from untouched configuration values. Keep installation steps in the README.

**Done when:** Disposable close-out runs release then self-check without consumer access. Maintained instructions and tests no longer require a consumer registry or project-scope suite installation.

#### QA — P7 (Manual)

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P7-Q1 | Review a dry run against a disposable bare origin. Only release and self-check are scheduled; no consumer lookup, checkout or push occurs. | Manual | Done | User approved manual QA, 2026-12-30. |
| P7-Q2 | Follow the transition guide in a disposable legacy project. Verify custom scripts, unrelated skills and pinned local values remain under user control. | Manual | Done | User approved manual QA, 2026-12-30. |

### P8 — Integrated release proof

**Goal:** Demonstrate the complete candidate is ready for one coordinated release.

**Why this slice:** Catch cross-phase regressions before any release or real downstream action.

**Review:** surface

**Work (vertical):**
- Run the candidate's offline regression suites and package checks with isolated homes, bare origins, disposable worktrees and fake integrations. Exercise modified workflows in a harness. Include failures, interrupted runs, permission changes, legacy transitions, installation and rollback checks.
- Before release, obtain the user's final command name (F1), verify the installed entry point, generated integrations, help, examples and documentation agree, and block delivery while the name is unresolved.
- Compare repeated handoffs against cold resolution using measured parse/reuse counts and returned payload sizes. Report observations, not billing claims. Check that normal results omit unrelated config, private trust state and unnecessary instructions. Record failures, unverified cases and fixture cleanup.

**Done when:** Evidence covers all eight phases, including unchanged reuse without a second full parse, relevant invalidation, no cross-project authority and no consumer writes. Unresolved release blockers stop delivery; no phase releases independently.

#### QA — P8 (Manual)

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P8-Q1 | Run a representative plan-to-work-to-ship rehearsal with fake integrations and a pause. Verify compact handoffs, fresh approval checks and no live effects. | Manual | Done | User approved manual QA, 2026-12-30. |
| P8-Q2 | Review the fixture report for both user-install delivery forms, repo, workspace, non-Git, linked worktree and failure cases. Verify temporary checkouts and test state were removed. | Manual | Done | User approved manual QA, 2026-12-30. R01.1 corrects F1: the user confirmed Starcrew (`starcrew`) for the CLI only; see revision and release proof for verification. |

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
| R01 | 2026-12-30 | amend | P8 | Use Starcrew as the CLI name only | applied |
| R02 | 2026-12-30 | amend | P3 | Agent-guided permission review | applied |
| R03 | 2026-12-30 | amend | P5 | Human-facing CLI output | applied |
| R04 | 2026-12-30 | amend | P6 | Short choices across the suite | applied |
| R05 | 2026-12-30 | amend | P3, P5 | Explain blocked items inline and group permission decisions | applied |
| R06 | 2026-12-31 | amend | P5 | Use the terminal theme for CLI colors | applied |
