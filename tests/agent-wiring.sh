#!/usr/bin/env bash
# Offline checks for the shared agent-wiring, dispatch, and portability contract:
#   - prose assertions over the shipped setup/harness/cycle/ticket text,
#   - a structural guard scanning every live text file under skills/, including
#     roles, scripts, assets, extensionless files, and new skills, for hard-coded
#     harness commands, native tool requirements, and obsolete agent-install steps,
#     with seeded disposable fixtures,
#   - a disposable Git fixture proving the real bundled config check is
#     check-only and does not inspect or write role definitions,
#   - an optional --scaffold fixture for live Manual QA only (P2).
# The script does not run a harness transport, native registration, or live
# dispatch; those are recorded separately as Manual QA (P2-Q1/Q2/Q3).
set -uo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
command -v git >/dev/null 2>&1 || { echo "FAIL: git is required" >&2; exit 2; }
[ -d "$REPO/skills/starcrew-setup" ] || { echo "FAIL: repo path unresolved: $REPO" >&2; exit 2; }
TMP="$(mktemp -d "${TMPDIR:-/tmp}/sassy-agent-wiring.XXXXXX")" || { echo "FAIL: mktemp failed" >&2; exit 2; }
[ -n "$TMP" ] && [ -d "$TMP" ] || { echo "FAIL: temp directory not created" >&2; exit 2; }
trap 'rm -rf "$TMP"' EXIT
. "$REPO/tests/runtime-user-fixture.sh"

pass=0
fails=0
pass() { echo "ok $((++pass)) - $1"; }
fail() { echo "FAIL $((++fails)) - $1${2:+: $2}"; }

HARNESS="$REPO/skills/starcrew-setup/references/harness.md"
INIT="$REPO/skills/starcrew-setup/references/init.md"
CHECK="$REPO/skills/starcrew-setup/references/check.md"
SETUP="$REPO/skills/starcrew-setup/SKILL.md"
CYCLE="$REPO/skills/starcrew-cycle/SKILL.md"
TICKET="$REPO/skills/starcrew-ticket/references/configure.md"
ASSET_README="$REPO/skills/starcrew-setup/assets/sassywares-readme.md"

literal() { # literal <file> <literal>
  grep -Fq -- "$2" "$1"
}
has() { # has <name> <file> <literal>
  if literal "$2" "$3"; then pass "$1"; else fail "$1" "missing in $2: $3"; fi
}
has_re() { # has_re <name> <file> <regex>
  if grep -Eq -- "$3" "$2"; then pass "$1"; else fail "$1" "missing regex in $2: $3"; fi
}
lacks() { # lacks <name> <file> <literal>
  if literal "$2" "$3"; then fail "$1" "unexpected in $2: $3"; else pass "$1"; fi
}
lacks_re() { # lacks_re <name> <file> <regex>
  if grep -Eq -- "$3" "$2"; then fail "$1" "unexpected regex in $2: $3"; else pass "$1"; fi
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

# D9 structural guard. Every live text file under skills/ is shared
# instruction or runnable/template tooling, including roles, scripts, assets,
# extensionless files, and any newly added skill. The patterns reject a
# universal slash/CLI invocation or fixed resume command, a required native
# tool, and an old separate agent-install step. Report relative file:line so a
# failure is actionable. Historical docs and consumer guides outside skills/ are
# not scanned, and installer-owned paths stay outside these patterns.
#
# The fixed-command class is intentionally lexical: it catches slash commands
# plus the plain claude/codex/pi resume, continue, and session spellings below
# (including flags before the subcommand). Aliases, wrapper scripts, arbitrary
# option values, other harnesses, and invented subcommands are outside its
# limit. A line is exempt only when that same line carries both an explicit
# example marker and a documentation attribution; an adjacent unlabelled
# instruction never inherits the exemption.
FIXED_CMD='(^|[[:space:]`(])/((sassy|starcrew)-[a-z0-9-]+|agents|reload|plugins?|skills|commands|mcp)\b|\bclaude[[:space:]]+(-[^[:space:]`]+[[:space:]]+)*(mcp|agents|plugin|plugins|--resume|-r|--continue|-c)\b|\bpi[[:space:]]+(-[^[:space:]`]+[[:space:]]+)*(agents|install|mcp|--resume|-r|--continue|-c|--session(-id)?)\b|\bcodex[[:space:]]+(-[^[:space:]`]+[[:space:]]+)*((exec[[:space:]]+)?resume|--resume)\b'
NATIVE_TOOL='\b(Read|Write|Edit|MultiEdit|Grep|Glob|Bash|Task|Agent|Skill|WebFetch|WebSearch|NotebookEdit|TodoWrite|AskUserQuestion|ExitPlanMode)[[:space:]]+tool\b|`(Read|Write|Edit|MultiEdit|Grep|Glob|Bash|Task|Agent|Skill|WebFetch|WebSearch|NotebookEdit|TodoWrite|AskUserQuestion|ExitPlanMode)`|\b(TodoWrite|NotebookEdit|WebFetch|WebSearch|MultiEdit|AskUserQuestion|ExitPlanMode)\b|\bmcp__[A-Za-z0-9_]+|\bfunctions\.[A-Za-z_][A-Za-z0-9_]*|\b(Use|Call|Invoke|Requires?|Must use|Must call)[[:space:]]+(the[[:space:]]+)?(Read|Write|Edit|MultiEdit|Grep|Glob|Bash|Task|Agent|Skill|WebFetch|WebSearch|NotebookEdit|TodoWrite|AskUserQuestion)\b'
OLD_INSTALL='install\.sh\b|~/\.hermes\b|HERMES_[A-Za-z_]+|\bcurl\b[^|]*\|[[:space:]]*(sh|bash)\b|\bwget\b[^|]*\|[[:space:]]*(sh|bash)\b|\bgit[[:space:]]+clone\b[^[:space:]]*[[:space:]]+[^[:space:]]*sassy-agents\b|\b(install|setup|clone|add|download)[^[:space:]]*[[:space:]]+[^[:space:]]*sassy-agents\b|\bsassy-agents\b[^[:space:]]*[[:space:]]+(install|setup)\b'
EXAMPLE_MARKER='(^|[^[:alnum:]])(for example|example|e\.g\.)([^[:alnum:]]|$)'
EXAMPLE_DOCS='(^|[^[:alnum:]])(documentation|docs|documented)([^[:alnum:]]|$)'
is_labelled_example() { # is_labelled_example <line>
  printf '%s\n' "$1" | grep -Eiq -- "$EXAMPLE_MARKER" \
    && printf '%s\n' "$1" | grep -Eiq -- "$EXAMPLE_DOCS"
}
portability_scan() { # portability_scan <root> <out>; 0 clean, 1 findings, 2 error
  local root="$1" out="$2"
  : > "$out" || return 2
  (
    cd "$root" || exit 2
    while IFS= read -r file; do
      # Skip binary files and files with no text content.
      grep -Iq . "$file" || continue
      while IFS= read -r match; do
        num="${match%%:*}"
        text="${match#*:}"
        is_labelled_example "$text" && continue
        for spec in "fixed-command:$FIXED_CMD" "native-tool:$NATIVE_TOOL" "obsolete-install:$OLD_INSTALL"; do
          category="${spec%%:*}"
          pattern="${spec#*:}"
          if printf '%s\n' "$text" | grep -Eq -- "$pattern"; then
            printf '%s:%s: [%s] %s\n' "$file" "$num" "$category" "$text"
          fi
        done
      done < <(grep -nE -e "$FIXED_CMD" -e "$NATIVE_TOOL" -e "$OLD_INSTALL" "$file" || true)
    done < <(find skills -type f | LC_ALL=C sort)
  ) >> "$out" || return 2
  [ ! -s "$out" ] || return 1
}
make_skill_fixture() { # make_skill_fixture <dir>
  mkdir -p "$1" && cp -R "$REPO/skills" "$1/skills"
}
write_new_skill() { # write_new_skill <file> <line-8> [line-10]
  mkdir -p "$(dirname "$1")" || return 1
  {
    printf '%s\n' \
      '---' \
      'name: starcrew-new' \
      'description: Fixture skill for portability regression checks.' \
      '---' \
      '' \
      '# Fixture skill' \
      '' \
      "$2"
    if [ -n "${3:-}" ]; then printf '\n%s\n' "$3"; fi
    printf '\n%s\n' 'Follow the starcrew-setup harness reference before dispatch.'
  } > "$1"
}
scan_fixture_case() { # scan_fixture_case <name> <fixture-root> <file:line> <category>
  local name="$1" root="$2" loc="$3" cat="$4" out
  out="$TMP/scan-${name// /-}.out"
  local rc=0
  portability_scan "$root" "$out" || rc=$?
  if [ "$rc" -ne 1 ]; then
    fail "$name" "expected one finding (exit 1), got exit $rc: $(cat "$out")"
  elif [ "$(grep -c . "$out")" -ne 1 ]; then
    fail "$name" "expected one finding, got: $(cat "$out")"
  elif ! grep -Fq -- "$loc: [$cat]" "$out"; then
    fail "$name" "expected $loc: [$cat], got: $(cat "$out")"
  else
    pass "$name -> $(cat "$out")"
  fi
}

# --- Shared setup contract -------------------------------------------------
has "roles ship from bundled assets and need no second download" "$HARNESS" \
  "They are harness-neutral assets delivered by the suite install, not native agent registrations, and they need no second download."
has "no suite runner, fallback matrix, or per-harness template" "$HARNESS" \
  "There is no suite runner, fallback matrix, or per-harness definition template."
for fact in "native agent-definition format" "managed, session or CLI, project" "precedence between those scopes" "trust or another gate" "dispatched by name" "tool or permission restrictions are actually enforced"; do
  if grep -Fqi -- "$fact" "$HARNESS"; then pass "harness inspection covers: $fact"; else fail "harness inspection covers: $fact"; fi
done
has "inspection uses the running harness's docs, never another harness's format" "$HARNESS" \
  "never infer a path, format, precedence, or capability from another harness"
has "unestablished facts are unavailable with nothing written" "$HARNESS" \
  "that capability is **unavailable**: write nothing and do not guess"
has "never edits settings, trust, permissions, model, or provider" "$HARNESS" \
  "Never edit harness settings, trust state, permissions, model, or provider to make a role load."

for class in "already present" "stale" "conflict" "unavailable" "newly wired"; do
  has "classifies role as $class" "$HARNESS" "**$class**"
done
has "missing role is proposed before approval, missing in check, newly wired only after write" "$HARNESS" \
  "reported as **proposed** during init before approval and as **missing** in a check report; only a verified write makes it **newly wired**"
has "effective resolution spans every applicable scope before considering destination" "$HARNESS" \
  "Resolve the role across every applicable scope reachable from this run before considering a destination."
has "a shadowed or shadowing addition leaves existing resolution in place" "$HARNESS" \
  "leave the existing resolution in place and write nothing"
has "already present means current canonical effective role" "$HARNESS" \
  "its frontmatter name matches and its body matches the bundled asset after the harness's own frontmatter"
has "stale requires established provenance, not mere difference" "$HARNESS" \
  "Differing content alone proves nothing."
has "stale is never auto-refreshed" "$HARNESS" \
  "Leave it active and byte-for-byte untouched; never auto-refresh or overwrite."
has "conflict preserves every byte and chooses no winner" "$HARNESS" \
  "Preserve every byte; report the conflict and effective definition; setup writes nothing and chooses no winner."
has "unavailable writes nothing speculative" "$HARNESS" \
  "Write nothing speculative and offer no fresh-init addition for that role/scope."
has "check never previews, wires, or changes a definition" "$HARNESS" \
  "Check mode only inspects and reports these classes. It never previews a write as approval, never wires, and never changes a definition."
has "only missing roles are offered approved fresh additions" "$HARNESS" \
  "Missing is the only role status that setup may offer to add from the bundle in an approved fresh init."
has "stale route is explicit user resolution outside setup then re-evaluation" "$HARNESS" \
  "the user resolves it explicitly through their harness outside setup (update, replace, or remove as they choose), then reruns setup to re-evaluate"
has "stale never presents deletion as the only route" "$HARNESS" \
  "Deletion is never presented as the only route."
has "conflict route is explicit user resolution and never deletion-only" "$HARNESS" \
  "The user resolves it explicitly through their harness outside setup (edit, replace, remove, or resolve the scope as their harness documents), then reruns setup to re-evaluate. Never suggest deletion as the only path."
has "unavailable reports missing capability and offers no speculative write" "$HARNESS" \
  "Write nothing speculative and offer no fresh-init addition for that role/scope."
has "scope ambiguity for one name does not block other safe missing roles" "$HARNESS" \
  "Scope ambiguity for one role name blocks only that name: resolve and add other genuinely missing roles whose scope and capability are unambiguous and safe."
has "pre-write re-inspects effective name, approved scope, trust, destination" "$HARNESS" \
  "**Re-inspect immediately before each write.** For each role, re-resolve its effective name across every applicable scope, re-confirm the approved scope, trust gate, destination path, and that the role is still genuinely missing."
has "write uses documented or atomic exclusive/no-clobber create" "$HARNESS" \
  "Use the harness's documented write operation when it provides one, or an atomic exclusive/no-clobber create so an existing destination cannot be overwritten."
has "changed resolution blocks that role with no speculative write" "$HARNESS" \
  "make no speculative write for that role, leave every byte unchanged, and report it as **blocked/conflict**"
has "other safe approved missing roles continue after one blocked" "$HARNESS" \
  "Continue with other approved genuinely missing roles whose scope remains unambiguous and safe; do not retry-loop the blocked role."
has "no cross-scope transactional guarantee" "$HARNESS" \
  "There is no guarantee that resolving or writing several roles or scopes is atomic against another process or user changing a scope in between"
has "each write is independently re-inspected and post-verified" "$HARNESS" \
  "each write is independently re-inspected before creation and verified afterwards by re-reading and re-resolving it through the harness's documented scopes"
has "dispatch stop names user route for stale/conflict/unavailable" "$HARNESS" \
  "For a stale, conflicting, or unavailable role, the stop names the user route above (resolve outside setup and re-run setup); setup itself never overwrites or auto-refreshes it."

has "preview reports exact scope, destination, and complete definition" "$HARNESS" \
  "preview each proposed addition with its exact scope, destination path, and the complete native definition to be written"
has "preview explains the documented fields" "$HARNESS" \
  "Explain which documented format fields it uses."
has "approval asks once and explicitly" "$HARNESS" \
  "Ask once, explicitly, before creating any proposed definition."
has "decline writes nothing and leaves existing bytes unchanged" "$HARNESS" \
  "A decline writes nothing and reports each proposed role as declined; existing definitions stay byte-for-byte unchanged."
for forbidden in "Never truncate, overwrite, merge into, rename, move, or refresh" "never create a second same-name definition in another scope" "Set no model or provider." "preserve both the role's read-only boundary and every capability its instructions require" "Never widen permissions." "Never clone an external definitions repository, run an install script, or add a second download"; do
  has "write rule: ${forbidden%% *}" "$HARNESS" "$forbidden"
done
has "partial write names created, failed, and still missing" "$HARNESS" \
  "report a **partial write** naming exactly which definitions were created, which failed, which remain missing, and any changed or blocked role"
has "retry re-inspects first and writes only still-missing approved definitions" "$HARNESS" \
  "A retry re-inspects disk and effective resolution first, writes only still-missing approved definitions, and leaves everything else unchanged."
has "repeat or check-only changes no agent file" "$HARNESS" \
  "A repeat run or check-only run changes no agent file."

has "routing ban does not prohibit approved missing role creation" "$SETUP" \
  "routing never touches \`CLAUDE.md\` or a per-harness agent file. This does not prohibit step 5's approved missing-only native role creation."
has "init separates routing from approved role creation" "$INIT" \
  "This routing restriction does not prohibit the approved missing-only native role creation below."

# --- Shared dispatch boundary ---------------------------------------------
has "dispatch resolves current canonical role before invocation" "$HARNESS" \
  "Before dispatch, establish that the effective role is the current canonical definition"
has "non-canonical effective role stops and points at setup" "$HARNESS" \
  "stop and point at \`starcrew-setup\`; never silently use another definition for the name and never substitute a generic agent"
has "effective role is checked every run, not only after setup" "$HARNESS" \
  "Check this again on each run, not only when setup wrote the file."
has "role loads once via documented direct load" "$HARNESS" \
  "Prefer the harness's documented way to load the selected canonical role directly in the child."
has "single embedded copy is the documented last resort" "$HARNESS" \
  "a single embedded copy of the canonical role in that definition is the acceptable last resort"
has "role is never pasted again into the task brief" "$HARNESS" \
  "Never also paste the role into the task brief."
has "brief carries only task-specific work when harness supplies role" "$HARNESS" \
  "When the harness already supplies the role, send only the task-specific brief and expected result."
has "grounding path is passed, not pasted contents" "$HARNESS" \
  "Pass the shared \`/tmp/sassywares/grounding/<key>.md\` path when the caller already has a usable brief, rather than pasting the brief into every dispatch."
has "documented alternatives only and report when used" "$HARNESS" \
  "Use another mechanism only when the current harness documents it and it preserves every required property."
has "parallel requires documented support" "$HARNESS" \
  "\"In parallel\" means several dispatches in one turn when the harness documents that; otherwise run them sequentially and do not claim parallel execution."
has "independence is documented, never assumed" "$HARNESS" \
  "A fresh child explicitly documented as isolated has independent context."
has "resumed or inline step is not independent context" "$HARNESS" \
  "A same-context step, a resumed agent that retains the caller's history, or an inline step is not independent context; never present it as independent review or validation."
has "independent context and enforced access are reported separately" "$HARNESS" \
  "Report independent context and enforced access as separate properties."
has "role text is instruction-only absent documented enforcement" "$HARNESS" \
  "Role text saying read-only is instruction-only unless the harness documents and applies a native tool or permission restriction for that role in this run."
has "ordinary review may disclose instruction-only read-only behavior" "$HARNESS" \
  "Ordinary review may proceed with instruction-only read-only behavior when disclosed as instruction-only."
has "required enforced read-only stops when unavailable" "$HARNESS" \
  "A workflow that explicitly requires enforced read-only access stops and reports it unavailable when the harness cannot provide it."
has "never widens permissions or trust for dispatch" "$HARNESS" \
  "Never widen existing permissions or trust to make a dispatch run."
has "uninstalled agent stops and points at setup" "$HARNESS" \
  "**Agent not installed** — stop and point at \`starcrew-setup\`"
has "only explicit calling-skill fallback permits inline ticket scout" "$HARNESS" \
  "The one exception is a bounded inline fallback that the calling skill itself names for a read-only step"
has "cannot dispatch discloses inline and both missing properties" "$HARNESS" \
  "say in your result that it ran inline and that it is neither independent context nor enforced access"
has "required property unavailable stops rather than skips" "$HARNESS" \
  "If the workflow requires either property, stop and report the required capability unavailable. Never skip the step."

# --- Setup docs agree and legacy path is gone ------------------------------
has "init reports proposed/missing/stale/conflict/unavailable distinctly" "$INIT" \
  "**already present**, **stale**, **conflict**, **unavailable**, or **proposed**"
has "init says any occupied scope is not missing" "$INIT" \
  "A role occupied in any applicable scope is not missing"
has "init asks once for explicit yes after full preview" "$INIT" \
  "Show every proposed addition with its exact scope, destination, and complete native definition, explain which documented fields it uses, and ask once for an explicit yes."
has "init reports partial failure accurately" "$INIT" \
  "A partial failure reports exactly what was written, what failed, what is still missing, and what was blocked"
has "init separates project and user scope" "$INIT" "**Project scope** — only this project"
has "init distinguishes missing-only offer and stale/conflict user route" "$INIT" \
  "only genuinely **missing** roles may be proposed for an approved fresh addition"
has "init says stale/conflict user resolves outside setup then re-evaluates" "$INIT" \
  "A **stale** or **conflict** role is left alone and reported with the route that the user resolves it explicitly through their harness outside setup, then reruns setup to re-evaluate — never an overwrite, auto-refresh, or deletion as the only path"
has "init scope ambiguity does not block other missing safe roles" "$INIT" \
  "Scope ambiguity for one role name does not block proposing or wiring other genuinely missing roles whose scope and capability are unambiguous and safe."
has "init re-inspects before write and blocks changed role" "$INIT" \
  "Immediately before each write, re-resolve the effective name across all applicable scopes and re-confirm the approved scope, trust, and destination; use the harness's documented write operation or an atomic exclusive/no-clobber create."
has "init changed resolution makes no speculative write and reports blocked/conflict" "$INIT" \
  "make no speculative write for that role, leave bytes unchanged, report a **blocked/conflict** role with its user route"
has "init disclaims transactional cross-scope guarantee" "$INIT" \
  "There is no transactional guarantee across scopes: each role is independently re-inspected before creation and post-verified by re-reading and re-resolving it."
has "init user scope has no speculative directory" "$INIT" \
  "A harness with no supported user definition mechanism gets unavailable for that scope, never a speculative directory."
has "init retry is safe to repeat" "$INIT" \
  "a retry inspects disk and effective resolution first, writes only still-missing approved definitions, and is safe to repeat."
has "check inspects and reports only, never wires" "$CHECK" \
  "**Check inspects and reports only** — it installs, previews for approval, and wires nothing, and changes no agent definition."
has "check says detect.sh --check does not inspect roles" "$CHECK" \
  "**\`detect.sh --check\` validates config and the suite skills only; it does not inspect, classify, or write role definitions.**"
has "check role inventory is separate from config actions/verdict" "$CHECK" \
  "Role inventory/status notes are separate from config findings: they are not \`detect.sh\` actions, never enter the config verdict or action count"
has "check role offer appears once in Role inventory not other sections" "$CHECK" \
  "Only a genuinely missing role may carry a fresh-init addition offer, once in that block"
has "check report has Role inventory heading" "$CHECK" "| **Role inventory** |"
has "check stale/conflict route is user resolution then re-evaluation" "$CHECK" \
  "a stale or conflict role says the user resolves it explicitly through their harness outside setup then reruns setup to re-evaluate (never overwrite, auto-refresh, or deletion-only)"
has "check no repeated roles in Just so you know" "$CHECK" \
  "Role statuses belong in **Role inventory**, not here."
has "setup skill no longer promises legacy agents install" "$SETUP" \
  "wire only genuinely missing roles after approval"
has "setup says detect.sh --check does not inspect roles" "$SETUP" \
  "**\`detect.sh --check\` does not inspect roles.**"
has "setup report separates Role inventory from config verdict/action counts" "$SETUP" \
  "It is not a config finding and never changes the config verdict or action count."
has "setup says role status appears once in Role inventory" "$SETUP" \
  "Only a genuinely missing role may carry a fresh-init addition offer, appearing once in this block"
has "setup keeps role statuses out of Just so you know" "$SETUP" \
  "Role statuses live only in **Role inventory**."
has "setup distinguishes stale/conflict user route and never deletion-only" "$SETUP" \
  "stale/conflict roles name the user's explicit resolution through their harness outside setup then a setup re-run, never overwrite, auto-refresh, or deletion as the only path"
has "setup hard rule states no cross-scope transaction and post-verify" "$SETUP" \
  "post-verifies each write, and claims no cross-scope transaction"
has "setup hard rule preserves scope ambiguity isolation" "$SETUP" \
  "scope ambiguity for one name does not block other safe genuinely missing roles"
has "assets README says setup consults harness docs and never overwrites" "$ASSET_README" \
  "It never overwrites or shadows an existing definition, guesses a path,"
has "cycle discloses inline fallback rather than claiming independence" "$CYCLE" \
  "says it ran inline, and is never presented as independent context or enforced read-only access"
has "ticket explicit inline fallback discloses both missing properties" "$TICKET" \
  "has neither independent context nor enforced read-only access"

for file in "$HARNESS" "$INIT" "$CHECK" "$SETUP" "$ASSET_README"; do
  lacks "no legacy Hermes agents path ($(basename "$file"))" "$file" "~/.hermes/agents"
  lacks "no legacy Hermes env override ($(basename "$file"))" "$file" "HERMES_AGENTS_DIR"
  lacks "no legacy install script ($(basename "$file"))" "$file" "install.sh"
done
lacks "harness reference does not name legacy distribution repo" "$HARNESS" "sassy-agents"
for guide in README.md docs/reference.md docs/configuration.md docs/legacy-agents.md; do
  lacks_re "$guide has no pre-wiring sassy-agents fallback" "$REPO/$guide" "still handles the running harness's agent definitions from sassy-agents|until bundled wiring ships|installs the harness subagent definitions from sassy-agents"
done
lacks_re "glossary has no pre-wiring sassy-agents fallback" "$REPO/docs/concepts.md" "still installs the running harness's definitions from"
lacks_re "asset README has no pre-wiring sassy-agents fallback" "$ASSET_README" "Until setup wires missing native definitions"

# --- D9 portability regression guard and seeded fixtures --------------------
has "harness conditions parallel dispatch on documented capability" "$HARNESS" \
  '"In parallel" means several dispatches in one turn when the harness documents that; otherwise run them sequentially and do not claim parallel execution.'
has "cycle conditions parallel dispatch on documented capability" "$CYCLE" \
  'in parallel when the harness documents parallel dispatch, otherwise sequentially; never claim parallel execution without that documentation'
has "corrections condition parallel dispatch on documented capability" \
  "$REPO/skills/starcrew-cycle/references/corrections.md" \
  'Parallel dispatch applies only when the harness documents it'
has "goal close conditions parallel dispatch on documented capability" \
  "$REPO/skills/starcrew-goal/references/close.md" \
  'in one turn when the harness documents parallel dispatch, otherwise sequentially'
lacks "glossary no longer claims a harness command list" "$REPO/docs/concepts.md" \
  "lists each harness's command"
has "glossary defers invocation to harness documentation" "$REPO/docs/concepts.md" \
  "explains how a run consults that harness's documented invocation"
has "glossary makes worktree orchestration capability-based" "$REPO/docs/concepts.md" \
  'skill-mediated because the run must be able to ask'
has "starcrew-skill defers reload to running harness documentation" \
  "$REPO/skills/starcrew-skill/SKILL.md" \
  "Reloading applies changes; consult the running harness's documentation for its reload step, as the \`starcrew-setup\` skill's \`references/harness.md\` requires."
lacks "starcrew-skill no longer claims per-harness commands in reference" \
  "$REPO/skills/starcrew-skill/SKILL.md" "the command per harness is in"
lacks "starcrew-skill no longer puts reload commands in the shared reference" \
  "$REPO/skills/starcrew-skill/SKILL.md" "Reload the harness (command per"
has "starcrew-skill delegates harness lookup without claiming a command list" \
  "$REPO/skills/starcrew-skill/SKILL.md" \
  "Config resolution, harness documentation lookup, and branch policy"
has "verify defers reload to running harness documentation" \
  "$REPO/skills/starcrew-skill/references/verify.md" \
  "Reload the harness using the step its documentation defines"
lacks "verify no longer claims invocation syntax comes from the reference" \
  "$REPO/skills/starcrew-skill/references/verify.md" "syntax per the"

CLEAN_SCAN="$TMP/clean-portability.out"
rc=0
portability_scan "$REPO" "$CLEAN_SCAN" || rc=$?
if [ "$rc" -eq 0 ]; then
  pass "clean suite passes the D9 portability guard"
else
  fail "clean suite passes the D9 portability guard" "exit $rc: $(cat "$CLEAN_SCAN")"
fi
if grep -Fq -- '.agents/skills/' "$REPO/skills/starcrew-setup/references/config.md" \
  && grep -Fq -- 'disable-model-invocation' "$REPO/skills/starcrew-skill/SKILL.md" \
  && grep -Fq -- 'A verified example is presentation for that harness' "$HARNESS"; then
  pass "clean scan includes legitimate examples and installer-owned paths"
else
  fail "clean scan includes legitimate examples and installer-owned paths" "expected example fixture lines missing"
fi

POS="$TMP/portability-positive"
if make_skill_fixture "$POS"; then
  write_new_skill "$POS/skills/starcrew-new/SKILL.md" \
    'Example (Claude Code documentation): `claude --resume` is a fixed CLI spelling; installer-owned paths such as `.agents/skills/<name>/`, `~/.claude/skills/sassy-*`, `.claude/skills/`, and `skills-lock.json` stay factual.'
  rc=0
  portability_scan "$POS" "$TMP/scan-positive.out" || rc=$?
  if [ "$rc" -eq 0 ]; then
    pass "new skill with labelled command example and installer paths passes"
  else
    fail "new skill with labelled command example and installer paths passes" "exit $rc: $(cat "$TMP/scan-positive.out")"
  fi
else
  fail "positive fixture copy" "could not copy skills"
fi

BOUNDARY="$TMP/portability-example-boundary"
if make_skill_fixture "$BOUNDARY"; then
  write_new_skill "$BOUNDARY/skills/starcrew-new/SKILL.md" \
    'Example (Claude Code documentation): `claude --resume` is a fixed CLI spelling, not a suite requirement.' \
    'Run `claude --resume` to continue the session.'
  scan_fixture_case "labelled example does not exempt an adjacent unlabelled command" \
    "$BOUNDARY" "skills/starcrew-new/SKILL.md:10" "fixed-command"
else
  fail "labelled example boundary fixture" "could not copy skills"
fi

for spec in \
  "fixed slash command|Run /starcrew-plan to start the workflow.|fixed-command" \
  "fixed claude resume command|Use claude --resume to continue the session.|fixed-command" \
  "fixed claude short resume command|Resume with claude -r <session> after the interruption.|fixed-command" \
  "fixed claude continue command|Use claude --continue to reopen the latest session.|fixed-command" \
  "fixed codex resume command|Use codex resume to pick up the last session.|fixed-command" \
  "fixed codex exec resume command|Continue with codex exec resume <session>.|fixed-command" \
  "fixed pi session command|Continue with pi --session <id> in the other checkout.|fixed-command" \
  "fixed pi resume command|Resume with pi --resume in the same directory.|fixed-command" \
  "fixed pi continue command|Use pi --continue to reopen the most recent session.|fixed-command" \
  "required native tool|Use the Read tool to inspect each file.|native-tool" \
  "old agent install step|Run install.sh to register the five roles.|obsolete-install"
do
  IFS='|' read -r label suspect category <<< "$spec"
  FIXTURE="$TMP/portability-${label// /-}"
  if make_skill_fixture "$FIXTURE"; then
    write_new_skill "$FIXTURE/skills/starcrew-new/SKILL.md" "$suspect"
    scan_fixture_case "new skill seeded with $label" "$FIXTURE" \
      "skills/starcrew-new/SKILL.md:8" "$category"
  else
    fail "new skill seeded with $label" "could not copy skills"
  fi
done

ROLE_FIXTURE="$TMP/portability-role"
if make_skill_fixture "$ROLE_FIXTURE"; then
  ROLE_FILE="$ROLE_FIXTURE/skills/starcrew-setup/assets/roles/worker.md"
  printf '%s\n' 'Use the Read tool before reporting.' >> "$ROLE_FILE"
  ROLE_LINE="$(grep -nF 'Use the Read tool' "$ROLE_FILE" | cut -d: -f1)"
  scan_fixture_case "existing role asset seeded with native tool" "$ROLE_FIXTURE" \
    "skills/starcrew-setup/assets/roles/worker.md:$ROLE_LINE" "native-tool"
else
  fail "existing role asset seeded with native tool" "could not copy skills"
fi

EXEC_FIXTURE="$TMP/portability-executable"
if make_skill_fixture "$EXEC_FIXTURE"; then
  EXEC_FILE="$EXEC_FIXTURE/skills/starcrew-setup/assets/snapshot"
  printf '%s\n' 'Run codex resume to continue the workspace run.' >> "$EXEC_FILE"
  EXEC_LINE="$(grep -nF 'Run codex resume' "$EXEC_FILE" | cut -d: -f1)"
  scan_fixture_case "executable extensionless asset seeded with fixed command" "$EXEC_FIXTURE" \
    "skills/starcrew-setup/assets/snapshot:$EXEC_LINE" "fixed-command"
else
  fail "executable extensionless asset seeded with fixed command" "could not copy skills"
fi

ASSET_FIXTURE="$TMP/portability-html-asset"
if make_skill_fixture "$ASSET_FIXTURE"; then
  ASSET_FILE="$ASSET_FIXTURE/skills/starcrew-sketch/assets/sample-components.html"
  printf '%s\n' 'Use the Read tool to inspect each file.' >> "$ASSET_FILE"
  ASSET_LINE="$(grep -nF 'Use the Read tool' "$ASSET_FILE" | cut -d: -f1)"
  scan_fixture_case "generated HTML asset seeded with native tool" "$ASSET_FIXTURE" \
    "skills/starcrew-sketch/assets/sample-components.html:$ASSET_LINE" "native-tool"
else
  fail "generated HTML asset seeded with native tool" "could not copy skills"
fi

# --- Real bundled check is check-only on a disposable fixture --------------
FIX="$TMP/check-fixture"
ORIGIN="$TMP/check-origin.git"
init_repo "$FIX" "$ORIGIN" || { echo "FAIL: check fixture bootstrap" >&2; exit 2; }
mkdir -p "$FIX/.sassywares" "$FIX/.pi/agents" || { echo "FAIL: fixture directories" >&2; exit 2; }
printf 'git:\n  repo: origin\n  base_map:\n    "*": main\ncommit:\n  branch: current\n' > "$FIX/.sassywares/config.yaml"
printf '%s\n' '---' 'name: scout' 'description: fixture custom role' '---' 'CUSTOM_ROLE_MARKER_7f3a' > "$FIX/.pi/agents/scout.md"
agents_before="$(find "$FIX" \( -path '*/.pi/agents*' -o -path '*/.claude/agents*' -o -path '*/.agents/agents*' \) -print | sort)"
before="$(tree_hash "$FIX")"
rc=0
bash "$DETECT" --root "$FIX" --check > "$TMP/check.out" 2>&1 || rc=$?
after="$(tree_hash "$FIX")"
agents_after="$(find "$FIX" \( -path '*/.pi/agents*' -o -path '*/.claude/agents*' -o -path '*/.agents/agents*' \) -print | sort)"
if [ "$rc" -eq 0 ] || [ "$rc" -eq 1 ]; then
  pass "bundled check runs on a disposable fixture (exit $rc)"
else
  fail "bundled check runs on a disposable fixture" "unexpected exit $rc: $(cat "$TMP/check.out")"
fi
if [ -s "$TMP/check.out" ]; then
  pass "bundled config check produced its config report"
else
  fail "bundled config check produced its config report" "output was empty"
fi
if [ "$agents_before" = "$agents_after" ]; then
  pass "bundled check creates no native agent definition and changes no existing one"
else
  fail "bundled check creates no native agent definition and changes no existing one" "$agents_after"
fi
if [ "$before" = "$after" ]; then
  pass "bundled check changes no project file or existing custom role"
else
  fail "bundled check changes no project file or existing custom role"
fi
lacks "bundled config check does not report the custom role marker" "$TMP/check.out" "CUSTOM_ROLE_MARKER_7f3a"
lacks "bundled config check does not claim a role status" "$TMP/check.out" ".pi/agents/scout.md"

# --- Optional manual-QA scaffold -------------------------------------------
if [ "${1:-}" = "--scaffold" ]; then
  SC="${2:?usage: tests/agent-wiring.sh [--scaffold <dir>]}"
  mkdir -p "$SC" || { echo "FAIL: scaffold directory" >&2; exit 2; }
  init_repo "$SC/repo" "$SC/origin.git" || { echo "FAIL: scaffold bootstrap" >&2; exit 2; }
  mkdir -p "$SC/repo/.sassywares" || { echo "FAIL: scaffold directories" >&2; exit 2; }
  printf 'git:\n  repo: origin\n  base_map:\n    "*": main\ncommit:\n  branch: current\n' > "$SC/repo/.sassywares/config.yaml"
  git -C "$SC/repo" add . || { echo "FAIL: scaffold add" >&2; exit 2; }
  git -C "$SC/repo" commit -qm "fixture for native role checks" || { echo "FAIL: scaffold commit" >&2; exit 2; }
  cat > "$SC/HARNESS.md" <<MARKDOWN
# Manual QA fixture — harness portability P2

This fixture is disposable. Its origin is \`origin.git\` inside this directory.
Use an isolated home with the candidate user suite (see README Installation)
and a clean native agent configuration. No suite files belong in the project.
Never edit real harness settings, trust, permissions, model, or provider.

1. **Fresh project scope.** Run setup's init path in \`repo\` with a harness that
   documents native agent definitions and dispatch. Confirm each of the five
   bundled roles is classified, a complete native definition preview is shown
   with exact destination and documented fields, and a decline writes no file.
   Approve once and confirm only genuinely missing definitions are created, no
   role body is duplicated into a dispatch brief, and the role is loaded once.
2. **Existing install and collisions.** Add a custom definition for one role,
   then a same-name definition in the other applicable scope, and an older
   bundled copy with established provenance only if the fixture actually
   records that provenance (never infer stale from differing content alone).
   Confirm stale/conflict/missing are reported distinctly with their own
   routes: stale/conflict name explicit user resolution through the harness
   outside setup then re-evaluation, never overwrite, auto-refresh, or
   deletion as the only route; every byte and effective resolution stay
   unchanged; check's role inventory is separate from config findings and
   verdict/action counts, with one missing-role offer not repeated elsewhere;
   and only other genuinely missing roles are proposed and written on yes.
3. **Repeat and check-only.** Re-run setup and run check mode. Confirm no agent
   file changes, check previews and wires nothing, role inventory stays
   separate from the config report, and both report statuses truthfully.
4. **User scope.** Where the harness documents a user scope, repeat from an
   isolated home. Where it does not, confirm setup reports unavailable and
   creates no speculative directory.
5. **Unavailable capability.** On a harness or fixture where required scope,
   trust, format field, dispatch, or enforced read-only cannot be established,
   confirm setup writes nothing and dispatch reports the capability unavailable
   instead of claiming independence or enforcement or substituting an agent.
6. **Real dispatch.** Without any legacy agent checkout or registration,
   dispatch \`scout\` to write the shared \`/tmp/sassywares/grounding/\` brief, then
   dispatch a consuming role with that brief path. Confirm the brief is read
   from the shared path, the role prompt was loaded once (not duplicated in the
   brief), and the report separates independent context from enforced access.
7. **Partial write and retry.** Make one destination unwritable, approve the
   set, confirm the partial write names created, failed, still missing, and
   blocked roles, then make it writable and retry: only still-missing approved
   roles are written and everything else is byte-identical.
8. **Changed after preview and scope ambiguity.** Preview additions in a fresh
   fixture. Before approval, occupy or make ambiguous one proposed role name
   (and, separately, make one name ambiguous at an in-between scope) while
   leaving another proposed role genuinely missing and unambiguous. Approve:
   confirm no speculative write for the changed/ambiguous role, it is reported
   blocked/conflict with its user route, the other safe genuinely missing role
   is still created and post-verified, and each write was re-inspected first.
   Confirm no cross-scope transaction is claimed.

The offline test checks the shipped text and the check-only fixture; it does
not prove a native harness transport or dispatch. Record actual native smoke
results and live harness outcomes separately from the offline checks.
MARKDOWN
  printf 'fixture: %s\n' "$SC"
  exit 0
fi

if [ "$fails" -eq 0 ]; then
  printf '\n%s passed\n' "$0"
  exit 0
fi
printf '\n%d failed\n' "$fails"
exit 1
