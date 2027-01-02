---
suite: sassy-skills
artifact: reference
generated_by: starcrew-docs@1.0.0
---

# Mode: handbook — write the team's handover

Read this before writing a handbook. The shape, the diagrams, and the voice rules live in `references/handbook-format.md`; read that too, and only when you are actually writing.

**When it is warranted.** A teammate who did not do the work would benefit from a handover: a multi-phase or multi-slice change, a new subsystem, a feature that changes how the app is built or extended. Skip it for small or tightly-coupled changes, and say in one line that you skipped it. A handbook that restates one paragraph of README is worse than none.

## Workflow

1. **Gather.** The plan, goal, or topic the caller named, plus a light tree check of every path and type the handbook will claim. Open the real files; never invent. Delegate heavy reading to `starcrew-scout` when the change is large, and take the change summary from a `mode:review` run when the caller already did one.
2. **Create or update.** No handbook for this topic → create `<topic>-handbook.md`. An existing one that is stale → update it in place and refresh **As of**. The user pointed at a path → edit that file.
3. **Write.** Read `references/handbook-format.md` and write in that shape, with mermaid diagrams where they clarify rather than decorate.
4. **Voice scrub.** Remove skill names, phase IDs, QA gate tables, and jargon piles, per that reference. What to check in the app or in code — never "run X then Y".
5. **Ground and report.** Confirm each cited path exists, or mark it planned. Confirm every status matches reality — **done**, **in progress**, **still to do**, never a blurred "mostly there". Report the absolute path, created vs updated, and anything left unverified.

## Write boundary

Only the configured handbooks path, creating it when missing. Never rewrite the source plan or goal: the handbook is a reading of them, and if they disagree with the tree, that disagreement is a finding for the caller, not something to paper over in the handbook.
