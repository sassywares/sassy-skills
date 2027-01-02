---
type: feat
status: done
created: 2026-12-30
updated: 2027-01-02
---

# Starcrew — the suite, its first run and its user guides

## Intent
Make it easy to choose the right skill for a real job, try it safely and know what happens next. Bring the suite's public identity into line with the Starcrew CLI in a follow-up to the runtime release. A new reader should not have to study an agent prompt, a config schema or a release process to get started.

## Decisions
- D1 (user-directed): Ship the `starcrew` command first. Plan the Starcrew repository, npm package and skill-family rename here, not in that release. Target identities from the naming discussion: `sassywares/starcrew`, `@sassywares/starcrew` and `starcrew-*`. Do not advertise these as installed or published before they are available.
- D2 (user-directed): Use Pinkshift’s README as a structural reference, not a copy deck. Revisit the tagline and positioning. Write to the person using the suite, not its maintainers.
- D3 (user-directed): Keep flows and diagrams out of the README. Start from a problem, suggest the skill and link directly to a worked workflow. Include the five-domain example.
- D4 (user-directed): Provide one human-facing document per public skill: when to use it, what it does and the benefit. Use a repeatable blueprint. Keep it distinct from agent instructions and maintain it when the skill changes.
- D5 (from code): The local Pinkshift README opens with purpose, a concrete example, installation and a first experiment by lines 1–32, then commands, limits, recovery and a contributor link (39–131). This is the local working copy, not a published contract. The runtime candidate README has config at 160, workflows at 564 and installation at 700. The 24 public skills are distinct from the repo-only close-out extension.
- D6 (from code): `AGENTS.md:173–189` currently sends all behavior changes to README. `package.json:26–30` ships skills, README and license, not a docs tree. Update the former deliberately, and test that links actually resolve from GitHub, package rendering and any shipped docs.

- D7 (user-directed): One coordinated Phase 2 release, not separate public releases per phase. Starcrew handles execution; people make the decisions. Keep home state at existing paths under `~/.sassywares/`, with no Starcrew subdirectory (user correction, D34). The release version, including whether to choose 1.0.0, remains open.
- D8 (from code): The released baseline is v0.19.16. The CLI is registered from the user installation, not a separate product. Public source installs follow main and npm follows tags (`README.md:722–742,797`); the cutover must account for both. Installation and native role definitions are separate (`README.md:765`). Check older role instructions on upgrade without silently overwriting user settings.
- D9 (from code): Use the shipped roster, not a prefix, to identify suite skills during migration (`docs/solutions/skills/suite-membership-from-shipped-roster.md:2`). Test the published content and run documented recovery steps in fixtures, checking the resulting tree (`docs/solutions/testing/assert-over-the-shipped-region-not-the-whole-file.md:2`, `docs/solutions/testing/run-the-commands-a-stop-prints.md:2`).

- D10 (user-approved): Lead with personality rather than the product category or the delivery outcome. The tagline makes the Starcrew name memorable; the next two sentences explain the product and who makes decisions. Use the approved P1 copy below instead of the earlier driving metaphor.
- D11 (user-approved): Make the first copyable task the read-only Overview request: “Explain how this project runs and show me where you found each command.”
- D12 (user-approved): Put installation before the first copyable request, so the reader can try it immediately after installing.
- D13 (user-approved): Present the Skills CLI global installation first as the default, then show npm global installation as a clearly labeled package-aware alternative. Readers should choose one route, not install twice.
- D14 (user-approved): Address developers already using an AI coding agent who are new to Starcrew; do not detour into agent selection or initial harness setup.

- D15 (user-approved): Set expectations for the Overview request with a concise plain-language description, not a sample transcript. Say that project facts are linked to source files, undeclared answers are reported as unknown, and the request reads files without running project commands or writing changes.

- D16 (user-approved): Give each global installation route its own complete, ready-to-copy instructions with the real route-specific location. Do not ask the newcomer to fill in a placeholder or construct a command. Readers choose one route.

- D17 (user-approved): After either installation route, briefly explain that the person may need to reload or restart their coding agent before it discovers the new skills. Do not invent a universal refresh command; point them to that harness's instructions.

- D18 (user-approved): In the five-domain team-accounts example, introduce Goal only when slices each ship a complete independently verifiable outcome. Slice boundaries may cross product domains; do not turn sign-in, billing, permissions, notifications and reporting into five releases just because they are five domains. Use Plan for one coordinated delivery.

- D19 (user-approved): The first goal slice in the team-accounts example is a complete invite-and-join flow: an owner invites a teammate; the teammate joins with appropriate access. Other domains are deferred unless they are required for that outcome.
- D20 (user-approved): Contrast both approaches against the same full team-accounts scope. The Goal ships complete independent outcomes as separately delivered slices; a Plan coordinates that scope as one delivery. Multiple work phases inside a Plan do not imply multiple PRs or releases.
- D21 (user-approved): Treat Phase 2 as proactive onboarding preparation for the first broader Starcrew users, not as a fix for a user incident. No external-user feedback is claimed; write about intended benefits and verified behavior without invented testimonials or usage evidence.
- D22 (user-approved): Publish the workflow and per-skill guides as Markdown in the repository and link to their public GitHub-rendered paths from the README. Do not add a separate docs website or imply that `docs/` pages are present in the npm archive.
- D23 (user-directed, revised by D34): Rename the public repository, package and skills to Starcrew as in D1 and keep the `starcrew` CLI. The earlier proposed `~/.sassywares/starcrew/` home-state location is superseded; retain existing paths under `~/.sassywares/` instead. Project-local `.sassywares/` directories stay in place (D29).
- D24 (user-approved, revised by D34): Preserve existing home state in place, without a home-directory migration. If any other state changes prove necessary for the rename, preview them and require approval rather than silently modifying files; delegated technical design and rollback stay within A1 and return consequential choices to the user.
- D25 (user-approved): Preserve old trust records but never carry their approvals into the renamed suite. Require a fresh human permission review for Starcrew; migrating other state or approving the migration is not permission to perform configured actions.
- D26 (user-approved): If a migration destination already contains a file that an item would create, stop that item, report the conflict, and leave both source and destination unchanged for the user to resolve. Never overwrite a conflict.
- D27 (user-approved): Continue only with approved, demonstrably independent safe items when another item conflicts; report the conflict and hold any dependent or uncertain item. Do not claim the migration is complete while items remain blocked.
- D28 (user-approved): For successfully migrated eligible data, copy rather than move, retaining the original files. Cleanup is a separate user decision. Copying is not authorization, does not include trust approvals (D25), and does not by itself establish that every kind of state is safe to copy or that rollback is complete.
- D29 (user-approved): Keep existing project-level `.sassywares/` folders and their configuration paths rather than renaming them to `.starcrew/` or nesting them under a new directory. Home state also keeps its existing locations under `~/.sassywares/` (D34); shared resources are inventoried before any change.
- D30 (user-approved): Offer a reviewed, project-by-project update of identified suite-owned `sassy-*` references to their corresponding `starcrew-*` names, rather than relying on compatibility aliases. Never silently edit projects; preserve custom skills and unrelated text, use the known suite roster rather than prefix matching, and preview changes before approval. Resolve ambiguous references with the user; do not guess or overwrite.
- D31 (user-approved): Offer to replace verified suite-owned global `sassy-*` installations with `starcrew-*`, after a preview and explicit approval. Preserve custom skills, refuse ambiguous or occupied destinations, and maintain a tested rollback path; do not leave duplicate suites as the intended completed state. The ownership proof and concrete replacement procedure are still to be designed.
- D32 (user-approved): Make the primary upgrade entry an agent-guided request, not a new standalone upgrade command. The agent inspects and explains the proposed upgrade; the person approves each consequential change and completes any fresh permission review through a trusted direct-human UI. Agent facilitation is not approval.
- D33 (user-approved; temporary overlap superseded by R07, see P4): Provide access to new upgrade guidance by installing Starcrew alongside the old suite temporarily, then offer the reviewed replacement of verified old copies (D31). Prevent ambiguous skill selection during that interval; retain old copies unless their removal is explicitly approved. The concrete safe routing and rollback mechanism remain to be designed and proved; do not assume a harness resolves duplicates safely.
- D34 (user-directed): Keep everything at existing home locations under `~/.sassywares/`; do not create or migrate to a `starcrew` subdirectory. Retain the existing global config path. This supersedes the home-path relocation in D23 and the associated home-copy proposal in D24; it does not itself authorize a change to trust records or project files.
- D35 (user-approved): Preserve existing active and completed plans and goals without rewriting old skill names solely for the rename. Starcrew must continue to understand those historical references and preserve artifact identity and revision history; that reader compatibility is not a blanket executable alias or permission to bypass current trust gates. Prove representative old records can still be read and resumed safely.
- D36 (user-approved in principle): After `@sassywares/starcrew` is published and verified, propose marking the old npm package deprecated with a link to Starcrew. Explicit approval at that time is required for the registry change; never unpublish the old package or imply it updates existing installations.
- D37 (user-approved): After the first Overview task, put a short “What are you trying to do?” list in the README, linking common reader problems directly to workflow guides. Keep a discoverable complete skill index elsewhere rather than making the README lead with all skill names.
- D38 (user-approved): The README's five starting problems are: plan and deliver a feature; coordinate a larger initiative; investigate a bug; review existing changes; and pick up interrupted work. Each links to a real, accurate guide; the Goal-versus-Plan team-accounts example supports the first two.
- D39 (user-approved): Give each public skill a short consistent human-facing guide: when to use it, what the person gets, a copyable request where direct use is supported, what may change or needs approval, troubleshooting and related guides. Do not turn every page into a full mode-and-option reference or invent direct use for internally orchestrated skills.
- D40 (user-approved): Combine automated roster-to-guide and link checks with human review. A changed skill needs its guide updated or a visible, justified no-user-visible-change explanation; a reviewer judges that explanation and semantic accuracy. Structural checks must not claim to infer whether behavior changed.
- D41 (user-approved): Decide the renamed package's version at the release gate rather than committing to 1.0.0 now. Consider 1.0.0 only if the migration, upgrade and rollback checks establish readiness; otherwise choose an appropriate pre-1.0 version with the user.
- D42 (user-approved): Use one short supervised public cutover, not indefinite dual support or intermediate product releases. Rehearse and verify the ordering, permissions, recovery and user impact first; GitHub and npm changes are not atomic. If any step fails or its outcome is uncertain, stop for a user decision rather than blindly retrying or claiming completion. External changes still require their own explicit authorization.
- D43 (user-approved): Rename the existing repository, preserving its history and tags, rather than creating a fresh repository. Retain the release tool's monotonic tag constraint: choose a version greater than the highest existing release tag at cutover, either 1.0.0 if justified or a suitable pre-1.0 version above that tag. Recheck the actual highest tag at the release gate; v0.19.16 was the verified baseline.
- D44 (user-directed, revised): No artwork, wordmark or header graphic in Phase 2. The user will handle artwork in a separate later pass; do not create concepts or make release depend on them. The README must remain accessible without graphics.
- D45 (user-approved, deferred with D44): The earlier proposed visual direction balances pop-star confidence, space exploration and pit-crew precision; it is a reference for a later artwork pass, not authorization to produce concepts now.
- D46 (user-directed, revised): Defer all visual branding—including artwork, wordmarks, header graphics, color palettes and typography guidelines—to a separate later pass the user will handle. Phase 2 uses the approved Starcrew name and copy; it does not establish a visual identity or full Sassywares-wide brand system.
- D47 (user-approved): The assistant prepares and runs safe disposable verification fixtures, presents evidence, and facilitates human-only checks; the user reviews the experience and personally completes and approves those checks. Never mark manual checks passed or manufacture trust decisions on the user's behalf.
- D48 (user-approved): Keep the current machine's working suite and checkout available during implementation. After the public release is verified, preview the local checkout and installation transition and perform only what the user approves, preserving personal data and a tested recovery path.
- D49 (user-approved): The first Overview request does not require or initiate project setup. It reads only; present project setup separately when the person wants it, never as a prerequisite to the first answer.
- D50 (user-approved): Implement Phase 2 on one dedicated branch, review and test each phase, and open one final PR for the complete migration. Keep the primary checkout untouched during implementation. Merge and release only after the whole change is ready and the separately authorized cutover gates are satisfied.
- D51 (user-approved): Preserve existing Starcrew CLI commands and machine-readable contracts through the rename while updating human-facing names. Verify existing project automation against the released baseline; do not silently rename machine-facing keys or behavior. Surface any genuinely unavoidable incompatibility for separate user decision.
- D52 (user-approved): For project reference updates, inspect the current project first and offer to inspect other projects the user chooses. Do not broadly scan the user's home directory or modify any project without a separate preview and approval.
- D53 (user-approved): Use the five-phase sequence recorded below: first-run experience, task-based workflows, one guide per public skill, safe rename/upgrade, then documentation/release safeguards. Review and test each on the same dedicated branch; deliver them together in the one final release.
- D54 (user-approved, from active strategy): Keep these Phase 2 non-goals: never start consequential end-to-end work without the user explicitly choosing it; do not require a particular harness, model, provider, language, audience or project architecture; keep project-created artifacts under user control with project-owned extension points (`docs/strategy.md`, Boundaries).

## Constraints
- Keep the user's control over consequential actions, portability, project extensions and project-owned artifacts (active strategy, `docs/strategy.md:20–27`). No invented CLI subcommands: distinguish a skill request in the agent from an actual terminal command.
- Preserve one canonical installation procedure. Update tests and release rules as content moves, rather than removing the protection that kept it accurate. Do not load end-user pages as routine agent instructions.
- Keep brand personality in the introduction; all artwork and visual identity work is deferred (D44–D46). Keep permissions, troubleshooting, costs and destructive actions literal. Pinkshift is a reference only; leave its working tree untouched.
- Confirming this plan does not authorize implementation, remote rename, publication, deletion or personal-settings changes. Those actions retain their own explicit gates; human-only QA is never self-approved.

## Deferred
- Visual branding, artwork and palette/typography guidance — a separate later pass handled by the user (D44–D46).
- Implementation-time mechanisms for ownership proof, a guarded no-overlap switch (R07 replaces “safe temporary dual installation”), distinct fresh trust and rollback — delegated within A1; investigate and fixture-prove before cutover, returning consequential choices to the user. Exact package/repository availability and publishing access must be rechecked at the release gate; current lookups do not reserve names.
- Final release version, old npm-package deprecation and the maintainer machine's local transition — each has its own later release/approval gate (D36, D41, D43, D48); none is authorized by confirming this plan.

## Assumptions
- A1 (user-delegated): Design the technical mechanisms for proving suite ownership, preventing overlap in both directions (R07 replaces “avoiding ambiguous duplicate selection during temporary overlap”), preserving old trust records while requiring fresh Starcrew approval, and rollback. Stay within the confirmed boundaries, prove each in disposable fixtures, and stop for the user on a consequential trade-off, ambiguity or expansion. Delegation does not authorize external operations, changes to personal installations or manufacture of human approval.

## Phase tracking

| Phase | Goal | Status |
|-------|------|--------|
| P1 | First-run experience | Done |
| P2 | Guides by task | Done |
| P3 | One guide per public skill | Done |
| P4 | Rename the public suite safely | Done |
| P5 | Documentation maintenance and release checks | Done |

**Release review — 2027-01-02.** The user accepted the consolidated review and its evidence limits (“all approved, go ahead”). Manual rows record acceptance of that evidence, not additional test runs. The accepted scope under R08 is fresh installs and guarded preview/refusal, not live upgrades. The chosen release target is `1.0.0`, above all 105 retained release tags at review.

**Cutover preparation — 2027-01-02.** The separately approved rename to `sassywares/starcrew` preserved repository ID 1423775137, all 36 branches and 106 tags (including one snapshot). The repository and PR redirects worked; no live installation was migrated. After rename, the GitHub environment required a human reviewer, allowed only the `v1.0.0` tag and disabled admin bypass. Restore self-review prevention after this release attempt, even on failure.

Verified write access to `@sassywares/starcrew`, public placeholder `0.0.0-stage` and npm trusted publishing for `sassywares/starcrew`, `publish.yml`, environment `starcrew-publish`. The binding allows direct publishing and npm’s mandatory staging permission. The metadata-only bootstrap remains staged, not for approval. Recheck the binding and its two-day first-use limit before release. Plan completion records implementation and review only: merge, release and post-publication verification remain separate. No release tag or `1.0.0` publication is implied.

## Phases

### P1 — First-run experience

**Goal:** Replace the reference-manual opening with a short path from the needs of a developer already using a coding agent to one useful result.

**Why this slice:** Proves the new voice and navigation before scaling them to every skill.

**Review:** surface

**Work (vertical):**
- Approved README opening (D10): **Starcrew**. **You're the star. We're the crew.** “A suite of agent skills that takes software from an idea to a verified release. You make the decisions. Starcrew handles the execution.”
- Primary reader (D14): Already uses an AI coding agent but is new to Starcrew; first-run copy does not teach agent selection or initial harness setup.
- D11 (user-approved): Make the first copyable task an Overview request: “Explain how this project runs and show me where you found each command.” This gives the newcomer a useful, source-backed, read-only first result without asking them to plan or change code.
- D12–D13–D16–D17 (user-approved): First-run order is product introduction → global install (Skills CLI first, package-aware npm alternative), each with complete route-specific steps → a brief harness-specific reload note → copyable Overview request. Make clear that the request goes to the coding agent after either route; no universal refresh command.
- D14 (user-approved): Address developers already using an AI coding agent who are new to Starcrew. Explain the suite and their next step without detouring into choosing or configuring a harness.
- Example first task (D11): “Explain how this project runs and show me where you found each command.” Link to the Overview skill's human-facing guide. Label this as a request to the user's coding agent, not a terminal CLI command.
- Move the schema and policy detail to a reference, contributor/release procedures to contributor docs, and worked examples to guides. Inventory old links and anchor redirects first. Prepare a pilot skill guide and workflow alongside the README so the single final release has no dangling links.

**Done when:** A developer already using an AI coding agent can identify Starcrew, choose one global install route, paste one natural-language request, and understand the source-backed, read-only result without navigating internal instructions. Explain what to expect without presenting a mock transcript. The README contains no workflow charts or step-by-step delivery manuals.

**Done when (R01, additional):** Both installation routes end with a concise, verified result, harness-specific reload guidance and the first request to ask the coding agent. The offline rehearsal summarizes its own checks and limitations, keeping diagnostics available separately. Preserve explicit CLI help and machine-readable output.

#### QA — P1 (Manual)

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P1-Q1 | Starting with only the rendered README, install in a clean fixture and try the example. Verify source-backed answers and no project changes. | Manual | Done | Accepted revised install and sourced Overview evidence. Local-source install and agent simulation, not a personal post-reload request. |

### P2 — Guides by task

**Goal:** Help readers choose a workflow from a real situation.

**Why this slice:** Tests whether navigation explains the choice, not just the mechanics.

**Review:** surface

**Work (vertical):**
- D18–D20 (user-approved): Contrast Goal and Plan against the same team-accounts scope across sign-in, billing, permissions, notifications and reporting. A Goal's first slice is a complete invite-and-join flow with appropriate access; it may cross domains, and other areas remain out of scope unless required. Goal ships complete independent outcomes as separate slices; a Plan coordinates the full scope as one delivery, even if it has internal work phases. The five domains are not automatically five releases. Link directly to the worked example, not an index of modes.
- Proposed `docs/workflows/` page blueprint: situation → which approach and why → example request → decisions and approvals → diagram with a text equivalent → artifacts and how to resume → failure/recovery → next step. Show a representative slice all the way through work, delivery, check and carry-forward. Explain final validation before the last merge. Five folders alone do not imply five PRs.
- Link the five approved reader problems (D38) to accurate guides: plan and deliver a feature, coordinate a larger initiative, investigate a bug, review existing changes and pick up interrupted work. Link skills rather than repeating their details; multi-repository coordination may be included only where supported and relevant.

**Done when:** The five-domain example and each retained workflow are reachable from a clear problem statement; diagrams and failure paths live only in the guides.

#### QA — P2 (Manual)

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P2-Q1 | Compare the team-accounts example with a single coordinated change. Follow both links and confirm that boundaries, approvals and outcomes differ clearly. | Manual | Done | Accepted the team-accounts comparison and approval boundaries in the consolidated review. |

### P3 — One guide per public skill

**Goal:** Give each skill a useful human-facing page with a predictable shape.

**Why this slice:** Readers can enter through a task or look up a specific tool directly.

**Review:** surface

**Work (vertical):**
- Approved guide blueprint (D39): **When to use it** (including when to choose something else), **What you get**, **Try it** (a copyable prompt where direct use is supported), **What happens** (inputs, decisions and output), **What changes and when it asks**, **If it goes wrong**, **Related workflows and skills**. Omit empty sections, never omit the effect boundary.
- Pilot Goal and Overview as contrasting examples. Example Goal output: a goal record with independently deliverable slices, not five implementations. Explain why this helps a team avoid losing dependencies without copying the internal state machine.
- Cover the entire public roster at execution time, including orchestrator-oriented skills: explain indirect use rather than inventing direct invocations. Build a browsable, task-grouped index. Cross-link the appropriate guides both ways.

**Done when:** Every public roster entry has exactly one discoverable human page, each example is valid, and users can tell whether it reads, writes, commits, pushes or waits.

**Additional guide criteria:** R02 — Overview describes a short, source-backed inventory of the reader’s project without assuming specific files, commands or tools. R03 — “What you get” leads with the user’s result and why it matters. Work explains what each applicable review protects against and when the number of agents varies. Check other guides for the same issue; leave Commit as reviewed. Keep process and approvals in their own sections.

#### QA — P3 (Manual)

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P3-Q1 | Pick one read-only, one writing and one coordinating skill. Use only their pages to predict inputs, outputs and approvals; compare with actual disposable runs. | Manual | Done | Accepted Overview, controlled local Commit and Work gate evidence. No full disposable Work phase was run. |

### P4 — Rename the public suite safely

**Execution recovery:** The routing-block safety correction passed 239 disposable checks after independent review and one fix pass; no real project block was changed. A separate file-scoped checkpoint could not be isolated from the incomplete P4 rename. The user explicitly chose to include the fix in the eventual P4 checkpoint and review it with the full migration at the final gate; an isolated baseline patch also passed 239 checks but was not applied. Fresh Starcrew trust passed isolated regressions; the broader P4 safeguards still require completion and full review. No release has occurred.

**Goal:** Move repository, package and skill names without breaking discoverability or losing user work.

**Why this slice:** Verifies the whole transition with the user guides before any public cutover.

**Review:** logic

**Work (vertical):**
- Inventory install/update/remove instructions, Git remotes, package metadata, publisher and trusted publishing, CLI discovery, skill folders and frontmatter, cross-skill references, roster, native roles, routing blocks, diagnostics, fixtures, existing projects and saved plans. Check name ownership and availability first.
- Resolve existing-user transition and rollback before changing identifiers. Rehearse clean and previous-version installations in disposable homes, mixed custom skills and locks, stale links, collision refusal, worktrees and installed CLI discovery. Keep the CLI name and existing home/project state locations stable (D23–D34). Preserve old plans and goals, including readable historical names (D35). Existing trust records are preserved but cannot authorize Starcrew without a fresh direct-human review (D25); prove that separation even though the store remains in place. Preview project updates and suite-owned global replacement, and do not rewrite custom work.
- Keep proposed future examples out of public instructions until the actual cutover. Obtain explicit authorization for external repository and registry operations.

**Done when (R08):** Verify names, publishing access, both fresh installation routes and the first task. For existing users verify a read-only preview and a refusal explaining missing protection without changing their working suite. Require isolated interruption and rollback evidence and human review. Under D31 and D41 assess only the supported release scope: a fresh-install release need not enable live upgrades. Pi and other unverified environments remain preview-only. No host/layout is verified for live upgrades yet; require all R07 safeguards and host-specific switch and recovery proof before supporting one.

**Additional criterion (R04):** Keep the README introduction for existing users to the name change and one agent request in place of a fresh install. The upgrade safeguards stay in force.

**Additional criterion (R05):** Keep the interactive CLI flow. Make the verified receipt clear about saved permissions, scope and other outcomes, distinct from running an action.

**Additional criterion (R06):** Keep permission review portable. Prefer an available trusted in-window prompt, with command handling and verification behind the scenes. No harness-specific dependencies. Without direct human input, pause the affected operation and explain in chat; retain optional interactive CLI review. D32 still applies.

**Additional criterion (R07; supersedes D33’s “installing Starcrew alongside the old suite temporarily”):** Prepare and verify Starcrew and recovery copies outside discovery. Prove a guarded switch and reverse with independent discovery at every interruption boundary: one intact suite or a clearly unavailable suite, never mixed or partial. Preserve originals, approvals, project extensions and trust boundaries. Stop before changing a live installation if that guarantee cannot be met.

#### QA — P4 (Manual)

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P4-Q1 | Check both fresh installs. With Sassy installed, check read-only preview and refusal on missing protection. Check the legacy updater against the changed upstream. Verify the installation, CLI and projects stay intact throughout. Rehearse isolated switch, interruption and rollback with local artifacts. Confirm existing plans and custom extensions remain usable, with no duplicate skill resolution. | Manual | Done | Accepted both offline fresh installs, unchanged preview/refusal, local upstream update and isolated interruption/rollback evidence. Not a live upgrade or remote redirect test. |
| P4-Q2 | In a disposable, isolated installation, confirm the user personally reviews a new permission and that old approvals alone cannot authorize the renamed suite. Confirm old trust records remain unchanged. | Manual | Done | User confirmed both reviews finished successfully; final comparison file unavailable for independent verification. No authorization inferred. |

### P5 — Documentation maintenance and release checks

**Goal:** Make documentation upkeep part of changing a skill.

**Why this slice:** Protects the new structure from drifting back into a monolithic README.

**Review:** logic

**Work (vertical):**
- Proposed ownership: a changed user-visible skill updates its guide in the same commit; changed handoffs update affected workflows; only changes to the first-run path, navigation or other README promises require README edits. Record this in `AGENTS.md`, skill authoring and docs-review guidance, and contributor checks.
- Check current roster ↔ guide mapping, missing/duplicate entries, broken links and anchors, examples and diagram sources. For a changed skill, require a guide update or a visible, justified no-user-impact explanation. Human review verifies meaning; neither automation nor timestamps establish semantic correctness.
- Prove negative fixtures: remove a page, change a visible gate without updating its guide, break a deep link, leave a stale skill name. Check documentation distribution and release triggers, rendered package links, fresh installation and recovery.

**Done when:** Deliberately broken fixtures fail with an actionable path; accurate docs and justified internal-only edits pass. No consumer installation depends on maintainer-only files.

**Additional criterion (R09):** Reuse `.github/workflows/publish.yml` for the supervised first release. Verify its existing guards, the GitHub review environment and a separate, exact npm publisher binding for the new package. A missing package is a bootstrap decision, not permission to stage, publish manually or bypass the release hold.

#### QA — P5 (Manual)

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P5-Q1 | Change a sample skill without its guide, then add the guide change; also try a documented internal-only exception. Verify structural checks require an update or explanation, and separately review whether the guide or exception is semantically accurate. | Manual | Done | Accepted missing-guide, updated-guide and internal-only examples with human semantic review still required for future changes. |

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
| R01 | 2026-12-31 | amend | P1 | Make installation and rehearsal results useful; implement after the combined review. | applied |
| R02 | 2027-01-01 | amend | P3 | Describe Overview as an inventory tailored to the actual project. | applied |
| R03 | 2027-01-01 | amend | P3 | Lead with user outcomes and explain the value of Work’s applicable reviews. | applied |
| R04 | 2027-01-01 | amend | P4 | Simplify the existing-user introduction to the rename and agent request. | applied |
| R05 | 2027-01-01 | amend | P4 | Clarify the verified permission receipt without changing CLI interaction. | applied |
| R06 | 2027-01-01 | amend | P4 | Use available trusted in-window tools without harness-specific dependencies. | applied |
| R07 | 2027-01-01 | amend | P4 | Prepare outside discovery and switch without overlap in either direction. | applied |
| R08 | 2027-01-02 | amend | P4 | Gate live upgrades separately from fresh installs and safe previews. | applied |
| R09 | 2027-01-02 | amend | P5 | Reuse the tag workflow with verified GitHub and npm controls. | applied |
