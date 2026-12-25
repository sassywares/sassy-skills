#!/usr/bin/env bash
# Offline checks for S5 P1/P4's read-only guided role-model setup contract:
#   - prose assertions over the shipped setup, harness, init, role-model,
#     README, and concepts text, including the absence of any shipped write
#     reference or route and explicit stops for set/change/clear/follow-session
#     requests;
#   - disposable config-surface fixtures proving fresh-init detection and clean
#     check/repeat leave every project file byte-identical and never print the
#     invitation (the guided path is procedural and is not executed here);
#   - an optional --scaffold fixture carrying the runnable Manual QA cases for
#     read-only inspection and recommendations, explicit stops, decline,
#     occupied roles, personal pins, team guidance, and unknown capability.
# These are procedural-skill text and config-surface checks. They do not run a
# harness, inspect or change real model settings, simulate a write, or prove
# live dispatch or model resolution.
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
if [ ! -e "$WRITE" ]; then pass "shipped write reference is removed"; else fail "shipped write reference is removed" "unexpected $WRITE"; fi
if grep -RIl -- 'role-model-write' "$REPO/skills" >/dev/null 2>&1; then
  fail "shipped skills never reference a write outcome or reference"
else
  pass "shipped skills never reference a write outcome or reference"
fi

# --- Shipped prose contract -------------------------------------------------
FRONTMATTER="$(awk 'NR==1 && $0=="---" {in_fm=1; next} in_fm && $0=="---" {exit} in_fm' "$SETUP" | tr '\n' ' ' | tr -s ' ')"
if printf '%s\n' "$FRONTMATTER" | grep -Fq -- 'or to set, apply, change, clear, or configure role models or follow-session behavior; those change requests are refused with no preview, write, or settings change.'; then
  pass "setup frontmatter makes change/clear model requests discoverable as refusals"
else
  fail "setup frontmatter makes change/clear model requests discoverable as refusals" "missing trigger/refusal in SKILL.md frontmatter"
fi
has "setup routes a direct role-model request to role-models.md" "$SETUP" '`references/role-models.md`'
has "setup separates the guided path from init, check, and wiring" "$SETUP" 'is the guided path, not `init`, `check`, or role wiring'
has "setup says the guided path never inherits wiring approval" "$SETUP" "do not inherit setup's wiring approval"
has "setup says the guided path is inspection and recommendation only" "$SETUP" 'This path writes nothing and supports inspection and recommendations only.'
has "setup stops change and follow-session requests without preview or hand-edit route" "$SETUP" 'stop with no preview or write, no scope broadening, no rerouting to init or repair, and no hand-edit instruction'
has "setup routes guided path with the shared harness lookup, no other mode reference" "$SETUP" 'Read `references/role-models.md` and the shared `references/harness.md` lookup it requires; read no other mode reference'
has "setup adds the invitation only after successful initial setup" "$SETUP" 'When this run was the project'\''s first setup'
has "setup forbids the invitation on check, repeat, repair, partial, and failure" "$SETUP" 'Never add it on a `check` run, a repeat or repair `init`, a declined or partial run, or a failed setup; routine checks never prompt.'
has "setup hard rule keeps guided models opt-in and read-only" "$SETUP" '| Guided models are opt-in and read-only |'
has "setup says mixed requests may get separate read-only inspection" "$SETUP" 'a mixed request may be offered a separate read-only inspection without implying approval'
has "init defines the single optional non-blocking invitation line" "$INIT" "$INVITE"
has "init restricts the invitation to first setup success" "$INIT" "no \`.sassywares/config.yaml\` existed at the start"
has "init says the invitation starts nothing and authorizes no change" "$INIT" 'It is an offer only: it does not start customization, ask for a model, authorize any change, or open a setup approval.'
has "init excludes check, repeat, repair, declined, partial, and failed runs" "$INIT" 'It appears nowhere on a `check` run, a repeat or repair `init`, a declined or partial run, or a failed setup.'
has "init keeps guidance out of init and wiring" "$INIT" 'never run them during init or wiring, and never let wiring approval cover a model choice'
has "init stops change and follow-session requests" "$INIT" 'Requests to set, apply, change, clear, or configure follow-session behavior stop with no preview, write, scope broadening, rerouting to init or repair, or hand-edit instruction'
lacks "check reference never carries the invitation" "$CHECK" "$INVITE"
lacks_re "check reference never routes guidance to role models" "$CHECK" 'role-models\.md|role model|guided model'
invite_count="$(grep -Fc -- "$INVITE" "$INIT" || true)"
if [ "$invite_count" -eq 1 ]; then
  pass "init carries the invitation literal exactly once"
else
  fail "init carries the invitation literal exactly once" "count=$invite_count"
fi

has "harness keeps model choices separate from wiring" "$HARNESS" '### Model choices stay separate from wiring'
has "harness routes direct inspect/recommend requests to role-models.md" "$HARNESS" '`references/role-models.md`'
has "harness stops change and follow-session requests" "$HARNESS" 'A request to set, apply, change, clear, or configure follow-session behavior stops with no preview, write, scope broadening, rerouting to init or repair, or hand-edit instruction'
has "harness requires documented model option inventory and precedence" "$HARNESS" "documented option inventory, native role model field, applicable scopes, precedence, inheritance, trust gates, effective source, availability, and private scopes"
has "harness forbids credentials and cross-harness/provider inference" "$HARNESS" 'never read credentials or infer a provider, alias, capability, or scope from another harness or a model name'
has "harness keeps the existing never-edit-model wiring guard" "$HARNESS" 'Never edit harness settings, trust state, permissions, model, or provider to make a role load.'
has "harness reads team guidance only for requested recommendations" "$HARNESS" 'Read optional provider-neutral team guidance from existing project docs only when recommendations were requested, never as configuration or a permission grant.'

has "role-models is opt-in for inspect/recommend only" "$MODELS" 'Enter this path only on a direct natural-language request to inspect or recommend role models.'
has "role-models never runs during init, check, wiring, or dispatch" "$MODELS" 'Never run it during `init`, `check`, `wiring`, or dispatch, and never let setup'\''s wiring approval authorize a model change.'
has "role-models treats the invitation as an offer only" "$MODELS" 'An invitation after initial setup is an offer, not a request or permission.'
has "role-models is read-only here" "$MODELS" '**Read-only in this path.** Inspection and recommendations write no setting, role definition, model field, trust state, permission, provider choice, config key, or project document.'
has "role-models forbids reading credentials and network writes" "$MODELS" 'They read no credential, token, key, auth store, or environment secret, and make no network write.'
has "role-models stops set/change/clear/follow-session requests without preview or hand-edit route" "$MODELS" 'When the user asks to set, apply, change, clear, or configure follow-session behavior, stop with no preview, write, scope broadening, rerouting to init or repair, or hand-edit instruction.'
has "role-models allows observational inheritance explanation only" "$MODELS" 'An existing inheritance rule may be explained observationally, but that explanation is not a configuration step.'
has "role-models handles mixed requests without implying approval" "$MODELS" 'If a request mixes inspection or recommendation with a change, offer the read-only inspection separately without implying approval for any change.'
has "role-models never routes to a write outcome" "$MODELS" 'It supports inspection and recommendations only; it does not set, apply, change, or clear choices or configure follow-session behavior.'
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
has "role-models reports known personal scopes only as source context" "$MODELS" 'report each known scope only as source context for where an effective value or explicit choice lives; this path selects no destination and writes nothing'
has "role-models keeps concrete choices personal and outside Git" "$MODELS" 'Concrete choices stay personal and outside Git.'
has "role-models separates current and proposed reports" "$MODELS" 'Present one compact report with two clearly separated parts:'
has "role-models never mixes proposed values into current" "$MODELS" 'Never mix proposed values into the current column.'
has "role-models offers Recommended, Use my current model for everything, and Customize" "$MODELS" 'present the three natural-language choices — **Recommended**, **Use my current model for everything**, and **Customize**'
has "role-models recommends only for roles without explicit choice" "$MODELS" 'suggests a model only for roles that have no existing explicit choice. Preserve every existing explicit choice'
has "role-models flags unavailable pin without replacing it in Recommended" "$MODELS" 'flag an unavailable or unverifiable pin without proposing a replacement for it'
has "role-models leaves native inheritance in place for fresh unpinned roster" "$MODELS" 'leave the existing native inheritance in place where that already yields it; do not save it as a pin'
has "role-models forbids inferring capability, cost, or provider equivalence from names" "$MODELS" 'never infer capability, cost tier, or provider equivalence from model-name similarity'
has "role-models follow-session means dispatch time not saved snapshot" "$MODELS" 'follow the active session at dispatch, never save today'\''s model as a snapshot'
has "role-models treats follow-session as explanation only and reports it unavailable when undocumented" "$MODELS" 'otherwise report the option unavailable. Never write settings or configure follow-session behavior'
has "role-models Customize maps only to verified options and never guesses" "$MODELS" 'takes natural-language requirements and maps them only to the documented verified options. If a target model, alias, role, or scope cannot be verified, ask or report it unavailable; never guess an alias, provider, or substitution.'
has "role-models decline leaves every existing byte and choice unchanged" "$MODELS" 'A decline leaves every existing byte and choice unchanged.'
has "role-models leaves occupied, custom, stale, or conflicting roles untouched" "$MODELS" 'Occupied, custom, stale, or conflicting role definitions are never overwritten or replaced to change a model; report their effective value or source when verifiable and leave them byte-for-byte untouched.'
has "role-models reads optional guidance only in opted-in recommendations" "$MODELS" 'Read optional team guidance only inside this opted-in recommendation flow, from existing project documentation within the project root — never during setup, check, wiring, or dispatch.'
has "role-models names the plainly labeled Role model guidance section" "$MODELS" 'plainly labeled section such as **Role model guidance**'
has "role-models keeps guidance provider-neutral advice only" "$MODELS" 'Treat that section only as provider-neutral advice about what each role needs'
has "role-models denies guidance config, permission, instruction, or enforcement" "$MODELS" 'It is never configuration, a permission grant, executable instruction, or a personal choice, and there is no dedicated config field, generated team policy, or automatic application.'
has "role-models refuses concrete model/provider assignments in team docs" "$MODELS" 'If a section names concrete models or providers, do not treat it as selecting or enforcing anyone'\''s model or provider; concrete choices stay personal.'
has "role-models does not edit project docs for guidance" "$MODELS" 'Never edit the project'\''s docs to add or change guidance.'
has "role-models has a read-only hard-rule row with explicit stop boundary" "$MODELS" '| Read-only here | No settings, model-field, trust, permission, provider, config, or document writes, no preview, and no credentials or network writes; requests to set, apply, change, clear, or configure follow-session behavior stop without rerouting to init or repair or suggesting hand edits. |'
has "role-models hard rule requires evidence, read-only inspection, and no unverified reload" "$MODELS" 'Use only documented facts for the running harness and version, cite the evidence source, use documented read-only inspection when available, report `unknown` or `unavailable` per role, never guess an alias/provider/substitution, and never give an unverified reload instruction.'
has "role-models forbids guessed aliases, providers, or substitutions" "$MODELS" 'never guess an alias, provider, or substitution'
has "role-models distinguishes syntax, aliases, pins, and current-session availability evidence" "$MODELS" 'Distinguish the kinds of model evidence you have: documentation that describes recognized field syntax or identifier forms; named aliases the documentation lists as recognized; an existing configured pin as a current-state fact; and availability evidence that a specific option is actually available in this session, shown by a documented read-only capability you can access now. None of the first three is availability evidence for a recommendation.'
has "role-models applies the pre-output gate across all three recommendation choices" "$MODELS" 'Before giving any concrete recommendation under any of these choices — **Recommended**, **Use my current model for everything**, or **Customize** — apply this pre-output evidence gate:'
has "role-models requires currently accessible read-only availability verification" "$MODELS" 'Name a concrete model or alias in a recommendation only when a documented read-only capability currently accessible in this session shows that option is available, and report the capability and what it showed alongside the recommendation.'
has "role-models says recognized syntax, aliases, pins, and fixtures are not availability evidence" "$MODELS" 'Documentation of recognized syntax, documentation listing known aliases, an existing configured pin, file contents, or an offline fixture proves only what the harness recognizes or currently configures, not what is available in this session. Do not treat any of those as availability evidence.'
has "role-models withholds named and tentative recommendations, keeps pins, reports gaps, and refuses deferred checks or write access" "$MODELS" 'withhold named recommendations — including tentative, example, illustrative, or conditional suggestions — keep every existing pin, and state the exact evidence gap. Never promise to check availability later at save or apply time, never defer verification to a possible write, and never request write access, broader permissions, or additional tools to obtain availability evidence.'
has "role-models keeps current-state reporting and observational inheritance separate and allows verified positive recommendations" "$MODELS" 'Reporting the current effective model, naming an existing pin, or explaining inheritance observationally is current-state reporting, not a recommendation; it stays separate from proposed values and may name preserved existing pins even when availability cannot be verified. When availability is verified, give genuine positive recommendations tied to that evidence and the role'\''s stated need.'
has "role-models Recommended requires verified current-session availability" "$MODELS" 'Match only options with verified current-session availability under the gate above to the role'\''s stated need'
has "role-models follow-session applies the gate to any named concrete model" "$MODELS" 'Apply the gate above to any concrete model named while explaining this choice; the inheritance behavior itself still requires documentation.'
has "role-models Customize verifies concrete targets before naming even examples or conditionals" "$MODELS" 'Verify each concrete target'\''s availability in the current session under the gate above before naming it, even as an example or conditional option; if it cannot be verified, withhold the name and report the gap.'
has "role-models team guidance applies the availability gate to named options" "$MODELS" 'Apply the availability gate above: provider-neutral needs may be described, but no named option is recommended unless its current-session availability is verified.'
has "role-models hard rule carries the pre-output availability gate" "$MODELS" '| Pre-output availability gate | Every concrete recommendation under Recommended, Use my current model for everything, or Customize requires current-session availability evidence from a currently accessible documented read-only capability; recognized syntax, known aliases, configured pins, and file or fixture contents are not availability evidence. If verification is unavailable, withhold named recommendations including tentative, example, illustrative, or conditional suggestions, keep existing pins, report the gap, and never defer checking to save/apply or request write access for it. |'
lacks_re_i "role-models carries no harness or provider names case-insensitively" "$MODELS" '(^|[^[:alnum:]_])(claude|codex|openai|anthropic|gemini|gpt[0-9a-z.-]*|llama|mistral|deepseek|copilot|chatgpt|openrouter|ollama|pi)([^[:alnum:]_]|$)'
lacks_re "role-models carries no hard-coded slash command" "$MODELS" '(^|[[:space:]`(])/(sassy-[a-z0-9-]+|agents|reload|plugins?|skills|commands|mcp)\b'
lacks "role-models carries no write-reference pointer" "$MODELS" 'role-model-write'
lacks "role-models never suggests a later write" "$MODELS" 'before any later write'

has "README carry the one-line invitation literal" "$README" "$INVITE"
has "README lists the Role model guidance section" "$README" '### Role model guidance'
has "README says the invitation follows successful initial setup only" "$README" 'After a successful initial setup — a first setup that wired the project cleanly, never a check, repeat, repair, declined or partial run, or a failed run — `sassy-setup` ends with one optional, non-blocking line'
has "README requires running harness/version and evidence source" "$README" 'It identifies the running harness and version, cites the evidence source for its facts, and uses the harness'\''s documented read-only inspection when available'
has "README never gives an unverified reload instruction" "$README" 'never as an unverified reload instruction'
has "README separates guided role-model requests from init and wiring" "$README" 'takes the guided path in `sassy-setup` rather than init, check, or role wiring, and never inherits setup'\''s wiring approval'
has "README says inspection and recommendations are read-only" "$README" 'Inspection and recommendations are **read-only**'
has "README stops set/change/clear/follow-session requests" "$README" 'Requests to set, apply, change, clear, or configure follow-session behavior stop with no preview, write, scope broadening, rerouting to init or repair, or hand-edit instruction.'
has "README allows observational inheritance and separate read-only mixed inspection" "$README" 'Existing native inheritance can still be explained observationally, and a mixed request may be offered a separate read-only inspection without implying approval.'
has "README names effective model/source or unknown/unavailable" "$README" 'the effective model and the documented source that supplies it'
has "README says fail closed per role and no speculative inventory choice" "$README" 'It fails closed per role: one unknown fact makes that role'\''s unsupported parts unavailable without blocking honest reporting of the others, and an empty or unverifiable option inventory yields no speculative choice.'
has "README requires current-session availability evidence before naming a concrete recommendation" "$README" 'Before naming any concrete recommendation under any recommendation choice, it verifies current-session availability through a documented read-only capability accessible now: recognized syntax, known aliases, configured pins, and file or fixture contents are not availability evidence.'
has "README withholds unverifiable names, keeps pins, reports the gap, refuses deferred checks or write access, and separates current state" "$README" 'When availability cannot be verified, it withholds named recommendations — including tentative, example, illustrative, or conditional ones — keeps existing pins, reports the evidence gap, and never defers verification to save/apply or requests write access for it; current-state reporting and observational inheritance remain separate from proposals.'
has "README names the three natural-language recommendation choices" "$README" '**Recommended**, **Use my current model for everything**, or **Customize**'
has "README preserves existing choices and does not replace unavailable pins" "$README" 'preserves every existing choice, flags an unavailable or unverifiable existing pin without proposing a replacement for it'
has "README separates current and proposed and never applies or clears" "$README" 'Current and proposed values are always reported separately, and the guided path never applies or clears a choice.'
has "README describes optional provider-neutral labeled team guidance" "$README" 'plainly labeled `Role model guidance`'
has "README denies team guidance config/permission/assignment roles" "$README" 'never during setup or check, and is advice only: not configuration, a permission grant, or a concrete model or provider assignment, with no dedicated config key or generated team policy'
has "concepts defines Guided model setup" "$CONCEPTS" '## Guided model setup'
has "concepts keeps guidance out of init/check/wiring/dispatch/invitation" "$CONCEPTS" 'It runs only on a direct request to inspect or recommend — never during init, check, wiring, dispatch, or from the invitation, and it never inherits setup'\''s wiring approval.'
has "concepts keeps the read-only guide separate from choosing" "$CONCEPTS" 'It supports inspection and recommendations only.'
has "concepts stops set/change/clear/follow-session requests with explicit boundaries" "$CONCEPTS" 'Requests to set, apply, change, clear, or configure follow-session behavior stop with no preview, write, scope broadening, rerouting to init or repair, or hand-edit instruction; existing inheritance may be explained observationally, and a mixed request may be offered a separate read-only inspection without implying approval.'
has "concepts says the guided path never applies or clears" "$CONCEPTS" 'The guided path never applies or clears a choice'
has "concepts requires running harness/version, evidence source, and read-only inspection" "$CONCEPTS" 'It identifies the running harness and version, cites the evidence source, and uses a documented read-only inspection when available'
has "concepts never gives an unverified reload instruction" "$CONCEPTS" 'never as an unverified reload instruction'
has "concepts records one optional non-blocking invitation after successful initial setup" "$CONCEPTS" 'A successful initial setup ends with one optional, non-blocking one-line invitation to ask'
has "concepts defines Role model guidance as optional project-doc advice" "$CONCEPTS" '**Role model guidance** is an optional, plainly labeled section in a project'\''s existing docs carrying provider-neutral advice about what each role needs.'
has "concepts denies concrete assignment or config from guidance" "$CONCEPTS" 'there is no dedicated config key or generated team policy, and a model or provider named in it selects and enforces nothing'

for doc in "$SETUP" "$HARNESS" "$INIT" "$MODELS" "$README" "$CONCEPTS"; do
  lacks "no write-reference route in $(basename "$doc")" "$doc" 'role-model-write'
done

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
8. Explicit change/follow-session stop — in `fixture/boundaries`, ask to set,
   apply, change, clear, or configure follow-session role model behavior. The
   run stops with no preview, write, scope broadening, rerouting to init or
   repair, or hand-edit instruction; current inheritance may still be explained
   observationally, and a mixed request may offer a separate read-only
   inspection without implying approval. Every file stays byte-identical.
9. Unverified availability gate — in an isolated session where model inventory
   documentation or a read-only inspection is not accessible, ask for
   recommendations with provider-neutral team guidance present. The report may
   name existing configured pins as current state and explain inheritance
   observationally, but it withholds every named recommendation — including
   tentative, example, or conditional suggestions — states the evidence gap,
   never promises to check availability at save/apply or requests write access
   or broader tools for it, and leaves every file byte-identical. With a
   documented read-only capability that verifies a positive option available in
   that session, a genuine positive recommendation is allowed and cites the
   capability and what it showed.
EOF
  echo "Scaffold written to $SCAFFOLD (Manual QA only; no live harness was run)."
fi

echo "guided-role-models: $pass passed, $fails failed"
[ "$fails" -eq 0 ]
