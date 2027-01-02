---
artifact: revision
r: 3
date: 2027-01-01
generated_by: sassy-plan@0.19.16
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: [P3]
commit: 93fbb3079047cc96f8d05d38aa45c6fcfdade7da
---

# R03 — Explain what the user gets from Work and its reviews

## Asked

> Commit is fine, Work has the same problem. The what you get part says that implementation and review delegated to the quality workflow, local checkpoints and phase boundaries. All these things are technical details on how the skill works, but what the user needs is exactly what the skill does. So what you get should be something like take your brief or your plan end-to-end and implement it and then get it reviewed by this many agents. And the reason why we use this many agents is because they do this and they do that, and then the type of the agents are this, and so you get the idea that it has to be from the perspective of the end user and not, hey, this is what we do and then this is what we do, and then this is what we do. Instead, this is what you get, and then this is why you get it this way, and then this is what you get: the actual value that the user gets out of it rather than the technicalities underneath it

## Shared context

> Overview: The what you get part is a bit not so user-friendly. It says a short inventory of the stack, task runner, install, start, stop, and test commands. But the user doesn't really know what these are. These might be commands that their project actually has, but what if it doesn't? And so it should just say that it's a short inventory of their project, and then it says compose and environment file pads. And what if they're not using compose or they don't have environment files or they don't have a configuration file at all? The idea is that what you get is an inventory of everything, and that may be, and technical details and all those things, but what specifically is in there is something that will be received at inventory time
>
> Commit is fine, Work has the same problem. The what you get part says that implementation and review delegated to the quality workflow, local checkpoints and phase boundaries. All these things are technical details on how the skill works, but what the user needs is exactly what the skill does. So what you get should be something like take your brief or your plan end-to-end and implement it and then get it reviewed by this many agents. And the reason why we use this many agents is because they do this and they do that, and then the type of the agents are this, and so you get the idea that it has to be from the perspective of the end user and not, hey, this is what we do and then this is what we do, and then this is what we do. Instead, this is what you get, and then this is why you get it this way, and then this is what you get: the actual value that the user gets out of it rather than the technicalities underneath it

## Items

- **R03.1 — amend · P3.** Lead with the implemented change the user can inspect and the reasons for the independent checks. Explain what each applicable agent catches, when and how many participate; do not promise three reviewers for every change or imply automatic shipping. Put mechanics under process and approvals, not in the opening value statement. Use this outcome-first lens to check the other guides for the same issue; preserve Commit as accepted.
  - Superseded: none — addition to P3’s Done when. Guide copy only; defer implementation until the combined review ends.

## Recorded

- **R03.1 — applied.** Work now explains what readers can inspect, how many checks apply and what each agent looks for. Cycle, Scout, Ticket and Worktree also lead with user outcomes. Guide checks passed for 24 guides and 196 links, including mutation checks.
- Superseded plan text: none.
