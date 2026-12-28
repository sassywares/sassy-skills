#!/usr/bin/env bash
# The close-out half of the ticket workflow: ship posts one deduplicated update
# after delivery, with separately approved artifacts, and a failed write never
# undoes what shipped.
#
# Honest split, because skills are prose:
#
#   * RUN — the real `closeout-comment` builder: the body, the delivery-scoped
#     dedupe key and marker, determinism, and the inputs it refuses.
#   * RUN — the fake tracker through the real `detect.sh --ticket-op` resolver:
#     an existing match is reported instead of reposted, an uncertain attempt
#     is not retried blindly, a failed comment leaves the pushed branch and HEAD
#     untouched, uploads need their own approval, and a follow-up ticket needs
#     its draft approved.
#   * TEXT — the ship body's step order, the closeout reference's rules, and the
#     operation contract's dedupe language are checked as the prose they are.
#   * HARNESS — `--scaffold <dir>` writes that fixture plus `HARNESS.md`, whose
#     steps are the representative harness run: one comment linking the delivery
#     with no merge claim, an existing match on re-run, an uncertain write and
#     its dedupe-guarded retry, a failed post with the prepared update, upload
#     approval, a declined and an approved follow-up, an unreadable ticket,
#     direct push, a workspace's single update, and a ticket-less run.
#
# Nothing here reaches a real tracker, a real consumer, or the network: the
# fixture's origin is its own bare repo.
set -u

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
DETECT="$REPO/skills/sassy-setup/scripts/detect.sh"
COMMENT="$REPO/skills/sassy-ship/scripts/closeout-comment"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/sassy-ticket-closeout.XXXXXX")"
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
not_contains() { # not_contains <name> <needle> <haystack>
  case "$3" in *"$2"*) fail "$1" "unexpected: $2" ;; *) pass "$1" ;; esac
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

SCOPE='Sign in with email and password; no SSO.'
COMMIT1="$(printf 'a%.0s' $(seq 1 40))"
COMMIT2="$(printf 'b%.0s' $(seq 1 40))"
LINK_PR='https://git.example/acme/app/pull/7'
LINK_COMMIT="https://git.example/acme/app/commit/$COMMIT2"
ART='https://tracker.example/artifacts/shot.png'

write_tracker() { # write_tracker <project dir>
  local dir="$1"
  mkdir -p "$dir/scripts/tickets/state"
  printf '0\n' > "$dir/scripts/tickets/state/counter"
  cat > "$dir/scripts/tickets/fake-tracker" <<'SH'
#!/usr/bin/env bash
# A disposable tracker for the ticket-closeout fixture. It speaks the operation
# contract in `sassy-setup`'s references/tickets.md: it can dedupe a comment by
# its marker, and it can lose the result of a write it actually made.
set -u
here="$(cd "$(dirname "$0")" && pwd -P)"
state="$here/state"
mkdir -p "$state"
log="$state/comments.log"
counter="$state/counter"
op=""
while [ $# -gt 0 ]; do
  case "$1" in
    --operation) op="${2:-}"; shift 2 ;;
    *) shift ;;
  esac
done
payload="$(cat)"
key="$(printf '%s' "$payload" | sed -n 's/.*sassy-closeout:\([^ <]*\) -->.*/\1/p' | head -1)"
post() { # post <key> — append one comment and print its ok result
  local n
  n="$(cat "$counter" 2>/dev/null || echo 0)"
  n=$((n + 1))
  printf '%s\n' "$n" > "$counter"
  printf '%s\t%s\t%s\n' "$1" "c_$n" "https://tracker.example/ENG-42#c_$n" >> "$log"
  printf '{"status":"ok","deduplicated":false,"comment":{"id":"c_%s","url":"https://tracker.example/ENG-42#c_%s"},"message":"commented"}\n' "$n" "$n"
}
if [ -f "$here/unavailable" ]; then
  printf '%s\n' '{"status":"error","message":"ticket not found (fixture)"}'
  exit 0
fi
case "$op" in
  read)
    printf '%s\n' '{"status":"ok","ticket":{"id":"ENG-42","url":"https://tracker.example/ENG-42","branch":"ENG-42-sign-in"},"message":"read"}' ;;
  comment)
    if [ -z "$key" ]; then
      printf '%s\n' '{"status":"error","message":"no dedupe marker (fixture)"}'
      exit 0
    fi
    if [ -f "$here/fail" ]; then
      printf '%s\n' '{"status":"error","message":"comment rejected (fixture)"}'
      exit 0
    fi
    if [ -f "$here/uncertain-decision" ]; then
      printf '%s\n' '{"status":"needs-user-decision","message":"cannot confirm whether the previous attempt posted","options":["use existing","retry","skip"]}'
      exit 0
    fi
    if [ -f "$log" ] && grep -F "$key" "$log" >/dev/null 2>&1; then
      found="$(grep -F "$key" "$log" | head -1)"
      id="$(printf '%s' "$found" | cut -f2)"
      url="$(printf '%s' "$found" | cut -f3)"
      printf '{"status":"ok","deduplicated":true,"comment":{"id":"%s","url":"%s"},"message":"already posted"}\n' "$id" "$url"
      exit 0
    fi
    if [ -f "$here/uncertain-wrote" ]; then
      post "$key" >/dev/null
      exit 1                                   # the write landed; the result was lost
    fi
    if [ -f "$here/uncertain-clean" ]; then
      exit 1                                   # nothing landed
    fi
    post "$key" ;;
  upload)
    case "$payload" in
      *'"upload": true'*|*'"upload":true'*)
        printf 'upload\n' >> "$state/uploads.log"
        printf '{"status":"ok","artifact":{"url":"https://tracker.example/artifacts/shot.png"},"message":"uploaded"}\n' ;;
      *)
        printf '%s\n' '{"status":"error","message":"upload not approved"}' ;;
    esac ;;
  create)
    case "$payload" in
      *'"draft": true'*|*'"draft":true'*)
        printf 'create\n' >> "$state/creates.log"
        printf '%s\n' '{"status":"ok","ticket":{"id":"ENG-99","url":"https://tracker.example/ENG-99"},"message":"created"}' ;;
      *)
        printf '%s\n' '{"status":"error","message":"draft not approved"}' ;;
    esac ;;
  *)
    printf '%s\n' '{"status":"error","message":"unknown operation"}' ;;
esac
SH
  chmod +x "$dir/scripts/tickets/fake-tracker"
  cat > "$dir/scripts/tickets/closeout-run" <<'SH_RUN'
#!/usr/bin/env bash
# The fixture stand-in for the run's documented closeout order: re-read the
# ticket first, and only post the prepared comment when that read succeeds.
set -u
here="$(cd "$(dirname "$0")" && pwd -P)"
req="${1:?usage: closeout-run <comment-request.json>}"
read_out="$(printf '%s' '{"operation":"read","tracker":"acme","ticket":{"id":"ENG-42","url":"https://tracker.example/ENG-42"},"approval":{},"project":{"root":"."}}' \
  | "$here/fake-tracker" --operation read 2>/dev/null)"
case "$read_out" in
  *'"status":"ok"'*) ;;
  *)
    printf '%s\n' '{"status":"incomplete","posted":false,"reason":"ticket unreadable"}'
    exit 0 ;;
esac
"$here/fake-tracker" --operation comment < "$req"
SH_RUN
  chmod +x "$dir/scripts/tickets/closeout-run"
  cat > "$dir/scripts/tickets/followup-run" <<'SH_FOLLOW'
#!/usr/bin/env bash
# The fixture stand-in for the run's follow-up gate: a declined offer sends no
# create at all; an approved one sends the approved draft.
set -u
here="$(cd "$(dirname "$0")" && pwd -P)"
decision="${1:-declined}"
draft="${2:-Follow-up}"
if [ "$decision" = "declined" ]; then
  printf '%s\n' '{"status":"declined","ticket":null}'
  exit 0
fi
printf '{"operation":"create","tracker":"acme","context":"%s","approval":{"draft":true,"upload":false},"project":{"root":"."}}' "$draft" \
  | "$here/fake-tracker" --operation create
SH_FOLLOW
  chmod +x "$dir/scripts/tickets/followup-run"
}

scaffold() { # scaffold <dir> [branch-mode]
  local dir="$1" branch_mode="${2:-new}" origin
  origin="${dir%/}-origin.git"
  mkdir -p "$dir/.sassywares"
  : > "$dir/.sassywares/consumers"
  git init -q "$dir"
  git -C "$dir" config user.email fixture@example.invalid
  git -C "$dir" config user.name Fixture
  git -C "$dir" symbolic-ref HEAD refs/heads/main
  git init -q --bare "$origin"
  cat > "$dir/.sassywares/config.yaml" <<YAML
git:
  repo: origin
  base_map:
    "*": main
commit:
  branch: $branch_mode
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

A ticket branch is `<type>/<TICKET-ID>-<slug>`. The PR links the ticket with a
plain URL; we use no closing keywords.
MD
  mkdir -p "$dir/docs/plans/feat-sign-in"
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
| P1 | Sign in | Done |

## Phases

### P1 — Sign in

**Goal:** Prove the closeout update.

**Why this slice:** One runnable delivery.

**Review:** logic

**Work (vertical):**
- Add the sign-in form.

**Done when:** The update links the delivery.
MD
  mkdir -p "$dir/src"
  printf 'sign-in\n' > "$dir/src/sign-in.txt"
  git -C "$dir" add -A
  git -C "$dir" commit -q -m "fixture: sign in"
  git -C "$dir" remote add origin "$origin"
  git -C "$dir" push -q -u origin main
  git -C "$dir" checkout -q -b feat/ENG-42-sign-in
  printf 'delivery\n' >> "$dir/src/sign-in.txt"
  git -C "$dir" add -A
  git -C "$dir" commit -q -m "feat: sign in"
  git -C "$dir" push -q -u origin feat/ENG-42-sign-in
  cat > "$dir/HARNESS.md" <<'MD'
# Representative harness check

Run this in the harness, on branch `feat/ENG-42-sign-in`, with the fixture's
fake tracker. It never reaches a real tracker. Each step says what a pass looks
like.

1. **Ship with an identity.** Load `sassy-ship` for
   `docs/plans/feat-sign-in/plan.md` in `mode:manual`. Pass: the review gate
   names the ticket `ENG-42`, its re-read, and **one** close-out comment to be
   posted after delivery; nothing ticket-related is committed.
2. **One update.** Approve, and finish the close-out. Pass: exactly one comment
   on `ENG-42`, `scripts/tickets/state/comments.log` has one line, and the body
   lists what changed plus the PR (or pushed commit) link. It never says merged,
   never moves status, and carries no `Closes`/`Fixes`.
3. **Re-run.** Run `sassy-ship` again for the same delivery. Pass: it reports
   the **existing** comment, posts nothing, and the log still has one line.
4. **Uncertain write.** `rm scripts/tickets/state/comments.log` and
   `touch scripts/tickets/uncertain-wrote`, then run the closeout step again
   (or `sassy-ship` for a fresh delivery). Pass: the tracker wrote the comment
   but returned no result, and the run says the closeout is incomplete or may
   have posted and asks — it does not retry blind. Remove the flag and retry:
   the retry reuses the same dedupe key, the tracker reports the existing
   comment, and the log still has one line.
5. **Failed post.** `touch scripts/tickets/fail` and close out a new commit.
   Pass: the report says ticket closeout incomplete, quotes the prepared update
   verbatim for retry, and the PR/pushed commit is untouched and still open.
   Remove the flag.
5a. **Parent/worker relay (real harness).** Run with a noninteractive worker and
an upload candidate. Verify the parent alone presents the exact artifact and
destination and obtains a decision, including in auto mode. Withhold a decision:
verify no upload, factual comment when safe, deferred proposal and ambiguity in
the report, and continuation to hooks/babysit. Change the destination after
approval and verify fresh approval is required. Resume with an existing primary
comment and verify it is reused before any upload; repeat with uncertain prior
comment and verify no upload until resolved. Exercise a follow-up draft with no
decision and verify no create or later silent write. Inspect tracker logs; this
is manual harness QA, not proven by the offline fixture.

5b. **PR decision relay (manual, isolated harness only).** Use a simulated PR
transport whose state and operation log are controlled by the operator; never
connect this fixture to GitHub or any real service. Record the original PR URL,
head and base, the exact question and completed hook IDs. Exercise both no
answer and an explicit decline: no merge or other declined write may appear in
the transport log. Resume separately after changing the head, and then after
changing the base: the old answer must not authorize action on changed state;
expect a fresh snapshot and confirmation. On an unchanged-state resume, verify
completed hooks are not repeated and inspect the log rather than trusting the
report. Use a fresh fixture for each case. The offline script supplies neither a
PR transport nor agent execution, and does not prove these outcomes.

6. **Upload approval.** Name one image the run produced as a candidate.
   Pass: the run asks separately to upload it even in `mode:auto`. Declined: the
   text update still posts and the omission is reported. Approved: the tracker
   returns an artifact URL and the comment links it.
7. **Follow-up.** Have the run discover a separate issue. Pass: the run offers a
   separate ticket with its full draft and the normal draft approval; declining
   sends no create request (`state/creates.log` stays absent) and leaves it in
   the final report with the primary comment/delivery unchanged; approving
   creates `ENG-99` (`state/creates.log` gains one line).
8. **Unreadable ticket.** `touch scripts/tickets/unavailable` before the
   closeout. Pass: the re-read fails, the run reports the closeout incomplete,
   posts no comment (`state/comments.log` unchanged), and leaves `HEAD` and the
   pushed branch alone. Remove the flag and retry: one comment posts.
9. **Direct push.** In a fixture whose config has `commit.branch: current`, push
   a commit and close out. Pass: the update links the pushed commit's web URL
   with no PR line; a bare commit hash is refused as a blocker, not posted.
10. **Workspace.** With two delivered repos, close out once. Pass: one comment
   links both repos and its key is the sorted repo@commit list; passing the same
   repos in the other order renders byte-identically. If one repo did not
   deliver, the run reports the closeout incomplete instead of posting a
   partial update.
11. **Ticket-less.** Ship a plan with no ticket keys. Pass: no ticket closeout
   step runs and no comment is attempted.
MD
}

if [ -n "$SCAFFOLD" ]; then
  mkdir -p "$SCAFFOLD"
  scaffold "$SCAFFOLD"
  printf 'fixture: %s\n' "$SCAFFOLD"
  printf 'harness check: %s/HARNESS.md\n' "$SCAFFOLD"
  exit 0
fi

# --- (a) the deterministic builder ---------------------------------------
build() { # build <out> [extra args...]
  local out="$1"; shift
  bash "$COMMENT" --repo acme/app --commit "$COMMIT1" --kind pr --link "$LINK_PR" \
    --change 'Added email and password sign-in.' \
    --change 'Covered it with a disposable fixture.' "$@" > "$out"
}
build "$TMP/pr1.json"
build "$TMP/pr2.json" --artifact "$ART"
expect "(a) the builder emits the dedupe key" "acme/app@$COMMIT1" "$(jsonfield "$TMP/pr1.json" dedupe_key)"
expect "(a) the marker wraps the key" "<!-- sassy-closeout:acme/app@$COMMIT1 -->" "$(jsonfield "$TMP/pr1.json" marker)"
contains "(a) the body states what changed" 'Added email and password sign-in.' "$(jsonfield "$TMP/pr1.json" body)"
contains "(a) the body carries every change line" 'Covered it with a disposable fixture.' "$(jsonfield "$TMP/pr1.json" body)"
contains "(a) the PR body links the PR" "PR: $LINK_PR" "$(jsonfield "$TMP/pr1.json" body)"
contains "(a) the marker is the body's last line" "<!-- sassy-closeout:acme/app@$COMMIT1 -->" "$(jsonfield "$TMP/pr1.json" body)"
not_contains "(a) a PR update never claims a merge" 'merged' "$(jsonfield "$TMP/pr1.json" body)"
not_contains "(a) the update invents no closing keyword" 'Closes' "$(jsonfield "$TMP/pr1.json" body)"
not_contains "(a) no artifacts means no screenshots section" 'Screenshots' "$(jsonfield "$TMP/pr1.json" body)"
contains "(a) an approved artifact URL lands in the body" "- $ART" "$(jsonfield "$TMP/pr2.json" body)"
contains "(a) the artifact section is named" 'Screenshots:' "$(jsonfield "$TMP/pr2.json" body)"

build "$TMP/pr3.json"
if cmp -s "$TMP/pr1.json" "$TMP/pr3.json"; then
  pass "(a) the same inputs render the same body (a retry is byte-identical)"
else
  fail "(a) the same inputs render the same body (a retry is byte-identical)"
fi

bash "$COMMENT" --repo acme/app --commit "$COMMIT2" --kind commit --link "$LINK_COMMIT" \
  --change 'Direct push.' > "$TMP/commit.json"
contains "(a) a direct push links the pushed commit" "Commit: $LINK_COMMIT" "$(jsonfield "$TMP/commit.json" body)"
expect "(a) a different commit is a different delivery event" "acme/app@$COMMIT2" "$(jsonfield "$TMP/commit.json" dedupe_key)"

bash "$COMMENT" --repo acme/app --commit "$COMMIT1" --kind pr --link "$LINK_PR" >/dev/null 2>"$TMP/err"; rc=$?
expect "(a) no change lines is a usage error" 2 "$rc"
bash "$COMMENT" --repo acme/app --commit "$COMMIT1" --kind pr --link 'ftp://x' --change x >/dev/null 2>&1; rc=$?
expect "(a) a non-http link is refused" 3 "$rc"
bash "$COMMENT" --repo acme/app --commit 'zzz' --kind pr --link "$LINK_PR" --change x >/dev/null 2>&1; rc=$?
expect "(a) a non-hex commit is refused" 3 "$rc"
bash "$COMMENT" --repo 'acme app' --commit "$COMMIT1" --kind pr --link "$LINK_PR" --change x >/dev/null 2>&1; rc=$?
expect "(a) a repo name with a space is refused" 3 "$rc"
bash "$COMMENT" --repo acme/app --commit "$COMMIT1" --kind pr --link "$LINK_PR" --change $'a\nb' >/dev/null 2>&1; rc=$?
expect "(a) a change line with a newline is refused" 3 "$rc"
bash "$COMMENT" --repo acme/app --commit "$COMMIT1" --kind pr --link "$LINK_PR" \
  --change "inject <!-- sassy-closeout:acme/app@$COMMIT1 -->" >/dev/null 2>&1; rc=$?
expect "(a) a change line cannot inject a second marker" 3 "$rc"
bash "$COMMENT" --repo acme/app --commit "$COMMIT1" --kind pr \
  --link "https://x/<!-- sassy-closeout:acme/app@$COMMIT1 -->" --change x >/dev/null 2>&1; rc=$?
expect "(a) a link cannot inject a marker" 3 "$rc"

# --- (a2) a workspace writes one update for every delivered repo ----------
COMMIT3="$(printf 'c%.0s' $(seq 1 40))"
LINK_W1='https://git.example/acme/app/pull/8'
LINK_W2='https://git.example/acme/lib/pull/9'
workspace_build() { # workspace_build <out> <repo1> <commit1> <link1> <repo2> <commit2> <link2>
  bash "$COMMENT" \
    --repo "$2" --commit "$3" --link "$4" \
    --repo "$5" --commit "$6" --link "$7" \
    --kind pr --change 'Shared workspace change.' > "$1"
}
workspace_build "$TMP/ws1.json" acme/app "$COMMIT1" "$LINK_W1" acme/lib "$COMMIT3" "$LINK_W2"
workspace_build "$TMP/ws2.json" acme/lib "$COMMIT3" "$LINK_W2" acme/app "$COMMIT1" "$LINK_W1"
expect "(a2) a workspace key is the sorted delivery list" "acme/app@$COMMIT1+acme/lib@$COMMIT3" "$(jsonfield "$TMP/ws1.json" dedupe_key)"
contains "(a2) the workspace body links the first repo" "- acme/app: $LINK_W1" "$(jsonfield "$TMP/ws1.json" body)"
contains "(a2) the workspace body links every delivered repo" "- acme/lib: $LINK_W2" "$(jsonfield "$TMP/ws1.json" body)"
not_contains "(a2) a workspace update posts no single-delivery PR line" 'PR: ' "$(jsonfield "$TMP/ws1.json" body)"
if cmp -s "$TMP/ws1.json" "$TMP/ws2.json"; then
  pass "(a2) repo order does not change the key or body"
else
  fail "(a2) repo order does not change the key or body"
fi
bash "$COMMENT" --repo acme/app --commit "$COMMIT1" \
  --repo acme/lib --link "$LINK_W2" --kind pr --change x >/dev/null 2>&1; rc=$?
expect "(a2) a partial delivery triple is a usage error" 2 "$rc"
bash "$COMMENT" --repo acme/app --commit "$COMMIT1" --link "$LINK_W1" \
  --repo acme/lib --commit "$COMMIT3" --kind pr --change x >/dev/null 2>&1; rc=$?
expect "(a2) a missing workspace link is a usage error" 2 "$rc"
bash "$COMMENT" --repo acme/app --commit "$COMMIT1" --link "$LINK_W1" \
  --repo acme/app --commit "$COMMIT1" --link "$LINK_W1" --kind pr --change x >/dev/null 2>&1; rc=$?
expect "(a2) the same delivery twice is refused" 3 "$rc"

# --- (b) the resolver and the fake tracker -------------------------------
P="$TMP/fixture"; scaffold "$P"
TRACKER="$P/scripts/tickets/fake-tracker"
LOG="$P/scripts/tickets/state/comments.log"
P_REAL="$(cd "$P" && pwd -P)"
for op in comment upload create read; do
  OUT="$(bash "$DETECT" --root "$P" --ticket-op "$op" 2>"$TMP/err")"; rc=$?
  expect "(b) the resolver selects the project script for $op" "script	acme	$P_REAL/scripts/tickets/fake-tracker" "$OUT"
  expect "(b) $op resolution exits 0" 0 "$rc"
  expect "(b) $op resolution says nothing on stderr" "" "$(cat "$TMP/err")"
done

payload() { # payload <file> <builder json> — the comment request a run would send
  node -e '
    const fs = require("fs");
    const built = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
    process.stdout.write(JSON.stringify({
      operation: "comment",
      tracker: "acme",
      ticket: { id: "ENG-42", url: "https://tracker.example/ENG-42" },
      context: built.body,
      dedupe: { key: built.dedupe_key, marker: built.marker },
      approval: { draft: false, upload: false },
      project: { root: "/fixture" },
    }));
  ' "$2" > "$1"
}

payload "$TMP/req.json" "$TMP/pr1.json"
"$TRACKER" --operation comment < "$TMP/req.json" > "$TMP/c1.json"
expect "(b) the first post succeeds" "ok" "$(jsonfield "$TMP/c1.json" status)"
expect "(b) the first post is not marked deduplicated" "false" "$(jsonfield "$TMP/c1.json" deduplicated)"
expect "(b) the first post returns its comment identity" "c_1" "$(jsonfield "$TMP/c1.json" comment.id)"
expect "(b) the first post wrote one comment" 1 "$(wc -l < "$LOG" | tr -d ' ')"

"$TRACKER" --operation comment < "$TMP/req.json" > "$TMP/c2.json"
expect "(b) a repeat of the same delivery is deduplicated" "true" "$(jsonfield "$TMP/c2.json" deduplicated)"
expect "(b) the repeat reports the existing comment" "c_1" "$(jsonfield "$TMP/c2.json" comment.id)"
expect "(b) the repeat posts nothing" 1 "$(wc -l < "$LOG" | tr -d ' ')"

payload "$TMP/req2.json" "$TMP/commit.json"
"$TRACKER" --operation comment < "$TMP/req2.json" > "$TMP/c3.json"
expect "(b) a new commit is a new update" "false" "$(jsonfield "$TMP/c3.json" deduplicated)"
expect "(b) the new delivery adds its own comment" 2 "$(wc -l < "$LOG" | tr -d ' ')"

# uncertain: the write landed but the result was lost.
rm -f "$LOG"
: > "$P/scripts/tickets/uncertain-wrote"
"$TRACKER" --operation comment < "$TMP/req.json" > "$TMP/u1.json" 2>/dev/null; rc=$?
[ "$rc" -ne 0 ] && pass "(b) a lost result is a non-zero exit" || fail "(b) a lost result is a non-zero exit"
expect "(b) the lost result still wrote exactly one comment" 1 "$(wc -l < "$LOG" | tr -d ' ')"
rm -f "$P/scripts/tickets/uncertain-wrote"
"$TRACKER" --operation comment < "$TMP/req.json" > "$TMP/u2.json"
expect "(b) the retry after an uncertain write is deduplicated" "true" "$(jsonfield "$TMP/u2.json" deduplicated)"
expect "(b) the uncertain retry does not double-post" 1 "$(wc -l < "$LOG" | tr -d ' ')"

# uncertain: nothing landed; the retry is the first post.
rm -f "$LOG"
: > "$P/scripts/tickets/uncertain-clean"
"$TRACKER" --operation comment < "$TMP/req.json" >/dev/null 2>&1; rc=$?
[ "$rc" -ne 0 ] && pass "(b) a clean uncertainty is a non-zero exit" || fail "(b) a clean uncertainty is a non-zero exit"
expect "(b) a clean uncertainty wrote nothing" 0 "$(cat "$LOG" 2>/dev/null | wc -l | tr -d ' ')"
rm -f "$P/scripts/tickets/uncertain-clean"
"$TRACKER" --operation comment < "$TMP/req.json" > "$TMP/u3.json"
expect "(b) the first real post after uncertainty succeeds" "ok" "$(jsonfield "$TMP/u3.json" status)"
expect "(b) the retry posts once" 1 "$(wc -l < "$LOG" | tr -d ' ')"

# the tracker cannot confirm: a needs-user-decision, never a blind retry.
: > "$P/scripts/tickets/uncertain-decision"
"$TRACKER" --operation comment < "$TMP/req.json" > "$TMP/u4.json"
expect "(b) an unconfirmable tracker asks the user" "needs-user-decision" "$(jsonfield "$TMP/u4.json" status)"
expect "(b) an unconfirmable tracker writes nothing" 1 "$(wc -l < "$LOG" | tr -d ' ')"
rm -f "$P/scripts/tickets/uncertain-decision"

# --- (c) a failed post leaves the delivery untouched ---------------------
HEAD_BEFORE="$(git -C "$P" rev-parse HEAD)"
REMOTE_BEFORE="$(git -C "$P" ls-remote origin refs/heads/feat/ENG-42-sign-in)"
build "$TMP/c.json" --artifact "$ART"
payload "$TMP/reqc.json" "$TMP/c.json"
: > "$P/scripts/tickets/fail"
"$TRACKER" --operation comment < "$TMP/reqc.json" > "$TMP/f1.json"
expect "(c) a rejected comment is an error" "error" "$(jsonfield "$TMP/f1.json" status)"
expect "(c) a rejected comment names the failure" "comment rejected (fixture)" "$(jsonfield "$TMP/f1.json" message)"
expect "(c) a rejected comment invents no identity" "" "$(jsonfield "$TMP/f1.json" comment.id)"
rm -f "$P/scripts/tickets/fail"
expect "(c) the failed comment did not move HEAD" "$HEAD_BEFORE" "$(git -C "$P" rev-parse HEAD)"
expect "(c) the failed comment did not undo the pushed branch" "$REMOTE_BEFORE" "$(git -C "$P" ls-remote origin refs/heads/feat/ENG-42-sign-in)"
expect "(c) a failed comment posts nothing" 1 "$(wc -l < "$LOG" | tr -d ' ')"
contains "(c) the prepared update still links the delivery" "PR: $LINK_PR" "$(jsonfield "$TMP/c.json" body)"

# --- (d) uploads are separately gated ------------------------------------
printf '%s' '{"operation":"upload","tracker":"acme","context":"shot.png","approval":{"draft":false,"upload":false},"project":{"root":"/fixture"}}' \
  | "$TRACKER" --operation upload > "$TMP/up-no.json"
expect "(d) an unapproved upload is refused" "error" "$(jsonfield "$TMP/up-no.json" status)"
expect "(d) an unapproved upload returns no artifact" "" "$(jsonfield "$TMP/up-no.json" artifact.url)"
printf '%s' '{"operation":"upload","tracker":"acme","context":"shot.png","approval":{"draft":false,"upload":true},"project":{"root":"/fixture"}}' \
  | "$TRACKER" --operation upload > "$TMP/up-yes.json"
expect "(d) an approved upload returns its artifact URL" "$ART" "$(jsonfield "$TMP/up-yes.json" artifact.url)"
contains "(d) the approved artifact can be linked in the update" "- $ART" "$(jsonfield "$TMP/c.json" body)"

# --- (e) a follow-up ticket needs its draft ------------------------------
printf '%s' '{"operation":"create","tracker":"acme","context":"Follow-up","approval":{"draft":false,"upload":false},"project":{"root":"/fixture"}}' \
  | "$TRACKER" --operation create > "$TMP/fu-no.json"
expect "(e) an unapproved follow-up draft is refused" "error" "$(jsonfield "$TMP/fu-no.json" status)"
expect "(e) the refused follow-up invents no id" "" "$(jsonfield "$TMP/fu-no.json" ticket.id)"

# a declined offer is a run decision: it must send no create at all.
COMMENT_LINES_BEFORE="$(wc -l < "$LOG" | tr -d ' ')"
rm -f "$P/scripts/tickets/state/creates.log"
"$P/scripts/tickets/followup-run" declined 'Follow-up' > "$TMP/fu-declined.json"
expect "(e) a declined follow-up is reported as declined" "declined" "$(jsonfield "$TMP/fu-declined.json" status)"
expect "(e) a declined follow-up sends no create request" 0 "$(cat "$P/scripts/tickets/state/creates.log" 2>/dev/null | wc -l | tr -d ' ')"
expect "(e) a declined follow-up leaves the primary update alone" "$COMMENT_LINES_BEFORE" "$(wc -l < "$LOG" | tr -d ' ')"

# an approved one sends its approved draft and changes nothing else.
"$P/scripts/tickets/followup-run" approved 'Follow-up' > "$TMP/fu-yes.json"
expect "(e) an approved follow-up draft creates its ticket" "ENG-99" "$(jsonfield "$TMP/fu-yes.json" ticket.id)"
expect "(e) an approved follow-up sent exactly one create" 1 "$(wc -l < "$P/scripts/tickets/state/creates.log" | tr -d ' ')"
expect "(e) the approved follow-up left the primary update alone" "$COMMENT_LINES_BEFORE" "$(wc -l < "$LOG" | tr -d ' ')"

# These are tracker boundary tests, not a simulated harness relay. The prose
# assertions below check the orchestration contract; manual QA exercises it.
UPLOAD_LOG="$P/scripts/tickets/state/uploads.log"
CREATES_LOG="$P/scripts/tickets/state/creates.log"
UP_BEFORE="$(wc -l < "$UPLOAD_LOG" | tr -d ' ')"
CREATE_BEFORE="$(wc -l < "$CREATES_LOG" | tr -d ' ')"
printf '%s' '{"operation":"upload","context":"changed.png","approval":{"upload":false}}' | "$TRACKER" --operation upload > "$TMP/relay-up.json"
expect "(relay) changed proposal without fresh approval is refused" error "$(jsonfield "$TMP/relay-up.json" status)"
printf '%s' '{"operation":"create","context":"Follow-up","approval":{}}' | "$TRACKER" --operation create > "$TMP/relay-create.json"
expect "(relay) missing decision is refused by tracker" error "$(jsonfield "$TMP/relay-create.json" status)"
expect "(relay) refused upload writes no artifact" "$UP_BEFORE" "$(wc -l < "$UPLOAD_LOG" | tr -d ' ')"
expect "(relay) refused create writes no ticket" "$CREATE_BEFORE" "$(wc -l < "$CREATES_LOG" | tr -d ' ')"

# --- (g) a direct-push fixture links the pushed commit's web URL ---------
PD="$TMP/direct"; scaffold "$PD" current
expect "(g) the direct-push fixture opts into commit.branch: current" "  branch: current" "$(grep '^  branch:' "$PD/.sassywares/config.yaml")"
DC="$(git -C "$PD" rev-parse HEAD)"
DL="https://git.example/acme/app/commit/$DC"
bash "$COMMENT" --repo acme/app --commit "$DC" --kind commit --link "$DL" \
  --change 'Direct push: sign in.' > "$TMP/direct.json"
contains "(g) a direct push links the pushed commit's URL" "Commit: $DL" "$(jsonfield "$TMP/direct.json" body)"
not_contains "(g) a direct push posts no PR line" 'PR: ' "$(jsonfield "$TMP/direct.json" body)"
bash "$COMMENT" --repo acme/app --commit "$DC" --kind commit --link "$DC" \
  --change 'Direct push: sign in.' >/dev/null 2>&1; rc=$?
expect "(g) a bare commit hash is a blocker, not a link" 3 "$rc"

# --- (i) an unreadable ticket posts nothing ------------------------------
PU="$TMP/unreadable"; scaffold "$PU"
LU="$PU/scripts/tickets/state/comments.log"
build "$TMP/unreadable.json"
payload "$TMP/req-unreadable.json" "$TMP/unreadable.json"
HEAD_U="$(git -C "$PU" rev-parse HEAD)"
REMOTE_U="$(git -C "$PU" ls-remote origin refs/heads/feat/ENG-42-sign-in)"
: > "$PU/scripts/tickets/unavailable"
"$PU/scripts/tickets/closeout-run" "$TMP/req-unreadable.json" > "$TMP/unreadable-run.json"
expect "(i) an unreadable ticket is an incomplete closeout" "incomplete" "$(jsonfield "$TMP/unreadable-run.json" status)"
expect "(i) an unreadable ticket posts nothing" 0 "$(cat "$LU" 2>/dev/null | wc -l | tr -d ' ')"
expect "(i) an unreadable ticket leaves HEAD untouched" "$HEAD_U" "$(git -C "$PU" rev-parse HEAD)"
expect "(i) an unreadable ticket leaves the pushed branch untouched" "$REMOTE_U" "$(git -C "$PU" ls-remote origin refs/heads/feat/ENG-42-sign-in)"
rm -f "$PU/scripts/tickets/unavailable"
"$PU/scripts/tickets/closeout-run" "$TMP/req-unreadable.json" > "$TMP/readable-run.json"
expect "(i) the same closeout posts once the ticket is readable" "ok" "$(jsonfield "$TMP/readable-run.json" status)"
expect "(i) the readable retry writes one comment" 1 "$(wc -l < "$LU" | tr -d ' ')"

# a configured override that cannot be used stops that operation, no fallback.
mkdir -p "$TMP/broken/.sassywares"
cat > "$TMP/broken/.sassywares/config.yaml" <<'YAML'
tickets:
  tracker: acme
  operations:
    comment: script:scripts/tickets/missing
YAML
bash "$DETECT" --root "$TMP/broken" --ticket-op comment >"$TMP/broken.out" 2>"$TMP/broken.err"; rc=$?
expect "(b) a missing comment override stops the operation" 3 "$rc"
expect "(b) a broken override prints nothing to fall back on" "" "$(cat "$TMP/broken.out")"
contains "(b) the broken override names its key" 'tickets.operations.comment' "$(cat "$TMP/broken.err")"
contains "(b) the broken override states no fallback" 'never falls back to generic tools' "$(cat "$TMP/broken.err")"

# --- (f) the prose contract ----------------------------------------------
SHIP_TXT="$(cat "$REPO/skills/sassy-ship/SKILL.md")"
CLOSE_TXT="$(cat "$REPO/skills/sassy-ship/references/ticket-closeout.md")"
TICKETS_TXT="$(cat "$REPO/skills/sassy-setup/references/tickets.md")"
TICKET_TXT="$(cat "$REPO/skills/sassy-ticket/SKILL.md")"
README_TXT="$(cat "$REPO/README.md")"
CONCEPTS_TXT="$(cat "$REPO/docs/concepts.md")"

contains "(f) common relay prohibits nested questions" "must not ask a nested question or wait at a gate" "$SHIP_TXT"
contains "(f) common relay preserves completed results" "never repeat completed commits, pushes or hooks" "$SHIP_TXT"
contains "(f) uncertainty returns exact options and evidence" "ticket and delivery identity, prepared body, dedupe key and marker, and prior results" "$CLOSE_TXT"
contains "(f) uncertainty safely continues" "continue independent safe hooks and babysit" "$CLOSE_TXT"
contains "(f) ship dispatches the closeout reference" 'references/ticket-closeout.md' "$SHIP_TXT"
contains "(f) prior comment checked before upload" 'Before any upload on a resume, check prior delivery results' "$CLOSE_TXT"
contains "(f) existing comment prevents upload" 'do not upload artifacts for an already posted update' "$CLOSE_TXT"
contains "(f) uncertain comment resolved before upload" 'resolve it under step 5 before any upload' "$CLOSE_TXT"
contains "(f) artifacts precede body" 'Only after decisions and approved uploads' "$CLOSE_TXT"
contains "(f) absent decision preserves continuation" 'continue configured hooks and babysit' "$CLOSE_TXT"
contains "(f) absent decision is not later executed" 'Never silently execute the deferred write later' "$CLOSE_TXT"
contains "(f) only parent obtains decisions" 'Only the parent obtains decisions' "$SHIP_TXT"
contains "(f) ship owns the one update" 'Ship owns the one update' "$CLOSE_TXT"
contains "(f) parent obtains explicit decisions even in auto" 'explicit user approval or refusal, even in `mode:auto`' "$SHIP_TXT"
contains "(f) relay carries exact proposal decision and results" 'exact proposal, decision, and prior results' "$SHIP_TXT"
contains "(f) changed scope requires fresh approval" 'return the changed proposal for fresh approval' "$CLOSE_TXT"
contains "(f) uncertain optional writes are not blindly retried" 'do not blindly retry' "$CLOSE_TXT"
contains "(f) relay requires no persistent session" 'without assuming a' "$CLOSE_TXT"
contains "(f) ship's closeout runs before babysit" 'This step runs before the push hooks and babysit' "$SHIP_TXT"
contains "(f) the update links every delivery" 'The update links every delivery' "$CLOSE_TXT"
contains "(f) no merge update is posted" 'a later merge session does not post at all' "$CLOSE_TXT"
contains "(f) no status transition is written" 'No status transition is ever written' "$CLOSE_TXT"
contains "(f) upload takes its own approval" 'its own approval every time' "$CLOSE_TXT"
contains "(f) a declined upload still posts text" 'post the text update' "$CLOSE_TXT"
contains "(f) dedupe happens before the write" 'Dedupe before the write, always' "$CLOSE_TXT"
contains "(f) an existing match is reported" 'as the existing update and' "$CLOSE_TXT"
contains "(f) an uncertain result is not retried blind" 'never retry on a guess' "$CLOSE_TXT"
contains "(f) a known error is distinct from uncertainty" 'A known `error` and an uncertain result are different' "$CLOSE_TXT"
contains "(f) the contract also separates uncertainty from error" 'is **uncertain**, not a known `error`' "$TICKETS_TXT"
contains "(f) a workspace writes one update" 'one update covering every repo that delivered' "$CLOSE_TXT"
contains "(f) a missing workspace link is an incomplete closeout" 'Not every repo delivered, or a delivery has no URL' "$CLOSE_TXT"
contains "(f) a direct push needs a web URL, not a hash" 'bare commit hash is not a link' "$CLOSE_TXT"
contains "(f) an incomplete closeout keeps the prepared body" 'prepared comment for retry' "$CLOSE_TXT"
contains "(f) follow-ups need their own draft" 'normal draft gate' "$CLOSE_TXT"
contains "(f) the contract defines the dedupe block" '`dedupe` block' "$TICKETS_TXT"
contains "(f) the contract defines deduplicated results" '"deduplicated": true' "$TICKETS_TXT"
contains "(f) the contract defines the marker" 'sassy-closeout:' "$TICKETS_TXT"
contains "(f) the contract names the builder" 'scripts/closeout-comment' "$TICKETS_TXT"
contains "(f) entry sends follow-up creation to ship's closeout" "sassy-ship\` skill's \`references/ticket-closeout.md" "$TICKET_TXT"
contains "(f) README says ship posts the update" 'close-out update' "$README_TXT"
contains "(f) the concepts glossary names the closeout" 'close-out' "$CONCEPTS_TXT"
contains "(f) ship is unchanged for a ticket-less run" 'With no identity, step 6 does not run' "$SHIP_TXT"

if (( fails )); then printf '\n%d failure(s)\n' "$fails"; exit 1; fi
printf '\nall ticket-closeout cases passed\n'
