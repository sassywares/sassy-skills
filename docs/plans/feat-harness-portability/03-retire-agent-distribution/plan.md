---
type: feat
status: active
created: 2026-12-27
updated: 2026-12-27
goal: ../goal.md
slice: S3
---

# Retire the separate agent distribution

## Intent

Make the five bundled agents usable without the old distribution. Offer help choosing and applying models through the user's harness, then verify the released replacement on fresh installs and upgrades before directing existing users to it.

## Decisions

- D1: Keep the existing installer for both project and user scope. It delivers scout, worker, reviewer, simplifier and validator. Setup previews and wires only approved missing roles, not a second download. (User-directed, goal D1–D2 and S1 carry-forward.)
- D2: Once the agents are ready, ask “Your agents are ready. Would you like to customize their models?” Skip or decline leaves defaults and existing choices alone. On opt-in, inspect available models and recommend by role. Advice alone makes no changes. Apply requested selections through documented native configuration, preserving unrelated fields. Explain unsupported changes without substitution. Ownership ends there. (User-approved, goal D6 and R04.)
- D3: Keep role instructions and workflows portable. Use the harness's own documented capabilities for configuration and dispatch, not a Sassy model store, model routing, companion integration or ongoing enforcement. S6 is withdrawn, not a prerequisite. (User-directed, goal D3–D4, R03 and R04.)
- D4: Keep the old entry point available until a clean install and upgrade of the released replacement demonstrate that neither the old checkout nor package is needed. Then direct users to the replacement, preserving history and tags. No deletion. (Goal G3, Coexistence and S3.)
- D5: The independent end-to-end reference audit belongs to S4, after cutover and before goal close. (User-directed, goal G4 and D5.)
- D6: Document a one-time migration, not a permanent migrator. The old installer links roles to a checkout or installed package (`sassy-agents/scripts/install.sh:42–62`). Users preserve their custom definitions and model choices, set aside only confirmed legacy links, then run setup to wire the missing roles from the bundle. Verify that the new roles work independently before removing the old source. Setup never replaces occupied definitions itself. (User-approved over automatic link replacement.)
- D7: Before retirement, test the released replacement in disposable Pi environments with an offline provider. Verify a fresh install of all five agents and a legacy upgrade preserving custom definitions and model choices. Exercise both requested native model customization and decline. Demonstrate successful agent dispatch with neither the legacy checkout nor its package available. No live model API calls or authenticated Claude Code runs; report this as offline Pi evidence only. (User-approved verification scope.)
- D8: Only after D7 passes, replace the `sassy-agents` README with a migration notice pointing to Sassy Skills and deprecate `@sassywares/agents` on npm with the same pointer. Keep all published versions, tags and history. Archive the GitHub repository only after S4's independent audit passes, not during S3. (User-approved retirement sequence; no unpublishing or deletion.)
- D9: Publish the migration notice on GitHub as a README-only change without a new legacy release. Do not run the legacy release script, bump its version or push a tag. Once the notice is live, deprecate every existing npm version of `@sassywares/agents` with the migration pointer and verify the result. (User-approved over publishing a final legacy patch; `sassy-agents/AGENTS.md:155–169`.)
- D10: Deliver in two stages. First merge the replacement, tests and upgrade guide so the normal main-branch release can run. Then prove that release and retire the old distribution before completing S3. A failed or incomplete verification leaves the legacy distribution available and S3 incomplete. (User-approved; `.sassywares/config.yaml:70`, `sassy-goal` check's already-merged recovery.)

## Constraints

- Respect existing native definitions in both scopes. A conflicting or stale definition is not missing. Do not overwrite, auto-refresh or shadow it when wiring roles. A user-requested model edit is separate from role installation. (Goal Constraints and S1 carry-forward; `skills/sassy-setup/references/init.md:67`.)
- Verify actual outcomes. Installing files is not registration; independent context is not enforced access. S1's earlier dispatch, S2's limited live evidence and S5's read-only checks do not prove this release or upgrade. S5's unrun cases stay unrun, and R03/R04 supersede its separate write-slice requirement. (Goal S1, S2 and S5 carry-forward; `closeout-evidence.md:55–71`.)
- Keep the suite vendor-neutral and exercise runnable changes in disposable fixtures. Manual QA only; dogfood is disabled. No authenticated Claude Code tests or changes to personal settings. (Active strategy, project config and user direction.)

- Use dedicated worktrees. Stage 1 ends at the release boundary, not slice completion. Use phase gates for P1–P2; open the delivery PR without closing the unfinished slice. Resume P3–P4 from the released base on a dedicated follow-up branch. Do not run through the release boundary in a single unattended pass.
- Retain user control over consequential actions, project artifacts and extensions. No vendor lock-in, automatic migration, changes to dispatch infrastructure or new configuration system. Pi is a test environment, not a product requirement. (Active strategy, Boundaries.)

## Deferred

- F1: Independent cross-repository audit and resolution of findings — S4 (goal D5).
- F2: Archive `sassywares/sassy-agents` on GitHub only after that audit passes (D8). Keep it writable for any audit corrections until then.

## Assumptions

None.

## Phase tracking

| Phase | Goal | Status |
|-------|------|--------|
| P1 | Offer optional native model customization | Done |
| P2 | Deliver the upgrade guide and migration checks | Done |
| P3 | Verify the published replacement | Done |
| P4 | Redirect existing users and retire the npm distribution | Done |

## Phases

### P1 — Offer optional native model customization

**Goal:** Once the five roles are ready, help users select models through their harness and stop.

**Why this slice:** The current setup can recommend models but refuses even a requested native edit.

**Review:** logic

**Work (vertical):**
- Apply D1–D3 to `sassy-setup` and its init, role-model and harness guidance. Keep the readiness offer separate from wiring approval. No false readiness on partial setup, no settings changes on check, skip, cancellation or advice alone.
- Remove blanket refusal language in user guidance, routing and tests. Use documented native inspection and edits, not a new helper service. If availability or a requested edit cannot be established, explain the limitation. Report partial results accurately, never silently substitute or retry a different choice.
- Align README, concepts, maintainer guidance and affected tests in the same change. Exercise the revised workflow in disposable settings, verify the changed skill and run relevant setup checks and fixtures. Preserve the distinction between functional checks and manual QA.

**Done when:** A user can keep defaults or ask for recommendations and apply selected models without changing unrelated configuration or how dispatch works.

#### QA — P1

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P1-Q1 | In disposable setup, leave a role unresolved, then finish wiring. Confirm readiness is offered only once ready. Decline, then ask only for advice. Neither action changes existing model settings. | Manual | Done | User confirmed: “yes, both pass” |
| P1-Q2 | With offline model choices available, select one for a role and ask to apply it. Reopen native settings: only the intended choice changed. Ask for an unavailable option and confirm an explanation rather than a substitute. | Manual | Done | User confirmed: “yes, both pass” |

### P2 — Deliver the upgrade guide and migration checks

**Execution note (2026-12-27):** After two worker timeouts, the user approved resuming from the README draft with smaller assignments.

**Goal:** Give existing users a reversible path from legacy links to the bundled roles.

**Why this slice:** Removing an old source first can break every role linked to it.

**Review:** surface

**Work (vertical):**
- Add one-time instructions to the existing README installation section for both checkout and package links. Identify targets, preserve choices and custom definitions, set aside confirmed links, wire missing roles and verify independence. Explain how to restore saved links if switching fails without overwriting new work.
- Exercise the guide against disposable legacy fixtures and record the results. Cover existing custom definitions, model choices, missing-only wiring and the absence of an old dependency. No permanent migration tool.
- After P1 and P2 approvals and QA, deliver the replacement through a PR to main and its normal release hook. Keep the plan active and S3 incomplete. Wait for the published release before P3; never treat a candidate build as released.

**Done when:** The guide and its checks demonstrate a reversible migration without changing the legacy distribution. Publication is the entry gate for P3.

#### QA — P2

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P2-Q1 | In scratch installs with checkout and package links, follow the guide. Confirm custom definitions and model choices survive and setup offers only missing agents. | Manual | Done | User confirmed: “all approved” |
| P2-Q2 | Stop a trial migration before completion and follow the recovery steps. Confirm the original agents are usable again and unrelated files remain intact. | Manual | Done | User confirmed: “all approved” |

### P3 — Verify the published replacement

**Goal:** Prove fresh installation and upgrade against the actual release before any retirement action.

**Why this slice:** A local build, existing personal roles or an old checkout could hide a missing dependency.

**Review:** surface

**Work (vertical):**
- Identify the merged delivery PR, commit and published version. Install that release in disposable Pi environments with the offline provider. Exclude personal configuration and any fallback to the development checkout. Exercise setup itself, not just file copies.
- Test a clean install and the documented upgrade. Verify all five roles, decline and selected native changes. Demonstrate working dispatch with both legacy sources unavailable. Record the release identity, environment, observed results and limits in the slice evidence. No live provider calls.
- If publication, provenance or any outcome is missing or fails, stop before P4. Fix the cause and repeat affected checks on the actual corrected release.

**Done when:** Both released paths meet D7 with recorded evidence and confirmed manual QA.

#### QA — P3

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P3-Q1 | In a clean offline Pi fixture, install the published release. Confirm all five agents are available, declining leaves defaults intact and an agent completes a task without the old checkout or package. | Manual | Done | User confirmed: “Approved and confirmed” |
| P3-Q2 | Upgrade a disposable legacy install using the published guide. Confirm custom roles and choices survive, apply a selected available model, then confirm native settings and successful dispatch with both legacy sources unavailable. | Manual | Done | User confirmed: “Approved and confirmed” |

### P4 — Redirect existing users and retire the npm distribution

**Goal:** Give users of both old entry points the same verified migration destination.

**Why this slice:** GitHub readers and consumers pinned to npm versions reach different entry points.

**Review:** surface

**Work (vertical):**
- Require P3 approval and passing QA. Update only the legacy GitHub README with a link to the released migration instructions. Verify the public link and unchanged tags. No legacy sync, release or archive.
- After the notice is live, deprecate every published version of `@sassywares/agents` with the same pointer. Verify the registry state and retained versions. If access fails or results are partial, report exactly what changed, recheck before resuming and leave S3 incomplete.
- Record public evidence without credentials. After all QA, close the plan through `sassy-ship` and validate S3 using the already-merged delivery procedure in `sassy-goal` on the open follow-up PR. Preserve both PR links, the original range, release evidence and the S4 archive condition in carry-forward. S4 starts only after the follow-up merges.

**Done when:** The two notices are verified, existing versions and history are intact and the repository remains writable for S4.

#### QA — P4

| ID | Check | Mode | Status | Notes |
|----|-------|------|--------|-------|
| P4-Q1 | Open the old repository and follow its notice to the verified instructions. Confirm the repository is not archived and the README change introduced no new release or tag. | Manual | Done | User confirmed: “all approved” |
| P4-Q2 | Compare the npm version list before and after retirement. Confirm all versions remain available, each displays the migration pointer and none was added or removed. | Manual | Done | User confirmed: “all approved” |
