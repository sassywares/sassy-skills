#!/usr/bin/env bash
# Offline checks for S5 P1/P2 guided role-model setup contract:
#   - prose assertions over the shipped setup, harness, init, role-model,
#     README, and concepts text;
#   - disposable config-surface fixtures proving fresh-init detection and clean
#     check/repeat leave every project file byte-identical and never print the
#     invitation (the guided path is procedural and is not executed here);
#   - P2 prose assertions for the separate write outcome, exact preview and
#     approval, conditional atomic writes or honored exclusions and refusal
#     when absent, regular-file/link/metadata guards, scope choice without
#     silent substitution, all-role preflight, absent model-field addition,
#     pin/wiring preservation, clear-with-source, honest partial per-role
#     model/source verification, and no runner or per-harness template;
#   - disposable P2 fixtures run through a TEST-ONLY contract simulator and
#     generic before/after snapshot verifier (with seeded-incorrect-outcome
#     rejection) covering decline, unsupported/shadowed scope, permissions,
#     tracked destination, symlink, hardlink, unpreservable metadata, changed
#     preview, seeded interleaving after final revalidation before guarded
#     commit via a pure synchronous fixture-state transition, all-role
#     preflight failure, mid-write partial failure with fault injection and
#     per-role model/source verification, clear revealing a remaining native
#     source, absent-field addition, pin preservation, and approved
#     follow-session pin clearing;
#   - an optional --scaffold fixture carrying the runnable Manual QA cases for
#     decline, occupied roles, personal pins, team guidance, unknown
#     capability, and P2 writes.
# Evidence level: offline prose and disposable fixture simulation/verification.
# The simulator lives only in this test's temporary directory; it is not
# product execution, a shipped runner, or live dispatch. Pure text assertions
# are not equivalent to applying a native setting, and no real harness model
# settings, credentials, or dispatch are exercised or proved here.
set -uo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
command -v git >/dev/null 2>&1 || { echo "FAIL: git is required" >&2; exit 2; }
command -v node >/dev/null 2>&1 || { echo "FAIL: node is required" >&2; exit 2; }
[ -d "$REPO/skills/sassy-setup" ] || { echo "FAIL: repo path unresolved: $REPO" >&2; exit 2; }
TMP="$(mktemp -d "${TMPDIR:-/tmp}/sassy-guided.XXXXXX")" || { echo "FAIL: mktemp failed" >&2; exit 2; }
[ -n "$TMP" ] && [ -d "$TMP" ] || { echo "FAIL: temp directory not created" >&2; exit 2; }
trap 'rm -rf "$TMP"' EXIT

pass=0
fails=0
pass() { echo "ok $((++pass)) - $1"; }
fail() { echo "FAIL $((++fails)) - $1${2:+: $2}"; }

SETUP="$REPO/skills/sassy-setup/SKILL.md"
HARNESS="$REPO/skills/sassy-setup/references/harness.md"
INIT="$REPO/skills/sassy-setup/references/init.md"
CHECK="$REPO/skills/sassy-setup/references/check.md"
MODELS="$REPO/skills/sassy-setup/references/role-models.md"
WRITE="$REPO/skills/sassy-setup/references/role-model-write.md"
README="$REPO/README.md"
CONCEPTS="$REPO/docs/concepts.md"
INVITE="If you'd like, I can inspect which models your roles use or suggest options — just ask."

literal() { grep -Fq -- "$2" "$1"; }
has() { # has <name> <file> <literal>
  if literal "$2" "$3"; then pass "$1"; else fail "$1" "missing in $2: $3"; fi
}
lacks() { # lacks <name> <file> <literal>
  if literal "$2" "$3"; then fail "$1" "unexpected in $2: $3"; else pass "$1"; fi
}
lacks_re() { # lacks_re <name> <file> <regex>
  if grep -Eq -- "$3" "$2"; then fail "$1" "unexpected regex in $2: $3"; else pass "$1"; fi
}
lacks_re_i() { # lacks_re_i <name> <file> <regex>
  if grep -Eqi -- "$3" "$2"; then fail "$1" "unexpected case-insensitive regex in $2: $3"; else pass "$1"; fi
}
tree_hash() { # tree_hash <dir>
  find "$1" -type f -not -path '*/.git/*' -exec shasum -a 256 {} + | sort
}
init_repo() { # init_repo <dir> <bare-origin>
  local dir="$1" origin="$2"
  git init --bare -q "$origin" || return 1
  git init -q "$dir" || return 1
  git -C "$dir" config user.email fixture@example.invalid || return 1
  git -C "$dir" config user.name "Fixture" || return 1
  git -C "$dir" remote add origin "$origin" || return 1
}
write_config() { # write_config <dir>
  mkdir -p "$1/.sassywares" || return 1
  printf 'git:\n  repo: origin\n  base_map:\n    "*": main\ncommit:\n  branch: current\n' > "$1/.sassywares/config.yaml"
}
make_wired() { # make_wired <dir> <bare-origin> — a clean vendored, pinned, synced fixture
  local dir="$1" origin="$2"
  init_repo "$dir" "$origin" || return 1
  mkdir -p "$dir/.agents/skills" "$dir/.sassywares" || return 1
  cp -R "$REPO"/skills/* "$dir/.agents/skills/" || return 1
  # shellcheck disable=SC2046
  node "$REPO/tests/hash-lock.mjs" "$dir/.agents/skills" $(ls "$REPO/skills") > "$dir/skills-lock.json" || return 1
  git -C "$dir" add skills-lock.json || return 1
  write_config "$dir" || return 1
  printf '/session/\n/dogfood/reports/\n' > "$dir/.sassywares/.gitignore"
  bash "$REPO/skills/sassy-setup/scripts/detect.sh" --root "$dir" --sync --write >/dev/null 2>&1 || return 1
}
run_check() { # run_check <dir> <out>
  bash "$REPO/skills/sassy-setup/scripts/detect.sh" --root "$1" --check > "$2" 2>&1
}
no_invitation() { # no_invitation <name> <out>
  if literal "$2" "$INVITE" || grep -Eiq 'role model|role-model|guided model|inspect which models' "$2"; then
    fail "$1" "unexpected role-model invitation or route in $(basename "$2")"
  else
    pass "$1"
  fi
}

[ -f "$MODELS" ] || { echo "FAIL: missing $MODELS" >&2; exit 2; }
[ -f "$WRITE" ] || { echo "FAIL: missing $WRITE" >&2; exit 2; }

# --- Shipped prose contract -------------------------------------------------
has "setup routes a direct role-model request to role-models.md" "$SETUP" '`references/role-models.md`'
has "setup separates the guided path from init, check, and wiring" "$SETUP" 'is the guided path, not `init`, `check`, or role wiring'
has "setup says the guided path never inherits wiring approval" "$SETUP" "do not inherit setup's wiring approval"
has "setup separates read-only inspection from the write outcome" "$SETUP" 'inspection and recommendations are read-only in `references/role-models.md`; choosing, applying, changing, or clearing goes through `references/role-model-write.md` with its own exact preview and explicit approval'
has "setup routes guided paths with the shared harness lookup, no other mode reference" "$SETUP" 'Read `references/role-models.md` for an inspect/recommend request, or `references/role-model-write.md` for a choose/apply/change/clear request, plus the shared `references/harness.md` lookup they require; read no other mode reference'
has "setup adds the invitation only after successful initial setup" "$SETUP" 'When this run was the project'\''s first setup'
has "setup forbids the invitation on check, repeat, repair, partial, and failure" "$SETUP" 'Never add it on a `check` run, a repeat or repair `init`, a declined or partial run, or a failed setup; routine checks never prompt.'
has "setup hard rule keeps guided models opt-in, read-only inspected, and separately approved before writes" "$SETUP" '| Guided models are opt-in, inspected read-only, and written only after separate exact approval |'
has "init defines the single optional non-blocking invitation line" "$INIT" "$INVITE"
has "init restricts the invitation to first setup success" "$INIT" "no \`.sassywares/config.yaml\` existed at the start"
has "init says the invitation starts nothing and authorizes no change" "$INIT" 'It is an offer only: it does not start customization, ask for a model, authorize any change, or open a setup approval.'
has "init excludes check, repeat, repair, declined, partial, and failed runs" "$INIT" 'It appears nowhere on a `check` run, a repeat or repair `init`, a declined or partial run, or a failed setup.'
has "init keeps guidance out of init and wiring" "$INIT" 'never run them during init or wiring, and never let wiring approval cover a model choice'
lacks "check reference never carries the invitation" "$CHECK" "$INVITE"
lacks_re "check reference never routes guidance to role models" "$CHECK" 'role-models\.md|role model|guided model'
invite_count="$(grep -Fc -- "$INVITE" "$INIT" || true)"
if [ "$invite_count" -eq 1 ]; then
  pass "init carries the invitation literal exactly once"
else
  fail "init carries the invitation literal exactly once" "count=$invite_count"
fi

has "harness keeps model choices separate from wiring" "$HARNESS" '### Model choices stay separate from wiring'
has "harness routes inspection to role-models.md and writes to role-model-write.md" "$HARNESS" 'for a direct request to choose, apply, change, or clear a role model choice, follow the separate write path in `references/role-model-write.md`'
has "harness keeps guided writes on documented native or guarded exact-field surfaces and refuses when none" "$HARNESS" 'refuse when no such documented safely usable operation or guarded edit exists. An ordinary re-read followed by rename, a per-file atomic rename alone, an advisory lock the native writers do not honor, and an unchecked whole-file replacement are not concurrency-safe.'
has "harness requires conditional atomic write or honored exclusion and honest docs-only/P3 absence" "$HARNESS" 'Model writes use only documented native surfaces or a safely guarded exact-field edit that commits through a conditional atomic write on the full approved bytes or revision, or a documented exclusion honored by every relevant writer through commit'
has "harness rejects docs-only atomic assumption and records P3 absence" "$HARNESS" 'A documentation-only native path cannot assert such an atomic guarantee: unless the harness documents that conditional operation or honored exclusion, stop rather than assume or invent it, and P3 records the absence honestly when a representative harness provides none.'
has "harness guards regular user-owned private files and rejects links/metadata" "$HARNESS" 'Write only to a normal regular user-owned private file; reject symlinks, hard links, and metadata that cannot be preserved.'
has "harness asks which verified private scope without silent substitution" "$HARNESS" 'asking which verified private scope the person wants when both exist and never substituting one silently'
has "harness requires documented model option inventory and precedence" "$HARNESS" "documented option inventory, native role model field, applicable scopes, precedence, inheritance, trust gates, effective source, availability, private scopes, and for a write the documented native write operation or guarded-edit basis and refresh/verification path"
has "harness forbids credentials and cross-harness/provider inference" "$HARNESS" 'never read credentials or infer a provider, alias, capability, or scope from another harness or a model name'
has "harness keeps the existing never-edit-model wiring guard" "$HARNESS" 'Never edit harness settings, trust state, permissions, model, or provider to make a role load.'
has "harness reads team guidance only for requested recommendations" "$HARNESS" 'Read optional provider-neutral team guidance from existing project docs only when recommendations were requested, never as configuration or a permission grant.'

has "role-models is opt-in only" "$MODELS" 'Enter this path only on a direct natural-language request to inspect, recommend, choose, change, or clear role models.'
has "role-models never runs during init, check, wiring, or dispatch" "$MODELS" 'Never run it during `init`, `check`, `wiring`, or dispatch, and never let setup'\''s wiring approval authorize a model change.'
has "role-models treats the invitation as an offer only" "$MODELS" 'An invitation after initial setup is an offer, not a request or permission.'
has "role-models keeps inspection and recommendations read-only" "$MODELS" '**Inspection and recommendations are read-only.** They write no setting, role definition, model field, trust state, permission, provider choice, config key, or project document.'
has "role-models forbids reading credentials and network writes" "$MODELS" 'They read no credential, token, key, auth store, or environment secret, and make no network write.'
has "role-models hands change and clear to the separate write outcome without writing here" "$MODELS" 'When the user asks to apply, change, or clear a choice, do not write on this path: hand off to `references/role-model-write.md` for its combined inspection, preview, separate explicit approval, and write rules. This report is not approval, a recommendation is not approval. Never replace or rewrite a role definition to change its model.'
has "role-models never replaces a role to change a model" "$MODELS" 'Never replace or rewrite a role definition to change its model.'
has "role-models reads shared SKILL sections and the harness lookup" "$MODELS" 'Read the shared sections in `SKILL.md` first, including `references/harness.md` for harness documentation lookup.'
has "role-models requires installed or official documented harness facts" "$MODELS" "from its installed help or documentation, or its official documentation when installed docs are unavailable"
has "role-models identifies running harness/version and evidence source" "$MODELS" 'Identify the running harness and its version and the evidence source you used'
has "role-models treats facts unmatched to harness/version as unverified" "$MODELS" 'treat facts that cannot be tied to that harness and version as unverified'
has "role-models requires harness/version and evidence source in resolution facts" "$MODELS" 'the running harness and its version, and the evidence source (installed help or documentation, or official docs for that version) every other fact came from'
has "role-models requires all resolution facts" "$MODELS" 'the harness'\''s documented model options: the valid identifiers or aliases it lists and how it reports availability'
has "role-models covers role model field and absent-field inheritance" "$MODELS" 'the native role definition format and its documented model field or fields, including what an absent field means'
has "role-models covers all scopes and precedence" "$MODELS" 'every applicable scope — managed, session or command-line, project including nested directories, user, and plugin — and the precedence between them'
has "role-models covers inheritance, default, fallback, and documented reload" "$MODELS" 'inheritance from the active session or a harness default, fallback behavior, and any documented refresh or reload step for this harness and version — report it only when documented and never give an unverified reload instruction'
has "role-models distinguishes private from shared/tracked/managed scopes" "$MODELS" 'which scopes are verifiably private versus shared, tracked, or managed, and what trust or other gate applies'
has "role-models uses documented read-only inspection when available" "$MODELS" 'the harness'\''s documented read-only way to inspect the effective value or option inventory, if one exists — use it whenever available and report what it showed, or state that none is documented or the effective value cannot be verified for this run'
has "role-models reports harness/version, evidence source, and read-only inspection" "$MODELS" 'name the running harness and version, the evidence source, and any documented read-only inspection used (and what it showed) or why none was available'
has "role-models never gives an unverified reload instruction" "$MODELS" 'Any refresh or reload step is reported only when the running harness'\''s documentation for its version states it; never hand out an unverified reload instruction.'
has "role-models forbids credential stores, provider probes, extra runners, and invented fallbacks" "$MODELS" 'Do not inspect credential files, secret stores, or provider endpoints. Do not probe a provider, install a runner, or invent a fallback.'
has "role-models resolves all five canonical roles independently" "$MODELS" 'For each of the five canonical roles — `scout`, `worker`, `reviewer`, `simplifier`, and `validator` — resolve the effective model and its source independently'
has "role-models requires effective value or unknown" "$MODELS" 'the model the harness'\''s documented resolution puts in force, or `unknown` when the documented facts do not establish it'
has "role-models requires the exact documented source or inherited/default" "$MODELS" 'the exact documented layer, scope, file, or key that supplies the value, or that it is inherited from the session or a harness default'
has "role-models requires pin status and preserves existing explicit choices" "$MODELS" 'whether the value is an explicit choice on the role or its settings, an inherited value, or an unavailable or unverifiable pin. Preserve every existing explicit choice.'
has "role-models never claims file contents or fixtures prove dispatch" "$MODELS" 'Never present file contents or an offline fixture as proof of what dispatch loads.'
has "role-models fails closed per role on any missing fact" "$MODELS" 'If any fact needed for a role cannot be established — discovery, the option inventory, inheritance, precedence, a usable scope, trust, capability, or availability — report the exact missing fact and that role'\''s model or source as `unknown` or `unavailable`. Fail closed **per role**'
has "role-models rejects speculative choices from an empty or unverifiable inventory" "$MODELS" 'An empty or unverifiable option inventory cannot authorize a speculative choice.'
has "role-models reports only documented user-wide and safe private project scopes" "$MODELS" 'a per-project personal scope only where the harness documents a safe private local scope'
has "role-models reports unsupported scopes instead of emulating or shadowing" "$MODELS" 'Report an unsupported scope plainly instead of emulating it, shadowing a native definition, adding a suite preference overlay or runner, or widening trust.'
has "role-models asks between user-wide and per-project destinations" "$MODELS" 'name both and ask which one the person wants before any later write; never substitute one silently'
has "role-models keeps concrete choices personal and outside Git" "$MODELS" 'Concrete choices stay personal and outside Git.'
has "role-models separates current and proposed reports" "$MODELS" 'Present one compact report with two clearly separated parts:'
has "role-models never mixes proposed values into current" "$MODELS" 'Never mix proposed values into the current column.'
has "role-models offers Recommended, Use my current model for everything, and Customize" "$MODELS" 'present the three natural-language choices — **Recommended**, **Use my current model for everything**, and **Customize**'
has "role-models recommends only for roles without explicit choice" "$MODELS" 'suggests a model only for roles that have no existing explicit choice. Preserve every existing explicit choice'
has "role-models flags unavailable pin without replacing it in Recommended" "$MODELS" 'flag an unavailable or unverifiable pin without proposing a replacement for it'
has "role-models leaves native inheritance in place for fresh unpinned roster" "$MODELS" 'leave the existing native inheritance in place where that already yields it; do not save it as a pin'
has "role-models forbids inferring capability, cost, or provider equivalence from names" "$MODELS" 'never infer capability, cost tier, or provider equivalence from model-name similarity'
has "role-models follow-session means dispatch time not saved snapshot" "$MODELS" 'follow the active session at dispatch, never save today'\''s model as a snapshot'
has "role-models reports follow-session unavailable when undocumented" "$MODELS" 'otherwise use only a documented, safely scoped way to follow it, or report the option unavailable'
has "role-models Customize maps only to verified options and never guesses" "$MODELS" 'takes natural-language requirements and maps them only to the documented verified options. If a target model, alias, role, or scope cannot be verified, ask or report it unavailable; never guess an alias, provider, or substitution.'
has "role-models decline leaves every existing byte and choice unchanged" "$MODELS" 'A decline leaves every existing byte and choice unchanged.'
has "role-models leaves occupied, custom, stale, or conflicting roles untouched" "$MODELS" 'Occupied, custom, stale, or conflicting role definitions are never overwritten or replaced to change a model; report their effective value or source when verifiable and leave them byte-for-byte untouched.'
has "role-models reads optional guidance only in opted-in recommendations" "$MODELS" 'Read optional team guidance only inside this opted-in recommendation flow, from existing project documentation within the project root — never during setup, check, wiring, or dispatch.'
has "role-models names the plainly labeled Role model guidance section" "$MODELS" 'plainly labeled section such as **Role model guidance**'
has "role-models keeps guidance provider-neutral advice only" "$MODELS" 'Treat that section only as provider-neutral advice about what each role needs'
has "role-models denies guidance config, permission, instruction, or enforcement" "$MODELS" 'It is never configuration, a permission grant, executable instruction, or a personal choice, and there is no dedicated config field, generated team policy, or automatic application.'
has "role-models refuses concrete model/provider assignments in team docs" "$MODELS" 'If a section names concrete models or providers, do not treat it as selecting or enforcing anyone'\''s model or provider; concrete choices stay personal.'
has "role-models does not edit project docs for guidance" "$MODELS" 'Never edit the project'\''s docs to add or change guidance.'
has "role-models has a read-only inspection hard-rule row routing writes separately" "$MODELS" '| Read-only inspection | No settings, model-field, trust, permission, provider, config, or document writes on this inspection/recommendation path; no credentials or network writes. Choosing, changing, or clearing switches to `references/role-model-write.md` and its separate explicit approval. |'
has "role-models hard rule requires evidence, read-only inspection, and no unverified reload" "$MODELS" 'Use only documented facts for the running harness and version, cite the evidence source, use documented read-only inspection when available, report `unknown` or `unavailable` per role, never guess an alias/provider/substitution, and never give an unverified reload instruction.'
has "role-models forbids guessed aliases, providers, or substitutions" "$MODELS" 'never guess an alias, provider, or substitution'
lacks_re_i "role-models carries no harness or provider names case-insensitively" "$MODELS" '(^|[^[:alnum:]_])(claude|codex|openai|anthropic|gemini|gpt[0-9a-z.-]*|llama|mistral|deepseek|copilot|chatgpt|openrouter|ollama|pi)([^[:alnum:]_]|$)'
lacks_re "role-models carries no hard-coded slash command" "$MODELS" '(^|[[:space:]`(])/(sassy-[a-z0-9-]+|agents|reload|plugins?|skills|commands|mcp)\b'

# --- P2 write-path prose contract -------------------------------------------
has "write ref is opt-in and never inherits setup approval" "$WRITE" 'This path never runs from `init`, `check`, wiring, dispatch, or the one-line invitation, and never inherits setup'\''s wiring approval.'
has "write ref treats invitation, report, recommendation, and preview as non-approval" "$WRITE" 'An invitation, an inspection report, a recommendation, or a preview is never approval.'
has "write ref refuses under decline, conflict, unsupported scope, stale preview, or unknown mapping" "$WRITE" 'A decline, conflict, unsupported scope, stale preview, or unknown mapping writes nothing and is not permission to guess or widen access.'
has "write ref requires harness/version and cited evidence" "$WRITE" 'tied to the running harness and its version and a cited evidence source: installed help or documentation, or official documentation for that version'
has "write ref requires documented write operation and refresh/verification facts" "$WRITE" 'the harness'\''s documented native way to write the exact model field or choice in the selected private scope, its exact destination, what bytes, permissions, ownership, and metadata it touches, whether that write is a conditional atomic operation on the full approved bytes or revision or a documented exclusion honored by every relevant writer through commit, and the documented refresh and post-write verification path'
has "write ref forbids credentials and cross-harness/model inference" "$WRITE" 'Never infer a path, format, precedence, option, alias, capability, provider equivalence, cost tier, or scope from another harness, a model name, or this suite.'
has "write ref allows documented native write or guarded exact-field edit" "$WRITE" 'Write only through the harness'\''s documented native write operation for that exact field and private scope. If no documented write operation exists, a guarded field-level edit to an existing documented native personal settings or model field is acceptable only when all of these hold'
has "write ref asks which verified private scope when both are supported" "$WRITE" 'When both a user-wide and a private per-project destination are verified as supported, name both and ask which one the person wants before previewing or writing; never substitute one silently'
has "write ref requires conditional atomic write or honored exclusion" "$WRITE" 'commits through a conditional atomic write on the full approved bytes or revision, or under a documented exclusion honored by every relevant writer through commit. An ordinary re-read followed by a rename, a per-file atomic rename alone, an advisory lock that the native writers do not honor, and an unchecked whole-file replacement do not establish that guarantee and are never called safe.'
has "write ref permits adding an absent model field to an existing canonical role" "$WRITE" 'including adding an absent model field to an existing approved canonical role'
has "write ref guards regular user-owned private files and rejects links/metadata" "$WRITE" 'the destination is a normal regular file owned by the current user in a verifiably private scope, not a symbolic link or hard link, and is not tracked by version control; its private permissions and every metadata value that must be preserved are preserved exactly'
has "write ref stops when docs-only native path has no conditional atomic guarantee" "$WRITE" 'If no documented native write operation with that conditional atomic guarantee or honored exclusion and no such guarded edit is available, stop and refuse the change, name the exact missing operation or fact, and write nothing. A documentation-only native path cannot assert an atomic guarantee'
has "write ref forbids inventing atomic capability and requires P3 honest absence" "$WRITE" 'stop rather than infer, work around, or invent that capability. Never assume a harness provides such a guarded write; if a representative harness in P3 provides none, record that absence honestly.'
has "write ref refuses shared/tracked/managed/ambiguous/out-of-scope and shadowing" "$WRITE" 'a shared, tracked, managed, ambiguous, or out-of-scope destination is refused, and an unsupported private scope is reported rather than emulated by shadowing a definition or adding a suite overlay'
has "write ref revalidates exact preview before write" "$WRITE" 'immediately before writing, the exact before state is re-read and compared with that preview, and any difference aborts the write'
has "write ref refuses tracked and unsafe permission destinations without widening" "$WRITE" 'the destination is a normal regular file owned by the current user in a verifiably private scope, not a symbolic link or hard link, and is not tracked by version control; its private permissions and every metadata value that must be preserved are preserved exactly; a group- or world-accessible destination, a link, an ownership or trust change, a mode change, or metadata that cannot be preserved is refused, not repaired by widening or narrowing access'
has "write ref preserves canonical identity/body/unrelated bytes and detects concurrency" "$WRITE" 'the edit adds, changes, or removes only the exact approved model field, including adding an absent model field to an existing approved canonical role, preserves the role'\''s canonical identity and body and every unrelated byte, and commits through a conditional atomic write on the full approved bytes or revision, or under a documented exclusion honored by every relevant writer through commit.'
has "write ref refuses when no documented operation or guarded edit exists" "$WRITE" 'If no documented native write operation with that conditional atomic guarantee or honored exclusion and no such guarded edit is available, stop and refuse the change, name the exact missing operation or fact, and write nothing.'
has "write ref forbids hand edits, and fixture dispatch claims" "$WRITE" 'Never ask the person to hand-edit settings, and never claim an offline fixture or a raw file as proof of dispatch.'
has "write ref routes independently via shared harness lookup or repeat" "$WRITE" 'including `references/harness.md` for the shared harness documentation lookup, or repeat only that needed lookup when following this path independently; never substitute another route'\''s assumptions.'
has "write ref requires current canonical role before model change" "$WRITE" 'The effective role must be the current canonical role for that name: its identity and body match the bundled canonical asset and it is not missing, stale, custom, conflicting, ambiguous, or unavailable.'
has "write ref forbids role replacement/identity/body changes" "$WRITE" 'Never create, replace, rename, refresh, or rewrite a role definition or its body to change a model'
has "write ref preserves unpinned wiring and existing pins absent separate selection" "$WRITE" 'Fresh wiring stays unpinned. Model changes never install, rewire, or replace roles, alter scopes or trust, widen permissions, or touch role bodies. Existing explicit pins stay in force unless the person separately selects that exact change or clear and approves its preview; a wiring repair, setup run, recommendation, or follow-session choice is not that selection.'
has "write ref Recommended preserves pins and flags unavailable without replacement" "$WRITE" 'proposes verified models only for roles without an existing explicit choice. Preserve every existing explicit choice, keep it out of the change set, and flag an unavailable or unverifiable pin without proposing a replacement.'
has "write ref leaves fresh native inheritance unpinned" "$WRITE" 'leave the native inheritance unpinned rather than saving a model field.'
has "write ref follow-session follows active session not snapshot" "$WRITE" 'means follow the active session at dispatch, never save today'\''s model as a pin.'
has "write ref follow-session leaves already-unpinned roles alone" "$WRITE" 'When the harness documents that leaving definitions unpinned follows the active session, write nothing for already-unpinned roles.'
has "write ref follow-session previews and approves affected pins" "$WRITE" 'preview every affected existing choice and obtain explicit approval for changing or clearing it before the write. Never remove unrelated or managed overrides.'
has "write ref follow-session unavailable without documented precedence" "$WRITE" 'If following the session is not documented or precedence prevents it, report the option unavailable and why, with no write.'
has "write ref Customize maps only verified options and never guesses" "$WRITE" 'maps natural-language requirements only to documented, verified roles, options, fields, and scopes. If a target model, alias, role, or scope cannot be verified, ask or report it unavailable; never guess an alias, provider, or substitution.'
has "write ref clear removes only explicit personal choice" "$WRITE" 'Clear** removes only the explicitly selected personal choice through a documented write or guarded edit. Never remove unrelated, shared, project, or managed settings.'
has "write ref clear reports remaining effective source not necessarily session" "$WRITE" 'Re-resolve through the documented refresh and report the resulting effective value and source, which may be a remaining valid native setting such as another scope or harness default rather than the session model.'
has "write ref all-role preflights all five before any write and blocks on any blocker" "$WRITE" 'Resolve all five canonical roles for an all-role request, and every role in any multi-role request'
has "write ref preflight blockers cause no change and only separately approved smaller set" "$WRITE" 'make no change at all. Name every blocker and offer a separately approved smaller set; never write the available subset automatically.'
has "write ref preview includes before/after source field destination refresh" "$WRITE" 'Show a preview with the exact before/after effective choice and source, exact model-field change, destination and scope, what will not change, and any documented refresh step.'
has "write ref selection is not approval and exact preview approval is required" "$WRITE" 'The preview is not approval and the person'\''s choice of Recommended, follow-session, or Customize is not approval of its writes. Obtain explicit approval for that exact preview.'
has "write ref changed state stales preview with no write and fresh approval" "$WRITE" 'the preview is stale: make no write, show the changed state, and obtain fresh approval.'
has "write ref revalidates before each write and stops on difference" "$WRITE" 'Immediately before the first write, and again before each following write, revalidate the exact target'\''s canonical role identity and body, current field and bytes, scope, trust, destination, regular-file ownership, links, permissions, and metadata against the approved preview. If anything differs, stop without overwriting the changed state. Revalidation is necessary but not sufficient: it does not make an ordinary check-then-write safe, and the write itself must still use the conditional atomic operation or honored exclusion above.'
has "write ref denies cross-file transaction" "$WRITE" 'There is no cross-file or cross-scope transaction: do not promise one and do not treat the set as atomic.'
has "write ref verifies exact after and documented refresh separately" "$WRITE" 'After each write, verify the exact resulting field and bytes, mode, ownership, role identity, and body; run the documented refresh when one is documented, then use the documented read-only inspection when available and report what it showed.'
has "write ref reports unverified when refresh/inspection unavailable" "$WRITE" 'If no refresh or inspection is documented or available, say the refresh could not be confirmed and report the effective value as unverified; never give an unverified reload instruction.'
has "write ref reports write result and effective verification separately" "$WRITE" 'Report the write result and the effective-value verification separately. A role definition on disk or an offline fixture is not proof of what dispatch loads.'
has "write ref failure stops further writes and forbids transaction/full/rollback/revert claims" "$WRITE" 'stop immediately and make no further writes for the set'
has "write ref failure forbids cross-file transaction/full success/rollback/revert/blind retry" "$WRITE" 'do not claim a transaction, full success, a rollback, or a revert, and do not retry or revert blindly'
has "write ref failure re-inspects and reports exact partial state" "$WRITE" 're-inspect every target and report the actual partial result honestly: which exact writes were applied, which failed or were not attempted, which remain unchanged, any concurrent change observed and left intact, and for every canonical role requested or touched its actual current model and source and verification status, including unverified.'
has "write ref retry needs fresh preview/approval at most one failed retry" "$WRITE" 'A retry after an unexpected failure requires fresh inspection, a fresh exact preview, and fresh explicit approval of the remaining changes, at most one failed retry in a bounded session; never overwrite a concurrent change to recover.'
has "write ref hard rule forbids suite overlay/runner/pinned dependency/per-harness template" "$WRITE" 'No suite preference overlay, generic runner, pinned harness/provider dependency, shipped per-harness template, or invented native fallback is used.'
has "write ref hard rule keeps exact guarded writes without calling racy checks safe" "$WRITE" 'Write only the approved native personal model field in a verifiably private scope, or refuse. Revalidate exact before state immediately before writing, preserve canonical role identity, bodies, permissions, ownership, metadata, and unrelated bytes, use a conditional atomic write on the full approved bytes or revision or a documented exclusion honored by every relevant writer through commit, reject symlinks, hard links, or metadata that cannot be preserved, detect and never overwrite a concurrent change, and never call an ordinary check-then-rename, per-file atomic rename alone, unhonored advisory lock, or unchecked replacement concurrency-safe.'
has "write ref hard rule keeps wiring/pins and forbids unrelated writes" "$WRITE" 'Keep fresh wiring unpinned and preserve existing pins absent separate explicit selection and approval; never change wiring, trust, permissions, providers, role bodies, config, or documents as part of a model write.'
has "write ref hard rule reports honest partial results" "$WRITE" 'Claim no cross-file transaction; on failure or concurrent change after a write, stop, re-inspect, report the exact actual partial state, and neither roll back nor blind-retry. Clear reports the resulting effective source, which may not be the session model.'
lacks_re_i "write ref carries no harness or provider names case-insensitively" "$WRITE" '(^|[^[:alnum:]_])(claude|codex|openai|anthropic|gemini|gpt[0-9a-z.-]*|llama|mistral|deepseek|copilot|chatgpt|openrouter|ollama|pi)([^[:alnum:]_]|$)'
lacks_re "write ref carries no hard-coded slash command" "$WRITE" '(^|[[:space:]`(])/(sassy-[a-z0-9-]+|agents|reload|plugins?|skills|commands|mcp)\b'
lacks_re "write ref ships no per-harness destination/command table" "$WRITE" '(\.claude/|\.codex/|\.config/|~/\.[a-z]|model: *[a-z0-9-]+/[a-z0-9-]+)'

has "README describes guided write exact preview/approval and refusal without safe surface" "$README" 'It writes only through the running harness'\''s documented native surface in a verifiably private scope — or a guarded exact-field edit when no native write operation exists — that commits through a conditional atomic write on the full approved bytes or revision, or a documented exclusion honored by every relevant writer through commit, and refuses when no such documented safely usable operation or guarded edit exists.'
has "README denies racy checks/renames/locks and docs-only atomic assumption with honest P3 absence" "$README" 'An ordinary re-read followed by rename, a per-file atomic rename alone, an advisory lock the native writers do not honor, and an unchecked replacement are never called concurrency-safe; a documentation-only native path cannot assert that guarantee, so absent documented conditional atomic behavior or such an exclusion it stops, and P3 must record any such absence honestly.'
has "README guards regular user-owned file and asks between verified scopes" "$README" 'It writes only a normal regular user-owned private file and refuses symlinks, hard links, or metadata it cannot preserve. When both a user-wide and a private per-project scope are verified supported it asks which one you want and never substitutes one silently.'
has "README preserves role identity/bodies/permissions/ownership/metadata/bytes/wiring/pins" "$README" 'It preserves canonical role identity and bodies, permissions, ownership, metadata, unrelated bytes, unpinned wiring, and existing pins absent separate explicit selection, and never replaces a role to change its model.'
has "README all-role preflight blocks with no change and smaller-set offer" "$README" 'All named roles, all five for an all-role request, are preflighted before any write: one blocked role makes no change, names the blocker, and offers only a separately approved smaller set.'
has "README stale/decline/conflict/unsupported/shadowed/tracked/unsafe writes nothing" "$README" 'A stale preview, decline, conflict, unsupported or shadowed scope, tracked or shared destination, unsafe permissions, link, or metadata that cannot be preserved writes nothing.'
has "README revalidates before writing and never overwrites concurrent change" "$README" 'Immediately before writing it revalidates the exact before state and stops rather than overwrite a concurrent change.'
has "README no cross-file transaction and honest partial without rollback/blind retry" "$README" 'There is no cross-file transaction: on a failed or unexpected partial write it stops, re-inspects, and reports the exact actual result without rolling back or retrying blindly, and asks fresh approval for any retry.'
has "README write and verification separate with unverified claim" "$README" 'The write result and effective-value verification are reported separately; if verification is not possible the effective value is reported unverified, never as a proven dispatch result.'
has "README clear reports resulting effective source" "$README" 'Clearing removes only the explicitly selected personal choice and reports the resulting effective source, which may be another valid native setting rather than the session model.'
has "README forbids suite overlay/runner/pinned dependency/per-harness template" "$README" 'No suite preference overlay, generic runner, pinned harness or provider dependency, shipped per-harness template, or invented native fallback is used; there are no credential reads and no real settings writes in offline tests.'

has "concepts defines the guided write outcome" "$CONCEPTS" 'A **guided model write** is the separate, explicitly approved path for choosing, applying, changing, or clearing personal role model choices through the running harness'\''s documented native surfaces or a guarded exact-field edit in a verifiably private scope.'
has "concepts requires conditional atomic or honored exclusion and denies racy checks" "$CONCEPTS" 'It requires a conditional atomic write on the full approved bytes or revision or a documented exclusion honored by every relevant writer through commit, refuses when no documented safely usable operation or guarded edit with that guarantee exists, and never treats an ordinary re-read followed by rename, a per-file atomic rename alone, an advisory lock the native writers do not honor, or an unchecked whole-file replacement as concurrency-safe.'
has "concepts stops on docs-only atomic assumption and requires honest P3 absence" "$CONCEPTS" 'A documentation-only native path cannot assert an atomic guarantee; absent that documented operation or exclusion it stops rather than assume or invent one, and P3 records any absence honestly.'
has "concepts guards regular user-owned file and asks between verified scopes" "$CONCEPTS" 'It writes only a normal regular user-owned private file and refuses symlinks, hard links, or metadata it cannot preserve; when both verified private scopes exist it asks which one the person wants and never substitutes silently.'
has "concepts previews/revalidates/preserves identity/body/permissions/ownership/metadata/bytes/wiring/pins" "$CONCEPTS" 'It previews the exact before/after effective choice and source, model-field change, destination, scope, and any documented refresh; requires explicit approval of that preview separate from setup or wiring approval; revalidates exact role identity, current state, scope, trust, destination, regular-file ownership, links, permissions, and metadata immediately before writing; preserves canonical role identity, bodies, permissions, ownership, metadata, unrelated bytes, unpinned wiring, and existing pins absent separate selection; and never replaces a role to change its model.'
has "concepts all-role preflight blocks on one blocker" "$CONCEPTS" 'All named roles, all five for an all-role request, are preflighted before any write, so one blocker cancels the set with no change, names the blocker, and offers only a separately approved smaller set.'
has "concepts no cross-file transaction honest partial no rollback/blind retry or concurrency overwrite" "$CONCEPTS" 'There is no cross-file transaction: an unexpected failure or concurrent change after a write stops the run, which re-inspects and reports the exact actual partial result without rollback or blind retry, and never overwrites a concurrent change.'
has "concepts separates write from verification and clear reports effective source" "$CONCEPTS" 'The write outcome and effective-value verification are reported separately, with an unconfirmed refresh or unverifiable effective value reported as unverified; a raw file or offline fixture is never proof of dispatch. Clearing removes only the explicitly selected personal choice and reports the resulting effective source, which may be a remaining valid native setting rather than the session model.'
has "concepts forbids overlay/runner/pinned dependency/per-harness template" "$CONCEPTS" 'no suite preference overlay, runner, pinned harness/provider dependency, shipped per-harness template, or invented native fallback is used.'

has "README carry the one-line invitation literal" "$README" "$INVITE"
has "README lists the Role model guidance section" "$README" '### Role model guidance'
has "README says the invitation follows successful initial setup only" "$README" 'After a successful initial setup — a first setup that wired the project cleanly, never a check, repeat, repair, declined or partial run, or a failed run — `sassy-setup` ends with one optional, non-blocking line'
has "README requires running harness/version and evidence source" "$README" 'It identifies the running harness and version, cites the evidence source for its facts, and uses the harness'\''s documented read-only inspection when available'
has "README never gives an unverified reload instruction" "$README" 'never as an unverified reload instruction'
has "README separates guided role-model requests from init and wiring" "$README" 'takes the guided path in `sassy-setup` rather than init, check, or role wiring, and never inherits setup'\''s wiring approval'
has "README says inspection and recommendations are read-only" "$README" 'Inspection and recommendations are **read-only**'
has "README names effective model/source or unknown/unavailable" "$README" 'the effective model and the documented source that supplies it'
has "README says fail closed per role and no speculative inventory choice" "$README" 'It fails closed per role: one unknown fact makes that role'\''s unsupported parts unavailable without blocking honest reporting of the others, and an empty or unverifiable option inventory yields no speculative choice.'
has "README names the three natural-language recommendation choices" "$README" '**Recommended**, **Use my current model for everything**, or **Customize**'
has "README preserves existing choices and does not replace unavailable pins" "$README" 'preserves every existing choice, flags an unavailable or unverifiable existing pin without proposing a replacement for it'
has "README separates current and proposed and makes a recommendation not a write" "$README" 'Current and proposed values are always reported separately.'
has "README routes writes through separate exact preview and explicit approval" "$README" "it shows the exact before/after effective choice and source, model-field change, private destination and scope, what will not change, and any documented refresh step, then requires explicit approval of that exact preview separate from setup's wiring approval."
has "README describes optional provider-neutral labeled team guidance" "$README" 'plainly labeled `Role model guidance`'
has "README denies team guidance config/permission/assignment roles" "$README" 'never during setup or check, and is advice only: not configuration, a permission grant, or a concrete model or provider assignment, with no dedicated config key or generated team policy'
has "concepts defines Guided model setup" "$CONCEPTS" '## Guided model setup'
has "concepts keeps guidance out of init/check/wiring/dispatch/invitation" "$CONCEPTS" 'It runs only on a direct request — never during init, check, wiring, dispatch, or from the invitation, and it never inherits setup'\''s wiring approval.'
has "concepts requires running harness/version, evidence source, and read-only inspection" "$CONCEPTS" 'It identifies the running harness and version, cites the evidence source, and uses a documented read-only inspection when available'
has "concepts never gives an unverified reload instruction" "$CONCEPTS" 'never as an unverified reload instruction'
has "concepts records one optional non-blocking invitation after successful initial setup" "$CONCEPTS" 'A successful initial setup ends with one optional, non-blocking one-line invitation to ask'
has "concepts defines Role model guidance as optional project-doc advice" "$CONCEPTS" '**Role model guidance** is an optional, plainly labeled section in a project'\''s existing docs carrying provider-neutral advice about what each role needs.'
has "concepts denies concrete assignment or config from guidance" "$CONCEPTS" 'there is no dedicated config key or generated team policy, and a model or provider named in it selects and enforces nothing'

# --- Disposable config-surface fixtures (no live harness execution) --------
# These exercise only the shipped config check and detection proposal surfaces.
# They prove fresh-init detection and clean check/repeat leave every project
# file byte-identical and never print the invitation. The guided path is
# procedural: decline, occupied roles, personal pins, team guidance, and
# unknown capability are Manual QA cases in --scaffold, not proven here.

# 1. Fresh-init detection proposal writes nothing and never invites.
F1="$TMP/fixture-init"
init_repo "$F1" "$TMP/origin-init.git" || { echo "FAIL: init fixture bootstrap" >&2; exit 2; }
before="$(tree_hash "$F1")"
rc=0
bash "$REPO/skills/sassy-setup/scripts/detect.sh" --root "$F1" > "$TMP/init.out" 2>&1 || rc=$?
after="$(tree_hash "$F1")"
if [ "$rc" -eq 0 ]; then pass "fresh-init detection proposal exits 0"; else fail "fresh-init detection proposal exits 0" "exit $rc: $(cat "$TMP/init.out")"; fi
if [ "$before" = "$after" ]; then pass "fresh-init proposal leaves every file untouched"; else fail "fresh-init proposal leaves every file untouched"; fi
no_invitation "fresh-init fixture prints no role-model invitation" "$TMP/init.out"

# 2. Clean wired fixture: check and repeat exit 0, no write, same output, no invitation.
F2="$TMP/fixture-check-repeat"
make_wired "$F2" "$TMP/origin-check.git" || { echo "FAIL: check fixture bootstrap" >&2; exit 2; }
printf '%s\n' '---' 'name: scout' 'description: fixture custom role' '---' 'CUSTOM_ROLE_MARKER_7f3a' > "$F2/fixture-role.md"
before="$(tree_hash "$F2")"
rc1=0; run_check "$F2" "$TMP/check1.out" || rc1=$?
mid="$(tree_hash "$F2")"
rc2=0; run_check "$F2" "$TMP/check2.out" || rc2=$?
after="$(tree_hash "$F2")"
if [ "$rc1" -eq 0 ] && [ "$rc2" -eq 0 ] && grep -q 'config matches the tree' "$TMP/check1.out"; then
  pass "clean check and repeat exit 0 with a clean verdict"
else
  fail "clean check and repeat exit 0 with a clean verdict" "exit $rc1/$rc2: $(cat "$TMP/check1.out")"
fi
if [ "$before" = "$mid" ] && [ "$mid" = "$after" ]; then pass "check and repeat leave every project file untouched"; else fail "check and repeat leave every project file untouched"; fi
if [ "$(cat "$TMP/check1.out")" = "$(cat "$TMP/check2.out")" ]; then pass "repeat check output is unchanged"; else fail "repeat check output is unchanged"; fi
no_invitation "check fixture prints no role-model invitation" "$TMP/check1.out"
no_invitation "repeat check fixture prints no role-model invitation" "$TMP/check2.out"

# 3. Whole-tree check non-mutation with pre-existing role, personal-choice, doc, and
#    unknown-capability files present (the guided path is not exercised here).
F3="$TMP/fixture-boundaries"
make_wired "$F3" "$TMP/origin-boundaries.git" || { echo "FAIL: boundaries fixture bootstrap" >&2; exit 2; }
mkdir -p "$F3/home" "$F3/native-user-roles" "$F3/project-roles" "$F3/docs"
printf '%s\n' '{"fixture":"existing-personal-choice","note":"must stay byte-identical"}' > "$F3/fixture-personal-model-settings.json"
printf '%s\n' '---' 'name: scout' 'description: occupied existing user role' '---' 'OCCUPIED_USER_SCOUT_91c2' > "$F3/native-user-roles/scout.md"
printf '%s\n' '---' 'name: worker' 'description: occupied existing project role' '---' 'OCCUPIED_PROJECT_WORKER_44ad' > "$F3/project-roles/worker.md"
printf '%s\n' '---' 'name: reviewer' 'description: stale/conflicting existing role' '---' 'CONFLICTING_REVIEWER_e08f' > "$F3/project-roles/reviewer.md"
printf '%s\n' '# Project docs' '' '## Role model guidance' '' 'Scouts should be fast; reviewers should be careful.' '' 'No capability or provider is assumed.' > "$F3/docs/team.md"
printf '%s\n' 'No installed harness model documentation is present in this fixture.' > "$F3/docs/unknown-capability.txt"
before="$(tree_hash "$F3")"
rc3=0
HOME="$F3/home" run_check "$F3" "$TMP/boundaries.out" || rc3=$?
after="$(tree_hash "$F3")"
if [ "$rc3" -eq 0 ] && grep -q 'config matches the tree' "$TMP/boundaries.out"; then pass "check on the boundary fixture exits 0 clean"; else fail "check on the boundary fixture exits 0 clean" "exit $rc3: $(cat "$TMP/boundaries.out")"; fi
if [ "$before" = "$after" ]; then
  pass "check leaves pre-existing role, personal-choice, team-doc, and unknown-capability files byte-identical across the whole tree"
else
  fail "check leaves pre-existing role, personal-choice, team-doc, and unknown-capability files byte-identical across the whole tree"
fi
no_invitation "boundaries fixture check prints no role-model invitation" "$TMP/boundaries.out"

# --- P2 disposable fixture simulator + generic snapshot verifier -----------
# Evidence level: TEST-ONLY offline fixture simulation and before/after
# snapshot verification. The temporary simulator models the written contract's
# guards against disposable files; it is NOT shipped, NOT product execution,
# NOT a native harness write, and NOT live dispatch proof. Text assertions
# above cannot prove a real native setting took effect either.
cat > "$TMP/p2-fixtures.mjs" <<'NODE'
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { spawnSync } from 'node:child_process';

const ROOT = process.argv[2];
const ROLES = ['scout', 'worker', 'reviewer', 'simplifier', 'validator'];
let pass = 0, fails = 0;
const ok = (name) => { pass++; console.log(`ok ${name}`); };
const fail = (name, detail) => { fails++; console.log(`FAIL ${name}${detail ? `: ${detail}` : ''}`); };
const sha = (text) => crypto.createHash('sha256').update(text).digest('hex');
const FRONTMATTER_RE = /^---\n([\s\S]*?)\n---\n([\s\S]*)$/;
const body = (role) => `CANONICAL ${role.toUpperCase()} BODY\n`;
const roleFile = (role, model) =>
  `---\nname: ${role}\ndescription: canonical ${role} fixture role\n` +
  (model !== null && model !== undefined ? `model: ${model}\n` : '') +
  `---\n${body(role)}`;

function snapshot(dir) {
  const out = {};
  function walk(rel) {
    const abs = path.join(dir, rel);
    for (const ent of fs.readdirSync(abs, { withFileTypes: true })) {
      if (ent.name === '.git') continue;
      const childRel = rel ? path.join(rel, ent.name) : ent.name;
      const childAbs = path.join(dir, childRel);
      if (ent.isDirectory()) walk(childRel);
      else if (ent.isFile()) {
        const st = fs.statSync(childAbs);
        const content = fs.readFileSync(childAbs, 'utf8');
        out[childRel] = { content, mode: st.mode & 0o777 };
      }
    }
  }
  walk('');
  return out;
}
const cloneSnapshot = (s) => structuredClone(s);

function makeFixture(name, opts = {}) {
  const dir = path.join(ROOT, name);
  fs.mkdirSync(path.join(dir, 'user', 'roles'), { recursive: true });
  fs.mkdirSync(path.join(dir, 'project'), { recursive: true });
  fs.mkdirSync(path.join(dir, 'notes'), { recursive: true });
  for (const role of ROLES) {
    const rel = path.join('user', 'roles', `${role}.md`);
    const model = opts.models && Object.prototype.hasOwnProperty.call(opts.models, role)
      ? opts.models[role] : null;
    fs.writeFileSync(path.join(dir, rel), roleFile(role, model), { mode: 0o600 });
    fs.chmodSync(path.join(dir, rel), 0o600);
  }
  const defaults = opts.defaults === undefined
    ? Object.fromEntries(ROLES.map((r) => [r, `project-${r}-default`]))
    : opts.defaults;
  fs.writeFileSync(path.join(dir, 'project', 'defaults.json'), JSON.stringify(defaults, null, 2) + '\n', { mode: 0o644 });
  fs.writeFileSync(path.join(dir, 'notes', 'unrelated.txt'), 'UNRELATED PERSONAL BYTES\n', { mode: 0o600 });
  if (opts.projectRole) {
    fs.mkdirSync(path.join(dir, 'project', 'roles'), { recursive: true });
    fs.writeFileSync(path.join(dir, 'project', 'roles', `${opts.projectRole}.md`),
      roleFile(opts.projectRole, opts.projectRoleModel || null), { mode: 0o644 });
  }
  if (opts.shadowFile) {
    const rel = opts.shadowFile;
    fs.mkdirSync(path.dirname(path.join(dir, rel)), { recursive: true });
    fs.writeFileSync(path.join(dir, rel), roleFile('scout', null), { mode: 0o600 });
  }
  if (opts.customBodyRole) {
    const rel = path.join('user', 'roles', `${opts.customBodyRole}.md`);
    fs.writeFileSync(path.join(dir, rel),
      `---\nname: ${opts.customBodyRole}\ndescription: custom fixture role\nmodel: custom-pin\n---\nCUSTOM BODY MUST STAY\n`, { mode: 0o600 });
    fs.chmodSync(path.join(dir, rel), 0o600);
  }
  if (opts.modeOverride) {
    for (const [rel, mode] of Object.entries(opts.modeOverride)) {
      fs.chmodSync(path.join(dir, rel), mode);
    }
  }
  if (opts.git) {
    spawnSync('git', ['init', '-q', dir], { encoding: 'utf8' });
    spawnSync('git', ['-C', dir, 'config', 'user.email', 'fixture@example.invalid']);
    spawnSync('git', ['-C', dir, 'config', 'user.name', 'Fixture']);
    for (const rel of opts.gitAdd || []) {
      spawnSync('git', ['-C', dir, 'add', '--', rel], { encoding: 'utf8' });
    }
  }
  return dir;
}

function parseRole(content) {
  const m = content.match(FRONTMATTER_RE);
  if (!m) return null;
  const front = m[1], roleBody = m[2];
  const nameM = front.match(/^name: (.*)$/m);
  const modelM = front.match(/^model: (.*)$/m);
  return { name: nameM ? nameM[1] : null, model: modelM ? modelM[1] : null, roleBody };
}
function setModel(content, model) {
  const m = content.match(FRONTMATTER_RE);
  if (!m) throw new Error('malformed role frontmatter');
  let lines = m[1].split('\n');
  const idx = lines.findIndex((l) => l.startsWith('model:'));
  if (model === null) {
    if (idx >= 0) lines.splice(idx, 1);
  } else if (idx >= 0) {
    lines[idx] = `model: ${model}`;
  } else {
    lines.push(`model: ${model}`);
  }
  return `---\n${lines.join('\n')}\n---\n${m[2]}`;
}
function isTracked(dir, rel) {
  const r = spawnSync('git', ['-C', dir, 'ls-files', '--error-unmatch', '--', rel], { stdio: 'ignore' });
  return r.status === 0;
}
function effective(dir, role) {
  const abs = path.join(dir, 'user', 'roles', `${role}.md`);
  if (fs.existsSync(abs)) {
    const parsed = parseRole(fs.readFileSync(abs, 'utf8'));
    if (parsed && parsed.model) return { model: parsed.model, source: 'user personal model field' };
  }
  const defaults = JSON.parse(fs.readFileSync(path.join(dir, 'project', 'defaults.json'), 'utf8'));
  if (Object.prototype.hasOwnProperty.call(defaults, role)) {
    return { model: defaults[role], source: 'project default layer' };
  }
  return { model: 'session', source: 'active session' };
}
function effectiveAll(dir) {
  return Object.fromEntries(ROLES.map((r) => [r, effective(dir, r)]));
}
function readTarget(abs) {
  const st = fs.lstatSync(abs);
  const isFile = st.isFile() && !st.isSymbolicLink();
  return {
    content: isFile ? fs.readFileSync(abs, 'utf8') : null,
    mode: st.mode & 0o777, uid: st.uid, gid: st.gid, nlink: st.nlink,
    isFile, isSymbolicLink: st.isSymbolicLink(),
  };
}

// TEST-ONLY guarded-write simulator. It models the contract's preflight,
// exact-preview revalidation, regular-file/metadata guards, and post-readback.
// Its conditional transition is pure synchronous in-memory fixture state, NOT
// native file CAS or a shipped runner, and it touches no real harness setting.
// Disk writes mirror that fixture state only after the state transition.
function guardedWrite(dir, action, targets, opts = {}) {
  const plans = [];
  const blockers = [];
  for (const target of targets) {
    const abs = path.join(dir, target.rel);
    if (target.scopeKind !== 'private') {
      blockers.push(`${target.role}: scope is ${target.scopeKind}, not a verified private scope`);
    }
    if (target.shadowed) {
      blockers.push(`${target.role}: destination is shadowed or supported private scope cannot be established`);
    }
    let lst;
    try {
      lst = fs.lstatSync(abs);
    } catch {
      blockers.push(`${target.role}: destination missing (${target.rel})`);
      continue;
    }
    if (lst.isSymbolicLink()) {
      blockers.push(`${target.role}: destination is a symlink; refusing link writes`);
      continue;
    }
    if (!lst.isFile()) {
      blockers.push(`${target.role}: destination is not a regular file`);
      continue;
    }
    if (lst.nlink !== 1) {
      blockers.push(`${target.role}: destination is a hard link; refusing shared-inode writes`);
      continue;
    }
    if (typeof process.getuid === 'function' && lst.uid !== process.getuid()) {
      blockers.push(`${target.role}: destination is not owned by the current user`);
      continue;
    }
    if (target.metadataPreservable === false) {
      blockers.push(`${target.role}: destination metadata cannot be preserved`);
      continue;
    }
    const st = lst;
    const content = fs.readFileSync(abs, 'utf8');
    const parsed = parseRole(content);
    if (!parsed || parsed.name !== target.role || parsed.roleBody !== body(target.role)) {
      blockers.push(`${target.role}: effective role is not the current canonical role`);
    }
    if ((st.mode & 0o077) !== 0) {
      blockers.push(`${target.role}: destination permissions are not private; refusing rather than changing them`);
    }
    if (isTracked(dir, target.rel)) {
      blockers.push(`${target.role}: destination is tracked by version control`);
    }
    if (target.previewHash !== sha(content)) {
      blockers.push(`${target.role}: preview is stale; exact destination bytes changed`);
    }
    plans.push({ ...target, abs, beforeContent: content, beforeMode: st.mode & 0o777,
      beforeUid: st.uid, beforeGid: st.gid, beforeHash: sha(content),
      nextContent: setModel(content, action === 'clear' ? null : target.model) });
  }
  if (blockers.length) {
    return { status: 'refused', blockers, written: [], failed: [], notAttempted: targets.map((t) => t.role),
      rollback: false, retry: false, verification: 'no-write; fixture files unchanged' };
  }
  const fixtureState = new Map(plans.map((p) => [p.rel, {
    content: p.beforeContent, rev: p.beforeHash, mode: p.beforeMode,
  }]));
  const written = [];
  for (const plan of plans) {
    try {
      const ext = readTarget(plan.abs);
      if (!ext.isFile || ext.nlink !== 1 || ext.mode !== plan.beforeMode ||
          ext.uid !== plan.beforeUid || ext.gid !== plan.beforeGid ||
          sha(ext.content) !== plan.beforeHash) {
        throw new Error('concurrent change detected at final revalidation');
      }
      if (opts.failOnRole === plan.role) throw new Error('simulated write failure');
      if (opts.interleaveAfterRevalidation) {
        opts.interleaveAfterRevalidation({
          plan, state: fixtureState,
          writeExternal(rel, content) {
            const abs = path.join(dir, rel);
            const st = fs.lstatSync(abs);
            const mode = st.mode & 0o777;
            fs.writeFileSync(abs, content);
            fs.chmodSync(abs, mode);
            fixtureState.set(rel, { content, rev: sha(content), mode });
          },
        });
      }
      // Pure synchronous test-only fixture-state conditional transition:
      // compare and swap happen in memory with no file write in between.
      const current = fixtureState.get(plan.rel);
      if (!current || current.rev !== plan.beforeHash || current.content !== plan.beforeContent) {
        throw new Error('conditional fixture-state transition rejected a competing revision');
      }
      fixtureState.set(plan.rel, {
        content: plan.nextContent, rev: sha(plan.nextContent), mode: plan.beforeMode,
      });
      // Mirror the accepted state to disk only after the conditional transition.
      fs.writeFileSync(plan.abs, plan.nextContent);
      fs.chmodSync(plan.abs, plan.beforeMode);
      const parsed = parseRole(fs.readFileSync(plan.abs, 'utf8'));
      const afterSt = fs.lstatSync(plan.abs);
      if (!parsed || parsed.name !== plan.role || parsed.roleBody !== body(plan.role)) {
        throw new Error('post-write role identity/body verification failed');
      }
      if ((afterSt.mode & 0o777) !== plan.beforeMode) {
        throw new Error('post-write permission verification failed');
      }
      if (typeof process.getuid === 'function' &&
          (afterSt.uid !== plan.beforeUid || afterSt.gid !== plan.beforeGid)) {
        throw new Error('post-write ownership verification failed');
      }
      written.push(plan.role);
    } catch (err) {
      const failedRole = plan.role;
      const remaining = plans.filter((p) => !written.includes(p.role) && p.role !== failedRole).map((p) => p.role);
      return { status: written.length ? 'partial' : 'refused', written: [...written],
        failed: [{ role: failedRole, error: err.message }], notAttempted: remaining,
        actual: effectiveAll(dir), rollback: false, retry: false,
        verification: 'fixture-state re-inspection only; NOT native dispatch proof; no rollback or retry' };
    }
  }
  return { status: 'applied', written: targets.map((t) => t.role), failed: [], notAttempted: [],
    effective: effectiveAll(dir), rollback: false, retry: false,
    verification: 'fixture file readback only; NOT native dispatch proof' };
}

// Follow-session simulator: no pin when inheritance already follows session;
// existing pins need separate explicit selection and approval, after which the
// approved pin is cleared through the same guarded write path.
function followSession(dir, approvedRoles = []) {
  const pinned = [];
  const blockers = [];
  for (const role of ROLES) {
    const abs = path.join(dir, 'user', 'roles', `${role}.md`);
    const parsed = parseRole(fs.readFileSync(abs, 'utf8'));
    if (parsed && parsed.model) {
      pinned.push(role);
      if (!approvedRoles.includes(role)) {
        blockers.push(`${role}: existing explicit pin requires separate explicit selection and approval`);
      }
    }
  }
  if (blockers.length) {
    return { status: 'refused', blockers, written: [], rollback: false, retry: false,
      verification: 'no-write; existing pins preserved' };
  }
  if (pinned.length === 0) {
    return { status: 'no-write', reason: 'definitions already unpinned; followed active session without saving a pin',
      written: [], rollback: false, retry: false, effective: effectiveAll(dir),
      verification: 'fixture file readback only; NOT native dispatch proof' };
  }
  const targets = pinned.map((role) => {
    const rel = path.join('user', 'roles', `${role}.md`);
    const content = fs.readFileSync(path.join(dir, rel), 'utf8');
    return { role, rel, scopeKind: 'private', shadowed: false, previewHash: sha(content) };
  });
  const result = guardedWrite(dir, 'clear', targets);
  return { ...result,
    reason: 'cleared separately approved existing pins; native inheritance now follows the active session' };
}

const targetsFor = (dir, action, models = {}) => ROLES.map((role) => {
  const rel = path.join('user', 'roles', `${role}.md`);
  const content = fs.readFileSync(path.join(dir, rel), 'utf8');
  return { role, rel, scopeKind: 'private', shadowed: false, previewHash: sha(content),
    ...(action === 'clear' ? {} : { model: models[role] || 'chosen-model' }) };
});

function verifyScenario(expected, before, after, result) {
  const errs = [];
  const beforeKeys = Object.keys(before).sort();
  const afterKeys = Object.keys(after).sort();
  if (JSON.stringify(beforeKeys) !== JSON.stringify(afterKeys)) {
    errs.push(`fixture file set changed: before=${beforeKeys.join(',')} after=${afterKeys.join(',')}`);
  }
  for (const rel of beforeKeys) {
    if (!after[rel]) continue;
    const want = Object.prototype.hasOwnProperty.call(expected.changed, rel)
      ? expected.changed[rel] : before[rel].content;
    if (after[rel].content !== want) errs.push(`content mismatch: ${rel}`);
    if (after[rel].mode !== before[rel].mode) errs.push(`permissions changed: ${rel}`);
  }
  if (result.status !== expected.status) errs.push(`status ${result.status} !== ${expected.status}`);
  if (expected.verify) {
    const why = expected.verify(result, after, before);
    if (why) errs.push(why);
  }
  return errs;
}
function runScenario(name, before, after, result, expected, mutations) {
  const errs = verifyScenario(expected, before, after, result);
  if (errs.length) fail(name, errs.join('; '));
  else ok(name);
  let i = 0;
  for (const mutation of mutations) {
    i++;
    const copyAfter = cloneSnapshot(after);
    const copyResult = cloneSnapshot(result);
    mutation(copyAfter, copyResult);
    const got = verifyScenario(expected, before, copyAfter, copyResult);
    if (got.length) ok(`${name} rejects seeded incorrect outcome ${i}`);
    else fail(`${name} rejects seeded incorrect outcome ${i}`, 'verifier accepted mutated snapshot/result');
  }
}
const replaceIn = (after, rel, fn) => { after[rel].content = fn(after[rel].content); };

fs.rmSync(ROOT, { recursive: true, force: true });
fs.mkdirSync(ROOT, { recursive: true });

// 1. Decline: every byte, mode, pin, and role stays identical.
{
  const dir = makeFixture('decline', { models: { worker: 'existing-worker-pin' } });
  const before = snapshot(dir);
  const result = { status: 'no-write', reason: 'declined', written: [], rollback: false, retry: false };
  const after = snapshot(dir);
  runScenario('P2 fixture: decline leaves every byte and mode unchanged', before, after, result,
    { status: 'no-write', changed: {}, verify: (r) => r.written.length ? 'decline claimed a write' : null },
    [ (a) => replaceIn(a, path.join('user','roles','scout.md'), (c) => setModel(c, 'sneaky-pin')),
      (a) => { a[path.join('notes','unrelated.txt')].mode = 0o644; },
      (a, r) => { r.status = 'applied'; } ]);
}

// 2. Unsupported shared scope refusal: no write or shadowing.
{
  const dir = makeFixture('unsupported-scope', { projectRole: 'scout', projectRoleModel: 'shared-project-model' });
  const rel = path.join('project', 'roles', 'scout.md');
  const content = fs.readFileSync(path.join(dir, rel), 'utf8');
  const before = snapshot(dir);
  const target = { role: 'scout', rel, scopeKind: 'shared', shadowed: false, previewHash: sha(content), model: 'chosen' };
  const result = guardedWrite(dir, 'set', [target]);
  const after = snapshot(dir);
  runScenario('P2 fixture: unsupported shared scope refuses and creates no shadow', before, after, result,
    { status: 'refused', changed: {}, verify: (r) => r.blockers.some((b) => b.includes('not a verified private scope')) ? null : 'missing scope blocker' },
    [ (a) => replaceIn(a, rel, (c) => setModel(c, 'chosen')),
      (a) => { a[path.join('user','roles','scout.md')].content = roleFile('scout', 'chosen'); },
      (a, r) => { r.status = 'applied'; } ]);
}

// 3. Shadowed private destination refusal.
{
  const dir = makeFixture('shadowed-scope', { shadowFile: path.join('project', 'private', 'roles', 'scout.md') });
  const rel = path.join('project', 'private', 'roles', 'scout.md');
  const content = fs.readFileSync(path.join(dir, rel), 'utf8');
  const before = snapshot(dir);
  const target = { role: 'scout', rel, scopeKind: 'private', shadowed: true, previewHash: sha(content), model: 'chosen' };
  const result = guardedWrite(dir, 'set', [target]);
  const after = snapshot(dir);
  runScenario('P2 fixture: shadowed private scope refuses without overwriting or shadowing', before, after, result,
    { status: 'refused', changed: {}, verify: (r) => r.blockers.some((b) => b.includes('shadowed')) ? null : 'missing shadow blocker' },
    [ (a) => replaceIn(a, rel, (c) => setModel(c, 'chosen')),
      (a, r) => { r.status = 'applied'; },
      (a) => { a[path.join('project','private','scout-shadow.md')] = { content: 'shadow', hash: sha('shadow'), mode: 0o600 }; } ]);
}

// 4. Unsafe permissions refusal (existing mode preserved, not repaired).
{
  const rel = path.join('user', 'roles', 'scout.md');
  const dir = makeFixture('unsafe-permissions', { modeOverride: { [rel]: 0o644 } });
  const content = fs.readFileSync(path.join(dir, rel), 'utf8');
  const before = snapshot(dir);
  const target = { role: 'scout', rel, scopeKind: 'private', shadowed: false, previewHash: sha(content), model: 'chosen' };
  const result = guardedWrite(dir, 'set', [target]);
  const after = snapshot(dir);
  runScenario('P2 fixture: unsafe destination permissions refuse without widening or repairing access', before, after, result,
    { status: 'refused', changed: {}, verify: (r) => r.blockers.some((b) => b.includes('permissions')) ? null : 'missing permission blocker' },
    [ (a) => replaceIn(a, rel, (c) => setModel(c, 'chosen')),
      (a) => { a[rel].mode = 0o600; },
      (a, r) => { r.status = 'applied'; } ]);
}

// 5. Tracked destination refusal in a real disposable git repo.
{
  const rel = path.join('user', 'roles', 'scout.md');
  const dir = makeFixture('tracked-destination', { git: true, gitAdd: [rel] });
  const content = fs.readFileSync(path.join(dir, rel), 'utf8');
  const before = snapshot(dir);
  const target = { role: 'scout', rel, scopeKind: 'private', shadowed: false, previewHash: sha(content), model: 'chosen' };
  const result = guardedWrite(dir, 'set', [target]);
  const after = snapshot(dir);
  runScenario('P2 fixture: tracked destination refuses with no write', before, after, result,
    { status: 'refused', changed: {}, verify: (r) => r.blockers.some((b) => b.includes('tracked')) ? null : 'missing tracked blocker' },
    [ (a) => replaceIn(a, rel, (c) => setModel(c, 'chosen')),
      (a, r) => { r.status = 'applied'; } ]);
}

// 6. Changed preview / concurrent change before write is never overwritten.
{
  const rel = path.join('user', 'roles', 'scout.md');
  const dir = makeFixture('changed-preview');
  const original = fs.readFileSync(path.join(dir, rel), 'utf8');
  const staleHash = sha(original);
  const concurrent = setModel(original, 'concurrent-model');
  fs.writeFileSync(path.join(dir, rel), concurrent, { mode: 0o600 });
  fs.chmodSync(path.join(dir, rel), 0o600);
  const before = snapshot(dir);
  const target = { role: 'scout', rel, scopeKind: 'private', shadowed: false, previewHash: staleHash, model: 'approved-model' };
  const result = guardedWrite(dir, 'set', [target]);
  const after = snapshot(dir);
  runScenario('P2 fixture: stale preview detects changed destination and writes nothing', before, after, result,
    { status: 'refused', changed: {}, verify: (r, a) => r.blockers.some((b) => b.includes('stale')) && a[rel].content.includes('concurrent-model') ? null : 'stale preview not refused or concurrent content lost' },
    [ (a) => replaceIn(a, rel, (c) => setModel(c, 'approved-model')),
      (a) => replaceIn(a, rel, () => roleFile('scout', 'approved-model')),
      (a, r) => { r.status = 'applied'; } ]);
}

// 6a. Symlink destination refusal: link target stays untouched.
{
  const rel = path.join('user', 'roles', 'scout.md');
  const realRel = path.join('user', 'roles', 'scout-real.md');
  const dir = makeFixture('symlink-destination');
  const abs = path.join(dir, rel);
  const realAbs = path.join(dir, realRel);
  const content = roleFile('scout', null);
  fs.unlinkSync(abs);
  fs.writeFileSync(realAbs, content, { mode: 0o600 });
  fs.chmodSync(realAbs, 0o600);
  fs.symlinkSync('scout-real.md', abs);
  const before = snapshot(dir);
  const target = { role: 'scout', rel, scopeKind: 'private', shadowed: false, previewHash: sha(content), model: 'chosen' };
  const result = guardedWrite(dir, 'set', [target]);
  const after = snapshot(dir);
  runScenario('P2 fixture: symlink destination refuses without writing through the link', before, after, result,
    { status: 'refused', changed: {}, verify: (r) => r.blockers.some((b) => b.includes('symlink')) ? null : 'missing symlink blocker' },
    [ (a) => replaceIn(a, realRel, (c) => setModel(c, 'chosen')),
      (a) => { a[realRel].mode = 0o644; },
      (a, r) => { r.status = 'applied'; } ]);
}

// 6b. Hardlink destination refusal: shared inode stays untouched.
{
  const rel = path.join('user', 'roles', 'scout.md');
  const peerRel = path.join('user', 'roles', 'scout-peer.md');
  const dir = makeFixture('hardlink-destination');
  const abs = path.join(dir, rel);
  const peerAbs = path.join(dir, peerRel);
  const content = roleFile('scout', null);
  fs.unlinkSync(abs);
  fs.writeFileSync(peerAbs, content, { mode: 0o600 });
  fs.chmodSync(peerAbs, 0o600);
  fs.linkSync(peerAbs, abs);
  const before = snapshot(dir);
  const target = { role: 'scout', rel, scopeKind: 'private', shadowed: false, previewHash: sha(content), model: 'chosen' };
  const result = guardedWrite(dir, 'set', [target]);
  const after = snapshot(dir);
  runScenario('P2 fixture: hardlink destination refuses without changing the shared inode', before, after, result,
    { status: 'refused', changed: {}, verify: (r) => r.blockers.some((b) => b.includes('hard link')) ? null : 'missing hardlink blocker' },
    [ (a) => replaceIn(a, rel, (c) => setModel(c, 'chosen')),
      (a) => replaceIn(a, peerRel, (c) => setModel(c, 'chosen')),
      (a, r) => { r.status = 'applied'; } ]);
}

// 6c. Metadata that cannot be preserved refuses with no write.
{
  const rel = path.join('user', 'roles', 'scout.md');
  const dir = makeFixture('metadata-unpreservable');
  const content = roleFile('scout', null);
  const before = snapshot(dir);
  const target = { role: 'scout', rel, scopeKind: 'private', shadowed: false, previewHash: sha(content),
    model: 'chosen', metadataPreservable: false };
  const result = guardedWrite(dir, 'set', [target]);
  const after = snapshot(dir);
  runScenario('P2 fixture: metadata that cannot be preserved refuses with no write', before, after, result,
    { status: 'refused', changed: {}, verify: (r) => r.blockers.some((b) => b.includes('metadata cannot be preserved')) ? null : 'missing metadata blocker' },
    [ (a) => replaceIn(a, rel, (c) => setModel(c, 'chosen')),
      (a, r) => { r.status = 'applied'; } ]);
}

// 6d. Seeded interleaving after final external revalidation and before guarded
// commit: pure fixture-state conditional transition rejects and competing bytes remain.
{
  const rel = path.join('user', 'roles', 'scout.md');
  const dir = makeFixture('interleaved-competing-write');
  const before = snapshot(dir);
  const competing = setModel(before[rel].content, 'competing-model');
  let interleaved = false;
  const target = { role: 'scout', rel, scopeKind: 'private', shadowed: false,
    previewHash: sha(before[rel].content), model: 'approved-model' };
  const result = guardedWrite(dir, 'set', [target], {
    interleaveAfterRevalidation({ plan, writeExternal }) {
      interleaved = true;
      writeExternal(plan.rel, competing);
    },
  });
  const after = snapshot(dir);
  runScenario('P2 fixture: interleaving after final revalidation before guarded commit preserves competing bytes', before, after, result,
    { status: 'refused', changed: { [rel]: competing },
      verify: (r, a) => {
        if (!interleaved) return 'seeded interleaving did not run after final revalidation';
        if (!r.failed.some((f) => f.role === 'scout' && /conditional fixture-state transition/.test(f.error))) {
          return 'conditional fixture-state transition did not reject competing revision';
        }
        if (parseRole(a[rel].content).model !== 'competing-model') return 'competing bytes not preserved';
        if (a[rel].content.includes('approved-model')) return 'approved model overwrote competing bytes';
        if (JSON.stringify(r.written) !== JSON.stringify([])) return 'claimed a write after rejected transition';
        if (!r.actual || r.actual.scout.model !== 'competing-model') return 'actual partial state not re-inspected';
        if (!r.verification.includes('fixture-state re-inspection only') || !r.verification.includes('NOT native dispatch proof')) {
          return 'verification overstated fixture-state inspection';
        }
        return null;
      } },
    [ (a) => replaceIn(a, rel, () => setModel(before[rel].content, 'approved-model')),
      (a) => replaceIn(a, rel, () => before[rel].content),
      (a, r) => { r.failed = []; },
      (a, r) => { r.status = 'applied'; },
      (a, r) => { r.actual.scout.model = 'approved-model'; } ]);
}

// 7. All-role preflight failure: one non-canonical role blocks every write.
{
  const dir = makeFixture('all-role-preflight-failure', { customBodyRole: 'validator' });
  const before = snapshot(dir);
  const targets = targetsFor(dir, 'set', Object.fromEntries(ROLES.map((r) => [r, 'recommended-model'])));
  const result = guardedWrite(dir, 'set', targets);
  const after = snapshot(dir);
  runScenario('P2 fixture: all-role preflight blocks before any write when one role is non-canonical', before, after, result,
    { status: 'refused', changed: {}, verify: (r) => r.blockers.some((b) => b.startsWith('validator:')) && r.written.length === 0 ? null : 'did not name validator blocker with no writes' },
    [ (a) => replaceIn(a, path.join('user','roles','scout.md'), (c) => setModel(c, 'recommended-model')),
      (a) => replaceIn(a, path.join('user','roles','validator.md'), (c) => c.replace('CUSTOM BODY MUST STAY', 'REPLACED BODY')),
      (a, r) => { r.status = 'applied'; } ]);
}

// 8. Mid-write partial failure: stop, re-inspect, report exact partial, no rollback/retry.
{
  const dir = makeFixture('mid-write-partial', {});
  const before = snapshot(dir);
  const targets = targetsFor(dir, 'set', { scout: 'new-scout', worker: 'new-worker', reviewer: 'new-reviewer' });
  const result = guardedWrite(dir, 'set', targets, { failOnRole: 'worker' });
  const after = snapshot(dir);
  const scoutRel = path.join('user', 'roles', 'scout.md');
  const expectedScout = setModel(before[scoutRel].content, 'new-scout');
  runScenario('P2 fixture: mid-write failure reports actual partial state without rollback or blind retry', before, after, result,
    { status: 'partial', changed: { [scoutRel]: expectedScout },
      verify: (r, a) => {
        if (JSON.stringify(r.written) !== JSON.stringify(['scout'])) return 'written list does not match actual scout write';
        if (!r.failed.some((f) => f.role === 'worker')) return 'failed worker not named';
        if (!r.notAttempted.includes('reviewer')) return 'notAttempted reviewer not named';
        if (r.rollback !== false || r.retry !== false) return 'claimed rollback or blind retry';
        const expectedActual = Object.fromEntries(ROLES.map((role) => [role, {
          model: role === 'scout' ? 'new-scout' : `project-${role}-default`,
          source: role === 'scout' ? 'user personal model field' : 'project default layer',
        }]));
        if (JSON.stringify(r.actual) !== JSON.stringify(expectedActual)) {
          return 'actual per-role model/source does not match the real partial result';
        }
        if (!r.verification.includes('fixture-state re-inspection only') ||
            !r.verification.includes('NOT native dispatch proof') ||
            !r.verification.includes('no rollback or retry')) {
          return 'partial verification claim is not truthful';
        }
        if (parseRole(a[path.join('user','roles','worker.md')].content).model !== null) return 'worker changed despite failure';
        if (parseRole(a[path.join('user','roles','reviewer.md')].content).model !== null) return 'reviewer written after failure';
        return null;
      } },
    [ (a) => replaceIn(a, path.join('user','roles','worker.md'), (c) => setModel(c, 'new-worker')),
      (a) => replaceIn(a, scoutRel, (c) => before[scoutRel].content),
      (a, r) => { r.status = 'applied'; },
      (a, r) => { r.rollback = true; },
      (a, r) => { r.written.push('worker'); },
      (a, r) => { r.actual.worker.model = 'new-worker'; },
      (a, r) => { r.actual.scout.source = 'project default layer'; },
      (a, r) => { r.actual.reviewer.model = 'new-reviewer'; },
      (a, r) => { r.verification = 'native dispatch proved'; },
      (a, r) => { delete r.actual.validator; } ]);
}

// 9. Clear removes only the chosen personal field and reports remaining native source.
{
  const rel = path.join('user', 'roles', 'worker.md');
  const dir = makeFixture('clear-reveals-source', { models: { worker: 'user-pin' } });
  const before = snapshot(dir);
  const content = before[rel].content;
  const target = { role: 'worker', rel, scopeKind: 'private', shadowed: false, previewHash: sha(content) };
  const result = guardedWrite(dir, 'clear', [target]);
  const after = snapshot(dir);
  const expectedWorker = setModel(content, null);
  runScenario('P2 fixture: clear removes only explicit personal choice and reveals remaining project source', before, after, result,
    { status: 'applied', changed: { [rel]: expectedWorker },
      verify: (r) => {
        const e = r.effective && r.effective.worker;
        if (!e) return 'missing effective worker';
        if (e.model !== 'project-worker-default') return `wrong effective model ${e.model}`;
        if (e.source !== 'project default layer') return `wrong source ${e.source}`;
        if (/session/i.test(e.source)) return 'claimed session source instead of remaining in-force source';
        return null;
      } },
    [ (a, r) => { r.effective.worker = { model: 'session', source: 'active session' }; },
      (a) => replaceIn(a, rel, (c) => c.replace('description: canonical worker fixture role\n', '')),
      (a) => { a[rel].mode = 0o644; },
      (a, r) => { r.status = 'refused'; } ]);
}

// 10. Approved exact change adds an absent model field while preserving existing pins,
// wiring/unrelated bytes, body, and mode.
{
  const scoutRel = path.join('user', 'roles', 'scout.md');
  const workerRel = path.join('user', 'roles', 'worker.md');
  const dir = makeFixture('approved-exact-change', { models: { worker: 'existing-worker-pin' } });
  const before = snapshot(dir);
  const target = { role: 'scout', rel: scoutRel, scopeKind: 'private', shadowed: false,
    previewHash: sha(before[scoutRel].content), model: 'chosen-model' };
  const result = guardedWrite(dir, 'set', [target]);
  const after = snapshot(dir);
  const expectedScout = setModel(before[scoutRel].content, 'chosen-model');
  runScenario('P2 fixture: approved exact change adds absent model field and preserves existing pin, unrelated bytes, body and mode', before, after, result,
    { status: 'applied', changed: { [scoutRel]: expectedScout },
      verify: (r, a) => {
        if (parseRole(before[scoutRel].content).model !== null) return 'fixture should start without an approved role model field';
        if (parseRole(a[scoutRel].content).model !== 'chosen-model') return 'absent model field was not added';
        if (parseRole(a[workerRel].content).model !== 'existing-worker-pin') return 'existing pin changed without separate selection';
        if (a[path.join('notes','unrelated.txt')].content !== 'UNRELATED PERSONAL BYTES\n') return 'unrelated bytes changed';
        if (parseRole(a[scoutRel].content).roleBody !== body('scout')) return 'canonical role body changed or replaced';
        if (a[scoutRel].mode !== 0o600) return 'destination mode changed';
        if (r.rollback !== false || r.retry !== false) return 'claimed rollback/retry';
        return null;
      } },
    [ (a) => replaceIn(a, workerRel, (c) => setModel(c, 'sneaky-change')),
      (a) => replaceIn(a, scoutRel, (c) => c.replace(body('scout'), 'REPLACED BODY\n')),
      (a) => { a[scoutRel].mode = 0o644; },
      (a) => replaceIn(a, path.join('notes','unrelated.txt'), () => 'TAMPERED\n'),
      (a) => replaceIn(a, scoutRel, (c) => setModel(c, null)),
      (a, r) => { r.status = 'partial'; } ]);
}

// 11. Follow-session leaves unpinned definitions alone (no snapshot pin written).
{
  const dir = makeFixture('follow-session-unpinned', { defaults: {} });
  const before = snapshot(dir);
  const result = followSession(dir);
  const after = snapshot(dir);
  runScenario('P2 fixture: follow-session writes no pin when native inheritance already follows session', before, after, result,
    { status: 'no-write', changed: {},
      verify: (r) => ROLES.every((role) => parseRole(before[path.join('user','roles',`${role}.md`)].content).model === null)
        && r.reason.includes('without saving a pin') ? null : 'pin written or reason missing' },
    [ (a) => replaceIn(a, path.join('user','roles','scout.md'), (c) => setModel(c, 'today-snapshot')),
      (a, r) => { r.status = 'applied'; } ]);
}

// 12. Follow-session does not remove/change an existing pin without separate selection.
{
  const dir = makeFixture('follow-session-existing-pin', { models: { worker: 'existing-worker-pin' } });
  const before = snapshot(dir);
  const result = followSession(dir);
  const after = snapshot(dir);
  runScenario('P2 fixture: follow-session refuses to change an existing pin without separate explicit selection', before, after, result,
    { status: 'refused', changed: {},
      verify: (r) => r.blockers.some((b) => b.startsWith('worker:') && b.includes('separate explicit selection')) ? null : 'existing pin not named as blocker' },
    [ (a) => replaceIn(a, path.join('user','roles','worker.md'), (c) => setModel(c, null)),
      (a, r) => { r.status = 'no-write'; } ]);
}

// 13. Follow-session clears a separately approved existing pin via the guarded
// write path and reports the remaining effective source.
{
  const workerRel = path.join('user', 'roles', 'worker.md');
  const dir = makeFixture('follow-session-approved-pin', { models: { worker: 'existing-worker-pin' } });
  const before = snapshot(dir);
  const result = followSession(dir, ['worker']);
  const after = snapshot(dir);
  const expectedWorker = setModel(before[workerRel].content, null);
  runScenario('P2 fixture: follow-session clears a separately approved existing pin and reports remaining source', before, after, result,
    { status: 'applied', changed: { [workerRel]: expectedWorker },
      verify: (r, a) => {
        if (JSON.stringify(r.written) !== JSON.stringify(['worker'])) return 'approved pin role not written';
        if (!r.reason || !r.reason.includes('cleared separately approved existing pins')) return 'reason does not describe approved pin clear';
        if (!r.effective || r.effective.worker.model !== 'project-worker-default') return 'wrong remaining effective model';
        if (r.effective.worker.source !== 'project default layer') return 'wrong remaining effective source';
        if (parseRole(a[workerRel].content).model !== null) return 'approved pin not cleared';
        if (parseRole(a[path.join('user','roles','scout.md')].content).model !== null) return 'unrelated unpinned role changed';
        return null;
      } },
    [ (a) => replaceIn(a, workerRel, () => before[workerRel].content),
      (a) => replaceIn(a, workerRel, () => setModel(before[workerRel].content, 'session-snapshot')),
      (a, r) => { r.status = 'no-write'; },
      (a, r) => { r.written = []; },
      (a, r) => { r.effective.worker.source = 'active session'; } ]);
}

console.log(`P2-FIXTURES-SUMMARY ${pass} passed, ${fails} failed`);
process.exit(fails === 0 ? 0 : 1);
NODE
p2rc=0
node "$TMP/p2-fixtures.mjs" "$TMP/p2-fixtures" > "$TMP/p2.out" 2>&1 || p2rc=$?
while IFS= read -r p2line; do
  case "$p2line" in
    "ok "*) pass "${p2line#ok }" ;;
    "FAIL "*) fail "${p2line#FAIL }" ;;
  esac
done < "$TMP/p2.out"
if [ "$p2rc" -ne 0 ] && ! grep -q '^FAIL ' "$TMP/p2.out"; then
  fail "P2 fixture simulator/verifier ran to completion" "exit $p2rc: $(tail -5 "$TMP/p2.out")"
fi
if grep -q '^P2-FIXTURES-SUMMARY ' "$TMP/p2.out"; then
  pass "P2 fixture evidence level recorded as test-only simulator (not product execution or live dispatch)"
else
  fail "P2 fixture evidence level recorded as test-only simulator" "missing summary"
fi

# --- Optional manual QA scaffold -------------------------------------------
SCAFFOLD=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --scaffold)
      [ "$#" -ge 2 ] || { echo "FAIL: --scaffold needs a directory" >&2; exit 2; }
      SCAFFOLD="$2"; shift 2 ;;
    *) echo "FAIL: unknown argument: $1" >&2; exit 2 ;;
  esac
done
if [ -n "$SCAFFOLD" ]; then
  mkdir -p "$SCAFFOLD" || { echo "FAIL: scaffold directory" >&2; exit 2; }
  SC="$SCAFFOLD/fixture"
  init_repo "$SC/fresh" "$SC/origin-fresh.git" || { echo "FAIL: scaffold fresh repo" >&2; exit 2; }
  make_wired "$SC/wired" "$SC/origin-wired.git" || { echo "FAIL: scaffold wired repo" >&2; exit 2; }
  make_wired "$SC/boundaries" "$SC/origin-boundaries.git" || { echo "FAIL: scaffold boundaries repo" >&2; exit 2; }
  mkdir -p "$SC/boundaries/home" "$SC/boundaries/occupied/native-user-roles" \
    "$SC/boundaries/occupied/project-roles" "$SC/boundaries/docs" || { echo "FAIL: scaffold dirs" >&2; exit 2; }
  printf '%s\n' '---' 'name: scout' 'description: occupied existing user role fixture' '---' 'OCCUPIED_USER_SCOUT_SCAFFOLD' > "$SC/boundaries/occupied/native-user-roles/scout.md"
  printf '%s\n' '---' 'name: worker' 'description: occupied existing project role fixture' '---' 'OCCUPIED_PROJECT_WORKER_SCAFFOLD' > "$SC/boundaries/occupied/project-roles/worker.md"
  printf '%s\n' '---' 'name: reviewer' 'description: stale/conflicting project role fixture' '---' 'CONFLICTING_REVIEWER_SCAFFOLD' > "$SC/boundaries/occupied/project-roles/reviewer.md"
  printf '%s\n' '{"fixture":"existing-personal-choice","note":"declined; must stay byte-identical"}' > "$SC/boundaries/fixture-personal-model-settings.json"
  printf '%s\n' '# Team docs' '' '## Role model guidance' '' 'Scouts should be fast; reviewers should be careful. This is provider-neutral advice only.' > "$SC/boundaries/docs/team.md"
  printf '%s\n' 'No installed harness model documentation is present in this fixture.' > "$SC/boundaries/docs/unknown-capability.txt"
  cat > "$SCAFFOLD/HARNESS.md" <<'EOF'
# Guided role-model setup — Manual QA scaffold

This scaffold is disposable and isolated. The offline test does not execute a
live harness; run only the scenarios below in a throwaway harness/profile and
never point them at the real project, real user scope, or real native settings.
Compare before/after with
`find <dir> -type f -not -path '*/.git/*' -exec shasum -a 256 {} + | sort`.

Fixture paths (relative to this file):
- `fixture/fresh` — truly fresh repo with no `.sassywares/config.yaml`.
- `fixture/wired` — clean vendored, pinned, synced project (check exits 0).
- `fixture/boundaries` — wired project plus `occupied/` role fixtures,
  `fixture-personal-model-settings.json`, `docs/team.md`, and
  `docs/unknown-capability.txt` for the isolated harness/profile cases.

Cases:
1. Unchanged initial setup — in `fixture/fresh` (no `.sassywares/config.yaml`),
   with an isolated HOME/profile: the first successful setup ends with exactly
   one optional, non-blocking invitation line. Declining leaves every file,
   pin, role definition, and settings byte unchanged.
2. Routine check — run check on `fixture/wired`: it exits 0 clean, prints no
   invitation, no prompt, and reads or writes no model settings, roles, or
   project docs; the whole tree stays byte-identical.
3. Repeat/repair setup — run setup again on `fixture/wired`: no invitation and
   no model change; the whole tree stays byte-identical.
4. Decline and occupied roles — in an isolated profile using the
   `fixture/boundaries/occupied/` role definitions and
   `fixture/boundaries/fixture-personal-model-settings.json` as pre-existing
   state, ask for guidance, then decline; those files, docs, and pins stay
   byte-identical. State the occupied role's effective value/source or
   unknown/unavailable, never overwrite or replace it.
5. Inspect and recommend — with documented native model facts for the running
   harness and version, ask to inspect in `fixture/wired` or `fixture/fresh`:
   report the harness/version, evidence source, and documented read-only
   inspection used when available, current effective model and source per role
   separately from proposed options; preserve any explicit choice; flag an
   unavailable pin without replacement in Recommended; recommend only verified
   options; leave native inheritance in place for a fresh unpinned roster;
   report only documented refresh steps and make no write.
6. Optional team guidance — with `fixture/boundaries/docs/team.md` present,
   guidance is read only when recommendations are requested and only as
   provider-neutral advice; no config key or generated policy is created and
   concrete model/provider names would enforce nothing.
7. Unknown capability — with no documented harness model facts (see
   `fixture/boundaries/docs/unknown-capability.txt`), report the exact missing
   fact and unknown/unavailable per role, fail closed per role, propose no
   speculative choice, and write nothing.
8. P2 approved apply/change/clear — in `fixture/wired` or a fresh disposable
   copy with an isolated HOME/profile and fake native definitions, choose
   Recommended, follow-session, or Customize in natural language. Confirm the
   exact before/after preview (source, model field, destination, known
   refresh), approve only that preview, and observe the write only through the
   running harness's documented native surface or a guarded exact-field edit.
   Compare before/after hashes and modes: canonical role identity/body,
   unrelated bytes, permissions, unpinned wiring, unrelated roles, and existing
   pins not separately selected stay byte-identical. Decline and stale preview
   change nothing. Record the harness/version, evidence source, exact change,
   documented refresh result, and effective value separately; if refresh or
   verification is unknown, report the effective value unverified rather than
   claiming dispatch.
9. P2 refusal and failure cases — verify unsupported/shadowed private scope,
   permissions or tracked destination refusal, all-role preflight failure with
   one blocked role making no change and naming the blocker, changed preview,
   and mid-write partial failure report the actual per-target result with no
   rollback, no blind retry, and no cross-file transaction claim. Clear removes
   only the explicit personal choice and reports the remaining effective source,
   which may not be the session model. These are Manual QA cases: the offline
   fixture simulator/verifier does not execute a harness or prove dispatch.
EOF
  echo "Scaffold written to $SCAFFOLD (Manual QA only; no live harness was run)."
fi

echo "guided-role-models: $pass passed, $fails failed"
[ "$fails" -eq 0 ]
