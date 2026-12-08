---
artifact: revision
r: 6
date: 2026-12-08
status: applied
supersedes: []
phases: [P1]
commit: 24f6bd6
---

# R06 — Scout the project's ticket evidence instead of guessing

## Asked

**Turn 1**

> that means the way we look for a tracker isn't exactly working, we should spawn a scout for us shouldn't we? The agent I asked should have told me that acme was already configured but it instead asked if there was anything

**Turn 2**

> I meant that the skill when invoked should scout rather than guess

**Turn 3**

> if scout isn't available it should do the inspection itself

## Items

- **R06.1 — amend · P1.** Ticket setup obtains its read-only project evidence through one dispatch to the `scout` subagent, scoped to the project's ticket configuration, plans, docs, ticket references, and local tooling evidence, instead of guessing or hand-scanning ad hoc. It treats the returned gist and brief as the evidence base: when the brief shows a tracker is already configured, setup names that tracker and asks the user to confirm it rather than asking as if none existed. The dispatch is read-only and writes nothing. This changes how R05.1/D41's discovery is performed and leaves its rules intact — discovery still comes before any tracker question, still skips the question when an integration is found, and still never chooses a tracker for the user.
  - Superseded: none — additive to R05.1/D41, which said discovery runs but did not say how; the observed failure was setup asking whether a tracker existed while one was already configured.
- **R06.2 — amend · P1.** When the `scout` subagent is unavailable in the current harness, setup performs the same bounded, read-only inspection itself inline — the same surfaces and the same evidence base — and says that it did so. An unavailable scout is never a reason to ask the user for a tracker the project already records, and the inline inspection writes nothing.
  - Superseded: none — this adds the fallback path R05.1 left unstated.
- **R06.3 — amend · P1.** The orchestrating setup run inspects the calling harness's currently connected tools and, where useful, public documentation separately from the scout's project evidence, because a dispatched subagent may not see the parent run's tools or connected servers. Setup never assumes the scout's view includes them, presents the two sources as distinct evidence, and keeps D44/R05.2's permission gate: any read-only probe of a discovered tool still requires the user's approval first.
  - Superseded: none — this adds the orchestrator's own evidence gathering and its relationship to the scout's, preserving R05's probe rule.
- **R06.4 — amend · P1.** P1's QA gains manual rows for the scout-based discovery, the inline fallback, the orchestrator's separate harness/documentation inspection, and the unchanged probe permission. Existing rows P1-Q4, P1-Q6, and P1-Q7 are retained.
  - Superseded: none — P1-Q4's discovery assertion is retained and now covered in its scouting form by the appended P1-Q8, not replaced.

## Recorded

- P1's Work appends an R06 line for the scouting step; the R05 line is unchanged.
- P1's Done-when appends a sentence: discovery runs through one read-only `scout` dispatch, an already-configured tracker is named from the brief for confirmation, an unavailable scout falls back to the same bounded inspection inline, and the calling harness's tools and public docs are inspected separately without assuming the subagent sees them (D51–D53).
- D51–D53 are added: scout-dispatched project evidence with confirmation of an already-configured tracker; the inline fallback; and separate orchestrator inspection of harness tools and public documentation with no child-tool assumption and the probe permission retained.
- A constraint is appended for the scouting/discovery mechanism.
- P1's QA appends P1-Q8 and P1-Q9; R05's P1-Q4–P1-Q7 stay readable and unchanged, and every R05 rule (no provider menu, evidenced options, probe permission and storage, conflict and missing-evidence stops, the project-owned CLI adapter, and the addition-only preview) still stands.
- Nothing is deleted and nothing is replaced: this revision is additive to the R05 text, so no superseded plan text is quoted.
- Sealed in `24f6bd6`, the commit that implemented it.
