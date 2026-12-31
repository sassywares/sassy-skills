---
artifact: revision
r: 5
date: 2026-12-30
generated_by: sassy-plan@0.19.13
status: applied
confirmed: true
supersedes: [R02.1, R03.1]
depends_on: []
phases: [P3, P5]
commit: 911905fcdd4ba32bbebea7e73db6bed49e28f9a1
---

# R05 — Make permission screens legible and relevant

## Asked

> Do see the new terminal and I would like some changes. This is the output
>
> ```
>   ✦ STARCREW  ·  Phase 1 permissions
>
>   Review merge and sassy-skills-closeout for this project.
>   Creating worktrees is not needed for this release.
>   Cleanup is only available from the primary checkout.
>   Save only the permissions you want. This review does not run them.
>
>
> Setup review · 1 of 3
> 0 already allowed · 3 not allowed · 1 blocked
> Blocked: "worktrees" / "remove" — "inspect cleanup from the primary checkout"
> Nothing runs during setup.
> Merge pull requests — Merging changes the base branch.
> [Two lines of terminal output omitted: local project and configuration paths.]
>   1  Deny — skip this permission
>   2  Always allow — this project only
>   3  Always allow — this source and ALL current and future inheriting projects
>   D  Details
>   ?  Why is permission needed?
>   Q  Cancel review
> Choose a key, then Enter:
> ```
>
> First of all, there's no formatting or colors at StarQ. We decided there would be. There's none
>
> The first line says review, merge, and sassy skills close out for this product for this project What what is the closeout? What is that where is that used? What is that thing
>
> And then it says creating work trees is not needed for this release. It says cleanup is only available from the primary checkout. It says save only the permissions you want. This review does not run them. The second and third line, which are creating work trees, is not needed for this release. Why are we saying that? Was the user trying to set up work trees or what? What is the reasoning behind it? And then the third line: cleanup is only available from the primary checkout. What cleanup?
>
> And then it says setup review one of three and then gives a summary of how many are allowed and how many are blocked. And that's okay, but then there should be a separate line or an empty line after that. And then we give that blocked is this, and then nothing runs during setup, and then merge pull requests, merges the brace branch. We give them some, we group these things together. So after the setup and the number of the permissions, 0 already allowed, 3 not allowed, 1 blocked. There's an empty line, and then 1 blocked, and then 2, nothing runs during setup. 3 merge pull requests, merging changes the base branch, and then an empty line, and then we have the project, and then we have the source, and then we have the actual choices. And then after the numeric choices, there should be an empty line to give the user some space to process that these are the choices and then the rest are the helpers
>
> This can be used as a general principle, and the idea again is to make things easy for the user, remove any technical jargon, and then also make things be beautiful

## Items

- **R05.1 — amend · P3, P5.** Refine the human-facing presentation in R02.1 and R03.1. Group the permission summary, explanation, scope, decisions and helpers with blank lines. Color the actual permission renderer on capable terminals. Make choices understandable in context without a technical preamble. Keep plain text usable and never hide the project, source, exact executable or extent of a grant. Retain all permission, cancellation and machine contracts.
  - Supersedes the presentation of R02.1 and R03.1 only. The launcher text was temporary, not the installed CLI.

## Interview

- **R05-Q1 — level of detail.** Keep the count, explain the blocked item plainly below the summary (recommended) or keep only the count there with its explanation under D. Show each script only where it applies, retain a visible source and permission scope, and never infer the behavior of unknown project code from its name. Recheck real PTY color, spacing, plain terminals and redirected output. No change to what actions can run or when.
  - Answer: “1” — approved inline explanation beneath the summary (option 1), with the grouped layout and accessible color treatment in the reviewed design. The header belongs in the actual renderer. The project task name appears only on its own screen, with its trigger and consequences; project-specific explanations require verified evidence, not a guess from a name. This approves the presentation only, not a trust grant.

## Recorded

- R05.1 applied in `911905fcdd4ba32bbebea7e73db6bed49e28f9a1`. Trust and caller tests passed (20/20), as did PTY, delivery and tooling checks.
- Updated acceptance requirement (supersedes only the presentation of R02.1 and R03.1): **R05.1 — Phase 1 release requirement:** Show a color-aware Starcrew permission heading and counts, then explain each blocked item inline in plain language. Separate the action and consequences, project and source, numbered decisions, and secondary keys with blank lines. Explain project tasks where relevant; no release-specific preamble, unexplained cleanup jargon or guessed behavior. Retain a readable plain version, exact scope and target, consent semantics and machine output.
