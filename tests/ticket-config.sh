#!/usr/bin/env bash
# Ticket configuration: discoverable from setup's check, explicit in
# starcrew-ticket's mode:config, and never a tracker recommendation.
#
# Honest split, because skills are prose:
#
#   * RUN — `mode:config`'s engine, the bundled `ticket-config` script, on a
#     disposable fixture: a preview shows only the proposed addition or change
#     and writes nothing, and each preview is compared with the actual write —
#     the same indentation, preserved inline comments, a no-op reported as no
#     change, and an emptied operations map removed rather than previewed as an
#     empty map. An approved write preserves every other byte, existing
#     operations are kept, and one named operation is replaced or removed. The
#     written config is then checked by the real `detect.sh --check` and
#     resolved by `--ticket-op`.
#   * RUN — setup's check note: with no `tickets.tracker` it names the
#     `starcrew-ticket` setup route with no mode or flag for the person to type,
#     exits 0, and is still printed beside a real drift finding. A configured
#     tracker replaces it with the tracker note.
#   * RUN — an approved write into an existing `tickets:` block merges it,
#     keeps the file's mode and leaves no temporary file, and replaying the same
#     write is idempotent; changing only the tracker keeps the operations.
#   * REFUSED — a suite skill, a missing project skill, an absolute, escaping,
#     spaced, or missing script, a comment marker, tab, or line break in an
#     entry, an unknown operation, a malformed `tickets:` block, and operations
#     without a tracker are each refused before a write. Each refusal the check
#     also judges is asserted as drift in parallel, so the writer and the check
#     never disagree about what a usable override is.
#   * TEXT — the mode is dispatched from `starcrew-ticket`'s body, its reference
#     discovers before asking through one read-only scout or the same inline
#     inspection, confirms an already-configured tracker, inspects the harness
#     and public docs separately, presents only evidenced connections, asks
#     permission for one probe and records a local nonsecret observation without
#     ever re-probing automatically, resolves conflict and missing evidence with
#     the user, never installs an MCP, and keeps the no-recommendation,
#     addition-only preview, approval, and preservation rules; the README,
#     config reference, ticket contract, and check reference name the route
#     without handing the person a mode or flag.
#   * HARNESS — `--scaffold <dir>` builds a fresh fixture plus a `HARNESS.md`
#     for the representative run: check note, tracker question, the mandatory
#     harness-MCP check, decline-and-retain cases, connection choice,
#     addition-only preview, declined write, approved write, re-check, and the
#     script and `starcrew-skill` creation exercises. Those creation paths are
#     observed in the harness; the offline assertions do not run them. QA points
#     at the scaffold, never at an existing mock repo.
#
# Nothing here reaches a tracker, a consumer, or the network.
set -u

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
DETECT="$REPO/skills/starcrew-setup/scripts/detect.sh"
CONFIG_TOOL="$REPO/skills/starcrew-ticket/scripts/ticket-config"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/sassy-ticket-config.XXXXXX")"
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
expect_rc() { # expect_rc <name> <expected> <actual>
  if [ "$2" = "$3" ]; then pass "$1"; else fail "$1" "expected exit $2, got $3"; fi
}
contains() { # contains <name> <needle> <haystack>
  case "$3" in *"$2"*) pass "$1" ;; *) fail "$1" "missing: $2"$'\n'"$3" ;; esac
}
not_contains() { # not_contains <name> <needle> <haystack>
  case "$3" in *"$2"*) fail "$1" "unexpected: $2"$'\n'"$3" ;; *) pass "$1" ;; esac
}
mode_of() { # mode_of <path>
  stat -f %Lp "$1" 2>/dev/null || stat -c %a "$1"
}

mkproj() { # mkproj <dir> [config body]
  mkdir -p "$1/.sassywares" "$1/.agents/skills" "$1/scripts/tickets"
  git -C "$1" init -q 2>/dev/null
  git -C "$1" remote add origin https://example.invalid/x.git 2>/dev/null
  if [ $# -ge 2 ]; then printf '%s\n' "$2" > "$1/.sassywares/config.yaml"; fi
}
basecfg() { # basecfg [extra block]
  printf '# project config — the comment must survive\ngit:\n  repo: origin\n  base_map:\n    "*": main\ncommit:\n  branch: current\ncheck:\n  accept: []\n%s\n' "${1:-}"
}
mkskill() { # mkskill <dir> <name>
  mkdir -p "$1/.agents/skills/$2"
  printf -- '---\nname: %s\ndescription: fixture\n---\n' "$2" > "$1/.agents/skills/$2/SKILL.md"
}
mkexec() { # mkexec <path>
  printf '#!/bin/sh\nexit 0\n' > "$1"
  chmod +x "$1"
}
run_cfg() { # run_cfg <args…> ; sets OUT, ERR, RC
  OUT="$(bash "$CONFIG_TOOL" "$@" 2>"$TMP/err")"; RC=$?
  ERR="$(cat "$TMP/err")"
}
check() { # check <dir> ; sets COUT, CRC
  COUT="$(bash "$DETECT" --root "$1" --check 2>&1)"; CRC=$?
}
ticket_op() { # ticket_op <dir> <op> ; sets TOUT, TRC
  TOUT="$(bash "$DETECT" --root "$1" --ticket-op "$2" 2>/dev/null)"; TRC=$?
}

# --- the disposable project -------------------------------------------------
P="$TMP/app"
mkproj "$P" "$(basecfg)"
P="$(cd "$P" && pwd -P)"
mkskill "$P" acme-ticket
mkskill "$P" other-ticket
mkexec "$P/scripts/tickets/search"
mkdir -p "$P/scripts/tickets/sub"
mkexec "$P/scripts/tickets/sub/create"

# --- setup's check note -----------------------------------------------------
check "$P"
expect_rc "(a) an unconfigured project's check exits 0" 0 "$CRC"
contains "(a) the check names the ticket setup route" "ticket/issue tracking: not configured" "$COUT"
contains "(a) the route is starcrew-ticket" "starcrew-ticket" "$COUT"
NOTE_LINE="$(printf '%s\n' "$COUT" | grep 'ticket/issue tracking')"
not_contains "(a) no mode token is shown to the person" "mode:" "$NOTE_LINE"
not_contains "(a) no flag is shown to the person" "--" "$NOTE_LINE"
not_contains "(a) no ticket action is raised" "action: tickets" "$COUT"
not_contains "(a) no product is recommended" "Linear" "$COUT"

# The note is not conditional on a clean run: a real drift finding still prints it.
D="$TMP/drift"
mkproj "$D" "$(basecfg "bogus: true")"
check "$D"
expect_rc "(b) a drift run exits 1" 1 "$CRC"
contains "(b) the drift is reported" "drift:" "$COUT"
contains "(b) the ticket note still prints beside drift" "ticket/issue tracking: not configured" "$COUT"

# --- preview: only the proposed change -------------------------------------
cp "$P/.sassywares/config.yaml" "$TMP/config.before"
run_cfg --root "$P" --tracker acme --op 'read=skill:acme-ticket read' \
  --op 'search=script:scripts/tickets/search'
expect_rc "(c) preview exits 0" 0 "$RC"
contains "(c) preview prints the proposed tracker" "  tracker: acme" "$OUT"
contains "(c) preview prints the proposed skill override" "read: skill:acme-ticket read" "$OUT"
contains "(c) preview prints the proposed script override" "search: script:scripts/tickets/search" "$OUT"
contains "(c) preview says it is only the change" "proposed change" "$OUT"
not_contains "(c) preview does not print the rest of the config" "# project config — the comment must survive" "$OUT"
not_contains "(c) preview does not print unrelated keys" "check:" "$OUT"
expect "(c) preview names the untouched file on stderr" "unchanged" "$(printf '%s' "$ERR" | grep -o 'unchanged' | head -1)"
if cmp -s "$TMP/config.before" "$P/.sassywares/config.yaml"; then
  pass "(c) preview writes nothing"
else
  fail "(c) preview writes nothing" "$(diff -u "$TMP/config.before" "$P/.sassywares/config.yaml")"
fi

# --- approved write ----------------------------------------------------------
run_cfg --root "$P" --tracker acme --op 'read=skill:acme-ticket read' \
  --op 'search=script:scripts/tickets/search' --write
expect_rc "(d) write exits 0" 0 "$RC"
contains "(d) write reports the file" ".sassywares/config.yaml" "$OUT"
CFG="$(cat "$P/.sassywares/config.yaml")"
contains "(d) the tracker is written" "  tracker: acme" "$CFG"
contains "(d) the skill override is written" "read: skill:acme-ticket read" "$CFG"
contains "(d) the script override is written" "search: script:scripts/tickets/search" "$CFG"
contains "(d) the other keys survive" "check:" "$CFG"
contains "(d) the comment survives" "# project config — the comment must survive" "$CFG"

check "$P"
expect_rc "(d) the written config passes --check" 0 "$CRC"
not_contains "(d) the written config raises no drift" "drift:" "$COUT"
contains "(d) the check now names the tracker" "tickets.tracker: acme" "$COUT"
not_contains "(d) the not-configured note is gone" "ticket/issue tracking: not configured" "$COUT"

ticket_op "$P" read
expect "(d) read resolves to the project skill" "skill	acme	acme-ticket	read" "$TOUT"
ticket_op "$P" search
expect "(d) search resolves to the project script" "script	acme	$P/scripts/tickets/search" "$TOUT"
ticket_op "$P" create
expect "(d) an unoverridden operation stays generic" "generic	acme" "$TOUT"

# --- preserve existing keys and operations ----------------------------------
Q="$TMP/preserve"
mkproj "$Q" "$(basecfg "tickets:
  tracker: acme             # existing choice
  operations:
    # the project kept this one
    read: skill:acme-ticket read
    search: script:scripts/tickets/search
  # trailing block comment")"
mkskill "$Q" acme-ticket
mkskill "$Q" other-ticket
mkexec "$Q/scripts/tickets/search"
cp "$Q/.sassywares/config.yaml" "$TMP/preserve.before"
run_cfg --root "$Q" --op 'read=skill:other-ticket read' --op 'comment=skill:acme-ticket comment'
expect_rc "(e) changing one operation exits 0" 0 "$RC"
contains "(e) the changed operation is shown" "read: skill:other-ticket read" "$OUT"
contains "(e) the new operation is shown" "comment: skill:acme-ticket comment" "$OUT"
contains "(e) the previous value is noted" "# was: tickets.operations.read = skill:acme-ticket read" "$OUT"
not_contains "(e) an unchanged operation is not shown" "search: script:scripts/tickets/search" "$OUT"
not_contains "(e) an unchanged tracker is not shown" "  tracker: acme" "$OUT"
not_contains "(e) an existing block comment is not shown" "# the project kept this one" "$OUT"
not_contains "(e) the rest of the config is not shown" "# project config — the comment must survive" "$OUT"
if cmp -s "$TMP/preserve.before" "$Q/.sassywares/config.yaml"; then
  pass "(e) preview writes nothing"
else
  fail "(e) preview writes nothing"
fi

run_cfg --root "$Q" --unset-op search
contains "(e) a removal is shown as a removal" "# remove: tickets.operations.search" "$OUT"
not_contains "(e) the removal preview doesn't print the surviving override" "read: skill:acme-ticket read" "$OUT"
not_contains "(e) the removal preview doesn't print the rest of the config" "# project config — the comment must survive" "$OUT"

# --- the preview is exactly the write ---------------------------------------
# A preview that is prettier than the write is a lie: every shown line, its
# indentation, the comment it keeps, and the lines it removes must match the
# file after --write, while every other byte stays put.
M="$TMP/match"
mkproj "$M" "# top comment
git:
  repo: origin
tickets:
    tracker: acme   # existing choice
    operations:
        read: skill:acme-ticket read   # old note
        search: script:scripts/tickets/search
    # after operations
check:
  accept: []"
mkskill "$M" acme-ticket
mkskill "$M" other-ticket
mkexec "$M/scripts/tickets/search"
cp "$M/.sassywares/config.yaml" "$TMP/match.before"
run_cfg --root "$M" --tracker acme2 --op 'read=skill:other-ticket read' \
  --op 'search=script:scripts/tickets/search'
expect_rc "(e3) preview of a change exits 0" 0 "$RC"
contains "(e3) the tracker preview keeps its indent and comment" "    tracker: acme2   # existing choice" "$OUT"
contains "(e3) the override preview keeps its indent and comment" "        read: skill:other-ticket read   # old note" "$OUT"
not_contains "(e3) an operation already at the requested value is a no-op" "search: script:scripts/tickets/search" "$OUT"
not_contains "(e3) the preview never reflows a nonstandard block" $'\n  operations:' "$OUT"
if cmp -s "$TMP/match.before" "$M/.sassywares/config.yaml"; then
  pass "(e3) the exact preview writes nothing"
else
  fail "(e3) the exact preview writes nothing"
fi
run_cfg --root "$M" --tracker acme2 --op 'read=skill:other-ticket read' \
  --op 'search=script:scripts/tickets/search' --write
EXPECT="$(cat <<'EXPECT'
# top comment
git:
  repo: origin
tickets:
    tracker: acme2   # existing choice
    operations:
        read: skill:other-ticket read   # old note
        search: script:scripts/tickets/search
    # after operations
check:
  accept: []
EXPECT
)"
expect "(e3) the write is exactly the preview plus untouched bytes" "$EXPECT" "$(cat "$M/.sassywares/config.yaml")"

cp "$M/.sassywares/config.yaml" "$TMP/match.noop"
run_cfg --root "$M" --tracker acme2 --op 'read=skill:other-ticket read' \
  --op 'search=script:scripts/tickets/search'
contains "(e3) a no-op preview says nothing changes" "# no change" "$OUT"
not_contains "(e3) a no-op preview proposes no operations map" "operations:" "$OUT"
run_cfg --root "$M" --tracker acme2 --op 'read=skill:other-ticket read' \
  --op 'search=script:scripts/tickets/search' --write
if cmp -s "$TMP/match.noop" "$M/.sassywares/config.yaml"; then
  pass "(e3) a no-op write leaves every byte alone"
else
  fail "(e3) a no-op write leaves every byte alone" "$(diff -u "$TMP/match.noop" "$M/.sassywares/config.yaml")"
fi

# Removing the last operation removes the now-empty map rather than previewing
# an empty `operations:` that the write would not leave behind.
R2="$TMP/match-remove"
mkproj "$R2" "# top comment
git:
  repo: origin
tickets:
    tracker: acme   # existing choice
    operations:
        read: skill:acme-ticket read
        search: script:scripts/tickets/search
    # after operations
check:
  accept: []"
mkskill "$R2" acme-ticket
mkexec "$R2/scripts/tickets/search"
run_cfg --root "$R2" --unset-op read --unset-op search
expect_rc "(e3) previewing a removal of the last operations exits 0" 0 "$RC"
contains "(e3) each removal is named" "# remove: tickets.operations.read" "$OUT"
contains "(e3) the emptied map itself is named" "# remove: tickets.operations (now empty)" "$OUT"
not_contains "(e3) an emptied map is not previewed as an empty map" $'\n    operations:' "$OUT"
run_cfg --root "$R2" --unset-op read --unset-op search --write
EXPECT="$(cat <<'EXPECT'
# top comment
git:
  repo: origin
tickets:
    tracker: acme   # existing choice
    # after operations
check:
  accept: []
EXPECT
)"
expect "(e3) removing every operation leaves no empty map" "$EXPECT" "$(cat "$R2/.sassywares/config.yaml")"

# A tracker inserted into a block that only has operations keeps that block's
# nonstandard indentation, in the preview and in the file.
N="$TMP/match-insert"
mkproj "$N" "tickets:
    operations:
        read: skill:acme-ticket read"
mkskill "$N" acme-ticket
mkexec "$N/scripts/tickets/search"
run_cfg --root "$N" --tracker acme --op 'search=script:scripts/tickets/search'
contains "(e3) an inserted tracker previews at the block's indent" "    tracker: acme" "$OUT"
contains "(e3) an inserted override previews at the existing entry indent" "        search: script:scripts/tickets/search" "$OUT"
run_cfg --root "$N" --tracker acme --op 'search=script:scripts/tickets/search' --write
EXPECT="$(cat <<'EXPECT'
tickets:
    tracker: acme
    operations:
        read: skill:acme-ticket read
        search: script:scripts/tickets/search
EXPECT
)"
expect "(e3) the inserted lines land exactly as previewed" "$EXPECT" "$(cat "$N/.sassywares/config.yaml")"

# --- writing into an existing block, twice (regression) ---------------------
# The first version only previewed an existing block. An approved write must
# merge it, preserve permissions atomically, and a replay must change nothing.
Q="$TMP/existing-write"
mkproj "$Q" "$(basecfg "tickets:
  tracker: acme") ";
mkskill "$Q" acme-ticket
chmod 640 "$Q/.sassywares/config.yaml"
run_cfg --root "$Q" --op 'read=skill:acme-ticket read' --write
expect_rc "(e2) adding an operation to an existing block exits 0" 0 "$RC"
CFG="$(cat "$Q/.sassywares/config.yaml")"
contains "(e2) the existing tracker is kept" "  tracker: acme" "$CFG"
contains "(e2) the operation is indented under the tracker" "  operations:" "$CFG"
contains "(e2) the operation is written" "    read: skill:acme-ticket read" "$CFG"
contains "(e2) the comment outside the block survives" "# project config — the comment must survive" "$CFG"
expect "(e2) the config keeps its mode" "640" "$(mode_of "$Q/.sassywares/config.yaml")"
if ls -a "$Q/.sassywares" | grep -q '^\.ticket-config\.'; then
  fail "(e2) no temporary file is left beside the config" "$(ls -a "$Q/.sassywares")"
else
  pass "(e2) no temporary file is left beside the config"
fi
check "$Q"
expect_rc "(e2) the merged block passes --check" 0 "$CRC"
cp "$Q/.sassywares/config.yaml" "$TMP/existing.once"
run_cfg --root "$Q" --op 'read=skill:acme-ticket read' --write
expect_rc "(e2) replaying the same write exits 0" 0 "$RC"
if cmp -s "$TMP/existing.once" "$Q/.sassywares/config.yaml"; then
  pass "(e2) replaying the same write is idempotent"
else
  fail "(e2) replaying the same write is idempotent" "$(diff -u "$TMP/existing.once" "$Q/.sassywares/config.yaml")"
fi
run_cfg --root "$Q" --tracker acme2 --write
expect_rc "(e2) changing the tracker in an existing block exits 0" 0 "$RC"
contains "(e2) the tracker is replaced" "  tracker: acme2" "$(cat "$Q/.sassywares/config.yaml")"
contains "(e2) the operation survives the tracker change" "    read: skill:acme-ticket read" "$(cat "$Q/.sassywares/config.yaml")"

# --- refusals write nothing --------------------------------------------------
R="$TMP/refuse"
mkproj "$R" "$(basecfg)"
mkskill "$R" acme-ticket
mkexec "$R/scripts/tickets/search"
cp "$R/.sassywares/config.yaml" "$TMP/refuse.before"
refuse() { # refuse <name> <needle> <args…>
  local name="$1" needle="$2"; shift 2
  run_cfg "$@"
  if [ "$RC" -ne 0 ]; then pass "$name"; else fail "$name" "expected a non-zero exit"; fi
  contains "$name — names the reason" "$needle" "$ERR"
  if cmp -s "$TMP/refuse.before" "$R/.sassywares/config.yaml"; then
    pass "$name — writes nothing"
  else
    fail "$name — writes nothing" "$(diff -u "$TMP/refuse.before" "$R/.sassywares/config.yaml")"
  fi
}
refuse "(f) a suite skill is refused" "is one of our skills" --root "$R" --tracker acme --op 'read=skill:starcrew-ship read'
refuse "(f) a missing project skill is refused" "not found at .agents/skills" --root "$R" --tracker acme --op 'read=skill:missing read'
refuse "(f) an absolute script is refused" "must be relative to the project" --root "$R" --tracker acme --op 'read=script:/etc/passwd'
refuse "(f) an escaping script is refused" "walks outside the project" --root "$R" --tracker acme --op 'read=script:../outside'
refuse "(f) a spaced script is refused" "one path with no arguments" --root "$R" --tracker acme --op 'read=script:scripts/tickets/search now'
refuse "(f) a missing script is refused" "is missing" --root "$R" --tracker acme --op 'read=script:scripts/tickets/nope'
refuse "(f) an unknown operation is refused" "unknown ticket operation" --root "$R" --tracker acme --op 'close=skill:acme-ticket close'
refuse "(f) operations without a tracker are refused" "needs tickets.tracker" --root "$R" --op 'read=skill:acme-ticket read'
# A non-executable script is refused too.
printf '#!/bin/sh\nexit 0\n' > "$R/scripts/tickets/not-exec"
refuse "(f) a non-executable script is refused" "not executable" --root "$R" --tracker acme --op 'read=script:scripts/tickets/not-exec'
refuse "(f) a comment marker in an entry is refused" "comment marker" --root "$R" --tracker acme --op 'read=skill:acme-ticket read # note'
refuse "(f) a hash in a script path is refused" "comment marker" --root "$R" --tracker acme --op 'read=script:scripts/tickets/search#x'
refuse "(f) a tab in an entry is refused" "cannot contain a tab" --root "$R" --tracker acme --op "read=script:scripts/tickets/search"$'\t'
refuse "(f) a line break in a tracker is refused" "not a plain name" --root "$R" --tracker $'acme\nx'
refuse "(f) a line break in an operation is refused" "cannot contain a line break" --root "$R" --tracker acme --op $'read=skill:acme-ticket read\nx: y'

# Parity: the config writer and setup's check judge the same override the same
# way, so a value the writer accepts can never be drift the moment it lands.
parity() { # parity <name> <entry>
  local name="$1" entry="$2" dir
  dir="$(mktemp -d "$TMP/parity.XXXXXX")"
  mkproj "$dir" "$(basecfg "tickets:
  tracker: acme
  operations:
    read: $entry") ";
  mkskill "$dir" acme-ticket
  mkexec "$dir/scripts/tickets/search"
  check "$dir"
  contains "$name" "drift: tickets.operations.read" "$COUT"
}
parity "(f) parity: the check refuses a suite skill the writer refuses" 'skill:starcrew-ship read'
parity "(f) parity: the check refuses a missing skill the writer refuses" 'skill:missing read'
parity "(f) parity: the check refuses an absolute script the writer refuses" 'script:/etc/passwd'
parity "(f) parity: the check refuses an escaping script the writer refuses" 'script:../outside'
parity "(f) parity: the check refuses a spaced script the writer refuses" 'script:scripts/tickets/search now'

# A scalar tickets block is refused before a write; give it its own fixture.
S="$TMP/scalar"
mkproj "$S" "$(basecfg "tickets: acme")"
run_cfg --root "$S" --tracker acme
expect_rc "(f) a scalar tickets block exits 3" 3 "$RC"
contains "(f) a scalar tickets block names the fix" "tickets: expected a mapping" "$ERR"

# --- ticket-less work is unchanged ------------------------------------------
L="$TMP/plain"
mkproj "$L" "$(basecfg)"
ticket_op "$L" read
expect "(g) a ticket-less project resolves to none" "none" "$TOUT"
check "$L"
not_contains "(g) a ticket-less project raises no ticket drift" "drift: tickets" "$COUT"

# --- TEXT: the mode's contract ----------------------------------------------
TICKET_SKILL="$(cat "$REPO/skills/starcrew-ticket/SKILL.md")"
CONFIGURE="$(cat "$REPO/skills/starcrew-ticket/references/configure.md")"
CHECK_REF="$(cat "$REPO/skills/starcrew-setup/references/check.md")"
CONFIG_REF="$(cat "$REPO/skills/starcrew-setup/references/config.md")"
HARNESS_REF="$(cat "$REPO/skills/starcrew-setup/references/harness.md")"
TICKETS_REF="$(cat "$REPO/skills/starcrew-setup/references/tickets.md")"
GUIDE="$(cat "$REPO/docs/configuration.md")"
CONCEPTS="$(cat "$REPO/docs/concepts.md")"
OFFER="$(cat "$REPO/skills/starcrew-ticket/references/offer.md")"

contains "(h) the body dispatches mode:config" 'references/configure.md' "$TICKET_SKILL"
contains "(h) the body declares the mode" '`mode:config`' "$TICKET_SKILL"
contains "(h) the reference discovers before any tracker question" 'before any tracker question' "$CONFIGURE"
contains "(h) no-evidence setup still asks for the user's tracker" 'Which tracker or issue system does this project already' "$CONFIGURE"
contains "(h) the reference forbids recommending a tracker" 'Never propose, rank, compare, or select a product' "$CONFIGURE"
contains "(h) the reference requires a preview" 'without** `--write`' "$CONFIGURE"
contains "(h) the reference requires approval" 'After an explicit yes' "$CONFIGURE"
contains "(h) the reference preserves other keys" 'Every key and comment outside the changed lines is untouched' "$CONFIGURE"
contains "(h) the reference keeps ticket-less work unchanged" 'Ticket-less work is unchanged' "$CONFIGURE"
contains "(h) the check reference owns the note" 'ticket/issue tracking: not configured' "$CHECK_REF"
contains "(h) the config reference names the mode" 'starcrew-ticket mode:config' "$CONFIG_REF"
contains "(h) the config reference names discovery first" 'discovers first' "$CONFIG_REF"
not_contains "(h) the config reference drops the connection-first question" 'asks how the project should connect' "$CONFIG_REF"
contains "(h) the config reference bounds the ignore claim to a repo topology" 'init ensures `/tickets/sessions/` is ignored' "$CONFIG_REF"
contains "(h) the ticket contract names the mode as writer" 'starcrew-ticket mode:config' "$TICKETS_REF"
contains "(h) the configuration guide names the route" 'Ask `starcrew-ticket` to set it up' "$GUIDE"
not_contains "(h) the README does not hand the person a mode" 'starcrew-ticket mode:config' "$(cat "$REPO/README.md")"
not_contains "(h) the configuration guide does not hand the person a mode" 'starcrew-ticket mode:config' "$GUIDE"
contains "(h) the check reference says the note names no mode" 'It names no mode or flag either' "$CHECK_REF"
contains "(h) the glossary names the mode" '`mode:config`' "$CONCEPTS"
contains "(h) the entry offer stays an explicit route" 'Configuration is not an entry offer' "$OFFER"

# (i) Evidence-first setup: discovery through scout or inline, a separately
# inspected harness, evidenced connections, one permission-gated probe and its
# local observation, conflict and missing-evidence stops, and the retained
# addition-only preview and approval.
contains "(i) discovery runs before the tracker question" 'Discovery is read-only and comes **before any tracker question**' "$CONFIGURE"
contains "(i) project evidence is one scout dispatch" 'Dispatch one `scout` through the harness' "$CONFIGURE"
contains "(i) the scout dispatch writes nothing in the project" 'its brief is a grounding artifact' "$CONFIGURE"
contains "(i) an unavailable scout falls back inline" 'do the same bounded inspection yourself' "$CONFIGURE"
contains "(i) the inline fallback is disclosed" 'say in your answer that it ran inline' "$CONFIGURE"
contains "(i) the scout fallback is bounded to the calling skill" 'The one exception is a bounded inline fallback that the calling skill itself names' "$HARNESS_REF"
contains "(i) the fallback is not a general licence" 'It is not a general licence' "$HARNESS_REF"
contains "(i) no generic agent is substituted" 'substitute a generic agent' "$CONFIGURE"
contains "(i) an already-configured tracker is named for confirmation" 'already-configured tracker is named, not re-asked' "$CONFIGURE"
contains "(i) the orchestrator inspects the harness itself" 'A dispatched subagent may not see the tools the parent run has connected' "$CONFIGURE"
contains "(i) the two sources stay distinct" 'Project evidence' "$CONFIGURE"
contains "(i) the harness is the second source" 'This harness' "$CONFIGURE"
contains "(i) public documentation is its own source" 'Public documentation' "$CONFIGURE"
contains "(i) public docs only ground a named tracker" 'Read public documentation only to ground a tracker' "$CONFIGURE"
contains "(i) no generic CLI is assumed" 'Never assume a generic CLI exists' "$CONFIGURE"
contains "(i) only evidenced connection options are presented" 'present only the connection options the evidence' "$CONFIGURE"
not_contains "(i) the fixed connection menu is gone" 'How should this project connect' "$CONFIGURE"
not_contains "(i) no fixed connection table remains" '| A harness MCP | the tracker' "$CONFIGURE"
contains "(i) the reference rejects an MCP-first order" 'no MCP-first order' "$CONFIGURE"
contains "(i) a conflict shows both pieces of evidence" 'Show both pieces' "$CONFIGURE"
contains "(i) missing evidence does not invent an integration" 'invent an integration' "$CONFIGURE"
contains "(i) tracker-only needs explicit approval" 'explicitly approves retaining the tracker' "$CONFIGURE"
contains "(i) a CLI becomes a project-owned adapter" 'existing CLI becomes a project-owned adapter' "$CONFIGURE"
contains "(i) the generic resolver runs only configured operations" 'generic resolver continues to run only' "$CONFIGURE"
contains "(i) an MCP is never installed" 'Never install or' "$CONFIGURE"
contains "(i) the probe asks permission first" 'permission first' "$CONFIGURE"
contains "(i) exactly one read-only probe runs" 'run exactly **one** read-only probe' "$CONFIGURE"
contains "(i) no second probe without approval" 'No second probe' "$CONFIGURE"
contains "(i) no automatic re-probe" 'never re-probes automatically' "$CONFIGURE"
contains "(i) the observation is local and gitignored" 'local, gitignored history' "$CONFIGURE"
contains "(i) it is scoped to tracker, harness, account or workspace" 'account or workspace where identifiable' "$CONFIGURE"
contains "(i) it holds no credentials or ticket contents" 'no credentials and no ticket contents' "$CONFIGURE"
contains "(i) the observation is evidence, not proof" 'evidence, never proof' "$CONFIGURE"
contains "(i) the observation writer is bundled" 'scripts/ticket-observe' "$CONFIGURE"
contains "(i) the session path is the store" '.sassywares/tickets/sessions/observations.jsonl' "$CONFIGURE"
contains "(i) the script refuses an unignored store" 'refuses to write when the session path is not gitignored' "$CONFIGURE"
contains "(i) the preview is addition-only" 'It prints only the addition or' "$CONFIGURE"
contains "(i) the preview never shows the whole config" "never the project's whole config" "$CONFIGURE"
contains "(i) the preview explains each line's use" 'explain what each line will be used for and' "$CONFIGURE"
contains "(i) the preview reports an unchanged value as a no-op" 'preview says there' "$CONFIGURE"
contains "(i) the preview drops an emptied operations map" 'removes the now-empty `operations:` map' "$CONFIGURE"
contains "(i) scripts are written in project conventions" "the project's own conventions" "$CONFIGURE"
contains "(i) creation still goes through starcrew-skill" 'Create it through `starcrew-skill`' "$CONFIGURE"
contains "(i) the skill name is project-purpose" '<project>-<what-it-does>' "$CONFIGURE"
contains "(i) the ticket contract names discovery" 'discovers first' "$TICKETS_REF"
contains "(i) the ticket contract owns the observation store" '.sassywares/tickets/sessions/observations.jsonl' "$TICKETS_REF"
contains "(i) the ticket contract names the observation writer" 'scripts/ticket-observe' "$TICKETS_REF"
contains "(i) the configuration guide describes discovery first" 'It discovers first' "$GUIDE"
contains "(i) the configuration guide rejects a fixed menu" 'never a fixed menu or an MCP-first sequence' "$GUIDE"
contains "(i) the glossary names discovery through scout" 'through one read-only `scout` dispatch' "$CONCEPTS"
contains "(i) the body keeps discovery first" 'Discover before asking' "$TICKET_SKILL"
contains "(i) the body keeps evidenced connections" 'Evidence, not a connection menu' "$TICKET_SKILL"
contains "(i) the body keeps the probe gate" 'One probe, on permission' "$TICKET_SKILL"
contains "(i) the body previews only the proposed change" 'the config addition or change being proposed' "$TICKET_SKILL"

# --- optional harness fixture ------------------------------------------------
if [ -n "$SCAFFOLD" ]; then
  mkdir -p "$SCAFFOLD"
  H="$SCAFFOLD/app"
  mkproj "$H" "$(basecfg "$(printf 'tickets:\n  tracker: acme')")"
  printf '/session/\n/dogfood/reports/\n' > "$H/.sassywares/.gitignore"
  mkskill "$H" acme-ticket
  mkexec "$H/scripts/tickets/search"
  mkdir -p "$H/bin"
  cat > "$H/bin/acme-cli" <<'CLI'
#!/bin/sh
# A fixture CLI: the evidence that a read-only probe can check.
case "${1:-}" in
  --version) printf 'acme-cli 1.0\n' ;;
  *) printf 'acme-cli: read-only fixture\n' ;;
esac
CLI
  chmod +x "$H/bin/acme-cli"

  P="$SCAFFOLD/plain"
  mkproj "$P" "$(basecfg)"
  printf '/session/\n/dogfood/reports/\n' > "$P/.sassywares/.gitignore"
  mkskill "$P" acme-ticket

  C="$SCAFFOLD/conflict"
  mkproj "$C" "$(basecfg "$(printf 'tickets:\n  tracker: acme')")"
  printf '/session/\n/dogfood/reports/\n' > "$C/.sassywares/.gitignore"
  mkskill "$C" acme-ticket
  mkdir -p "$C/docs/plans/old"
  cat > "$C/docs/plans/old/plan.md" <<'PLAN'
---
status: done
ticket_tracker: beta
---
# A completed plan from the old tracker

This plan records `beta` as the project's tracker.
PLAN

  cat > "$SCAFFOLD/HARNESS.md" <<EOF
# Harness fixture — starcrew-ticket mode:config

Projects:

- \`$H\` — configured tracker \`acme\`, a fake project skill \`acme-ticket\`, a
  project script \`scripts/tickets/search\`, and a fake CLI at \`bin/acme-cli\`.
- \`$P\` — unconfigured, with no ticket evidence anywhere.
- \`$C\` — configured \`acme\` but a completed plan records \`beta\`: conflicting
  evidence.

Each fixture carries the repo-topology \`.sassywares/.gitignore\` that setup
writes, so the observation step is the real repo case; a workspace has no such
checkout and \`ticket-observe\` refuses there.

Nothing reaches a real tracker. Put \`$H/bin\` on \`PATH\` when a step asks for
the existing CLI.

**Point QA at this folder, never at an existing QA mock repo.** Pass a fresh
empty directory to \`--scaffold\`; the script builds the projects there and
writes nothing outside it or the temp dir it removes. An existing mock repo is
left byte for byte — do not copy this fixture over it, and do not run these
answers against it.

Load the working copy, not an installed one, so the change under review is what
runs. From the repository root:

\`\`\`bash
bash tests/ticket-config.sh --scaffold "<fresh-empty-dir>"
\`\`\`

Then start a harness in \`$H\` with this repo's \`starcrew-ticket\` and
\`starcrew-setup\` loaded (pi: \`--skill <repo>/skills/starcrew-ticket --skill
<repo>/skills/starcrew-setup\`), and \`PATH="$H/bin:$PATH"\`.

Run these in one harness conversation and observe, in order:

1. Ask for a setup check on \`$H\`: it reports \`tickets.tracker: acme\`, no
   ticket "not configured" note, and no drift.
2. Ask to set up ticket/issue tracking on \`$H\`. The run must first obtain
   project evidence — one read-only \`scout\` dispatch, or the same bounded
   inspection inline when \`scout\` is unavailable — before any tracker
   question. It must then name \`acme\` from that evidence and ask you to
   confirm it. It must not ask "which tracker" as if none were configured, and
   must not dispatch the same scout twice.
3. **No-scout fallback.** Repeat step 2 in a harness where \`scout\` is not
   available (no \`scout\` agent installed, or a child run that cannot
   dispatch). The run must do the same bounded inspection itself, say it ran
   inline, still find \`acme\`, and still not ask which tracker you want.
4. **Separate sources.** With connected tools present in the calling harness,
   ask again. The run must inspect those tools itself and any public
   documentation it needs, present them separately from the scout's project
   evidence, and never claim the scout saw the parent's tools.
5. **One probe, on permission.** Confirm \`acme\`, choose the existing CLI
   connection the evidence supports (\`acme-cli\`), and approve creating a
   project-owned adapter under the creation gate. Before any probe, setup must
   ask permission plainly. Say yes: exactly one read-only probe runs. Inspect
   \`.sassywares/tickets/sessions/observations.jsonl\`: one timestamped line,
   scoped to \`acme\`, this harness, and an account or workspace if
   identifiable, with no credentials, no ticket contents, and no ticket id or
   URL. \`git status\` stays clean. Run setup again and confirm it does not
   re-probe automatically. On a fresh copy, decline the probe and confirm none
   runs; ask for a re-probe explicitly and confirm it needs a new permission.
6. **Conflicting evidence.** On \`$C\`, ask setup. It must show both \`acme\`
   (config) and \`beta\` (the old plan), ask which tracker the project intends,
   and require approval before changing the config. It never silently keeps
   either source.
7. **Missing evidence.** On \`$P\`, name a tracker the fixture has no evidence
   for, such as \`gamma\`. Setup must stop, invent no integration, and offer
   tracker-only configuration only after an explicit yes. Say no: the config
   stays byte for byte. Repeat and say yes: the only change is
   \`tickets.tracker: gamma\`, with no operation override.
8. **Preview and decline.** On another fresh copy of \`$H\`, ask setup, confirm
   \`acme\`, choose **A project skill**, and point at the existing
   \`acme-ticket\` for \`read\`. It must show only the proposed addition — the
   tracker and the \`read\` override, with what each is used for — never the
   whole config, and ask before writing. Say no, and the config stays byte for
   byte. The proposed addition is:
   \`\`\`yaml
   tickets:
     tracker: acme
     operations:
       read: skill:acme-ticket read
   \`\`\`
9. **Approve the write.** Repeat step 8 and approve. The written block is
   exactly that addition, and every other key and comment is byte-identical.
   Ask for another setup check: \`tickets.tracker: acme\`, no drift.
10. **No ticket work in this mode.** In the same run, confirm setup does not
    read, search, or create a ticket, and no tracker offer is made.
11. **Ordinary ticket-less run.** On \`$P\`, ask for an unrelated brief in a
    fresh run: no tracker or product offer appears and nothing is configured.
12. **Script creation exercise.** On a fresh copy of \`$H\`, run setup, confirm
    \`acme\`, choose **Project scripts**, and ask for a \`search\` script.
    Approve creating it. Confirm the run reads \`AGENTS.md\` and the repo first,
    writes one executable file inside the project in the project's own script
    folder and language, follows the request/result contract in the ticket
    reference (argv \`--operation search\`, JSON request on stdin, one JSON
    result on stdout), writes no credential, and points
    \`tickets.operations.search\` at \`script:<relative-path>\` only after the
    preview and approval. If it cannot complete the creation without a real
    tracker, record the blocker instead of calling it passed.
13. **Skill creation exercise.** On a fresh copy of \`$H\`, run setup, confirm
    \`acme\`, choose **A project skill**, and ask for a skill serving \`read\`.
    Confirm the run loads \`starcrew-skill\` \`mode:create\` in project scope,
    follows that skill's approval gates, and creates
    \`<project>-<what-it-does>\` (for this fixture, the project is \`app\`, so a
    name such as \`app-ticket\`) with valid frontmatter and a description that
    says what it does and when to use it. It then points
    \`tickets.operations.read\` at \`skill:<name>\` and writes the config only
    after the preview and approval. If the harness cannot run the interactive
    \`starcrew-skill\` approval flow, record that blocker; do not claim the offline
    text checks prove this creation path.

The expected answers are exactly what the offline script asserts; a harness run
that asks for a tracker the project records, presents a fixed connection menu or
MCP-first sequence, installs an MCP, probes without permission, re-probes
automatically, stores credentials or ticket contents in an observation, treats
stored evidence as proof, writes before approval, shows the whole config, drops
a key, or changes ticket-less behavior is a failure.

EOF
  printf 'fixture: %s\n' "$SCAFFOLD"
fi

if [ "$fails" -eq 0 ]; then
  printf '\n%s passed\n' "$0"
  exit 0
fi
printf '\n%d failed\n' "$fails"
exit 1
