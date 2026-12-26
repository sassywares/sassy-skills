---
artifact: revision
r: 4
date: 2026-12-27
status: open
confirmed: true
supersedes: [R01.1]
depends_on: []
phases: ["D6", "S3"]
commit: null
---

# R04 — Allow requested native model edits

## Asked

> make sure the agents can write the models if the users want, I think we blocked write access for no reason

## Shared context

> yes, make sure the agents can write the models if the users want, I think we blocked write access for no reason

## Items

- **R04.1 — amend · D6 and S3.** Replace the blanket refusal of direct model-edit requests with permission for a write-capable assistant to apply user-approved changes through the harness's documented native settings. Keep setup, wiring, inspection and recommendations distinct from model changes. No new preference store, dispatch override, or expansion of agent permissions.

## Interview

- **R04-Q1 — What may the assistant edit?** Recommend a narrow exception for a user-requested set, change or clear in private native settings, including a documented model field in an existing personal agent file. Show the exact target and change for approval, preserve other fields and prompts, and verify the saved change. Native changes can affect non-Sassy uses of the same agent. No shared, managed, ambiguous or unsupported edits, and no automatic changes during setup. Include this policy and its tests in S3, not a separate model-management slice.

  - User clarification:

    > Just a readback, the flow should be that:
    > - We install agents when skills come in
    > - We say agents are in, models can be customized, if the user wants we look at the harness's available models and go along there, we don't even need to worry if the user writes down the models or deletes their entire OS ffs, none of our business
    > - Job done

  - Agreed scope, replacing the earlier proposal: ship the five agents with the skills and wire them through setup. Once ready, offer customization. A yes starts inspection and recommendations, not automatic assignment. Apply the user's choices through native configuration, or leave things alone if they decline. No Sassy model store, dispatch controls or ongoing enforcement. This supersedes only R01.1's model customization requirements, not the completed S5 record or R03's withdrawal.
  - Confirmation: “agreed” to that read-back. This authorizes the goal amendment, not a change to any personal configuration.
