---
artifact: revision
r: 2
date: 2027-01-01
generated_by: sassy-plan@0.19.16
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: [P3]
commit: a8154515964db8f6c110d0b6ba3585a7bae8ea28
---

# R02 — Describe the project the reader actually has

## Asked

> Overview: The what you get part is a bit not so user-friendly. It says a short inventory of the stack, task runner, install, start, stop, and test commands. But the user doesn't really know what these are. These might be commands that their project actually has, but what if it doesn't? And so it should just say that it's a short inventory of their project, and then it says compose and environment file pads. And what if they're not using compose or they don't have environment files or they don't have a configuration file at all? The idea is that what you get is an inventory of everything, and that may be, and technical details and all those things, but what specifically is in there is something that will be received at inventory time

## Shared context

> Overview: The what you get part is a bit not so user-friendly. It says a short inventory of the stack, task runner, install, start, stop, and test commands. But the user doesn't really know what these are. These might be commands that their project actually has, but what if it doesn't? And so it should just say that it's a short inventory of their project, and then it says compose and environment file pads. And what if they're not using compose or they don't have environment files or they don't have a configuration file at all? The idea is that what you get is an inventory of everything, and that may be, and technical details and all those things, but what specifically is in there is something that will be received at inventory time
>
> Commit is fine, Work has the same problem. The what you get part says that implementation and review delegated to the quality workflow, local checkpoints and phase boundaries. All these things are technical details on how the skill works, but what the user needs is exactly what the skill does. So what you get should be something like take your brief or your plan end-to-end and implement it and then get it reviewed by this many agents. And the reason why we use this many agents is because they do this and they do that, and then the type of the agents are this, and so you get the idea that it has to be from the perspective of the end user and not, hey, this is what we do and then this is what we do, and then this is what we do. Instead, this is what you get, and then this is why you get it this way, and then this is what you get: the actual value that the user gets out of it rather than the technicalities underneath it

## Items

- **R02.1 — amend · P3.** Present Overview as a short inventory of the reader’s own project, based on what can be found. Show where answers come from and what remains unknown. Do not lead with a checklist of jargon, imply every project has particular tools or files, or promise exhaustive discovery.
  - Superseded: none — addition to P3’s Done when. Guide copy only; defer implementation until the combined review ends.

## Recorded

- **R02.1 — applied.** Overview now describes an inventory based on the reader’s project, with sources and unknowns rather than assumed tools. Guide checks passed for 24 guides and 196 links, including mutation checks.
- Superseded plan text: none.
