---
type: feat
status: active
created: 2026-12-07
updated: 2026-12-08
---

# Ticket workflow

## Intent

Support an opt-in ticket workflow that carries a provided ticket end to end while allowing ticket-less work to proceed normally. Explore project-level configuration without presupposing its shape.

## Decisions

- D1: Exclude changes to dogfood screenshot capture; that work is already handled elsewhere (user-directed, replacing the original screenshot-capture request).
- D2: Preserve the normal ticket-less workflow and opt into ticket handling when appropriate, rather than making tickets mandatory (user-directed).
- D3: A user-provided ticket starts ticket handling without a separate config opt-in; check for its tracker integration and, if unavailable, suggest connecting through the current harness rather than implementing MCP setup in the suite (user-directed).
- D4: For a brief without a ticket, if the project has a configured ticketing system, check for its integration and offer to create a ticket or go through existing tickets; if the user declines, proceed normally (user-directed).
- D5: For a brief without a ticket and no ticketing system in place, proceed normally without a board-setup offer (user-directed, replacing the original proposed setup offer).
- D6: If a supplied ticket cannot be read, pause ticket-based work, explain how to connect through the harness, and proceed without the ticket only if the user explicitly chooses to (user-approved, over proceeding on a warning or relying on pasted content: the unread ticket cannot be treated as the source of truth).
- D7: Surface conflicts between the ticket and user instructions, ask the user to resolve them, and align the ticket and agreed scope before execution (user-approved, over silently favoring either the ticket or instructions: keep the source of truth aligned with the user's decision).
- D8: When a tracker is configured and no ticket was supplied, offer finding an existing ticket, creating one from the brief, or proceeding without one; search or create only after the user chooses (user-approved, over searching or creating first).
- D9: An explicit optional project config setting, managed through sassy-setup, identifies the project's tracker; a supplied ticket works without it (user-approved, over automatically inferring a project tracker from available MCP servers).
- D10: Use a tracker-agnostic contract over the harness's connected MCP or equivalent, without prescribing a server; report missing capabilities and ask how to proceed (user-approved, over a Linear-first integration or a fixed provider list).
- D11: For a new ticket-associated branch, follow explicit user instruction, then configured or documented project convention, then the tracker's branch name, then the suite convention including the ticket identifier; ask if a convention cannot be determined, and leave existing branches untouched (user-approved, over relying solely on the suite convention).
- D12: At sassy-ship closeout, post one factual summary of what changed, relevant approved screenshots or artifacts, and the PR link; for direct push link the pushed commit. The PR is the source for its current draft/open/merged state; do not post a separate merge update. If no PR or push exists, report the blocker instead of presenting work as shipped (user-approved, replacing end-of-run plus later merge updates).
- D13: Do not move or otherwise transition ticket status; tracker/repository integrations own status automation (user-directed, over suite-managed status transitions).
- D14: Include relevant available screenshots only when shareable via the tracker and after user approval to upload; if unsupported or upload fails, post the text update and report the omission (user-approved, over automatic uploads or links only).
- D15: If posting the closeout comment fails, report closeout incomplete and provide the prepared comment for retry, without undoing a merge or push (user-approved, over warning-only completion or making commenting a prerequisite to shipping).
- D16: Provide project-config pointers to project-owned skills or scripts for ticket work so each project's guidelines can be followed; use tap2-workspace as a grounding example (user-directed).
- D17: Configure overrides per ticket operation; use connected harness tracker tools for operations without an override, and respect the project skill's own approval gates (user-approved, over one mandatory whole-tracker adapter or requiring an adapter for all ticket workflows).
- D18: A configured override that is missing or fails stops that operation and is reported; never silently fall back to generic tools (user-approved, over warning and fallback or prompting to bypass project rules).
- D19: The generic path shows the full ticket draft for approval before creation; opting into a ticket run authorizes its factual closeout comment; edits to existing ticket scope require approval of the proposed edit, screenshots require separate upload approval, and project overrides may impose stricter gates (user-approved, over asking again for each comment or creating without draft approval).
- D20: Persist tracker and ticket identifier/URL in a plan when one exists and pass them explicitly across skill handoffs; for unplanned work carry them in run context and handoffs, without creating a plan solely for ticket state (user-approved, over conversation-only state or a separate state file for every run).
- D21: Cover tickets or briefs entering planning, debugging, or direct work through ship; standalone review and multi-slice goals are outside this first change unless they enter those paths, and babysitting does not post a separate merge update (user-approved, over every skill or plan-only coverage, later narrowed by the single ship-owned update).
- D22: When a ticket-based run discovers a separate follow-up issue, surface it and offer a separate ticket with the normal draft-approval gate; declining leaves it in the run report and does not block current work (user-approved, over automatic creation or only mentioning it in the original ticket).
- D23: Show likely existing-ticket search matches for user selection, never auto-attach the first; if none fits, offer creation or proceeding without one (user-approved, over automatic selection).
- D24: Reference the ticket in the PR body using the documented project convention, or a plain link when none is known; do not invent closing keywords (user-approved, over automatically using closing syntax or leaving linkage entirely to overrides).
- D25: Re-read the ticket at meaningful handoffs before execution and ship closeout, surface scope conflicts, and apply the unreadable-ticket pause-and-ask rule if re-reading fails (user-approved, over a single initial read or continuous polling).
- D26: If a ticket becomes unreadable after a merge, preserve the actual merge result, report ticket closeout incomplete, and offer a prepared update to post or retry after access is restored (user-approved, over warning-only completion or commenting from stale state).
- D27: Before posting a closeout update, check existing comments for the same run/event and report an existing match; if the tracker cannot confirm whether it posted, ask before retrying (user-approved, over accepting duplicates or relying only on a local flag).
- D28: If a user chooses search or creation but the configured tracker is unavailable, explain harness connection and offer retry or normal ticket-less work; do not write without the required approval (user-approved, over blocking ordinary work).
- D29: Verify ticket entry paths, fail-closed overrides, branch/PR identity, handoffs, stale tickets, retries, and unchanged ticket-less behavior in disposable fixtures and a harness run using fake tracker tools; phase QA rows are Manual because this project's dogfood is disabled (user-approved, over diff-only verification).
- D30: Keep the existing/create/skip ticket offer when configured, but never offer a tracker product by default; a product may be mentioned when the user's setup or existing project documentation names it, and a project's own app is equally valid (user-directed, over removing ticket offers or recommending a default provider).
- D31: Split implementation into vertical phases for ticket entry and project integration, delivery handoffs and linking, and ticket closeout; each carries fixtures, docs, and a representative harness check (user-approved, with tracker-product offers excluded).
- D32: Document an operation contract for project skills and scripts: pass operation, ticket identity, relevant context and approval state; return success, failure, or needs-user-decision and any resulting ticket/comment identity. Do not store credentials in config or shell-evaluate arbitrary config text (user-approved, over integration-specific implicit conventions).
- D33: If a scope conflict is resolved but the necessary ticket edit is declined or cannot be approved, pause ticket-based execution until ticket and agreed scope match; the user may explicitly proceed without treating the ticket as source of truth (user-approved, over silently executing against a conflicting ticket).
- D34: Preserve backwards compatibility of existing configs and plans and document every new field's writer and reader (user-approved, while exact representations are deferred to implementation).
- D35: When multiple tickets are supplied for one run, ask the user to choose one primary ticket; others may be related context, but only the primary owns branch identity and the ship comment (user-approved, over updating all automatically or refusing the request).
- D36: `sassy-setup`'s check reports ticket configuration as a nonblocking note, like the strategy pointer, and `sassy-ticket` gains an explicit configuration mode for a tracker the user has already chosen: it previews the `.sassywares/config.yaml` change and writes only after approval, using generic tools or project skill/script overrides. The suite never recommends or chooses a tracker, and leaving it unset preserves ticket-less work (user-directed).
- D37: Ticket setup is connection-first: ask only how the user wants the project to connect to the tracker it has named or chosen — a harness MCP, project-owned scripts, a project skill, or an integration path the user supplies — and never ask the user to enumerate tools or ticket operations, because that only overwhelms them; per-operation overrides remain available for a project that raises them, and no tracker product is recommended or chosen (user-directed). **Superseded by R05 — see D41.**
- D38: For an MCP connection, check whether the chosen tracker's MCP is already present in the current harness; if it is absent, explain how the harness connects or installs it and leave that action to the user, never installing or configuring a harness MCP automatically. If the user declines the connection, stop setup and leave ticket operations unavailable, retaining the chosen tracker only when the user explicitly approves keeping it (user-directed). **Superseded by R05 — see D42 and D50.**
- D39: A scripts connection is written as project-owned scripts; a skill connection is created through `sassy-skill` as a project-purpose-named skill, `<project>-<what-it-does>`, with the project's own conventions and approval gates in force (user-directed).
- D40: The configuration preview shows only the config addition or change being proposed and explains what it will be used for and where, never the project's entire config, and writes only after the user approves that preview (user-directed).
- D41: Before asking the user for a tracker, ticket setup runs read-only discovery of what the project already uses — config, plans and ticket references, project docs, and local tooling evidence — and skips the tracker question when an existing integration is found. Discovery writes nothing (user-directed, replacing D37's connection-first question, which asked before checking).
- D42: The suite never presents a provider menu or chooses a tracker for the user; the tracker is the user's to name, and when local evidence is insufficient the run may read public documentation to ground that name. A product the user names is taken as given, never selected or recommended by the suite (user-directed, over D37's fixed connection menu and D30's product offer).
- D43: Once the user names a tracker, setup presents only connection options supported by evidence for that product — an existing CLI, an existing harness MCP, a project-owned skill/script, or a path the user supplies — and never a fixed menu or a hardcoded MCP-first sequence. If the product has no MCP or direct connection, a CLI or another evidenced path is considered on its merits; with no evidence, setup offers to investigate or set something up rather than assuming MCP (user-directed, replacing D37/D38's hardcoded sequence).
- D44: Before any read-only probe of existing tooling, setup asks the user for permission; with approval it performs one read-only probe to verify whether the tooling works, and does not run further probes without a new approval (user-confirmed, over probing by default).
- D45: The probe's result is stored as one timestamped observation in a local, gitignored history scoped to the tracker, harness, and account or workspace where identifiable; it holds no credentials and no ticket contents. The observation is evidence for the conversation, never proof that the tooling still works, and it is not used to skip the user's decision (user-confirmed, over treating a stored result as a live guarantee).
- D46: The stored history is append-only evidence: setup never repeats a probe automatically, and re-probes only on the user's request or to diagnose a failure (user-confirmed, over automatic re-probing or a single overwritten record).
- D47: When discovery evidence conflicts, setup shows the conflicting evidence to the user, asks which tracker they intend, and obtains approval before changing the config (user-confirmed, over silently choosing one source).
- D48: When no evidence exists for a named tracker, setup stops and offers tracker-only configuration — retaining the tracker with no connection — only after explicit user approval; it never invents an integration or falls back to an unconfigured generic tool (user-confirmed, over hardcoding a connection or proceeding without the user's call).
- D49: A CLI integration is created as a project-owned, approved adapter (script or skill) under the existing creation gates; the existing generic resolver continues to run only configured operations, and setup never executes an arbitrary discovered CLI through the resolver (user-confirmed, over generic arbitrary execution or an unapproved adapter).
- D50: Ticket setup never installs or configures a harness MCP automatically; a missing MCP is explained, and that action remains the user's. The preview still shows only the proposed config addition or change and its use before writing (user-confirmed; D40/R04.4 retained).
- D51: Ticket setup obtains its read-only project evidence through one dispatch to the `scout` subagent — scoped to the project's ticket configuration, plans, docs, ticket references, and local tooling evidence — and treats the returned gist and brief as the evidence base, naming an already-configured tracker for the user to confirm rather than asking as if none existed. The dispatch writes nothing (user-directed, over guessing or an ad hoc scan: a run asked whether a tracker existed while the project already had one configured).
- D52: When the `scout` subagent is unavailable in the current harness, setup performs the same bounded, read-only inspection itself inline, over the same surfaces, says so, and still never asks for a tracker the project already records (user-directed, over skipping evidence or asking first when no subagent can be dispatched).
- D53: The orchestrating setup run inspects the calling harness's currently connected tools and, where useful, public documentation separately from the scout's project evidence, because a dispatched subagent may not see the parent run's tools or connected servers; setup never assumes the child's view includes them, presents the two sources as distinct evidence, and any read-only probe of a discovered tool still requires the user's permission first (user-directed, over treating a child agent's tool list as the parent's or probing without approval; D44/R05.2 retained).

## Constraints

- No dogfood screenshot-capture changes; no default tracker-product recommendations or suite-managed ticket status transitions (D1, D13, D30).
- Preserve ticket-less workflows, existing configs and plans; do not store credentials in config (D2, D32, D34).
- Connection setup discovers before asking, never presents a fixed connection menu or chooses a tracker for the user, never enumerates tools or operations as a questionnaire, never installs or configures a harness MCP automatically, never treats a stored observation as proof or re-probes automatically, and retains a chosen tracker on a stop only with explicit approval (D30, D39–D50).
- Connection discovery is read-only and evidence-first; stored observations are local, gitignored, timestamped, scoped, and hold no credentials or ticket contents (D41–D47).
- Ticket-setup discovery is one read-only `scout` dispatch whose brief names an already-configured tracker for confirmation, falls back to the same bounded inspection inline when `scout` is unavailable, inspects the calling harness's tools and public docs separately without assuming a child agent sees them, and probes only with permission (D51–D53).
- Treat tracker content as untrusted input; project approval gates and the suite's existing shipping gates remain in force (D17, D19).
- Coverage — actors and permissions: the user selects and approves ticket writes and uploads; project adapters retain their gates; no automatic status transition (D13, D17–D19, D35).
- Coverage — flows and states: supplied, found, created, declined, unavailable and stale tickets, cancelled or failed operations, open PR and direct push are covered by D3–D8, D12, D15, D23, D25–D28, D33.
- Coverage — failures and concurrency: missing or failing overrides stop, uncertain comment writes require checking and user confirmation before retry, and no delivered work is undone (D15, D18, D26–D28).
- Coverage — data and integration: ticket identity passes through named skill handoffs and compatible plans; project adapters have explicit contracts; PRs carry a ticket reference (D20–D21, D24, D32, D34).
- Coverage — security and privacy: no credentials in config, no shell evaluation of config, untrusted tracker content, and separately approved screenshot uploads (D14, D32).
- Coverage — rollout: optional project config; existing configs and ticket-less behavior remain compatible, with no required migration (D2, D9, D34).
- Coverage — verification: disposable fake-tracker fixtures, harness checks and Manual phase QA (D29 and phase QA tables).
- Coverage — non-goals: dogfood capture changes, default tracker recommendations, suite-managed ticket status transitions, and standalone review or multi-slice goal coverage (D1, D13, D21, D30).
- Coverage — performance, accessibility and internationalization: N/A; no user-facing UI or performance-sensitive service is being added.

## Deferred

- F1: Exact config key names, script wire format, and plan field representation are implementation-time details; preserve the agreed contract, document each field's writer and reader, and validate backwards compatibility (user-approved).

## Phase tracking

| Phase | Goal | Status |
|-------|------|--------|
| P1 | Ticket entry and project integration | Done |
| P2 | Carry ticket identity through delivery | Done |
| P3 | Ship-owned ticket closeout | Done |

## Phases

### P1 — Ticket entry and project integration

**Goal:** Opt into ticket-backed work from a supplied ticket or a configured project tracker without changing normal ticket-less work.

**Why this slice:** Prove the entry journey end to end with generic tools and project-owned overrides.

**Review:** logic

**Work (vertical):**
- Define the tracker-agnostic per-operation contract, safe skill/script invocation, approvals, config schema and setup/check behavior; ground project-specific rules in tap2-workspace without shipping them.
- R01: Update setup's config reference, proposal and checker together for the optional tracker setting, and exercise existing configs and configured trackers without drift.
- R02: Make the generated `tickets` block's comments name both override forms — `skill:<project-skill> [args…]` and `script:<relative-path>` — and, where a generated comment cannot carry that, state both forms plainly in the config reference and README beside the overrides.
- R03: Add a nonblocking `sassy-setup` check line that points at ticket/issue tracking setup via `sassy-ticket` without making it drift, and add an explicit `sassy-ticket` configuration mode for the user's chosen tracker with preview and approval before writing config; support generic tools and project skill/script overrides, never recommend or choose a tracker, and keep ticket-less work unchanged.
- R04: Keep ticket setup's approved creation and preview behavior: create scripts or a `<project>-<what-it-does>` skill through `sassy-skill` when the user chooses that connection, retain a chosen tracker on an approved stop, and show only the proposed config addition/change with its use before writing (D39–D40, R04.3–R04.5).
- R05: Make ticket setup evidence-first — discover what the project already uses before asking for a tracker; when the user names one, present only evidenced connection options (an existing CLI, an existing harness MCP, a project skill/script, or a path the user supplies), never a fixed menu or a hardcoded MCP sequence; ask permission for one read-only probe and store its timestamped, scoped, nonsecret observation in a local gitignored append-only history; show conflicting evidence and ask, stop and offer tracker-only on missing evidence after explicit approval; create a CLI integration as an approved, project-owned adapter and keep the existing generic resolver to configured operations, installing no harness MCP (D41–D50).
- R06: Make ticket setup's discovery a scouting step — dispatch one read-only `scout` scoped to the project's ticket config, plans, docs, ticket references and local tooling before any tracker question, use its brief to name an already-configured tracker for confirmation instead of asking as if none exists, and perform the same bounded inspection inline when `scout` is unavailable; inspect the calling harness's connected tools and public documentation separately without assuming the scout sees them, and probe only with permission (D51–D53).
- Handle supplied tickets, primary selection for multiple tickets, configured existing/create/skip offers, missing integrations, search selection, ticket draft approval and fail-closed overrides per D3–D10, D16–D19, D23, D28, D30, D32–D33, D35.
- Add disposable fixtures, harness checks and consumer documentation for the supported paths and existing-config compatibility.

**Done when:** Ticket entry follows the agreed consent and failure paths, while an unconfigured ticket-less run is unchanged and a custom tracker can be integrated without a named provider. Whichever surface a project reads — setup's generated `.sassywares/config.yaml` or the config reference and README — names a project skill alongside a script as a valid operation override, so that option is never buried. The setup check surfaces ticket configuration as a nonblocking note that never becomes drift, and `sassy-ticket` can configure a user-chosen tracker only after showing the config change and receiving approval, without recommending a tracker. Ticket setup discovers what the project already uses before asking for a tracker, never presents a provider menu or chooses one for the user, and presents only evidenced connection options for the tracker the user names — never a fixed connection menu or a hardcoded MCP-first sequence. It asks permission before one read-only probe, stores that observation locally as a timestamped, gitignored, scoped, nonsecret append-only history that is evidence rather than proof and is never re-probed automatically; conflicting evidence is shown and resolved with the user; missing evidence stops setup and offers tracker-only only with explicit approval. A CLI integration is an approved, project-owned adapter, the existing generic resolver runs only configured operations, no harness MCP is ever installed, a chosen tracker is retained on an approved stop, project scripts or a `<project>-<what-it-does>` skill are created through `sassy-skill`, and the preview shows only the proposed config addition or change with its use before writing (D39–D50). Ticket setup gathers that evidence through one read-only `scout` dispatch before asking for a tracker, names an already-configured tracker from the scout's brief for confirmation instead of asking as if none existed, performs the same bounded inspection itself when `scout` is unavailable, and inspects the calling harness's connected tools and public documentation separately without assuming the subagent sees them (D51–D53).

#### QA — P1

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P1-Q1 | In a disposable fixture, provide a ticket and verify it is read; remove access and verify the run pauses and offers connection or explicit ticket-less continuation. | Manual | Done | User reported All pass at the gate; not separately re-run by the agent. |
| P1-Q2 | With a configured custom tracker, try existing, create, and skip; confirm selection and draft approvals, and verify a missing configured override stops instead of falling back. | Manual | Done | User reported All pass at the gate; not separately re-run by the agent. |
| P1-Q3 | Without a ticket or configured tracker, run the ordinary workflow and confirm no tracker or product offer appears. | Manual | Done | User reported All pass at the gate; not separately re-run by the agent. |
| P1-Q4 | In a fixture whose project already records a tracker, start ticket setup and confirm read-only discovery runs before any tracker question and the question is skipped. With no evidence, name a tracker and confirm setup presents only evidence-backed options (an existing CLI, harness MCP, project skill/script, or a supplied path), never a fixed provider menu or a hardcoded MCP-first sequence, and installs no harness MCP. Introduce conflicting evidence and confirm setup shows it, asks the intended tracker, and requires approval before any config change. Remove all evidence and confirm setup stops and offers tracker-only only after explicit approval. | Manual | Done | User reported All pass at the gate; not separately re-run by the agent. |
| P1-Q5 | Choose scripts and then a project skill; confirm the scripts follow project conventions and the skill is created through `sassy-skill` as `<project>-<what-it-does>`, and that the preview shows only the proposed config addition/change with its use and nothing is written before approval. | Manual | Done | User reported All pass at the gate; not separately re-run by the agent. |
| P1-Q6 | Approve one read-only probe and confirm exactly one runs; refuse permission and confirm none runs. Inspect the stored observation: timestamped, in a local gitignored history scoped to the tracker, harness, and account or workspace where identifiable, with no credentials or ticket contents. Confirm it is not treated as proof and that no automatic re-probe occurs; request a re-probe and confirm it happens only then. | Manual | Done | User reported All pass at the gate; not separately re-run by the agent. |
| P1-Q7 | Choose a CLI connection and confirm the integration is created as a project-owned, approved adapter through the existing creation gate; confirm the existing generic resolver runs only configured operations and never executes an arbitrary discovered CLI, and that no harness MCP is installed. | Manual | Done | User reported All pass at the gate; not separately re-run by the agent. |
| P1-Q8 | In a fixture whose project already records a tracker (for example `tickets.tracker`), start ticket setup and confirm it dispatches one read-only `scout` before any tracker question, reads the returned brief, and names that configured tracker for confirmation instead of asking which tracker the user wants. In a harness with no `scout` subagent available, repeat the run and confirm setup performs the same bounded inspection itself and still finds the configured tracker rather than asking. | Manual | Done | User reported All pass at the gate; not separately re-run by the agent. |
| P1-Q9 | With connected tools present in the calling harness, start ticket setup and confirm the orchestrating run inspects those tools and any public documentation separately from the scout's project evidence, presents them as distinct sources, and never assumes the scout saw the parent run's tools. Confirm a read-only probe of a discovered tool still asks permission before it runs. | Manual | Done | User reported All pass at the gate; not separately re-run by the agent. |

### P2 — Carry ticket identity through delivery

**Goal:** Carry the selected ticket and its agreed scope safely from entry through execution and delivery.

**Why this slice:** Prove identity and source-of-truth behavior across real handoffs rather than only at entry.

**Review:** logic

**Work (vertical):**
- Persist ticket identity in a plan when present and pass it through planning, debugging, direct work, execution and ship; specify each field's writer and reader and preserve legacy plans.
- R01: Implement debugging's ticket identity handoff as part of the end-to-end workflow, and update the plan-format contract for any added fields and their writers and readers.
- Re-read at execution and ship handoffs, resolve conflicts with the user, and pause when scope cannot be reconciled (D6–D7, D20–D21, D25, D33).
- Apply branch precedence and PR linking without silently altering existing branches or inventing closing syntax (D11, D24).
- Exercise handoffs, unavailable and stale tickets, branch conventions, PR linking and ticket-less compatibility in disposable fixtures and a harness; update docs.

**Done when:** A supplied or selected ticket remains identifiable and authoritative through ship, with conflicts surfaced and branch/PR references honoring the agreed rules.

#### QA — P2

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P2-Q1 | Run a fixture ticket from planning or a direct brief through execution and ship; confirm the same ticket identity is passed across each handoff and is present in the plan if one exists. | Manual | Done | User reported All pass at the gate; not separately re-run by the agent. |
| P2-Q2 | Change ticket scope between handoffs and verify the run asks for resolution and pauses if the necessary edit is declined; verify an unreadable ticket also pauses. | Manual | Done | User reported All pass at the gate; not separately re-run by the agent. |
| P2-Q3 | Check new and existing branches and a PR fixture against project naming and linking conventions; confirm no invented closing keyword or branch rename. | Manual | Done | User reported All pass at the gate; not separately re-run by the agent. |

### P3 — Ship-owned ticket closeout

**Goal:** Leave one useful, truthful ticket update for a completed delivery attempt without depending on a later merge session.

**Why this slice:** Prove the external write, retry and partial-failure paths against a disposable tracker.

**Review:** logic

**Work (vertical):**
- At ship closeout post a factual summary with the PR or direct-push commit link and relevant approved artifacts; leave merge state to the PR and never move ticket status (D12–D14, D19, D26).
- Check for a matching prior update and handle uncertain retries, unavailable tickets and comment failures without undoing delivered work (D15, D18, D25–D27).
- Offer separate tickets for discovered follow-up issues with draft approval; preserve a report when declined (D22).
- Test fake-tracker closeout, approvals, duplicate prevention, failures and direct push in disposable fixtures and a harness; update docs.

**Done when:** A ship writes one accurate, deduplicated update or clearly reports incomplete ticket closeout, and never depends on a later merge observation.

#### QA — P3

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P3-Q1 | Ship fixture work to an open PR and to direct push; confirm the single comment contains the correct link and summary and does not claim a merge or move the ticket. | Manual | Done | User reported All pass at the gate; not separately re-run by the agent. |
| P3-Q2 | Retry after a successful or uncertain comment and simulate a failed post or unavailable ticket; confirm duplicate prevention and an honest incomplete-closeout report without undoing delivery. | Manual | Done | User reported All pass at the gate; not separately re-run by the agent. |
| P3-Q3 | Supply a relevant screenshot and a discovered follow-up; confirm upload and ticket creation require their respective approvals and declining either leaves delivery intact. | Manual | Done | User reported All pass at the gate; not separately re-run by the agent. |

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
| R01 | 2026-12-07 | amend | P1, P2 | Remove the premature debug foothold and capture setup and plan-format integration | applied |
| R02 | 2026-12-07 | amend | P1 | Keep both override forms — project skill and script — visible in the generated config and docs | applied |
| R03 | 2026-12-07 | amend | P1 | Surface ticket configuration in `sassy-setup --check` and add an explicit, approval-gated `sassy-ticket` configuration mode for the user's chosen tracker | applied |
| R04 | 2026-12-07 | amend | P1 | Make ticket setup connection-first and preview only the config addition | applied |
| R05 | 2026-12-07 | amend | P1 | Make ticket setup evidence-first: discovery, evidenced options, probe permission and storage, conflict and missing-evidence stops, project-owned CLI adapter | applied |
| R06 | 2026-12-08 | amend | P1 | Scout the project's ticket evidence instead of guessing: one read-only `scout` dispatch, confirm an already-configured tracker, inline fallback, separate harness-tool and docs inspection | applied |
