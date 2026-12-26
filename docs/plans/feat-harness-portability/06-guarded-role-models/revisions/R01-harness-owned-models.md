---
artifact: revision
r: 1
date: 2026-12-27
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: [P1, P2, P3, P4]
commit: b89d8e96fac8ccbc2f243c51fe421d2b1c47e37a
---

# R01 — Leave model configuration to the user's harness

## Asked

> our of claude code credits, I think we have overcomplicated this btw, the goal was to just provide the user's harness with agents and then they can set whatever models they want while we recommend, that's it

## Items

- **R01.1 — scope · P1.** Withdraw the two-harness reviewer proof for Sassy-managed model choices. No further live calls.
- **R01.2 — scope · P2.** Withdraw the suite-managed settings and approval workflow for the five roles.
- **R01.3 — scope · P3.** Withdraw Sassy-only routing, verification and recovery. Leave model resolution to the harness.
- **R01.4 — scope · P4.** Withdraw the S6 coexistence, upgrade and documentation work. Keep S3's released replacement checks and S4's independent audit.

## Interview

- **R01-Q1 — Withdraw S6 rather than defer it?** Recommend withdrawal. S5 shipped the guidance already. This removes the need for a separate Sassy preference store or model overrides, not the release checks or independent cutover audit. No S6 phase would count as passed or shipped. The parent goal would separately need to remove S6 as a prerequisite for S3 once this unshipped slice is out of flight.
  - Confirmation: “yes, make sure the agents can write the models if the users want, I think we blocked write access for no reason”
  - The yes confirms withdrawal and S3 next. The request for agents to edit native model settings on the user's behalf is separate from S6's own storage and dispatch overrides. No personal settings change is authorized by this revision.

## Recorded

R01.1–R01.4 applied in `b89d8e96fac8ccbc2f243c51fe421d2b1c47e37a`. Each phase was marked Withdrawn — R01, not passed. This supersedes the following tracking rows; the phase descriptions and all QA remain as originally recorded.

> | P1 | Prove the reviewer lifecycle in both harnesses without companion products | Blocked |
> | P2 | Configure all five roles safely | Pending |
> | P3 | Apply, verify and recover choices in Sassy workflows | Pending |
> | P4 | Verify private coexistence, upgrades and documentation in both harnesses | Pending |
