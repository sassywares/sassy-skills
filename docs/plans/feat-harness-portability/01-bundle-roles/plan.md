---
type: feat
status: active
created: 2026-12-22
updated: 2026-12-23
goal: ../goal.md
slice: S1
---

# Bundle and wire the five roles

## Intent

Ship the five canonical roles with the existing full-suite install. Have setup wire only missing native definitions from the installed bundle, and make the bundled roles usable without the legacy agents checkout. Share one grounding contract between the roles and the skills.

## Decisions

- Goal D1: Bundle `scout`, `worker`, `reviewer`, `simplifier`, and `validator` with Sassy Skills rather than keeping a separate agents install (user-directed in the parent goal).
- Goal D2: Keep the existing Skills CLI installation, with setup handling missing native wiring rather than replacing the installer or requiring registration before it exits (user-directed in the parent goal).
- Goal D3: Keep both the role prompts and shared workflows portable; the suite-wide workflow audit follows in S2 (user-directed in the parent goal).
- Goal D4: The suite supplies the role instructions, task brief, and expected result; the current harness's documentation determines dispatch and any alternatives. No generic runner or suite-owned fallback matrix (user-directed in the parent goal).
- Goal D5: Independent reviewer or validator audit after cutover and resolve findings before closing the goal (user-directed in the parent goal; S4).
- Packaging must keep the roles inside a shipped skill rather than a new bare directory under `skills/`: `package.json:25-29` ships the skills tree, `.github/workflows/publish.yml:45-70` requires a skill and roster entry for each top-level skill directory, and consumer sync mirrors roster entries only (from code). The Skills CLI 1.9.0 fixture copied a role asset without registering a native agent.
- Preserve upstream attribution when moving the prompt bodies (from legacy `sassy-agents/NOTICE` and `AGENTS.md`).
- S1 D1: Use docs-driven native wiring. Setup consults the running harness's documentation, previews the native definitions it proposes to add, and creates only missing definitions after approval. No shipped per-harness templates: they would duplicate harness formats and defaults. Existing definitions are never overwritten (user-approved).
- S1 D2: Check the effective role before adding a native definition, not just the intended destination. If adding the same name would shadow a discovered existing definition, leave it active, report the conflict, and continue with genuinely missing roles. Choosing a scope alone does not authorize changing which existing agent runs (user-approved; see [Claude Code scope precedence](https://code.claude.com/docs/en/sub-agents) and [Pi's subagent example](https://raw.githubusercontent.com/earendil-works/pi/main/packages/coding-agent/examples/extensions/subagent/README.md)).
- S1 D3: Do not always copy role prompts or repeat instructions unnecessarily (user-directed: “Would not always copy because that means overloading the tokens and unnecessary tokens.”). Prefer the running harness's documented way to load just the selected canonical role once in the child. If the harness already supplies the role, send only the task-specific brief and expected result; do not paste the role again.
- S1 D4: When a harness documents only an embedded system prompt and no direct role-loading mechanism, a single embedded copy in the native definition is acceptable as a last resort. Never also paste it into the dispatch brief (user-approved over leaving the role unwired in that case).
- S1 D5: Use the running harness's native restrictions where available and never widen existing permissions or trust. Ordinary review may proceed with instruction-only read-only behavior if disclosed. A workflow that explicitly requires enforced read-only access stops when the harness cannot provide it. Report independent context and enforced access as separate properties (user-approved).
- Adopt the skills' existing worktree-keyed `/tmp/sassywares/grounding/` location, not the legacy harness-specific path; preserve the scout's freshness contract. Pass the brief's path where the caller already has it rather than pasting its contents into each dispatch (from code: `skills/sassy-scout/SKILL.md:34-52`, `skills/sassy-cycle/SKILL.md:70`, and `skills/sassy-setup/references/harness.md:42-68`).

## Constraints

- Preserve project and user installation scopes and existing custom native definitions. Report existing, added, conflicting, and unavailable definitions or capabilities accurately. Re-running setup must not change unrelated files.
- No second download or dependency on the legacy checkout. Do not require a particular harness, model, or provider (`docs/strategy.md`, Boundaries).
- Do not claim isolation or independence when the documented mechanism does not provide it.
- Implement in the dedicated S1 worktree. The disposable base probe verified that worktree's starting commit without changing local `main` (user-approved).

## Deferred

- S2: Finish the suite-wide audit and prove representative workflows across two harnesses.
- S3: Verify the released replacement before retiring the separate distribution; preserve history and tags.
- S4: Trace live instructions independently after cutover, and resolve findings before closing the goal.

## Assumptions

None.

## Phase tracking

| Phase | Goal | Status |
|-------|------|--------|
| P1 | Deliver the five portable roles with the existing bundle | Done |
| P2 | Wire and dispatch missing roles without the legacy distribution | Done |

## Phases

### P1 — Deliver the portable roster

**Goal:** A project or user installation of the full suite carries one canonical definition for each of the five roles.

**Why this slice:** Prove the existing installation and package channels can deliver the same assets before changing native setup.

**Work (vertical):**
- Put the five canonical definitions under `skills/sassy-setup/assets/roles/`. Preserve role behavior, output contracts, and upstream attribution; keep harness tool names, permissions mappings, and model selection out of the canonical prompts.
- Use the suite's existing grounding directory, worktree identity, and freshness checks for the scout and all consumers. Report missing, unsafe, or stale evidence honestly; never consume the legacy per-harness brief by mistake.
- Add a durable assertion for the exact roster and shipped assets. Prove actual Skills CLI delivery in disposable project and user installs using the candidate source, and verify npm pack inclusion; do not count asset presence as native registration.

**Review:** logic

**Done when:** Both Skills CLI scopes and the npm archive carry the five canonical roles, and role instructions and the scout agree on which grounding brief is usable.

#### QA — P1

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P1-Q1 | In disposable project and user installations of the candidate, confirm all five role files match the bundled originals and none requires a second install command. Inspect the candidate npm archive for the same five files. | Manual | Done | User accepted the reported evidence; verification was run by agents, not the user. Actual limited evidence: isolated Skills CLI 1.9.0 project and user installs both matched the five bundled role files with no second install command, and the npm archive contained the same five files. |
| P1-Q2 | In disposable separate worktrees, verify the grounding paths differ, a matching brief is reusable, and a stale or unsafe brief is not accepted. | Manual | Done | User accepted the reported evidence; verification was run by agents, not the user. Actual limited evidence: the shipped scout snippet in a sandbox fixture gave distinct grounding keys per worktree, reused a matching brief, and refused stale and unsafe briefs. |

### P2 — Wire and use the bundled roles

**Goal:** Setup can use the installed role bundle without the legacy repository or package.

**Why this slice:** Prove a consumer can get from a fresh or existing bundle installation to real, correctly scoped delegation without losing custom agents.

**Work (vertical):**
- Replace setup's external install path and dispatch's legacy dependency with the documented harness capability check described in S1 D1–D5. Respect effective name resolution, scope, and trust; do not guess paths or edit harness settings. Preview additions and write only explicitly approved, genuinely missing definitions. Check mode inspects and reports, never wires. Report already present, newly wired, conflict, and unavailable distinctly; label a bundled copy stale only when its origin can be established. A decline or unresolved name/scope conflict leaves existing definitions unchanged; never overwrite, auto-refresh, or silently substitute another agent. Report partial writes accurately and make retry safe.
- Establish one shared dispatch boundary for role instructions, task/result brief, and grounding path when available. Use an alternative only when documented by the current harness and compatible with the calling workflow's required capabilities; do not present a same-context step as independent review or an instruction as a permission boundary. Prove a real dispatch, not merely file presence.
- Update affected setup, runtime, scaffold, README, glossary, and maintainer guidance together; keep installation steps in the README and run `sassy-skill` verification for touched skills. Do not expand into S2's whole-suite call-site audit or touch the legacy repo in S1.
- Exercise a fresh install and an existing install in isolated homes and throwaway Git repos; project and user scope, missing and occupied names, repeat, decline, check-only, stale copy/conflict, and unavailable capability. Record actual harness outcomes separately from offline contract checks. Never change real native definitions or consumers during verification.

**Review:** logic

**Done when:** The existing install plus setup wires genuinely missing roles in the requested scope and a real harness uses the bundled role; rerun and check-only leave existing files unchanged, and missing capabilities or conflicting definitions get truthful reports.

#### QA — P2

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P2-Q1 | In a documented harness and isolated fixture, run setup from clean project and user installs without any legacy agent checkout or registration. Verify the available roster and dispatch a scout plus a consuming role, observing the shared brief and no duplicated role payload. | Manual | Done | User accepted the reported evidence; verification was run by agents, not the user. Earlier isolated Pi 1.8.0 live runs covered both project and user wiring scopes and an actual separate scout → reviewer dispatch with a path-only grounding handoff. |
| P2-Q2 | With an existing custom role, a same-name role in another scope, and an older bundled copy, verify setup reports the occupied roles, leaves their file bytes and effective resolution unchanged, and creates only an approved missing definition. Confirm decline, check-only, and a repeat change no agent files. | Manual | Done | User accepted the reported evidence and its limits; verification was run by agents, not the user. Earlier Pi live runs covered custom/occupied roles, decline, repeat, and check-only. A verifiably older bundled copy and a final live no-clobber rerun were not exercised; those remain covered by the offline contract only. |
| P2-Q3 | On a fixture where a required capability cannot be established, verify setup reports what is unavailable and writes no speculative wiring. Confirm the workflow does not claim enforcement or independence it cannot provide. | Manual | Done | User accepted the reported evidence; verification was run by agents, not the user. Earlier Pi live runs stopped when enforced read-only access was unavailable; the final state is covered by the offline contract. |

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
