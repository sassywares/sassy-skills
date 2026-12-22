---
type: feat
status: active
created: 2026-12-22
updated: 2026-12-22
---

# Optional sketch boards

## Intent

Give people planning or building UI an optional way to see and correct a rough visual before it becomes app code. A board can show a few components, one page with its states, or a set of screens in one flow. Keep an approved board only when requested, and keep approved decisions usable in the plan without the board.

## Decisions

- D1: Add `sassy-sketch` as an optional standalone skill that `sassy-plan` can also call on request; it is available outside a planning run. Use an existing Figma/Paper design when it answers the question; sketch only the uncovered part. (user-approved, over planning-only sketching or duplicating existing designs: it can help mid-work without maintaining two designs.)
- D2: Generate an original, self-contained, low-fidelity HTML board with screens, states, and copy; no third-party dependency, installation, server, or app changes. (user-approved, over integrating or vendoring Sketch Board: borrow the format without adding a dependency.)
- D3: A board is temporary by default and stays outside the checkout. Retention is an explicit user choice; keep only the version the user asks to keep, not all iterations. (user-directed, over always storing boards: temporary previews stay temporary.)
- D4: A kept plan board lives at `<plan-directory>/sketches/` and is linked relatively from `plan.md`. It stays private with a staged plan and lands with that plan; no separate transfer. A kept board without a plan goes to `docs/sketches/` unless `artifacts.sketches` supplies the standalone destination. (user-directed on placement, over durable boards outside the repository; user-approved on staged transfer and optional config naming.)
- D5: The plan records approved exact copy and behavior in text; a board is an optional visual aid, never a build input or approval for implementation. (user-approved, over depending on the board or silently overwriting accepted decisions.)
- D6: Reuse the suite's temporary scratch location and the existing plan-directory landing contract for standalone plans and goal slices. A read-only sketch request never migrates a legacy plan. (from code: `skills/sassy-setup/references/harness.md`, `skills/sassy-setup/references/plan-staging.md:31`, `skills/sassy-setup/references/plan-resolution.md`.)
- D7: Keep QA manual in this plan; this repository has dogfood disabled and a judgment about whether a board communicates a UI clearly is subjective. Keep offline fixture assertions separate from representative harness proof. (from code: `.sassywares/config.yaml` and `skills/sassy-plan/references/plan-format.md`.)
- D8: A first visual attachment to an active plan that changes no approved decision is an addition-only reference by the plan writer. Append its relative link without a formal revision, approval reset, or phase change. If new feedback changes approved requirements or advances the plan's reference to a revised board, use the normal plan revision path and retain the old reference in the revision record. (user-approved, over treating a reference-only first attachment as a plan revision.)
- D9: A locked board is immutable, whether attached to a plan or standalone. Iterate separately and write a new file for a revised version that the user chooses to keep. Never update, overwrite, rename, or remove the original as part of revision; a plan link can advance through D8, but the original file remains readable at its original path. (user-directed, over updating the source sketch in place.)
- D10: Publish an explicit argument contract and an `argument-hint` for `sassy-sketch`, with `mode:preview|keep|revise` and optional `plan:<path>`; a plain-language request also works. Preview is the default and takes a brief. Keep takes an identified, reviewed preview and explicit permission to save it. Revise takes a locked board and feedback and generates a separate temporary candidate without updating the original or any plan link. A plan caller may pass the plan explicitly; without a supplied or calling plan the request is standalone. No `scope:` argument: the brief determines what to show, and the format is one HTML board whether it shows components, a page, or an entire flow. (user-directed on the need for arguments and on rejecting a scope argument; user-approved on the mode/plan contract.)
- D11: Make the sketching and documentation boundary explicit in the skill guide, with first-party templates and examples rather than a scope flag. A board shows the screens, components, copy, states and transitions needed to review the brief; mark what is proposed, what is out of scope, and what feedback is wanted. Keep it low-fidelity and representative, not a product prototype, an exhaustive design spec, or the record of approved requirements. (user-directed on clear guidance, samples and templates; example details specified in P1.)

## Constraints

- Optional throughout: unrelated plans and build runs do not have to create, open, or retain a board.
- First-party HTML only for this slice. No editor integration, runtime dependency, external resources, working authentication forms, or product implementation. The authentication flow is a representative test scenario, not a feature to build here.

## Deferred

## Assumptions

## Phase tracking

| Phase | Goal | Status |
|---|---|---|
| P1 | Show a temporary board on request | In progress |
| P2 | Keep an explicitly requested standalone board | In progress |
| P3 | Carry a kept board with its plan and preserve its history | In progress |

## Phases

### P1 — Show a temporary board on request

**Goal:** Make it possible to see and iterate on a small UI concept without creating product code or project files.

**Why this slice:** A standalone sketch is useful before storage or plan integration exists.

**Review:** logic

**Work (vertical):**
- Create and verify `sassy-sketch` through `sassy-skill`; keep it optional and portable across harnesses. Register it in the suite roster, routing block, and consumer documentation, following the repository's new-skill release rule.
- Implement the default preview path and document its arguments as they land. Generate one original offline HTML board in the suite's temp area. Let the brief select a component set, a page with states, or an entire flow without a separate scope argument or arbitrary page cap. Present the board for chat feedback; treat sample form contents as display, not working product controls.
- Bundle a reusable first-party HTML starter and worked samples for a small component decision and an auth flow. In the guide and samples, show how to state the review question and limits, label screens and alternatives, put exact proposed copy on the relevant screen, and show consequential states and transitions. Make the difference between visual notes and approved requirements explicit; leave unrelated screens and decorative detail out.
- Exercise the skill in a throwaway project. Verify that opening or tweaking the sketch writes no project files, both sample sizes use the same HTML format, and the generated HTML has no external resource dependency.

**Done when:** A user can ask for a component sketch or an auth-flow sketch, see a standalone HTML board that tells them what to judge, and request a visual change without modifying the project. The bundled starter and samples show how to document both sizes.

**R01:** The starter and both original samples read top to bottom at every width, with pink, yellow, and red review annotations distinct from neutral wireframes.

**R02:** Two additional samples use that same format to compare four placements of onboarding progress and show a before/after page-state change.

#### QA — P1

| ID | Check | Mode | Status | Notes |
|---|---|---|---|---|
| P1-Q1 | Ask for sign-in, sign-up, and reset screens in a throwaway project, open the board offline, ask for a copy change, and confirm the current board reflects it while the project stays unchanged. | Manual | Pending | |

### P2 — Keep an explicitly requested standalone board

**Goal:** Give a kept sketch that has no plan a stable, configurable project location.

**Why this slice:** It proves the user-choice boundary and config path without involving the plan ledger.

**Review:** logic

**Work (vertical):**
- Add the `keep` and `revise` paths. Implement standalone retention only on an explicit keep request for an identified, reviewed preview; a revision produces a separate temporary candidate first. Use `docs/sketches/` by default and the optional `artifacts.sketches` destination when configured. Resolve the intended project before writing; reject escaping paths, symlink redirection, and overwrites rather than falling back silently. Keep any revised, approved standalone board in a new file, without changing its locked source.
- Wire `artifacts.sketches` through the relevant config contract, proposal, check, and routing consumers. Keep the key optional. Update the README and config reference.
- Add a disposable fixture for default/custom destinations, no durable write by default, unsafe paths, and collision preservation. Run setup proposal/check and verify unaffected projects are unchanged.

**Done when:** A keep request saves only the chosen preview. A revised version is temporary until separately kept, and unsafe destinations do not overwrite or redirect files.

#### QA — P2

| ID | Check | Mode | Status | Notes |
|---|---|---|---|---|
| P2-Q1 | In a disposable project, preview a board without keeping it, then keep the chosen version. Keep a revised version in a separate file and verify the original stays unchanged. Repeat with a configured sketches folder and verify each kept file lands only in its intended location. | Manual | Pending | |

### P3 — Carry a kept board with its plan and preserve its history

**Goal:** Make a board an optional visual reference that follows a plan without becoming a requirement source.

**Why this slice:** It proves the whole planning-to-execution handoff, including the worktree seam.

**Review:** logic

**Work (vertical):**
- Route an on-request sketch from `sassy-plan` to `sassy-sketch` without replacing the plan's decision and approval gates. Support the explicit `plan:<path>` argument and planner-supplied plan association. Keep a plan-bound board beside the actual plan, not at the standalone destination; the plan writer records the relative link and the approved requirements in text.
- Use the existing staged-plan and goal-slice landing flow. A reference-only first attachment to an active plan adds the relative link without a revision. To change approved requirements or advance the approved reference, record a normal plan revision; any new approved board is a distinct file and the old file stays byte-for-byte at its original path. Reading a legacy plan or showing a temporary board does not migrate it.
- Verify staged plans, goal slices, and an existing repo plan on disposable fixtures, including no keep, a kept board landing with its plan, a first link appended to an active plan without a revision, and later visual feedback. Update the plan/revision contracts, README, and concepts as needed.

**Done when:** The selected checkout receives a readable relative board link when one was kept, and a teammate can implement the approved copy and behavior from the plan even without the board.

#### QA — P3

| ID | Check | Mode | Status | Notes |
|---|---|---|---|---|
| P3-Q1 | Keep a staged plan's auth board, then start the plan in another checkout. Verify the relative link opens there and compare the approved copy and behavior against the plan alone. | Manual | Pending | |
| P3-Q2 | Attach the first visual reference to an active plan with no change to approved behavior; verify no revision or phase change. Then give new feedback on the kept board. Verify the original is byte-for-byte unchanged at its original path and that the new version's distinct link and any approved requirement changes are traceable through a plan revision. | Manual | Pending | |

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|---|---|---|---|---|
| R01 | 2026-12-22 | amend | P1 | Make sketch boards colorful and vertical | applied |
| R02 | 2026-12-22 | amend | P1 | Add varied sketch board examples | applied |
