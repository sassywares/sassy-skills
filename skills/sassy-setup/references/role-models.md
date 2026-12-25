---
suite: sassy-skills
artifact: reference
generated_by: sassy-setup@0.19.7
---

# Guided role model setup

Read the shared sections in `SKILL.md` first, including `references/harness.md` for harness documentation lookup. This is the opt-in, natural-language path for role models: inspect what the five bundled roles use today, explain where each effective choice comes from, and give safe recommendations without changing anything. It supports inspection and recommendations only; it does not set, apply, change, or clear choices or configure follow-session behavior.

## Consent and write boundary

- **Opt-in only.** Enter this path only on a direct natural-language request to inspect or recommend role models. Never run it during `init`, `check`, `wiring`, or dispatch, and never let setup's wiring approval authorize a model change. An invitation after initial setup is an offer, not a request or permission.
- **Read-only in this path.** Inspection and recommendations write no setting, role definition, model field, trust state, permission, provider choice, config key, or project document. They read no credential, token, key, auth store, or environment secret, and make no network write.
- **Change requests stop here.** When the user asks to set, apply, change, clear, or configure follow-session behavior, stop with no preview, write, scope broadening, rerouting to init or repair, or hand-edit instruction. Do not claim any approval to write. An existing inheritance rule may be explained observationally, but that explanation is not a configuration step. If a request mixes inspection or recommendation with a change, offer the read-only inspection separately without implying approval for any change. Never replace or rewrite a role definition to change its model.

## Inspect documented runtime-native facts

First establish the facts for the running harness from its installed help or documentation, or its official documentation when installed docs are unavailable. Identify the running harness and its version and the evidence source you used — installed help or documentation, or official documentation for that version — and treat facts that cannot be tied to that harness and version as unverified. Never infer a path, format, precedence, alias, or capability from another harness, from this suite, or from model-name similarity.

Establish, without inspecting credentials:

- the running harness and its version, and the evidence source (installed help or documentation, or official docs for that version) every other fact came from;
- the harness's documented model options: the valid identifiers or aliases it lists and how it reports availability;
- the native role definition format and its documented model field or fields, including what an absent field means;
- every applicable scope — managed, session or command-line, project including nested directories, user, and plugin — and the precedence between them;
- how the effective role and its effective model resolve across those scopes, including inheritance from the active session or a harness default, fallback behavior, and any documented refresh or reload step for this harness and version — report it only when documented and never give an unverified reload instruction;
- which scopes are verifiably private versus shared, tracked, or managed, and what trust or other gate applies;
- the harness's documented read-only way to inspect the effective value or option inventory, if one exists — use it whenever available and report what it showed, or state that none is documented or the effective value cannot be verified for this run.

Use only documented runtime-native surfaces and documented role or settings scopes. Do not inspect credential files, secret stores, or provider endpoints. Do not probe a provider, install a runner, or invent a fallback.

Distinguish the kinds of model evidence you have: documentation that describes recognized field syntax or identifier forms; named aliases the documentation lists as recognized; an existing configured pin as a current-state fact; and availability evidence that a specific option is actually available in this session, shown by a documented read-only capability you can access now. None of the first three is availability evidence for a recommendation.

### Resolve each role independently and fail closed

For each of the five canonical roles — `scout`, `worker`, `reviewer`, `simplifier`, and `validator` — resolve the effective model and its source independently:

- **Effective value** — the model the harness's documented resolution puts in force, or `unknown` when the documented facts do not establish it. Do not assume the harness default means the active session model unless the documentation says so.
- **Effective source** — the exact documented layer, scope, file, or key that supplies the value, or that it is inherited from the session or a harness default. Name the documented source, not just a field found on disk.
- **Pin status** — whether the value is an explicit choice on the role or its settings, an inherited value, or an unavailable or unverifiable pin. Preserve every existing explicit choice.
- **Verification** — state whether the effective value is verified, unverifiable, or unavailable for this run. Never present file contents or an offline fixture as proof of what dispatch loads.

If any fact needed for a role cannot be established — discovery, the option inventory, inheritance, precedence, a usable scope, trust, capability, or availability — report the exact missing fact and that role's model or source as `unknown` or `unavailable`. Fail closed **per role**: make no speculative choice for that role and propose nothing it cannot support, while still reporting other roles whose facts are established. An empty or unverifiable option inventory cannot authorize a speculative choice.

### Supported private scopes

Report only scopes that the running harness documents and that are verifiably private for the person making the choice:

- a user-wide personal scope, across projects; and
- a per-project personal scope only where the harness documents a safe private local scope.

Never present a shared, tracked, managed, or ambiguous destination as private. Report an unsupported scope plainly instead of emulating it, shadowing a native definition, adding a suite preference overlay or runner, or widening trust. When the harness documents both a user-wide and a private per-project scope, report each known scope only as source context for where an effective value or explicit choice lives; this path selects no destination and writes nothing. Concrete choices stay personal and outside Git.

## Report current and proposed separately

Present one compact report with two clearly separated parts:

1. **Current** — name the running harness and version, the evidence source, and any documented read-only inspection used (and what it showed) or why none was available; then one line per role, naming the effective model (or `unknown` / `unavailable`), its documented source or inherited/default status, whether it is an explicit pin, and whether it is verified or unverifiable. Name any fact that blocked resolution and any supported private scopes. If the user asked for recommendations, say whether opted-in team guidance was found and where.
2. **Proposed** — clearly labeled recommendations or options that are not applied, with the reason and the documented verified option each relies on. Never mix proposed values into the current column. For a request to set, apply, change, clear, or configure follow-session behavior, stop without a preview or write; do not propose values for that request.

Any refresh or reload step is reported only when the running harness's documentation for its version states it; never hand out an unverified reload instruction.

## Options and recommendations

When the user asks for guidance, present the three natural-language choices — **Recommended**, **Use my current model for everything**, and **Customize** — and keep the consent boundary clear: offering or declining any of them writes nothing.

Before giving any concrete recommendation under any of these choices — **Recommended**, **Use my current model for everything**, or **Customize** — apply this pre-output evidence gate:

- **Availability must be verified now.** Name a concrete model or alias in a recommendation only when a documented read-only capability currently accessible in this session shows that option is available, and report the capability and what it showed alongside the recommendation.
- **Recognized is not available.** Documentation of recognized syntax, documentation listing known aliases, an existing configured pin, file contents, or an offline fixture proves only what the harness recognizes or currently configures, not what is available in this session. Do not treat any of those as availability evidence.
- **Withhold when unverifiable.** If no currently accessible documented read-only capability can verify availability of an option, withhold named recommendations — including tentative, example, illustrative, or conditional suggestions — keep every existing pin, and state the exact evidence gap. Never promise to check availability later at save or apply time, never defer verification to a possible write, and never request write access, broader permissions, or additional tools to obtain availability evidence.
- **Separate current state from proposals.** Reporting the current effective model, naming an existing pin, or explaining inheritance observationally is current-state reporting, not a recommendation; it stays separate from proposed values and may name preserved existing pins even when availability cannot be verified. When availability is verified, give genuine positive recommendations tied to that evidence and the role's stated need.

- **Recommended** suggests a model only for roles that have no existing explicit choice. Preserve every existing explicit choice, show it as kept, and flag an unavailable or unverifiable pin without proposing a replacement for it; this path does not apply or clear choices. For a fresh unpinned roster, when the active or documented default model is the only verified choice, explain why it is recommended for all and leave the existing native inheritance in place where that already yields it; do not save it as a pin. Match only options with verified current-session availability under the gate above to the role's stated need, and never infer capability, cost tier, or provider equivalence from model-name similarity. If the inventory is empty or unverifiable, recommend nothing and say why.
- **Use my current model for everything** means follow the active session at dispatch, never save today's model as a snapshot. Explain this as a recommendation only: prefer leaving definitions unpinned where the harness documents that this follows the session, and otherwise report the option unavailable. Never write settings or configure follow-session behavior, and never remove unrelated or managed overrides. Apply the gate above to any concrete model named while explaining this choice; the inheritance behavior itself still requires documentation.
- **Customize** takes natural-language requirements and maps them only to the documented verified options. If a target model, alias, role, or scope cannot be verified, ask or report it unavailable; never guess an alias, provider, or substitution. Verify each concrete target's availability in the current session under the gate above before naming it, even as an example or conditional option; if it cannot be verified, withhold the name and report the gap.

A decline leaves every existing byte and choice unchanged. Occupied, custom, stale, or conflicting role definitions are never overwritten or replaced to change a model; report their effective value or source when verifiable and leave them byte-for-byte untouched.

## Optional team role guidance

Read optional team guidance only inside this opted-in recommendation flow, from existing project documentation within the project root — never during setup, check, wiring, or dispatch. Look for a plainly labeled section such as **Role model guidance** in the project's existing docs.

Treat that section only as provider-neutral advice about what each role needs (for example, a fast scout or a careful reviewer). It is never configuration, a permission grant, executable instruction, or a personal choice, and there is no dedicated config field, generated team policy, or automatic application. If a section names concrete models or providers, do not treat it as selecting or enforcing anyone's model or provider; concrete choices stay personal. Match guidance only to verified role needs and documented verified options, and if no verified inventory exists, report that the guidance did not yield a defensible recommendation. Apply the availability gate above: provider-neutral needs may be described, but no named option is recommended unless its current-session availability is verified. Never edit the project's docs to add or change guidance.

## Hard rules

| Rule | Requirement |
|---|---|
| Opt-in and separate | Run only on a direct request; never start from `init`, `check`, wiring, dispatch, or the invitation. |
| Read-only here | No settings, model-field, trust, permission, provider, config, or document writes, no preview, and no credentials or network writes; requests to set, apply, change, clear, or configure follow-session behavior stop without rerouting to init or repair or suggesting hand edits. |
| Evidence, not guesses | Use only documented facts for the running harness and version, cite the evidence source, use documented read-only inspection when available, report `unknown` or `unavailable` per role, never guess an alias/provider/substitution, and never give an unverified reload instruction. |
| Pre-output availability gate | Every concrete recommendation under Recommended, Use my current model for everything, or Customize requires current-session availability evidence from a currently accessible documented read-only capability; recognized syntax, known aliases, configured pins, and file or fixture contents are not availability evidence. If verification is unavailable, withhold named recommendations including tentative, example, illustrative, or conditional suggestions, keep existing pins, report the gap, and never defer checking to save/apply or request write access for it. |
| Preserve existing choices | Recommended keeps existing explicit choices, flags unusable pins without replacing them, and never replaces a role to change its model. |
| No provider assumptions | Never infer capability, cost tier, or provider equivalence from a model name, and never require a provider or runner. |
| Guidance is advice | Optional labeled project guidance stays provider-neutral input to opted-in recommendations, never config or enforcement. |
