---
artifact: revision
r: 8
date: 2027-01-02
generated_by: sassy-plan@0.19.16
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: [P4]
commit: 2e45cc700cd4320d6958d366a1366ab3cc25370c
---

# R08 — Release with guarded upgrades

## Asked

> 1: 1

## Shared context

> 1: 1
> 2: Let's reuse what publishing workflows we can and wrap this up

## Items

- **R08.1 — amend · P4.** Define release readiness for fresh installs and safe previews separately from permission to switch a live installation. Retain the R07 switch and recovery proof for each supported host and layout.
  - Superseded: the unconditional requirement that P4-Q1 prove a live-compatible switch on Pi before any release, not R07’s no-overlap guarantee.

## Interview

- **R08-Q1 — What if the host cannot protect existing readers?** Option 1: release with guarded upgrades and document preview-only environments. Option 2: wait for Pi support. The first option leaves affected users on Sassy Skills rather than risk mixed discovery or dispatch.
  - Answer (2027-01-02): “1: 1”. Confirmed option 1. No live change or public cutover authorized.

## Recorded

- **R08.1 — applied.** Supersedes “Block release when names, publishing access, transition or rollback remain unverified.” Require names, access, fresh installs, read-only preview, safe refusal and isolated switch and rollback evidence for release. Require full R07 protection for each live transition. No supported live switch is claimed.
- A disposable preview and refusal left all 243 installation, CLI, project and sibling manifest entries unchanged. In a separate local upstream simulation, Skills CLI 1.9.0 retained the old suite after the name change. Repository-based maintenance examples silently matched nothing; the guide now uses verified positional names. Installation scope and all 24 guide checks passed. P4-Q1 is still pending human acceptance.
