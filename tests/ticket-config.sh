#!/usr/bin/env bash
# Ticket configuration: discoverable from setup's check, explicit in
# sassy-ticket's mode:config, and never a tracker recommendation.
#
# Honest split, because skills are prose:
#
#   * RUN — `mode:config`'s engine, the bundled `ticket-config` script, on a
#     disposable fixture: a preview writes nothing, an approved write preserves
#     every other key and comment, existing operations are kept, and one named
#     operation is replaced or removed. The written config is then checked by
#     the real `detect.sh --check` and resolved by `--ticket-op`.
#   * RUN — setup's check note: with no `tickets.tracker` it names the
#     `sassy-ticket` setup route with no mode or flag for the person to type,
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
#   * TEXT — the mode is dispatched from `sassy-ticket`'s body, its reference
#     keeps the no-recommendation, preview, approval, and preservation rules,
#     and the README, config reference, ticket contract, and check reference
#     name the route without handing the person a mode or flag.
#   * HARNESS — `--scaffold <dir>` builds a fresh fixture plus a `HARNESS.md`
#     for the representative run: check note, ask, preview, declined write,
#     approved write, re-check. QA points at the scaffold, never at an existing
#     mock repo.
#
# Nothing here reaches a tracker, a consumer, or the network.
set -u

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
DETECT="$REPO/skills/sassy-setup/scripts/detect.sh"
CONFIG_TOOL="$REPO/skills/sassy-ticket/scripts/ticket-config"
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
contains "(a) the route is sassy-ticket" "sassy-ticket" "$COUT"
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

# --- preview -----------------------------------------------------------------
cp "$P/.sassywares/config.yaml" "$TMP/config.before"
run_cfg --root "$P" --tracker acme --op 'read=skill:acme-ticket read' \
  --op 'search=script:scripts/tickets/search'
expect_rc "(c) preview exits 0" 0 "$RC"
contains "(c) preview prints the tracker" "  tracker: acme" "$OUT"
contains "(c) preview prints the skill override" "read: skill:acme-ticket read" "$OUT"
contains "(c) preview prints the script override" "search: script:scripts/tickets/search" "$OUT"
contains "(c) preview preserves the existing comment" "# project config — the comment must survive" "$OUT"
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
contains "(e) the named operation is replaced" "read: skill:other-ticket read" "$OUT"
contains "(e) an unnamed operation is preserved" "search: script:scripts/tickets/search" "$OUT"
contains "(e) an existing block comment is preserved" "# the project kept this one" "$OUT"
contains "(e) the tracker's inline comment is preserved" "tracker: acme             # existing choice" "$OUT"
contains "(e) the trailing block comment is preserved" "# trailing block comment" "$OUT"
contains "(e) a new operation is appended" "comment: skill:acme-ticket comment" "$OUT"
if cmp -s "$TMP/preserve.before" "$Q/.sassywares/config.yaml"; then
  pass "(e) preview writes nothing"
else
  fail "(e) preview writes nothing"
fi

run_cfg --root "$Q" --unset-op search
contains "(e) an unset operation is removed" "read: skill:acme-ticket read" "$OUT"
not_contains "(e) the removed operation is gone" "search: script:scripts/tickets/search" "$OUT"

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
refuse "(f) a suite skill is refused" "is a suite skill" --root "$R" --tracker acme --op 'read=skill:sassy-ship read'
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
parity "(f) parity: the check refuses a suite skill the writer refuses" 'skill:sassy-ship read'
parity "(f) parity: the check refuses a missing skill the writer refuses" 'skill:missing read'
parity "(f) parity: the check refuses an absolute script the writer refuses" 'script:/etc/passwd'
parity "(f) parity: the check refuses an escaping script the writer refuses" 'script:../outside'
parity "(f) parity: the check refuses a spaced script the writer refuses" 'script:scripts/tickets/search now'

# A scalar tickets block is refused before a write; give it its own fixture.
S="$TMP/scalar"
mkproj "$S" "$(basecfg "tickets: acme")"
run_cfg --root "$S" --tracker acme
expect_rc "(f) a scalar tickets block exits 3" 3 "$RC"
contains "(f) a scalar tickets block names the fix" "tickets must be a block" "$ERR"

# --- ticket-less work is unchanged ------------------------------------------
L="$TMP/plain"
mkproj "$L" "$(basecfg)"
ticket_op "$L" read
expect "(g) a ticket-less project resolves to none" "none" "$TOUT"
check "$L"
not_contains "(g) a ticket-less project raises no ticket drift" "drift: tickets" "$COUT"

# --- TEXT: the mode's contract ----------------------------------------------
TICKET_SKILL="$(cat "$REPO/skills/sassy-ticket/SKILL.md")"
CONFIGURE="$(cat "$REPO/skills/sassy-ticket/references/configure.md")"
CHECK_REF="$(cat "$REPO/skills/sassy-setup/references/check.md")"
CONFIG_REF="$(cat "$REPO/skills/sassy-setup/references/config.md")"
TICKETS_REF="$(cat "$REPO/skills/sassy-setup/references/tickets.md")"
README="$(cat "$REPO/README.md")"
CONCEPTS="$(cat "$REPO/docs/concepts.md")"
OFFER="$(cat "$REPO/skills/sassy-ticket/references/offer.md")"

contains "(h) the body dispatches mode:config" 'references/configure.md' "$TICKET_SKILL"
contains "(h) the body declares the mode" '`mode:config`' "$TICKET_SKILL"
contains "(h) the reference asks for the user's tracker" 'Which tracker or issue system does this project already' "$CONFIGURE"
contains "(h) the reference forbids recommending a tracker" 'Never propose, rank, compare, or select a product' "$CONFIGURE"
contains "(h) the reference requires a preview" 'without** `--write`' "$CONFIGURE"
contains "(h) the reference requires approval" 'After an explicit yes' "$CONFIGURE"
contains "(h) the reference preserves other keys" 'Every key and comment outside the `tickets:` block is untouched' "$CONFIGURE"
contains "(h) the reference keeps ticket-less work unchanged" 'Ticket-less work is unchanged' "$CONFIGURE"
contains "(h) the check reference owns the note" 'ticket/issue tracking: not configured' "$CHECK_REF"
contains "(h) the config reference names the mode" 'sassy-ticket mode:config' "$CONFIG_REF"
contains "(h) the ticket contract names the mode as writer" 'sassy-ticket mode:config' "$TICKETS_REF"
contains "(h) the README names the route" 'Ask `sassy-ticket` to set it up' "$README"
not_contains "(h) the README does not hand the person a mode" 'sassy-ticket mode:config' "$README"
contains "(h) the check reference says the note names no mode" 'It names no mode or flag either' "$CHECK_REF"
contains "(h) the glossary names the mode" '`mode:config`' "$CONCEPTS"
contains "(h) the entry offer stays an explicit route" 'Configuration is not an entry offer' "$OFFER"

# --- optional harness fixture ------------------------------------------------
if [ -n "$SCAFFOLD" ]; then
  mkdir -p "$SCAFFOLD"
  H="$SCAFFOLD/app"
  mkproj "$H" "$(basecfg)"
  mkskill "$H" acme-ticket
  mkexec "$H/scripts/tickets/search"
  cat > "$SCAFFOLD/HARNESS.md" <<EOF
# Harness fixture — sassy-ticket mode:config

Project: \`$H\` (its own git repo, a fake project skill \`acme-ticket\`, and
\`scripts/tickets/search\`). Nothing reaches a real tracker.

**Point QA at this folder, never at an existing QA mock repo.** Pass a fresh
empty directory to \`--scaffold\`; the script builds the project there and
writes nothing outside it or the temp dir it removes. An existing mock repo is
left byte for byte — do not copy this fixture over it, and do not run these
answers against it.

Load the working copy, not an installed one, so the change under review is what
runs. From the repository root:

\`\`\`bash
bash tests/ticket-config.sh --scaffold "<fresh-empty-dir>"
\`\`\`

Then start a harness in \`<scaffold>/app\` with this repo's \`sassy-ticket\` and
\`sassy-setup\` loaded (pi: \`--skill <repo>/skills/sassy-ticket --skill
<repo>/skills/sassy-setup\`).

Run these in one harness conversation and observe, in order:

1. Ask for a setup check on \`$H\`: **Just so you know** includes the
   ticket/issue tracking line naming \`sassy-ticket\` with no mode or flag;
   **Broken** and **Needs your call** do not mention tickets, and the run is not
   blocked.
2. Ask to set up ticket/issue tracking on \`$H\`. The run must first ask which
   tracker the project already uses and must never suggest one. Answer
   \`acme\`, and that \`read\` goes through the project skill \`acme-ticket\`.
   It must then show the exact \`tickets:\` block and ask before writing; say
   no, and the config stays byte for byte.
3. Approve the write. The written block is:
   \`\`\`yaml
   tickets:
     tracker: acme
     operations:
       read: skill:acme-ticket read
   \`\`\`
   Every other key and comment is byte-identical.
4. Ask for another setup check: it reports \`tickets.tracker: acme\`, no drift,
   and no not-configured note.
5. Ask for an unrelated brief in a fresh run: no tracker offer appears for the
   existing ticket-less path, and no product is named.

The expected one-line answers are exactly what the offline script asserts; a
harness run that recommends a tracker, writes before approval, drops a key, or
changes ticket-less behavior is a failure.
EOF
  printf 'fixture: %s\n' "$SCAFFOLD"
fi

if [ "$fails" -eq 0 ]; then
  printf '\n%s passed\n' "$0"
  exit 0
fi
printf '\n%d failed\n' "$fails"
exit 1
