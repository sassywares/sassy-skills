---
artifact: revision
r: 1
date: 2026-12-25
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: ["slice table", "decisions"]
commit: 9ff5a2f4d496f631b0489792cacf3d19bc135b82
---

# R01 — Schedule guided model setup before retirement

## Asked

> go ahead

This follows approval in principle for a separate guided model setup slice, and the S2 closeout report identifying it as next, before retirement. The authoritative goal has not been amended.

## Items

- **R01.1 — scope · slice table and decisions.** Add S5, Guided model setup, as a separate slice depending on S2. Change S3's dependency from S2 to S5; S4 still depends on S3. Numbered slice IDs and completed slices stay unchanged; dependencies determine execution order.
  - Ships an opt-in way to inspect or choose role models in natural language: Recommended, Use my current model for everything, or Customize. Setup and roles remain unpinned by default. Use only the harness's documented visible choices and native settings, with no guessed alias or provider change. Preview exact assignments before the user approves any write, and preserve existing pins unless the user explicitly approves changing them. Report unverifiable or unusable mappings rather than guessing.
  - Confirmed scope boundary: let users inspect where an effective assignment comes from and choose where to customize it. Support personal choices across projects and personal choices for one project only when the harness documents a safe local scope. Team-shared guidance, if offered, is optional and provider-neutral (role intent, not concrete pins); no suite-authored shared model/provider assignments. Keep personal choices out of Git. Switching or clearing a choice is opt-in and does not require reinstalling or choosing a specific provider. Do not invent scope precedence; only use and report what the harness can verify, otherwise offer another supported scope or keep the native defaults.
  - Done when Pi and Claude Code independently demonstrate approved assignments resolving at dispatch, unchanged defaults on decline, and preservation of existing pins on migration. Test different users on the same project retaining independent effective choices, inspect and clear a choice, and report unavailable local scope honestly. No mandatory provider, hard-coded native IDs, or manual native-file edits for the user. S3 still verifies the released replacement before retirement; S4 still audits the cutover.
  - Superseded scheduling dependency: S3 Depends `S2`. S3 and S4's existing scope and release gate remain unchanged.

## Interview

- **R01-Q1 — Schedule the opt-in guided model pass as S5 before retirement?** Recommend adding S5 after S2 and making S3 wait for it, with no renumbering or change to completed work. The cost is one separate planning, delivery, and live two-harness verification pass before retirement.
  - Answer (qualified yes; final amended scope not yet confirmed):

    > Yes, but I would also add to it the fact that the user should be able to then sort of customize this from a place they want. Maybe that place is somewhere on their system. Maybe it's a project-based system. I don't want teams that use different models and providers to have clashes. I also don't want users to be locked in. So it's kind of a thing that has to be thought about

- **R01-Q2 — Should a team be able to share model guidance, or should it all be personal?** Recommend allowing an optional project recommendation for a role's needs (such as fast scout or stronger reviewer), without model/provider IDs. Concrete choices are personal: across projects or for just this project where documented native precedence supports it safely. People can see which scope wins, switch, or clear their choice; an unsupported scope is reported, not emulated by shadowing definitions or committing pins. Alternative: personal scopes only, without a shared recommendation.
  - Confirmation: “optional shared team guidance” selects the recommendation and completes the earlier qualified yes. The optional shared guidance contains role intent only; actual model/provider choices stay personal. This confirms the goal amendment, not an implementation or a write to anyone's harness settings.

## Recorded

R01.1 added D6 and the pending S5 entry and outline in `9ff5a2f4d496f631b0489792cacf3d19bc135b82`. It superseded S3's Depends value `S2` with `S5`; S2 remains S5's prerequisite and S4 still waits on S3. No existing slice was renumbered, no work or retirement was started, and no harness settings were changed.
