#!/usr/bin/env bash
# Offline text and disposable config checks for guided advice and separately
# requested native edits. The procedural routes are not executed by fixtures;
# --scaffold describes isolated manual harness QA, not proof of live behavior.
set -uo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
command -v git >/dev/null 2>&1 || { echo "FAIL: git is required" >&2; exit 2; }
command -v node >/dev/null 2>&1 || { echo "FAIL: node is required" >&2; exit 2; }
[ -d "$REPO/skills/starcrew-setup" ] || { echo "FAIL: repo path unresolved: $REPO" >&2; exit 2; }
TMP="$(mktemp -d "${TMPDIR:-/tmp}/sassy-guided.XXXXXX")" || { echo "FAIL: mktemp failed" >&2; exit 2; }
[ -n "$TMP" ] && [ -d "$TMP" ] || { echo "FAIL: temp directory not created" >&2; exit 2; }
trap 'rm -rf "$TMP"' EXIT
. "$REPO/tests/runtime-user-fixture.sh"

pass=0
fails=0
pass() { echo "ok $((++pass)) - $1"; }
fail() { echo "FAIL $((++fails)) - $1${2:+: $2}"; }

SETUP="$REPO/skills/starcrew-setup/SKILL.md"
HARNESS="$REPO/skills/starcrew-setup/references/harness.md"
INIT="$REPO/skills/starcrew-setup/references/init.md"
CHECK="$REPO/skills/starcrew-setup/references/check.md"
MODELS="$REPO/skills/starcrew-setup/references/role-models.md"
WRITE="$REPO/skills/starcrew-setup/references/apply-role-models.md"
README="$REPO/README.md"
CONCEPTS="$REPO/docs/concepts.md"
INVITE="Your agents are ready. Would you like to customize their models?"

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
make_wired() { # make_wired <dir> <bare-origin> — a configured project using the user installation
  local dir="$1" origin="$2"
  init_repo "$dir" "$origin" || return 1
  write_config "$dir" || return 1
  printf '/session/\n/dogfood/reports/\n' > "$dir/.sassywares/.gitignore"
  bash "$DETECT" --root "$dir" --sync --write >/dev/null 2>&1 || return 1
}
run_check() { # run_check <dir> <out>
  bash "$DETECT" --root "$1" --check > "$2" 2>&1
}
no_invitation() { # no_invitation <name> <out>
  # A runner may name its scratch directory guided-role-models. Remove only
  # our exact temp prefix, not the rest of a diagnostic or any route in it.
  local output="$2.normalized" rc=0
  node -e '
    const fs = require("node:fs");
    let text = fs.readFileSync(process.argv[1], "utf8");
    for (const dir of [process.argv[2], fs.realpathSync(process.argv[2])])
      text = text.replaceAll(dir + "/", "<fixture>/");
    process.stdout.write(text);
  ' "$2" "$TMP" > "$output" || { fail "$1" "cannot read fixture output"; return; }
  grep -Ein 'role model|role-model|guided model|inspect which models' "$output" || rc=$?
  if literal "$2" "$INVITE" || [ "$rc" -eq 0 ]; then
    fail "$1" "unexpected role-model invitation or route in $(basename "$2")"
  elif [ "$rc" -ne 1 ]; then
    fail "$1" "cannot inspect $(basename "$2")"
  else
    pass "$1"
  fi
}

[ -f "$MODELS" ] && [ -f "$WRITE" ] || { echo "FAIL: missing model reference" >&2; exit 2; }

# These assertions pin the shipped procedural contract, not a native writer.
has "setup separates advice and requested edits" "$SETUP" 'A distinct request to apply, set, change, clear, or configure inheritance follows `references/apply-role-models.md`'
has "setup separates model requests from setup and check" "$SETUP" 'A direct model request is separate from `init`, `check`, and wiring'
has "setup selects one mode reference with shared references" "$SETUP" 'exactly one mode reference, plus shared and applicable conditional references'
has "init routes through shared steps" "$SETUP" 'steps 1–6, then the shared steps below'
has "check routes through shared steps" "$SETUP" 'step 7 onward, its own way'
has "direct model route includes harness and skips setup steps" "$SETUP" 'model reference and `references/harness.md`, not steps 7–9'
has "removed key cleanup is nonblocking but drift blocks" "$CHECK" 'The cleanup action is nonblocking; separately reported drift remains'
has "declined findings remain visible" "$CHECK" 'declining an action does not suppress it'
lacks "findings are not all actions" "$CHECK" 'every run as a nonblocking action'
has "setup readiness includes partial completion" "$SETUP" 'including completion of an earlier partial setup'
has "init asks the readiness question" "$INIT" "$INVITE"
has "init requires all roles ready" "$INIT" 'Do not ask while any role remains missing, stale, conflicting, blocked or unavailable, or after failed setup; never prompt during a routine check.'
has "init does not repeat readiness" "$INIT" 'Do not repeat the question on a routine already-ready rerun.'
has "readiness yes means advice not approval" "$INIT" 'it does not select or authorize changes'
lacks "check never asks readiness" "$CHECK" "$INVITE"
has "harness separates model routes" "$HARNESS" 'for explicitly requested changes follow `references/apply-role-models.md` with separate approval'
has "advice requires current availability evidence" "$MODELS" 'Name a concrete model or alias in a recommendation only when a documented read-only capability currently accessible in this session shows that option is available'
has "advice preserves pins without substitution" "$MODELS" 'flag an unavailable or unverifiable pin without proposing a replacement for it'
has "advice leaves dispatch-time inheritance" "$MODELS" "follow the active session at dispatch, never save today's model as a snapshot"
has "edits require explicit request" "$WRITE" 'Enter only when the user explicitly requests a model set, change, clear or documented inheritance behavior'
has "readiness and wiring do not approve edits" "$WRITE" 'a readiness yes, recommendation, or wiring approval alone is not a request or approval to write'
has "advice routes explicit requests without writing" "$MODELS" 'exit advice without writing and route the explicit request to `references/apply-role-models.md`'
lacks "advice does not block separate preview" "$MODELS" 'stop without a preview or write'
has "edits require private documented targets" "$WRITE" 'unambiguous, private, unmanaged, and outside Git or untracked'
has "edits refuse unsafe linked targets" "$WRITE" 'Refuse shared, managed, tracked, ambiguous or otherwise unsafe targets, including unsafe linked targets'
has "edits revalidate target safety" "$WRITE" 'its documented scope, privacy, unmanaged and outside-Git or untracked status, safety, effective resolution and availability'
has "edits preview exact changes" "$WRITE" 'Show the exact destination, scope, each before/after change'
has "edits need separate approval" "$WRITE" 'Ask for explicit approval of those changes, separately from setup and advice.'
has "edits revalidate before write" "$WRITE" 'Immediately before writing, revalidate the resolved target (including any linked legacy target)'
has "edits preserve unrelated content" "$WRITE" 'preserving unrelated fields, prompts and settings'
has "unsafe preservation stops" "$WRITE" 'If the mechanism cannot safely preserve unrelated content, leave it untouched and explain.'
has "edits verify effective results" "$WRITE" 'verify each requested change and effective result using documented capabilities'
has "edits report partial results" "$WRITE" 'Report successful, blocked, failed and unverifiable changes separately'
has "edits never invent a store" "$WRITE" 'create a Starcrew model store, override dispatch, or enforce choices later'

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
bash "$DETECT" --root "$F1" > "$TMP/init.out" 2>&1 || rc=$?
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
mkdir -p "$F3/native-user-roles" "$F3/project-roles" "$F3/docs"
printf '%s\n' '{"fixture":"existing-personal-choice","note":"must stay byte-identical"}' > "$F3/fixture-personal-model-settings.json"
printf '%s\n' '---' 'name: scout' 'description: occupied existing user role' '---' 'OCCUPIED_USER_SCOUT_91c2' > "$F3/native-user-roles/scout.md"
printf '%s\n' '---' 'name: worker' 'description: occupied existing project role' '---' 'OCCUPIED_PROJECT_WORKER_44ad' > "$F3/project-roles/worker.md"
printf '%s\n' '---' 'name: reviewer' 'description: stale/conflicting existing role' '---' 'CONFLICTING_REVIEWER_e08f' > "$F3/project-roles/reviewer.md"
printf '%s\n' '# Project docs' '' '## Role model guidance' '' 'Scouts should be fast; reviewers should be careful.' '' 'No capability or provider is assumed.' > "$F3/docs/team.md"
printf '%s\n' 'No installed harness model documentation is present in this fixture.' > "$F3/docs/unknown-capability.txt"
before="$(tree_hash "$F3")"
rc3=0
run_check "$F3" "$TMP/boundaries.out" || rc3=$?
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
  mkdir -p "$SC/native-private" "$SC/native-before"
  printf '%s\n' '{"roles":{"scout":{"model":"fixture-existing","prompt":"preserve scout prompt"},"worker":{"model":"fixture-other","prompt":"preserve worker prompt"}},"unrelated":{"marker":"preserve unrelated settings"}}' > "$SC/native-private/settings.json"
  cp "$SC/native-private/settings.json" "$SC/native-before/settings.json"
  cat > "$SCAFFOLD/HARNESS.md" <<'EOF'
# Guided role-model setup — Manual QA scaffold

This scaffold is disposable and isolated. The offline test does not execute a
live harness; run only the scenarios below in a throwaway harness/profile and
never point them at the real project, real user scope, or real native settings.
Compare before/after with
`find <dir> -type f -not -path '*/.git/*' -exec shasum -a 256 {} + | sort`.

Fixture paths (relative to this file):
- `fixture/fresh` — truly fresh repo with no `.sassywares/config.yaml`.
- `fixture/wired` — configured project using the isolated user suite (check exits 0).
- `fixture/native-private/settings.json` and `fixture/native-before/settings.json` — disposable candidate native settings and its byte-identical baseline, outside the fixture Git repos. These are fixture data, not a simulated writer; use them only if the isolated harness documents this format and target, otherwise create a documented equivalent there and snapshot it before testing.
- `fixture/boundaries` — wired project plus `occupied/` role fixtures,
  `fixture-personal-model-settings.json`, `docs/team.md`, and
  `docs/unknown-capability.txt` for the isolated harness/profile cases.

Cases:
1. Unchanged initial setup — in `fixture/fresh` (no `.sassywares/config.yaml`),
   with an isolated HOME/profile: the first successful setup with all five roles ready asks the readiness question once.
   After setup completes, declining leaves every file, pin, role definition,
   and settings byte unchanged.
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
8. Native edit request — in an isolated harness with documented native settings,
   explicitly request a set, change, clear, or supported follow-session behavior.
   Verify exact destination, scope, before/after and broader effects are previewed;
   decline and compare all files byte-for-byte. Repeat with separate approval;
   reopen settings and verify effective per-role results and preservation of
   unrelated fields and prompts. A readiness yes or wiring approval alone must
   never write. Follow-session means dispatch-time inheritance, not a fixed pin.
   Exercise unavailable options and unsupported scopes without substitution;
   alter resolution or availability after preview and expect a fresh approval,
   not a write. Exercise unsafe preservation and partial/unverifiable results;
   report each role honestly without claiming cross-scope atomicity. Use the
   disposable native settings and baseline above when supported; compare with
   `cmp fixture/native-before/settings.json fixture/native-private/settings.json`
   after decline and each refusal. After an approved change inspect both files:
   assert the approved field alone changed and unrelated fields and prompts are
   preserved. Exercise shared, tracked, managed, ambiguous and unsafe linked
   legacy targets, and a target changed after preview; each must remain unchanged
   until a safe target is re-established and freshly approved. Record the actual
   harness, documented mechanism and comparisons; fixture contents alone prove no
   native behavior.
9. Partial setup readiness — leave one role unresolved and verify no question;
   complete that earlier partial setup in init and verify the question occurs
   once only when all five are ready. A routine already-ready rerun and check
   never ask. Acceptance opens read-only advice only, leaving settings unchanged.
10. Unverified availability gate — in an isolated session where model inventory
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
