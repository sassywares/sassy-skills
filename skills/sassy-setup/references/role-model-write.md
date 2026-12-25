---
suite: sassy-skills
artifact: reference
generated_by: sassy-setup@0.19.4
---

# Guided role model writes

Read the shared sections in `SKILL.md` first, including `references/harness.md` for the shared harness documentation lookup, or repeat only that needed lookup when following this path independently; never substitute another route's assumptions. This is the opt-in, natural-language path for choosing, applying, changing, or clearing personal role model choices. Inspection and recommendations alone stay read-only in `references/role-models.md`; read this file only when the direct request is to choose, apply, change, or clear a choice, including applying a recommendation or an earlier preview.

This path never runs from `init`, `check`, wiring, dispatch, or the one-line invitation, and never inherits setup's wiring approval. An invitation, an inspection report, a recommendation, or a preview is never approval. A decline, conflict, unsupported scope, stale preview, or unknown mapping writes nothing and is not permission to guess or widen access.

## Establish evidence before proposing a write

Use the same documented-facts discipline as `references/role-models.md`, tied to the running harness and its version and a cited evidence source: installed help or documentation, or official documentation for that version. Establish, without inspecting credentials:

- the running harness and version, the evidence source, and any documented read-only inspection of effective values;
- the documented model option inventory, the native role model field or fields, what an absent field means, every applicable scope, scope precedence, inheritance from the active session or a harness default, fallback behavior, trust gates, availability, and which scopes are verifiably private;
- the harness's documented native way to write the exact model field or choice in the selected private scope, its exact destination, what bytes, permissions, ownership, and metadata it touches, whether that write is a conditional atomic operation on the full approved bytes or revision or a documented exclusion honored by every relevant writer through commit, and the documented refresh and post-write verification path;
- the optional provider-neutral team guidance only as advice when a recommendation was requested, never as configuration, executable instruction, or a personal choice.

Facts that cannot be tied to that harness and version are unverified. Never infer a path, format, precedence, option, alias, capability, provider equivalence, cost tier, or scope from another harness, a model name, or this suite. Never read credential files, secret stores, or provider endpoints, probe a provider, install a runner, or invent a fallback, preference overlay, or per-harness template. No suite preference overlay, generic runner, pinned harness/provider dependency, shipped per-harness template, or invented native fallback is used.

### When a write is safely usable

Write only through the harness's documented native write operation for that exact field and private scope. If no documented write operation exists, a guarded field-level edit to an existing documented native personal settings or model field is acceptable only when all of these hold:

- the field and destination are documented native state in a verifiably private user-wide or private per-project scope; a shared, tracked, managed, ambiguous, or out-of-scope destination is refused, and an unsupported private scope is reported rather than emulated by shadowing a definition or adding a suite overlay. When both a user-wide and a private per-project destination are verified as supported, name both and ask which one the person wants before previewing or writing; never substitute one silently;
- the preview records the exact destination path, role identity, current field value and bytes, permissions, ownership, and metadata; immediately before writing, the exact before state is re-read and compared with that preview, and any difference aborts the write;
- the destination is a normal regular file owned by the current user in a verifiably private scope, not a symbolic link or hard link, and is not tracked by version control; its private permissions and every metadata value that must be preserved are preserved exactly; a group- or world-accessible destination, a link, an ownership or trust change, a mode change, or metadata that cannot be preserved is refused, not repaired by widening or narrowing access;
- the edit adds, changes, or removes only the exact approved model field, including adding an absent model field to an existing approved canonical role, preserves the role's canonical identity and body and every unrelated byte, and commits through a conditional atomic write on the full approved bytes or revision, or under a documented exclusion honored by every relevant writer through commit. An ordinary re-read followed by a rename, a per-file atomic rename alone, an advisory lock that the native writers do not honor, and an unchecked whole-file replacement do not establish that guarantee and are never called safe. Re-inspect the exact after state.

If no documented native write operation with that conditional atomic guarantee or honored exclusion and no such guarded edit is available, stop and refuse the change, name the exact missing operation or fact, and write nothing. A documentation-only native path cannot assert an atomic guarantee: unless the running harness's documentation for its version establishes a conditional atomic write on the full approved bytes or revision or a documented exclusion honored by all relevant writers through commit, stop rather than infer, work around, or invent that capability. Never assume a harness provides such a guarded write; if a representative harness in P3 provides none, record that absence honestly. Never ask the person to hand-edit settings, and never claim an offline fixture or a raw file as proof of dispatch.

### Canonical roles, wiring, and existing pins

Before changing any model choice, resolve the effective definition for each named role. The effective role must be the current canonical role for that name: its identity and body match the bundled canonical asset and it is not missing, stale, custom, conflicting, ambiguous, or unavailable. Never create, replace, rename, refresh, or rewrite a role definition or its body to change a model; report a non-canonical role's effective value or source when verifiable and leave it byte-for-byte untouched with the explicit user route through the harness.

Fresh wiring stays unpinned. Model changes never install, rewire, or replace roles, alter scopes or trust, widen permissions, or touch role bodies. Existing explicit pins stay in force unless the person separately selects that exact change or clear and approves its preview; a wiring repair, setup run, recommendation, or follow-session choice is not that selection. Leave unrelated roles, settings, hooks, config, and project docs untouched.

## Choices and what each means

- **Recommended** proposes verified models only for roles without an existing explicit choice. Preserve every existing explicit choice, keep it out of the change set, and flag an unavailable or unverifiable pin without proposing a replacement. For a fresh unpinned roster whose verified current or default model already covers a role, leave the native inheritance unpinned rather than saving a model field. An empty or unverifiable inventory yields no recommendation and no write.
- **Use my current model for everything** means follow the active session at dispatch, never save today's model as a pin. When the harness documents that leaving definitions unpinned follows the active session, write nothing for already-unpinned roles. Where an existing pin or override prevents that, use only a documented, safely scoped way to follow the session; preview every affected existing choice and obtain explicit approval for changing or clearing it before the write. Never remove unrelated or managed overrides. If following the session is not documented or precedence prevents it, report the option unavailable and why, with no write.
- **Customize** maps natural-language requirements only to documented, verified roles, options, fields, and scopes. If a target model, alias, role, or scope cannot be verified, ask or report it unavailable; never guess an alias, provider, or substitution. Preview every exact field change.
- **Clear** removes only the explicitly selected personal choice through a documented write or guarded edit. Never remove unrelated, shared, project, or managed settings. Re-resolve through the documented refresh and report the resulting effective value and source, which may be a remaining valid native setting such as another scope or harness default rather than the session model.

## Preview, approval, and revalidation

Preflight before any write. Resolve all five canonical roles for an all-role request, and every role in any multi-role request, and establish for each the exact current value and source, proposed value and source, exact model-field change, destination scope and path, permissions, ownership and metadata, whether a documented refresh is needed, and how the result will be verified. If any named role cannot safely reach the requested state — an unknown fact, empty inventory, unsupported or shadowed scope, shared or tracked destination, unsafe permission, link destination, metadata that cannot be preserved, non-canonical or conflicting role, no documented safely usable conditional-atomic write or honored exclusion, or an existing choice that blocks the requested state — make no change at all. Name every blocker and offer a separately approved smaller set; never write the available subset automatically. For Recommended, an existing pin that is kept is not a change target, but an unavailable pin still blocks any request whose requested state requires changing it.

Show a preview with the exact before/after effective choice and source, exact model-field change, destination and scope, what will not change, and any documented refresh step. The preview is not approval and the person's choice of Recommended, follow-session, or Customize is not approval of its writes. Obtain explicit approval for that exact preview. A decline writes nothing. If any role identity, current value, scope, trust, destination, permissions, or evidence changes after approval and before writing, the preview is stale: make no write, show the changed state, and obtain fresh approval.

Immediately before the first write, and again before each following write, revalidate the exact target's canonical role identity and body, current field and bytes, scope, trust, destination, regular-file ownership, links, permissions, and metadata against the approved preview. If anything differs, stop without overwriting the changed state. Revalidation is necessary but not sufficient: it does not make an ordinary check-then-write safe, and the write itself must still use the conditional atomic operation or honored exclusion above. There is no cross-file or cross-scope transaction: do not promise one and do not treat the set as atomic.

## Execute, verify, and report partial results

Write only the approved exact targets, one destination at a time, preserving unrelated bytes, permissions, ownership, and metadata and never replacing a role. After each write, verify the exact resulting field and bytes, mode, ownership, role identity, and body; run the documented refresh when one is documented, then use the documented read-only inspection when available and report what it showed. If no refresh or inspection is documented or available, say the refresh could not be confirmed and report the effective value as unverified; never give an unverified reload instruction. Report the write result and the effective-value verification separately. A role definition on disk or an offline fixture is not proof of what dispatch loads.

If a write fails, a concurrent change appears, or post-write verification fails after any write:

- stop immediately and make no further writes for the set;
- do not claim a transaction, full success, a rollback, or a revert, and do not retry or revert blindly;
- re-inspect every target and report the actual partial result honestly: which exact writes were applied, which failed or were not attempted, which remain unchanged, any concurrent change observed and left intact, and for every canonical role requested or touched its actual current model and source and verification status, including unverified.

A blocked preflight or stale preview leaves every target unchanged and is reported as no write. A retry after an unexpected failure requires fresh inspection, a fresh exact preview, and fresh explicit approval of the remaining changes, at most one failed retry in a bounded session; never overwrite a concurrent change to recover.

## Hard rules

| Rule | Requirement |
|---|---|
| Opt-in and separately approved | Run only on a direct request to choose, apply, change, or clear role models; never start from `init`, `check`, wiring, dispatch, or the invitation, and never inherit setup's wiring approval. Show the exact preview and get explicit approval for that preview before any write. |
| Evidence, not guesses | Use only documented facts for the running harness and version, cite the evidence source, use documented read-only inspection when available, report `unknown` or `unavailable` per role, never guess an alias/provider/substitution, and never give an unverified reload instruction. Refuse when no documented safely usable conditional-atomic write, honored exclusion, or guarded edit exists. |
| Exact guarded writes only | Write only the approved native personal model field in a verifiably private scope, or refuse. Revalidate exact before state immediately before writing, preserve canonical role identity, bodies, permissions, ownership, metadata, and unrelated bytes, use a conditional atomic write on the full approved bytes or revision or a documented exclusion honored by every relevant writer through commit, reject symlinks, hard links, or metadata that cannot be preserved, detect and never overwrite a concurrent change, and never call an ordinary check-then-rename, per-file atomic rename alone, unhonored advisory lock, or unchecked replacement concurrency-safe. |
| All roles before any write | Preflight every named role before the first write; one blocked role cancels the set with no change, names the blocker, and offers only a separately approved smaller set. |
| Existing wiring and pins stand | Keep fresh wiring unpinned and preserve existing pins absent separate explicit selection and approval; never change wiring, trust, permissions, providers, role bodies, config, or documents as part of a model write. |
| Honest partial results | Claim no cross-file transaction; on failure or concurrent change after a write, stop, re-inspect, report the exact actual partial state, and neither roll back nor blind-retry. Clear reports the resulting effective source, which may not be the session model. |
