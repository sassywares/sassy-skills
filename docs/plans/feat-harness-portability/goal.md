---
type: feat
status: active
created: 2026-12-22
updated: 2026-12-28
---

# Portable skills and bundled agents

## Intent

Give consumers one Sassy Skills distribution that contains both the workflows and the five roles they use. Keep the workflows and role definitions independent of harnesses; isolate installation, dispatch and user-interface differences behind a shared capability boundary. Move the dependency first, then prove portability suite-wide so the old agent distribution can be retired without stranding users.

## Done when

- G1: The existing full-suite install brings all five canonical role definitions into both project and user scope. Setup completes any missing native wiring from the installed bundle, without a second download or separate agents repo.
- G2: Shared workflows and role definitions do not depend on a named harness, tool, or model provider. The supported harnesses use the same role, task, and result contracts, and unsupported capabilities are reported accurately.
- G3: A clean install and an existing installation demonstrate the cutover before the old distribution is retired. The old entry point points users to the new location.
- G4: After cutover, an independent reviewer or validator subagent traces the migrated workflow end to end and confirms no live instructions point to removed files, tools, install steps, or workflow paths. Findings are resolved before close-out.

## Decisions

- D1: Move `scout`, `worker`, `reviewer`, `simplifier`, and `validator` into Sassy Skills rather than keeping a separate agent install. (User-directed: the roles and workflows belong together.)
- D2: Keep the existing Agent Skills install command. It delivers the bundle; `sassy-setup` handles missing native wiring, rather than requiring native registration before the terminal installation exits. (User-directed: “the first,” choosing the existing installer plus setup over a new install entry point.)
- D3: Audit and fix harness dependencies in the skills themselves, not just the agent roster. (User-directed: the workflows and the roles should both be harness-agnostic.)
- D4: Let the current harness's documentation define subagent dispatch and documented alternatives. The suite supplies role instructions, brief, and expected result; it neither invents a generic runner nor prescribes its own fallback matrix. (User-directed: use the harness's own docs instead of having the suite own alternatives.)
- D5: Make the cross-repo reference audit its own final slice, performed by a reviewer or validator subagent after cutover. Do not close the goal until its findings are resolved. (User-directed: add a fourth step to review all the threading.)
- D6: Offer model customization once the five agents are ready (R04). If the user declines or skips it, leave native defaults and existing choices alone. If they opt in, inspect the models their harness offers, recommend options by role, and let the assistant apply the user's selections through the harness's documented native configuration. A request for advice alone never changes settings. If the harness cannot make a requested change, explain why rather than substituting another model. The user and harness own the settings and dispatch from then on. Sassy Skills does not store personal choices, override routing or police later edits.

## Constraints

- Preserve project and user install scopes and a user's control of existing native definitions. The active strategy requires that the suite not depend on a particular harness, model, or provider.

## Landscape

| Domain | What changes | Where | Blast radius |
|---|---|---|---|
| Distribution and wiring | Package portable definitions with the skills; replace separate clone/copy/link instructions with setup from the bundle | `README.md`, `skills/sassy-setup/references/init.md`, `skills/sassy-setup/assets/`, `package.json` | Direct installs, vendored consumers and the npm mirror |
| Dispatch and grounding | Map capabilities to the same role contracts; resolve the conflicting grounding path conventions | `skills/sassy-setup/references/harness.md`, `skills/sassy-scout/SKILL.md`, `sassy-agents` roster and `GROUNDING.md` | Every skill that scouts or delegates |
| Workflow audit | Localize commands, question tools, project-skill discovery, and scope checks | `skills/sassy-handoff/references/write.md`, `skills/sassy-plan/references/interview.md`, `skills/sassy-skill/`, `skills/sassy-setup/scripts/lib/common.sh`, `skills/sassy-setup/scripts/lockcheck.mjs` | Entry, setup, handoffs and project extensions |
| Legacy distribution | Provide a migration pointer after the replacement is usable | `sassy-agents` README/repository | Old checkout users, pinned versions and existing links |

## Risks

- A bundled prompt on disk is not evidence of native dispatch. A disposable run with the Skills CLI installed an asset byte-for-byte but did not register a native agent.
- Scope and permission semantics differ: Pi's subagent extension defaults to user scope unless the caller requests project scope, and the old agents checkout has only Pi and Claude definitions despite the Hermes setup instructions.
- Documentation may expose an alternative with different guarantees. Do not call a step isolated or independent unless the mechanism actually is; report a missing required capability rather than adding an undocumented substitution.

## Coexistence

Keep the existing distribution available during migration. Do not retire it while a consumer still needs it to start a clean run of the new release. Use the final cutover check to decide when the migration pointer can become authoritative.

## Slice tracking

| ID | Slice | Ships | Depends | Plan | Status |
|----|-------|-------|---------|------|--------|
| S1 | Bundle and wire roles | The existing install plus setup can use the complete role roster without `sassy-agents`. | — | [Plan](01-bundle-roles/plan.md) · [PR](https://github.com/sassywares/sassy-skills/pull/15) | Done |
| S2 | Finish the workflow portability audit | Shared workflows use capability-based instructions, with representative proof across harnesses. | S1 | [Plan](02-workflow-portability/plan.md) · [PR](https://github.com/sassywares/sassy-skills/pull/17) | Done |
| S3 | Retire the separate distribution | Users can customize bundled agents through their harness, and the old repository points to the verified replacement. | S5 | [Plan](03-retire-agent-distribution/plan.md) · [Delivery](https://github.com/sassywares/sassy-skills/pull/27) · [Follow-up](https://github.com/sassywares/sassy-skills/pull/28) | Done |
| S4 | Independently audit the cutover | Every live pointer in the migrated workflow is verified against what actually ships. | S3 | [Plan](04-cutover-audit/plan.md) · [PR](https://github.com/sassywares/sassy-skills/pull/34) | Done |
| S5 | Guide role model setup | Users can choose role models without editing native files or imposing their choices on teammates. | S2 | [Plan](05-guided-model-setup/plan.md) · [Delivery](https://github.com/sassywares/sassy-skills/pull/19) · [Recovery](https://github.com/sassywares/sassy-skills/pull/24) | Done |
| S6 | Guarded role-model changes | Withdrawn: model selection and dispatch belong to the harness. | S5 | [Plan](06-guarded-role-models/plan.md) | Withdrawn — R03 |

## Slices

### S1 — Bundle and wire roles

**Ships:** A full-suite install includes the five roles, and setup can wire and use the bundle without cloning or installing the old repo.

**Scope:** Canonical role content, shared grounding, existing installation path, setup and runtime dispatch boundary, and setup documentation.

**Done when:** A fresh project or user installation contains the bundle; setup reports existing, newly wired, conflicting, or unavailable capabilities accurately. An already configured install is safe to rerun and unrelated files remain untouched.

### S2 — Finish the workflow portability audit

**Ships:** Skills and roles say what capabilities they need instead of assuming a provider, harness-specific command, or native tool.

**Scope:** Audit the whole suite, centralize necessary harness handling, and test representative planning, grounding, handoff, and delegated QA behavior.

**Done when:** Two different harnesses with documented delegation mechanisms use the same role and workflow contracts. A harness with missing capabilities gets a truthful result rather than an invented fallback. Project and user scope checks and installing over an existing agent setup are exercised in fixtures.

### S3 — Retire the separate distribution

**Ships:** Setup offers optional model customization for the bundled agents. Existing users have a migration notice at the old repository and the new release's upgrade instructions.

**Scope:** The skills install delivers all five roles. Setup wires approved missing agents and, once ready, asks: “Your agents are ready. Would you like to customize their models?” Replace the blanket refusal of user-requested edits with D6's native flow. Update the guidance and tests without adding a separate integration. Verify the old checkout and package are no longer prerequisites, document migration and preserve old tags and history.

**Done when:** Setup leaves model settings untouched on decline. On opt-in the assistant can recommend available models and apply the user's choices to the intended native settings without changing unrelated fields. The released replacement is verified on a clean install and upgrade, and the legacy notice points to it. Any remote archival happens only after confirming the cutover; no deletion.

### S4 — Independently audit the cutover

**Ships:** A reviewer or validator subagent traces the new workflow from installation through setup, role dispatch, and downstream skill handoffs, and reports every stale or misleading pointer with its file and line.

**Scope:** Audit Markdown, instructions, routing blocks, templates, examples, scripts, tests, and public install/update material in the final tree. Check that references name paths, commands, and capabilities that actually exist in the shipped bundle or documented harness. A clearly historical record or the old repo's migration notice is not an active instruction.

**Done when:** The independent audit is recorded and all findings that misdirect consumers are cleared. No active material still instructs users or agents to use removed wiring. Close the goal only after this evidence is in place.

### S5 — Guide role model setup

**Ships:** An opt-in way to inspect, choose, change, or clear role models in natural language: Recommended, Use my current model for everything, or Customize.

**Scope:** Use only model choices and private settings the harness can verify. Optional team guidance describes what roles need (for example, a fast scout), not what model or provider anyone must use. Keep concrete assignments personal and preserve native defaults and existing pins unless the user explicitly approves exact changes. If private project settings are unavailable, say so and offer a supported scope or leave defaults in place.

**Done when:** Pi and Claude Code demonstrate approved assignments at dispatch, no change on decline, inspection and clearing of a choice, and preservation of existing pins on migration. Different users of the same project can keep separate effective choices without changing shared settings; where a private project scope is unavailable, the workflow reports that rather than emulating it. Retirement still requires clean-install proof of the released replacement.

### S6 — Guarded role-model changes

**Withdrawn — R03.** The original proposal below is historical, not a delivery requirement. The harness owns model selection and dispatch. S5's recommendations stand; its carry-forward requirement for a separate guarded-write slice no longer gates S3. S3 still requires fresh-install and upgrade verification of the released replacement, and S4 still requires an independent audit.

**Ships:** Users can act on S5's read-only guidance without editing native files. They can pin or change a role's model, clear their choice to restore native behavior, or have the role follow the current session as its model changes.

**Scope:** Show the effective choice and its source. Preview the exact roles, private scope and changes for explicit approval. Recheck that the approved choices are still valid before writing. Keep personal choices out of Git. If the harness cannot verify the scope, role, model or approval, leave settings unchanged and explain why. Never substitute another model or provider.

**Done when:** Pi and Claude Code each demonstrate the model actually used by a dispatched role after a pin, change and clear, and show that follow-session tracks two different parent models without a new pin. Declining or upgrading preserves existing choices and native pins. Two people sharing a project can use different choices without changing shared settings. Where private project scope is unavailable, report that limit rather than imitating it. A saved preference alone is not dispatch proof.

## Carry-forward

Append-only. One entry per checked slice, added by `mode:check`.

### S1 — 2026-12-23
- **Changed vs plan:** Nothing material — S1 is done as planned against its full phase set, with no conformance gaps. Packaging delivers the canonical role files, but packaging is not native registration; native wiring remains setup's missing-only job.
- **New decisions / constraints:** Setup previews additions and writes only approved, genuinely missing definitions; existing or same-name conflicting definitions are left untouched and reported, never overwritten, shadowed, or auto-refreshed. A bundled copy is stale only when its provenance can be verified, not merely because its content differs. Independent context and enforced access are reported as separate properties. Accepted evidence limits: isolated Pi project/user wiring and the fresh scout→reviewer dispatch predate the final wording; final wiring was checked offline only, and no verifiably stale older bundle was exercised live. The user accepted these as evidence limits, not as extra test execution.
- **Impact on later slices:** S2 still owns two-harness representative proof with these evidence limits in mind; S3 retirement and S4 independent cutover audit are unchanged.
- **Gaps:** none — validator returned Conforms; no deferred or accepted conformance gaps.

### S2 — 2026-12-25
- **Changed vs plan:** Nothing material in shipped scope — S2 is done as planned against its full phase set with no conformance gaps. An independent native validator graded Conforms on range `2dcbfcdf22c1753f5432c461150f8598c715f9be..1337da882a0f2d5b0fee2c71337674c671891d9a`, checking the plan and R01 plus P1–P4; the validator did not rerun fixtures.
- **New decisions / constraints:** R01 stays scoped to authenticated live proof at `68b311e` (Pi and Claude Code) plus the integrated path comparison and offline replay at `e3a29dc`; no integrated live proof is claimed, nor a full scope matrix or stale provenance. Ordinary QA remains instruction-only, not enforced access. The known upstream goal-root `plan-format` failure remains because `docs/plans/feat-harness-portability/` has no top-level `plan.md`; it reproduces on untouched `origin/main`. Later released replacement verification and the cutover audit are still required before retiring the old distribution and closing the goal.
- **Impact on later slices:** S3 retirement waits for released replacement verification from a clean install; S4 cutover audit still verifies every live pointer against the final shipped tree.
- **Gaps:** none — validator returned Conforms; no deferred or accepted conformance gaps.

### S5 — 2026-12-26
- **Changed vs plan:** [Delivery #19](https://github.com/sassywares/sassy-skills/pull/19) shipped opt-in inspection and recommendations, not model changes. The independent validator checked `8a20ba988085ce87a0c180f1b1174d9b3881d766..4814107ed212c8bfde0370278b6b48921b2eced6` against the amended slice plan and verified continuity separately at [recovery #24](https://github.com/sassywares/sassy-skills/pull/24) head `23f8ebf`. The recovery did not change runtime behavior.
- **New decisions / constraints:** R01 withdrew P2/P3, not their future safeguards. R03 accepted the [read-only evidence](closeout-evidence.md#recovery-preflight), including 145 offline assertions and limited native observations. The incomplete check/decline, recommendation and pin, discovery/refusal, and byte comparisons remain partial or unrun, not passes. Instructions do not enforce access controls.
- **Impact on later slices:** The original write requirements remain open. Formalize the separate guarded-write slice before starting retirement. Require private choices, approved pin/clear and dynamic follow-session behavior at dispatch, preservation on decline and upgrade, and separate users sharing a project. Released fresh-install and upgrade verification and an accepted independent cutover audit are still required before retiring the old distribution.
- **Gaps:** None against the amended S5 plan — independent validation returned **Conforms**. It did not rerun the live scenarios or perform S4.

### S3 — 2026-12-27
- **Changed vs plan:** Delivered in two stages as planned. [Delivery #27](https://github.com/sassywares/sassy-skills/pull/27) shipped optional native model customization and the reversible upgrade guide. The validator checked `54c26cc3dfe0dd0aead37a293126166f0e77dc06..c7c037d0ce16ccefd6e16a9841285c0560e6cf9f` and verified that behavior was unchanged through release `v0.19.10` (`0903018`) and [follow-up #28](https://github.com/sassywares/sassy-skills/pull/28) at `65e8738`. The [release and retirement evidence](03-retire-agent-distribution/evidence.md) records fresh and upgrade runs in offline Pi, the legacy README redirect and deprecation of all eight npm versions without removing tarballs, tags or history.
- **New decisions / constraints:** R03 and R04 supersede S5's separate write-slice requirement. Setup may apply explicitly approved native choices; the harness owns model selection and dispatch. S6 remains withdrawn.
- **Impact on later slices:** Start S4 only after #28 merges. Keep `sassywares/sassy-agents` writable until the independent cutover audit passes; only then may it be archived.
- **Gaps:** Independent validation returned **Partial**. The user accepted the P3 evidence limits because the offline results and separately confirmed manual QA meet the agreed scope. Both fixtures discovered all five roles and dispatched a reviewer, but scripted wiring and model edits do not independently prove the ordinary install-to-setup path or a guarded native edit by setup itself. Isolation excluded named legacy sources, not every possible fallback. This entry resolves the missing carry-forward; no gaps deferred.

### S4 — 2026-12-28
- **Changed vs plan:** The corrections shipped in stages before the final ledger [PR #34](https://github.com/sassywares/sassy-skills/pull/34). Independent validation of `8fb6ba65..1c1111fe` and the [published evidence](04-cutover-audit/evidence.md) found all ten findings and the migration pointer resolved. The user confirmed P1 and P2 and authorized archival, then separately accepted the post-archive checks.
- **New decisions / constraints:** Keep the [upgrade link](https://github.com/sassywares/sassy-skills#one-time-upgrade-from-legacy-agents) version-independent. Preserve the heading and Hermes exception. The archive retains its history and seven tags; all eight deprecated npm versions remain available.
- **Impact on later slices:** None. S4 is the last in-scope slice. S6 remains withdrawn under R03.
- **Gaps:** None deferred or newly accepted. The independent reference and package audit, including Pi v0.4.10 after archival, does not replace or expand S3's accepted runtime evidence.

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
| [R01](revisions/R01-guided-model-setup.md) | 2026-12-25 | scope | Slice order and D6 | Add guided model setup and optional shared role guidance before retirement | applied |
| [R02](revisions/R02-guarded-model-changes.md) | 2026-12-26 | scope | Slice order and S6 | Require guarded role-model changes after S5 and before S3 retirement | applied |
| [R03](revisions/R03-withdraw-model-management.md) | 2026-12-27 | scope | S6 and slice order | Withdraw S6 and restore S3 after S5 | applied |
| [R04](revisions/R04-native-model-edits.md) | 2026-12-27 | amend | D6 and S3 | Allow user-approved native model edits | applied |
