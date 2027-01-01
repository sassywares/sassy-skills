---
artifact: revision
r: 4
date: 2027-01-01
generated_by: sassy-plan@0.19.16
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: [P4]
commit: 37c47e468424349ef47f74f94a1d50882c0216eb
---

# R04 — Simplify the introduction for existing users

## Asked

> We might be doing too much with this. What we should do is just if you already have SASI skills, just ask your agent to do this, and you don't need to switch to star queue because Sassy skills are a predecessor of Star Q or something like that. You get the idea

## Items

- **R04.1 — amend · P4.** Keep the README's existing-user introduction short. Explain that Starcrew is the new name for Sassy Skills, skip fresh-install steps and give the single upgrade request for the agent. No manual switch instructions or extra migration briefing. This is a copy change only, not a promise of ongoing legacy support or a change to upgrade, approval or rollback safeguards.
  - Superseded: none — addition to P4's Done when. Defer implementation until the combined review ends.

## Recorded

- **R04.1 — applied.** The README names Starcrew as the new name for Sassy Skills and gives existing users one upgrade request instead of a fresh install. Upgrade safeguards are unchanged. `tests/installation-scope.sh` and `tests/skill-guides.py` passed. No plan text was superseded.
