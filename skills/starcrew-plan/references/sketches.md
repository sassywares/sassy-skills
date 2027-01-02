---
suite: sassy-skills
artifact: reference
generated_by: starcrew-plan@1.0.0
---

# Sketches

Read this when the user asks to see a UI decision. A sketch is a throwaway picture that answers one question — which layout, which state, where a step sits in a flow. It is not a design, a prototype, or a spec, and it never replaces the plan's decision or approval gates.

## When

Only on request. Say once, at the first layout, navigation, state, flow, or interaction-shape decision, that you can sketch it; after that, sketch whenever the user asks. Never sketch product goals, scope, or anything easier to settle in a sentence. Use an existing design when it answers the question; sketch only the uncovered part.

## Medium: chat or `starcrew-sketch`

- **In chat (default).** ASCII wireframes or a mermaid flow, side by side as A / B / C. Good for layout structure, flow order, and state lists. Works in every harness.
- **In a browser.** When the decision depends on proportion, density, or an interaction a text grid cannot show — or the user asks for a board — route to the `starcrew-sketch` skill instead of writing ad-hoc HTML here. Pass the plan path explicitly (`plan:<path>`) or as the calling plan's supplied association. It owns the temporary self-contained board, preview/revise, and `mode:keep`; this reference owns only the plan-side decision and link record.

Ground the app UI where the grounding brief shows it: reuse the project's existing consented design, sanitized screenshots, or app components when they answer the question, keeping its layout primitives, component names, shell, controls, visual hierarchy, functional states, and fictional sample data recognizable. If there is no existing design, make the UI consciously illustrative and plausible, say so with its limits, and claim no pixel match. The review canvas keeps the suite's colorful Sassy board chrome separate from the recognizable app UI; do not invent product branding, final app colors, typography choices, or animation inside the wireframes unless the decision is about exactly that. Hold compared options to the same stage, surface, frame scale, sample data, and copy unless copy is the decision, and let `starcrew-sketch` choose legible side-by-side comparison or keyboard-accessible tabs by width and surface count.

## Shape

- Label every sketch **directional** and say what to judge and what to ignore: "Judge where the invite form sits; ignore spacing and styling."
- Show 2–3 genuinely different options for one decision as the usual default, not a cap — add more when the user asks for specific additional options. They must be genuinely different, not variations of one. Mark the one you recommend and why.
- One decision per sketch. A second question gets a second sketch.

## Feedback and the plan record

The sketch is display-only; the decision happens in chat. Ask per the blocking-question rule in the `starcrew-setup` skill's `references/harness.md`: "Which sketch? **1** Sketch A · **2** Sketch B · **3** Sketch C · **4** A mix." Ask what feels off in their own words. Record the exact approved copy and behavior in the plan's own text as a decision in the ledger, citing the sketch only as its visual aid (`D7: Inline invite form, option B of the sketch`). The board is optional and never the source of requirements, approval, or build input.

- **During the draft.** If the user asks to keep a board while the plan is still being grilled, invoke `starcrew-sketch mode:keep` with `plan:<this-plan-path>`. It locks the original under `<plan-directory>/sketches/` and returns a relative link (`sketches/<file>.html`). Append the link to the draft through the ledger allowance in `references/plan-format.md`; no revision exists for a draft.
- **First attachment to an active plan.** A kept board whose reference changes no approved requirement or decision is a reference-only attachment. `starcrew-plan` alone records it through the exact entry `starcrew-plan <resolved plan.md> mode:attach-sketch sketch:<relative-link>` and the first-attachment allowance in `references/plan-format.md`: validate the safe relative `sketches/<file>.html` link and plan state, then append the optional `## Sketches` section/link and set `updated`, with no revision file, no index row, no phase/status reset, no code change, and no implementation or QA dispatch. A `draft` uses the normal draft ledger append; a `done` plan, an already attached active plan, or real feedback uses `mode:revise`.
- **Advancing an approved reference or changing approved requirements.** Once the plan has an approved sketch reference, switching its link, or using feedback on a board to change approved requirements, takes the normal plan revision path in `references/revision-format.md`. It quotes the old link and/or old requirements, names the new file, and records the edit; the original board remains immutable and readable at its original path. A purely link/visual-reference switch is plan-only and triggers no implementation; a requirements change is classified by its actual change like any other revision.
- **No standalone fallback, no legacy write.** A non-resolving explicit or calling plan is a stop. A v1 flat plan has no plan directory or `sketches/`; never migrate it just to keep a board. Never move a plan-linked board to `artifacts.sketches` or silently copy a standalone board into the plan folder.
