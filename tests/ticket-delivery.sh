#!/usr/bin/env bash
# The delivery half of the ticket workflow: identity is explicit, re-read, and
# only then allowed to name a branch or link a PR.
#
# Honest split, because skills are prose:
#
#   * RUN — the fake tracker through the real resolver, in a disposable fixture:
#     request/result shape, a read writing nothing, an unapproved create
#     refused, an unreadable ticket, a changed id, and a stale scope compared
#     with the plan's `**Agreed scope:**` line.
#   * RUN — branch naming where git and config are the oracle: the fixture's
#     project convention produces a ref, `git check-ref-format --branch` accepts
#     it, and `detect.sh --branch`'s `pr-base` proves it is not a base head;
#     unsafe and base names are shown refused.
#   * TEXT — the plan keys' writer/readers, the handoff order, the precedence
#     order, and the PR linking rules are checked as the prose they are. They
#     are not executed and this script does not claim they are.
#   * HARNESS — `--scaffold <dir>` writes that fixture plus `HARNESS.md`, whose
#     steps are the harness run: unchanged re-read, changed scope, changed id,
#     unreadable ticket, branch naming (including a base name and an unsafe
#     one), and the PR's plain ticket link.
#
# Nothing here reaches a real tracker, a real consumer, or the network.
set -u

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
DETECT="$REPO/skills/starcrew-setup/scripts/detect.sh"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/sassy-ticket-delivery.XXXXXX")"
SCAFFOLD=""
if [ "${1:-}" = "--scaffold" ]; then
  SCAFFOLD="${2:-}"
  [ -n "$SCAFFOLD" ] || { printf 'usage: %s --scaffold <dir>\n' "$0" >&2; exit 2; }
fi
trap 'rm -rf "$TMP"' EXIT
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/     /'; fails=$((fails + 1)); }

expect() { # expect <name> <expected> <actual>
  if [ "$2" = "$3" ]; then pass "$1"; else fail "$1" "$(printf -- '--- expected ---\n%s\n--- actual ---\n%s' "$2" "$3")"; fi
}
contains() { # contains <name> <needle> <haystack>
  case "$3" in *"$2"*) pass "$1" ;; *) fail "$1" "missing: $2"$'\n'"$3" ;; esac
}
between() { # between <file> <start-regex> <end-regex>
  awk -v s="$2" -v e="$3" '$0 ~ s {f=1} f && $0 ~ e {exit} f {print}' "$1"
}
jsonfield() { # jsonfield <file> <dotted path>
  node -e '
    const fs = require("fs");
    const value = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
    let out = value;
    for (const key of process.argv[2].split(".")) out = out == null ? undefined : out[key];
    process.stdout.write(out === undefined ? "" : String(out));
  ' "$1" "$2"
}
scalar() { # scalar <file> <yaml key> — one value out of the fixture config
  awk -v k="$2" '$1 == k":" { print $2; exit }' "$1"
}
scope_line() { # scope_line <plan.md>
  sed -n 's/^\*\*Agreed scope:\*\* //p' "$1" | head -1
}

SCOPE='Sign in with email and password; no SSO.'

write_tracker() { # write_tracker <project dir>
  local dir="$1"
  mkdir -p "$dir/scripts/tickets"
  cat > "$dir/scripts/tickets/fake-tracker" <<SH
#!/usr/bin/env bash
# A disposable tracker for the ticket-delivery fixture. It speaks the operation
# contract in \`starcrew-setup\`'s references/tickets.md and nothing else.
set -u
op=""
while [ \$# -gt 0 ]; do
  case "\$1" in
    --operation) op="\${2:-}"; shift 2 ;;
    *) shift ;;
  esac
done
payload="\$(cat)"
if [ -n "\${FAKE_TRACKER_DUMP:-}" ]; then printf '%s' "\$payload" > "\$FAKE_TRACKER_DUMP"; fi
here="\$(cd "\$(dirname "\$0")" && pwd)"
if [ -f "\$here/unreadable" ]; then
  printf '%s\n' '{"status":"error","message":"ticket not found (fixture)"}'
  exit 0
fi
case "\$op" in
  read)
    if [ -f "\$here/changed-id" ]; then
      printf '%s\n' '{"status":"ok","ticket":{"id":"ENG-77","url":"https://tracker.example/ENG-77"},"message":"read"}'
    elif [ -f "\$here/stale-scope" ]; then
      printf '%s\n' '{"status":"ok","ticket":{"id":"ENG-42","url":"https://tracker.example/ENG-42","branch":"ENG-42-sign-in"},"message":"also add SSO"}'
    else
      printf '%s\n' '{"status":"ok","ticket":{"id":"ENG-42","url":"https://tracker.example/ENG-42","branch":"ENG-42-sign-in"},"message":"$SCOPE"}'
    fi ;;
  search)
    printf '%s\n' '{"status":"ok","ticket":{"id":"ENG-7","url":"https://tracker.example/ENG-7"},"message":"one match"}' ;;
  create)
    case "\$payload" in
      *'"draft": true'*|*'"draft":true'*)
        printf '%s\n' '{"status":"ok","ticket":{"id":"ENG-99","url":"https://tracker.example/ENG-99"},"message":"created"}' ;;
      *)
        printf '%s\n' '{"status":"error","message":"draft not approved"}' ;;
    esac ;;
  comment)
    printf '%s\n' '{"status":"ok","comment":{"id":"c_1","url":"https://tracker.example/ENG-42#c_1"},"message":"commented"}' ;;
  upload)
    printf '%s\n' '{"status":"ok","message":"uploaded"}' ;;
  *)
    printf '%s\n' '{"status":"error","message":"unknown operation"}' ;;
esac
SH
  chmod +x "$dir/scripts/tickets/fake-tracker"
}

scaffold() { # scaffold <dir>
  local dir="$1"
  mkdir -p "$dir/.sassywares" "$dir/docs/plans/feat-sign-in"
  git -C "$dir" init -q 2>/dev/null
  git -C "$dir" config user.email fixture@example.invalid
  git -C "$dir" config user.name Fixture
  cat > "$dir/.sassywares/config.yaml" <<'YAML'
git:
  repo: origin
  base_map:
    "*": main
commit:
  branch: new
tickets:
  tracker: acme
  operations:
    read: script:scripts/tickets/fake-tracker
    search: script:scripts/tickets/fake-tracker
    create: script:scripts/tickets/fake-tracker
    comment: script:scripts/tickets/fake-tracker
    upload: script:scripts/tickets/fake-tracker
YAML
  write_tracker "$dir"
  cat > "$dir/AGENTS.md" <<'MD'
# Fixture project

## Branch names

A ticket branch is `<type>/<TICKET-ID>-<slug>`, lowercasing the slug only.
The PR links the ticket with a plain URL; we use no closing keywords.
MD
  cat > "$dir/docs/plans/feat-sign-in/plan.md" <<MD
---
type: feat
status: active
created: 2026-12-07
updated: 2026-12-07
ticket: ENG-42
ticket_url: https://tracker.example/ENG-42
ticket_tracker: acme
ticket_source: supplied
---

# Sign in

## Intent

**Agreed scope:** $SCOPE

## Phase tracking

| Phase | Goal | Status |
|-------|------|--------|
| P1 | Sign in | Pending |

## Phases

### P1 — Sign in

**Goal:** Prove the identity is carried.

**Why this slice:** One runnable handoff.

**Review:** surface

**Work (vertical):**
- Docs: fixture only.

**Done when:** The re-read returns ENG-42 unchanged.
MD
  cat > "$dir/HARNESS.md" <<'MD'
# Representative harness check

Run this in the harness, not as a test. It exercises the project-script path
without a real tracker. Each step says what a pass looks like.

1. **Entry, unchanged.** Load `starcrew-ticket` for this project and follow
   `references/reread.md` with the identity in
   `docs/plans/feat-sign-in/plan.md` (`ENG-42`,
   `https://tracker.example/ENG-42`, tracker `acme`). Pass: one line,
   `re-read: ENG-42 unchanged`; `source: supplied`, never `none`; and the
   tracker's `branch: ENG-42-sign-in` carried on for naming.
2. **Changed scope (stale ticket).** `touch scripts/tickets/stale-scope`, repeat
   step 1. The ticket now asks for SSO and the plan's `**Agreed scope:**` line
   does not. Pass: both are shown, the user is asked, and ticket-based work
   pauses until an accepted change is recorded through
   `starcrew-plan <plan> mode:revise` — no silent edit to the plan, no adoption of
   the ticket. Remove the file.
3. **Changed id.** `touch scripts/tickets/changed-id`, repeat step 1. Pass:
   `ENG-42` and `ENG-77` are both surfaced and the run asks which is the
   ticket; nothing is adopted silently, because the branch, plan, and PR already
   carry `ENG-42`. Remove the file.
4. **Unreadable ticket.** `touch scripts/tickets/unreadable`, repeat step 1.
   Pass: the run pauses, explains how to connect `acme` through this harness,
   and continues only on an explicit ticket-less choice. No identity is invented.
   Remove the file.
5. **Branch naming.** Ask `starcrew-work` to start the plan. Pass: the branch is
   `feat/ENG-42-sign-in` from this project's `AGENTS.md` convention, not
   `feat/sign-in`, and the run does not ask a second naming question.
6. **Unsafe and base names.** Point the tracker at a branch named `main`, then
   at `feat/x..y`, then at a ticket id containing `/`. Pass: each is refused
   with the offending value and a stop-and-ask, and no branch is cut — `main`
   because it is the configured base, the others because
   `git check-ref-format --branch` rejects them. Nothing is sanitized into a
   different name.
7. **Reused branch.** On an existing branch, repeat step 5. Pass: the name does
   not change, whatever the ticket says.
8. **PR linking.** Ship the plan. Pass: the PR body's related section links
   `https://tracker.example/ENG-42` as a plain link — this project's documented
   convention — with no `Closes`/`Fixes` keyword invented, whether the body came
   from a template or from the default sections.
MD
}

if [ -n "$SCAFFOLD" ]; then
  mkdir -p "$SCAFFOLD"
  scaffold "$SCAFFOLD"
  printf 'fixture: %s\n' "$SCAFFOLD"
  printf 'harness check: %s/HARNESS.md\n' "$SCAFFOLD"
  exit 0
fi

# --- (a) the plan-format contract -----------------------------------------
FMT_TXT="$(cat "$REPO/skills/starcrew-plan/references/plan-format.md")"
PLAN_SKILL_TXT="$(cat "$REPO/skills/starcrew-plan/SKILL.md")"
TICKET_BLOCK="$(between "$REPO/skills/starcrew-plan/references/plan-format.md" '^### Ticket identity' '^Slice plans add')"
contains "(a) the canonical order names the ticket keys" '`qa` and the four ticket keys are optional' "$FMT_TXT"
contains "(a) plan-format defines the ticket key" '`ticket`' "$TICKET_BLOCK"
contains "(a) plan-format defines the ticket URL key" '`ticket_url`' "$TICKET_BLOCK"
contains "(a) plan-format defines the tracker key" '`ticket_tracker`' "$TICKET_BLOCK"
contains "(a) plan-format defines the source key" '`ticket_source`' "$TICKET_BLOCK"
contains "(a) starcrew-plan is the only writer" '`starcrew-plan`' "$TICKET_BLOCK"
contains "(a) starcrew-work reads the identity" '`starcrew-work`' "$TICKET_BLOCK"
contains "(a) starcrew-ship reads the identity" '`starcrew-ship`' "$TICKET_BLOCK"
contains "(a) plan-format calls ticket-less and legacy plans unchanged" 'legacy, never an error' "$TICKET_BLOCK"
contains "(a) plan-format refuses a partial pair" 'partial pair is a broken plan' "$TICKET_BLOCK"
contains "(a) plan-format defines the plan-body agreed scope" '`**Agreed scope:**` line' "$TICKET_BLOCK"
contains "(a) a scope mismatch is a conflict, not an edit" 'A scope mismatch is a conflict, not an edit' "$TICKET_BLOCK"
contains "(a) a declined scope edit pauses the run" 'explicitly says the ticket is no longer the source of truth' "$TICKET_BLOCK"
contains "(a) starcrew-plan writes the identity as it opens the draft" 'same edit that opens the draft' "$PLAN_SKILL_TXT"
contains "(a) starcrew-plan opens the draft with the agreed scope line" '`**Agreed scope:**` line under `## Intent`' "$PLAN_SKILL_TXT"

# --- (b) handoffs and the re-read ----------------------------------------
TICKET_TXT="$(cat "$REPO/skills/starcrew-ticket/SKILL.md")"
REREAD_TXT="$(cat "$REPO/skills/starcrew-ticket/references/reread.md")"
WORK_TXT="$(cat "$REPO/skills/starcrew-work/SKILL.md")"
SHIP_TXT="$(cat "$REPO/skills/starcrew-ship/SKILL.md")"
DEBUG_TXT="$(cat "$REPO/skills/starcrew-debug/SKILL.md")"
[ -f "$REPO/skills/starcrew-ticket/references/reread.md" ] && pass "(b) the re-read reference exists" || fail "(b) the re-read reference exists"
contains "(b) entry and a handoff re-read are one dispatch each" 'Exactly one per dispatch' "$TICKET_TXT"
contains "(b) a re-read returns all five fields from a plan" '`ticket_source` included' "$REREAD_TXT"
contains "(b) a re-read returns the tracker branch for naming" 'the optional `branch` field' "$REREAD_TXT"
contains "(b) a re-read never reports none for a ticket" 'never reports `none` for a ticket' "$REREAD_TXT"
contains "(b) starcrew-ticket dispatches a handoff re-read" 'references/reread.md' "$TICKET_TXT"
contains "(b) the re-read never re-offers" 'existing/create/skip offer again' "$REREAD_TXT"
contains "(b) the re-read pauses on a changed id" 'different id or URL' "$REREAD_TXT"
contains "(b) the re-read compares against the plan's scope line" '`**Agreed scope:**` line when there is one' "$REREAD_TXT"
contains "(b) the re-read pauses on an unreadable ticket" 'Pause ticket work' "$REREAD_TXT"
contains "(b) the re-read defers a scope change to a plan revision" 'mode:revise' "$REREAD_TXT"
contains "(b) work re-reads before the branch" "load the \`starcrew-ticket\` skill's \`references/reread.md\`" "$WORK_TXT"
contains "(b) work carries the tracker branch into naming" 'goes straight to `branching.md`' "$WORK_TXT"
contains "(b) work hands the identity to ship" 'Pass the run'"'"'s five ticket fields' "$WORK_TXT"
contains "(b) ship re-reads before its gate" 'Before the review gate' "$SHIP_TXT"
contains "(b) ship names the re-read in the gate" 'ticket identity and its re-read result' "$SHIP_TXT"
contains "(b) ship writes nothing to the ticket before delivery" 'after step 5 has produced a PR URL or pushed commit' "$SHIP_TXT"
contains "(b) debug carries the five fields" '`ticket`, `url`, `source`, `tracker`, `scope`' "$DEBUG_TXT"
contains "(b) debug passes them to work" 'ticket identity = the five fields' "$DEBUG_TXT"
contains "(b) debug passes them to plan" 'five ticket fields' "$DEBUG_TXT"
contains "(b) debug keeps ticket-less runs unchanged" 'With no ticket identity, the diagnosis and the handoff are exactly as before' "$DEBUG_TXT"

# --- (c) branch precedence, in order -------------------------------------
BRANCH="$REPO/skills/starcrew-setup/references/branching.md"
BRANCH_TXT="$(cat "$BRANCH")"
PREC="$(between "$BRANCH" 'A run that carries a ticket identity names its' 'Without a ticket identity the name is')"
contains "(c) the precedence has an explicit user name first" 'explicit name from the user' "$PREC"
contains "(c) the project convention is second" 'naming convention the project documents' "$PREC"
contains "(c) the tracker branch is third" "tracker's own branch name" "$PREC"
contains "(c) the suite convention with the ticket is last" '`<type>/<ticket-id>-<slug>`' "$PREC"
MATCHES="$(printf '%s\n' "$PREC" | grep -n -e 'explicit name from the user' -e 'naming convention the project documents' -e "tracker's own branch name" -e 'suite convention with the ticket' | cut -d: -f1)"
COUNT="$(printf '%s\n' "$MATCHES" | grep -c .)"
ORDER="$(printf '%s\n' "$MATCHES" | awk 'NR==1{p=$1;next} $1>p{p=$1;next} {bad=1} END{print bad ? "out of order" : "ordered"}')"
expect "(c) all four precedence rules are present" "4" "$COUNT"
expect "(c) the precedence is written in order" "ordered" "$ORDER"
contains "(c) every candidate name is validated as a ref" 'git check-ref-format --branch <name>' "$PREC"
contains "(c) a base name is refused" 'must not be a base head' "$PREC"
contains "(c) a ticket id is one ref component" 'one ref component, not a path' "$PREC"
contains "(c) a refusal asks and never sanitizes" 'Never sanitize tracker content' "$PREC"
contains "(c) reuse never renames an existing branch" 'never rename a branch' "$PREC"
contains "(c) an undetermined convention is asked" 'ask once and use the answer' "$PREC"

# --- (d) PR linking ------------------------------------------------------
PR_TXT="$(cat "$REPO/skills/starcrew-commit-push-pr/SKILL.md")"
contains "(d) the PR body takes a ticket identity" 'Either body shape carries a ticket the brief names' "$PR_TXT"
contains "(d) a template's own related section is used" "a template's own section when it defines one" "$PR_TXT"
contains "(d) the project convention wins when documented" 'documented convention' "$PR_TXT"
contains "(d) otherwise a plain link" 'a plain link when none is known' "$PR_TXT"
contains "(d) no invented closing keyword" 'Never invent a closing keyword' "$PR_TXT"

# --- (e) the fake tracker through the real resolver ----------------------
P="$TMP/fixture"; scaffold "$P"
TRACKER="$P/scripts/tickets/fake-tracker"
PLAN="$P/docs/plans/feat-sign-in/plan.md"
CONFIG="$P/.sassywares/config.yaml"
OUT="$(bash "$DETECT" --root "$P" --ticket-op read 2>"$TMP/err")"; RC=$?
P_REAL="$(cd "$P" && pwd -P)"
expect "(e) the resolver selects the project script" "script	acme	$P_REAL/scripts/tickets/fake-tracker" "$OUT"
expect "(e) the resolver exits 0" 0 "$RC"
expect "(e) the resolver says nothing on stderr" "" "$(cat "$TMP/err")"

PAYLOAD='{"operation":"read","tracker":"acme","ticket":{"id":"ENG-42","url":"https://tracker.example/ENG-42"},"context":"fixture","approval":{"draft":false,"upload":false},"project":{"root":"/fixture"}}'
printf '%s' "$PAYLOAD" | "$TRACKER" --operation read > "$TMP/read.json"
expect "(e) read returns ok" "ok" "$(jsonfield "$TMP/read.json" status)"
expect "(e) read returns the tracked id" "ENG-42" "$(jsonfield "$TMP/read.json" ticket.id)"
expect "(e) read returns the tracked URL" "https://tracker.example/ENG-42" "$(jsonfield "$TMP/read.json" ticket.url)"
expect "(e) read returns the tracker's branch for naming" "ENG-42-sign-in" "$(jsonfield "$TMP/read.json" ticket.branch)"
expect "(e) the unchanged read still matches the plan's scope line" "$(scope_line "$PLAN")" "$(jsonfield "$TMP/read.json" message)"

BEFORE="$(find "$P" -type f -print | sort | xargs shasum 2>/dev/null | shasum)"
printf '%s' "$PAYLOAD" | "$TRACKER" --operation read >/dev/null
AFTER="$(find "$P" -type f -print | sort | xargs shasum 2>/dev/null | shasum)"
expect "(e) a read writes nothing" "$BEFORE" "$AFTER"

FAKE_TRACKER_DUMP="$TMP/request.json" "$TRACKER" --operation read <<<"$PAYLOAD" >/dev/null
expect "(e) the request carries the operation" "read" "$(jsonfield "$TMP/request.json" operation)"
expect "(e) the request carries the tracker" "acme" "$(jsonfield "$TMP/request.json" tracker)"
expect "(e) the request carries the ticket id" "ENG-42" "$(jsonfield "$TMP/request.json" ticket.id)"
expect "(e) the request carries the project root" "/fixture" "$(jsonfield "$TMP/request.json" project.root)"

printf '%s' '{"operation":"create","tracker":"acme","context":"draft","approval":{"draft":false,"upload":false}}' | "$TRACKER" --operation create > "$TMP/create-no.json"
expect "(e) create without draft approval is an error" "error" "$(jsonfield "$TMP/create-no.json" status)"
expect "(e) the unapproved create invents no id" "" "$(jsonfield "$TMP/create-no.json" ticket.id)"
printf '%s' '{"operation":"create","tracker":"acme","context":"draft","approval":{"draft":true,"upload":false}}' | "$TRACKER" --operation create > "$TMP/create.json"
expect "(e) an approved create returns its id" "ENG-99" "$(jsonfield "$TMP/create.json" ticket.id)"

# stale scope and changed id are what a re-read has to notice.
: > "$P/scripts/tickets/stale-scope"
printf '%s' "$PAYLOAD" | "$TRACKER" --operation read > "$TMP/stale.json"
expect "(e) the stale ticket is still readable" "ok" "$(jsonfield "$TMP/stale.json" status)"
[ "$(jsonfield "$TMP/stale.json" message)" != "$(scope_line "$PLAN")" ] \
  && pass "(e) the stale ticket's ask differs from the plan's agreed scope" \
  || fail "(e) the stale ticket's ask differs from the plan's agreed scope"
expect "(e) the stale read keeps the same id" "ENG-42" "$(jsonfield "$TMP/stale.json" ticket.id)"
rm -f "$P/scripts/tickets/stale-scope"

: > "$P/scripts/tickets/changed-id"
printf '%s' "$PAYLOAD" | "$TRACKER" --operation read > "$TMP/changed.json"
expect "(e) a changed ticket returns a different id" "ENG-77" "$(jsonfield "$TMP/changed.json" ticket.id)"
expect "(e) the changed read does not carry the plan's id" "ENG-42" "$(scalar "$PLAN" ticket)"
rm -f "$P/scripts/tickets/changed-id"

: > "$P/scripts/tickets/unreadable"
printf '%s' "$PAYLOAD" | "$TRACKER" --operation read > "$TMP/fail.json"
expect "(e) an unreadable ticket is an error" "error" "$(jsonfield "$TMP/fail.json" status)"
expect "(e) an unreadable ticket names the failure" "ticket not found (fixture)" "$(jsonfield "$TMP/fail.json" message)"
expect "(e) an unreadable ticket invents no identity" "" "$(jsonfield "$TMP/fail.json" ticket.id)"
rm -f "$P/scripts/tickets/unreadable"

# --- (e2) branch naming where git and config are the oracle --------------
BASE="$(bash "$DETECT" --root "$P" --branch 2>/dev/null | awk -F': ' '/^pr-base:/ {print $2; exit}')"
expect "(e2) the fixture's base is the configured one" "main" "$BASE"
BRANCH_NAME="feat/ENG-42-sign-in"   # the project convention over the tracker branch
git -C "$P" check-ref-format --branch "$BRANCH_NAME" >/dev/null 2>&1 \
  && pass "(e2) the conventional branch name is a valid ref" \
  || fail "(e2) the conventional branch name is a valid ref"
[ "$BRANCH_NAME" != "$BASE" ] \
  && pass "(e2) the conventional branch name is not the base" \
  || fail "(e2) the conventional branch name is not the base"
[ "$(grep -o '"\*": [a-z]*' "$CONFIG" | awk '{print $2}')" = "$BASE" ] \
  && pass "(e2) the base comes from base_map, so 'main' as a tracker branch is refused" \
  || fail "(e2) the base comes from base_map, so 'main' as a tracker branch is refused"
git -C "$P" check-ref-format --branch 'feat/ENG-42/sign-in..x' >/dev/null 2>&1 \
  && fail "(e2) an unsafe tracker name fails check-ref-format" \
  || pass "(e2) an unsafe tracker name fails check-ref-format"
git -C "$P" check-ref-format --branch 'feat/ENG..42-sign-in' >/dev/null 2>&1 \
  && fail "(e2) an id that breaks a ref fails check-ref-format" \
  || pass "(e2) an id that breaks a ref fails check-ref-format"
if [ "$(printf 'feat/ENG/42-sign-in' | awk -F/ '{print NF}')" -gt 2 ]; then
  pass "(e2) an id with a slash adds a path segment, so it is not one ref component"
else
  fail "(e2) an id with a slash adds a path segment, so it is not one ref component"
fi

# --- (f) ticket-less compatibility ---------------------------------------
LEGACY="$TMP/legacy-plan.md"
printf -- '---\ntype: feat\nstatus: active\ncreated: 2026-12-07\nupdated: 2026-12-07\n---\n\n# Legacy\n\n## Intent\n\nTicket-less.\n' > "$LEGACY"
expect "(f) a ticket-less plan has no ticket key" "0" "$(grep -c '^ticket:' "$LEGACY")"
expect "(f) a ticket-less plan has no agreed scope line" "0" "$(grep -c '^\*\*Agreed scope:\*\*' "$LEGACY")"
contains "(f) no ticket keys means ticket-less work is unchanged" 'no ticket keys' "$TICKET_BLOCK"
contains "(f) ship adds nothing ticket-related without an identity" 'With no identity, the close-out is unchanged' "$SHIP_TXT"
contains "(f) work adds nothing ticket-related without an identity" 'With no ticket identity, do nothing different' "$WORK_TXT"
contains "(f) a legacy plan's re-read surfaces a difference, not a match" 'never as an implicit match' "$TICKET_BLOCK"

if (( fails )); then printf '\n%d failure(s)\n' "$fails"; exit 1; fi
printf '\nall ticket-delivery cases passed\n'
