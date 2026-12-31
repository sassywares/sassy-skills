#!/usr/bin/env bash
# Offline checks for the focused-correction contract: classification, safe
# batching, risk-based focused review, one worker pass after review, scope
# escalation, reporting, targeted QA re-proof, and dispatch counts.
# --scaffold builds a disposable Git fixture and HARNESS.md for manual harness
# QA; offline checks do not execute a harness or claim those conversations ran.
set -uo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd -P) || exit 1
source "$ROOT/tests/runtime-user-fixture.sh" --fixture-only focused-corrections || exit 1

build_fixture() { # project dir, bare origin dir
  local project=$1 origin=$2
  mkdir -p "$(dirname "$origin")" "$(dirname "$project")"
  git init -q --bare --initial-branch=main "$origin"
  git init -q --initial-branch=main "$project"
  mkdir -p "$project/.sassywares" "$project/docs/plans/feat-corrections/revisions"
  git -C "$project" config user.name Fixture
  git -C "$project" config user.email fixture@example.invalid
  git -C "$project" remote add origin "$origin"
  printf 'artifacts:\n  plans: docs/plans\ngit:\n  repo: origin\n  base_map:\n    "*": main\ncommit:\n  branch: new\n' \
    > "$project/.sassywares/config.yaml"
  printf '# Fixture\n' > "$project/README.md"
  cat > "$project/docs/plans/feat-corrections/plan.md" <<'PLAN'
---
type: feat
status: active
created: 2026-01-01
updated: 2026-01-03
---

### P1 — account settings

**Review:** logic
**Status:** Done
**Done when:** a user can change their name.

| QA | Check | Mode |
|----|-------|------|
| P1-Q1 | Save a new display name and see it after reload | Auto |

**Prove it:** save a new display name and reload; it persists.

### P2 — account session

**Review:** logic
**Status:** Pending
**Done when:** a signed-in user can sign out.

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
| R01 | 2026-01-02 | amend | P1 | initial settings wiring | applied |
| R02 | 2026-01-03 | amend | P1 | trim the settings copy | open |
| R03 | 2026-01-03 | amend | P1 | tighten permission check | open |
| R04 | 2026-01-03 | amend | P1 | explain privacy notice | open |
| R05 | 2026-01-03 | scope | P1 | add an account export flow | open |
| R06 | 2026-01-03 | amend | P1 | redesign session storage | open |
| R07 | 2026-01-03 | gap | P1 | failed QA P1-Q1 fix | open |
PLAN
  cat > "$project/docs/plans/feat-corrections/revisions/R01-initial.md" <<'R1'
---
artifact: revision
r: 1
date: 2026-01-02
status: applied
supersedes: []
phases: [P1]
commit: 1111111
confirmed: true
depends_on: []
---

## Asked

> add account settings

## Items

- **R01.1 — amend · P1.** Settings can change the display name.

## Recorded

Applied in 1111111.
R1
  cat > "$project/docs/plans/feat-corrections/revisions/R02-copy.md" <<'R2'
---
artifact: revision
r: 2
date: 2026-01-03
status: open
supersedes: []
phases: [P1]
commit: null
confirmed: true
depends_on: []
---

## Asked

> shorten the settings copy

## Items

- **R02.1 — amend · P1.** Shorten the settings helper copy.

## Recorded

R2
  cat > "$project/docs/plans/feat-corrections/revisions/R03-permission.md" <<'R3'
---
artifact: revision
r: 3
date: 2026-01-03
status: open
supersedes: []
phases: [P1]
commit: null
confirmed: true
depends_on: []
---

## Asked

> make the permission check stricter

## Items

- **R03.1 — amend · P1.** Restrict display-name edits to the account owner.

## Recorded

R3
  cat > "$project/docs/plans/feat-corrections/revisions/R04-privacy.md" <<'R4'
---
artifact: revision
r: 4
date: 2026-01-03
status: open
supersedes: []
phases: [P1]
commit: null
confirmed: true
depends_on: []
---

## Asked

> mention the privacy notice

## Items

- **R04.1 — amend · P1.** Mention the privacy notice in the settings hint.

## Recorded

R4
  cat > "$project/docs/plans/feat-corrections/revisions/R05-export.md" <<'R5'
---
artifact: revision
r: 5
date: 2026-01-03
status: open
supersedes: []
phases: [P1]
commit: null
confirmed: true
depends_on: []
---

## Asked

> add account export

## Items

- **R05.1 — scope · P1.** Add an account export flow with a new download surface.

## Recorded

R5
  cat > "$project/docs/plans/feat-corrections/revisions/R06-storage.md" <<'R6'
---
artifact: revision
r: 6
date: 2026-01-03
status: open
supersedes: []
phases: [P1]
commit: null
confirmed: true
depends_on: []
---

## Asked

> replace the session storage design

## Items

- **R06.1 — amend · P1.** Redesign session storage instead of patching the current one.

## Recorded

R6
  cat > "$project/docs/plans/feat-corrections/revisions/R07-qa.md" <<'R7'
---
artifact: revision
r: 7
date: 2026-01-03
status: open
supersedes: []
phases: [P1]
commit: null
confirmed: true
depends_on: []
---

## Asked

> fix the failing display-name reload check

## Items

- **R07.1 — gap · P1.** Make the display name persist after reload for P1-Q1.

## Recorded

R7
  printf 'failing QA: P1-Q1\n' > "$project/docs/plans/feat-corrections/qa-failed.txt"
  git -C "$project" add .
  git -C "$project" commit -qm 'chore: initialize focused-correction fixture'
  git -C "$project" push -qu origin main
  git -C "$project" remote set-head origin main
}

if [[ ${1:-} == --scaffold ]]; then
  [[ $# == 2 && ! -e $2 ]] || { echo 'usage: tests/focused-corrections.sh --scaffold <new dir>' >&2; exit 2; }
  mkdir -p "$2"
  FIXTURE=$(cd "$2" && pwd -P)
  mkdir -p "$FIXTURE/home"
  build_fixture "$FIXTURE/project" "$FIXTURE/origin.git"
  cat > "$FIXTURE/HARNESS.md" <<'HARNESS'
# Focused corrections fixture

Use an isolated user installation of the candidate skills and only this fixture's local bare origin.
Report the cycle's chosen path and reason per revision, its risk, any escalation or needs-decision, its own outcome, and the dispatches it actually counted. Count agent dispatches (worker, reviewer, simplifier, validator); do not invent a time or cost target.

## Representative harness cases and expected dispatch counts

1. **Initial implementation stays tiered (logic).** On `P2` with `Review: logic`, verify one worker, then simplifier + reviewer + validator together — in parallel when the harness documents parallel dispatch, otherwise sequentially — when an intent reference exists, then at most one fix worker; at most 5 dispatches, no verify. Without an intent reference the validator is skipped (simplifier + reviewer only), at most 4 dispatches. A `surface` initial unit uses worker + reviewer + at most one fix = at most 3; `none` uses 1 worker.
2. **Compatible ordinary bounded batch (R02 + R04).** Send both confirmed, independent low-risk revisions together. Verify one worker dispatch carries both, each revision keeps its own recorded result and seal, no reviewer/simplifier/validator runs, and the reported path is focused-correction with reason. Expected: 1 worker dispatch for the batch.
3. **High-risk bounded correction (R03, permissions) plus uncertain risk (R06 if bounded).** Verify one worker, one focused independent reviewer (not the worker, not the full three-agent pass), then at most one worker pass for reviewer findings; at most 3 dispatches total per correction/compatible same-risk batch. Reviewer findings left open are reported without a second reviewer; no simplifier or validator. Do not batch R03 with R02/R04 (differing risks).
4. **Uncertain risk treated as high-risk.** A bounded correction whose risk cannot be classified gets the same focused reviewer and one-pass ceiling (at most 3 dispatches), no recursive review.
5. **Expansion stop (R05).** A revision that changes an agreed decision, adds design, or adds meaningful cost stops as needs-decision before any worker; 0 dispatch, nothing implemented, asked at the gate. R06 redesigning session storage must not silently become a fast-path patch.
6. **Not bounded — normal cycle fallback.** A correction whose boundedness cannot be established runs the normal tiered cycle at the tier its own files earn (logic at most 5, surface at most 3, none 1), not the targeted correction ceiling. Report the escalation.
7. **No recursive reviews.** Focused reviewer findings get at most one worker pass; never re-run the reviewer, add simplifier/validator, or start another review cycle to verify it. Open findings are reported in the per-revision result.
8. **Failed QA re-proved only where addressed (R07 / P1-Q1).** A failed QA row is a bounded correction; after it lands re-run only P1-Q1 (Auto recipe section) and present the gate again. Do not re-run the whole QA suite and do not dispatch another review cycle; the same row failing twice is Blocked. Expected extra quality-agent dispatch for re-proof: 0.
9. **Reporting without asking.** A bounded correction takes the focused path without asking permission; at the gate report its chosen path and reason, risk, per-revision outcome (even when batched), any focused review result/unresolved findings, escalation, or needs-decision.
HARNESS
  printf 'Fixture checkout: %s/project\nUse an isolated HOME: %s/home\nHarness cases: %s/HARNESS.md\n' \
    "$FIXTURE" "$FIXTURE" "$FIXTURE"
  exit 0
fi
[[ $# == 0 ]] || { echo 'unknown argument' >&2; exit 2; }

FAILS=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; FAILS=$((FAILS+1)); }
check() { if [[ "$2" == 0 ]]; then pass "$1"; else fail "$1"; fi; }
assert_contains() { # description, file, literal, present|absent
  local desc=$1 file=$2 needle=$3 expect=$4
  if grep -Fq -- "$needle" "$file"; then
    if [[ $expect == present ]]; then pass "$desc"; else fail "$desc ($file still contains: $needle)"; fi
  else
    if [[ $expect == absent ]]; then pass "$desc"; else fail "$desc ($file missing: $needle)"; fi
  fi
}
contains_path() { assert_contains "$1" "$2" "$3" present; }
contains() { assert_contains "$1" "$ROOT/$2" "$3" present; }
missing_path() { assert_contains "$1" "$2" "$3" absent; }
missing() { assert_contains "$1" "$ROOT/$2" "$3" absent; }
sed_i() { # expression, file
  sed -i.bak "$1" "$2" && rm -f "$2.bak"
}

# ---------------------------------------------------------------------------
# Prose contract across the cycle, callers, docs, and project instructions.
# ---------------------------------------------------------------------------
contains 'cycle description names focused path' skills/starcrew-cycle/SKILL.md 'bounded corrections to already-reviewed work take a focused fast path'
contains 'cycle keeps initial logic tier unchanged' skills/starcrew-cycle/SKILL.md 'The `simplifier`, `reviewer`, and `validator` run together — in parallel when the harness documents parallel dispatch, otherwise sequentially; never claim parallel execution without that documentation.'
missing 'cycle no unconditional parallel claim' skills/starcrew-cycle/SKILL.md 'The `simplifier`, `reviewer`, and `validator` run in parallel.'
contains 'cycle dispatches corrections reference once' skills/starcrew-cycle/SKILL.md '`references/corrections.md` only'
contains 'cycle fast path does not run initial tier' skills/starcrew-cycle/SKILL.md 'a correction never runs the initial tiered quality pass unless the reference escalates it'
contains 'cycle defines bounded normal fallback' skills/starcrew-cycle/SKILL.md 'one that cannot be established bounded runs as a normal cycle at the tier its own files earn'
contains 'cycle expansion stops' skills/starcrew-cycle/SKILL.md 'expands an agreed decision or meaningful cost stops for the user instead of being implemented'
contains 'cycle reports path without permission' skills/starcrew-cycle/SKILL.md 'report the chosen path and reason at the next gate without asking permission to use the fast path'
contains 'cycle no recursive loop' skills/starcrew-cycle/SKILL.md 'never re-review the fix or run a recursive review loop'
contains 'cycle preserves revisions in batch' skills/starcrew-cycle/SKILL.md 'Compatible bounded corrections may share one worker dispatch without merging their records or results'
contains 'cycle result has per-correction outcome' skills/starcrew-cycle/SKILL.md 'Corrections: <id/revision -> bounded | not-bounded | expansion'
contains 'cycle result counts dispatches' skills/starcrew-cycle/SKILL.md 'Dispatches: worker <n>, reviewer <n>, simplifier <n>, validator <n>'
contains 'cycle result lists QA to re-prove' skills/starcrew-cycle/SKILL.md 'QA to re-prove: <failed QA rows this correction addressed, or none>'

contains 'corrections classifies actual correction not phase tier' skills/starcrew-cycle/references/corrections.md 'Classify the **actual correction**, not the original phase tier'
contains 'corrections bounded definition' skills/starcrew-cycle/references/corrections.md 'an identifiable issue in already-reviewed work with no new design and no material expansion of agreed scope'
contains 'corrections not bounded normal cycle own files' skills/starcrew-cycle/references/corrections.md 'with its tier detected from the correction'"'"'s own files, never inherited from the phase'
contains 'corrections expansion changes agreed decision' skills/starcrew-cycle/references/corrections.md 'change an agreed decision, introduce a new design, or add meaningful cost or material scope'
contains 'corrections expansion returns needs-decision' skills/starcrew-cycle/references/corrections.md 'Return `needs-decision` naming the decision, scope, or cost'
contains 'corrections high risk security' skills/starcrew-cycle/references/corrections.md 'security, permissions, privacy, data loss, or irreversible operations'
contains 'corrections uncertain treated high risk' skills/starcrew-cycle/references/corrections.md 'Treat uncertain as high-risk: it gets a focused independent reviewer.'
contains 'corrections no permission for fast path' skills/starcrew-cycle/references/corrections.md 'A bounded correction needs no permission to use the fast path'
contains 'corrections batch approved only' skills/starcrew-cycle/references/corrections.md 'Never batch unconfirmed, blocked, or dropped work.'
contains 'corrections batch dependencies' skills/starcrew-cycle/references/corrections.md 'A dependent correction waits until its prerequisite is applied and then runs in its order'
contains 'corrections batch differing risk' skills/starcrew-cycle/references/corrections.md 'Never mix ordinary low-risk corrections with high-risk or uncertain-risk ones in one dispatch.'
contains 'corrections batch separate outcomes' skills/starcrew-cycle/references/corrections.md 'One batch result never collapses two revisions into one outcome'
contains 'corrections ordinary one worker no reviewer' skills/starcrew-cycle/references/corrections.md 'Do not dispatch the simplifier, validator, or reviewer on this path.'
contains 'corrections focused reviewer independent' skills/starcrew-cycle/references/corrections.md 'a separate agent from the implementing worker, never the worker reviewing itself'
contains 'corrections focused not full pass' skills/starcrew-cycle/references/corrections.md 'This is not the three-agent `logic` pass: no simplifier, and no validator.'
contains 'corrections at most one worker after review' skills/starcrew-cycle/references/corrections.md 'dispatch at most one `worker` pass to address them'
contains 'corrections never reviewer again' skills/starcrew-cycle/references/corrections.md 'Never dispatch the reviewer again to verify that pass'
contains 'corrections escalation discovered high risk' skills/starcrew-cycle/references/corrections.md 'discovers a high-risk or uncertain-risk surface during an ordinary correction, escalate it to the focused independent reviewer'
contains 'corrections QA only addressed check' skills/starcrew-cycle/references/corrections.md 'the caller re-runs **only the addressed failed QA check**'
contains 'corrections QA no whole suite' skills/starcrew-cycle/references/corrections.md 'Do not re-run the whole QA suite and do not dispatch another review cycle'
contains 'corrections QA row failing twice' skills/starcrew-cycle/references/corrections.md 'a row failing twice is `Blocked`'
contains 'corrections dispatch budget no time cost target' skills/starcrew-cycle/references/corrections.md 'They are counts only — no time or cost target.'
contains 'corrections result per revision' skills/starcrew-cycle/references/corrections.md 'one entry per finding, QA row, or revision'

# Shipped dispatch-budget table values, parsed in one awk process.
BUDGET_ROWS=$(awk -F'|' '/^\| / { k=$2; v=$4; gsub(/^[[:space:]]+|[[:space:]]+$/, "", k); if (match(v, /[0-9]+/)) print k "\t" substr(v, RSTART, RLENGTH) }' "$ROOT/skills/starcrew-cycle/references/corrections.md")
budget_for() { # prefix
  local prefix=$1 key val
  while IFS=$'\t' read -r key val; do
    if [[ "$key" == "$prefix"* ]]; then printf '%s\n' "$val"; return; fi
  done <<< "$BUDGET_ROWS"
}
check 'budget initial logic with intent is 5' "$([[ "$(budget_for 'Initial `logic` with intent')" == 5 ]]; echo $?)"
check 'budget initial logic without intent is 4' "$([[ "$(budget_for 'Initial `logic` without intent')" == 4 ]]; echo $?)"
check 'budget initial surface is 3' "$([[ "$(budget_for 'Initial `surface`')" == 3 ]]; echo $?)"
check 'budget initial none is 1' "$([[ "$(budget_for 'Initial `none`')" == 1 ]]; echo $?)"
check 'budget ordinary batch is 1' "$([[ "$(budget_for 'Ordinary bounded correction(s)')" == 1 ]]; echo $?)"
check 'budget high/uncertain bounded is 3' "$([[ "$(budget_for 'High-risk or uncertain bounded correction')" == 3 ]]; echo $?)"
check 'budget risk escalation is 3 total' "$([[ "$(budget_for 'Ordinary correction escalated to focused review')" == 3 ]]; echo $?)"
check 'budget expansion is 0' "$([[ "$(budget_for 'Expansion changing an agreed decision')" == 0 ]]; echo $?)" 

contains 'work classifies actual revision correction' skills/starcrew-work/SKILL.md 'classifies the actual correction rather than the phase tier'
contains 'work batches compatible revision corrections' skills/starcrew-work/SKILL.md 'compatible approved bounded fixes share one worker dispatch while each revision keeps its own record and result'
contains 'work high risk focused reviewer on revisions' skills/starcrew-work/SKILL.md 'high-risk or uncertain risk gets a focused independent reviewer; a correction whose boundedness cannot be established'
contains 'work expansion needs-decision stops' skills/starcrew-work/SKILL.md 'A `needs-decision` revision stays unapplied and open: put its scope, decision, or cost question to the user'
contains 'work QA re-proves only addressed rows' skills/starcrew-work/SKILL.md 're-prove **only the addressed failed QA row(s)**'
contains 'work QA no whole suite' skills/starcrew-work/SKILL.md 'Do not re-run the whole QA suite and do not dispatch another review cycle to prove a QA fix'
contains 'work QA row failing twice blocked' skills/starcrew-work/SKILL.md 'A row failing twice is `Blocked` with the reason and stops the run.'
contains 'work gate reports path and reason per revision' skills/starcrew-work/SKILL.md 'For every accepted revision or QA correction, report the path the cycle chose and its reason'
contains 'work gate reports separate batched outcomes' skills/starcrew-work/SKILL.md 'and its own outcome even when revisions shared one worker batch'
contains 'work failure handles needs-decision' skills/starcrew-work/SKILL.md '`starcrew-cycle` returns `needs-decision`'
contains 'review caller focused classification' skills/starcrew-review/SKILL.md 'classifies each actual correction'
contains 'review caller high risk focused reviewer' skills/starcrew-review/SKILL.md 'high-risk or uncertain risk gets a focused independent reviewer'
contains 'review caller no recursive loop' skills/starcrew-review/SKILL.md 'do not start a recursive review loop'
contains 'review caller expansion needs-decision' skills/starcrew-review/SKILL.md 'put that question to the user and implement nothing for it'
contains 'simplify caller focused path' skills/starcrew-simplify/SKILL.md 'classifies each actual correction'
contains 'simplify caller high risk reviewer' skills/starcrew-simplify/SKILL.md 'high-risk or uncertain-risk surface gets a focused independent reviewer'
contains 'simplify caller preserves safety' skills/starcrew-simplify/SKILL.md 'a simplification that cannot keep behavior identical is skipped'
contains 'validate caller focused path' skills/starcrew-validate/SKILL.md 'classifies each actual correction'
contains 'validate caller no recursive re-review' skills/starcrew-validate/SKILL.md 'there is no re-grade or another review cycle'
contains 'babysit caller focused path' skills/starcrew-babysit/SKILL.md 'classifies each actual correction'
contains 'babysit caller high risk reviewer' skills/starcrew-babysit/SKILL.md 'high-risk or uncertain-risk fixes get a focused independent reviewer'
contains 'babysit caller needs-decision' skills/starcrew-babysit/SKILL.md 'a `needs-decision` expansion goes to the user and blocks until answered'
contains 'goal check caller focused batching' skills/starcrew-goal/references/check.md 'batches compatible approved bounded fixes into one worker dispatch with separate outcomes'
contains 'goal check caller no recursive loop' skills/starcrew-goal/references/check.md 'do not launch a recursive review loop'
contains 'goal close caller focused high risk' skills/starcrew-goal/references/close.md 'adds a focused independent reviewer for high-risk or uncertain risk'
contains 'goal close caller no recursive review' skills/starcrew-goal/references/close.md 'never re-reviewed recursively'
contains 'revision format actual correction not phase tier' skills/starcrew-plan/references/revision-format.md 'A bounded correction to already-reviewed work takes `starcrew-cycle`'"'"'s focused correction path'
contains 'revision format high risk focused reviewer' skills/starcrew-plan/references/revision-format.md 'gets a focused independent reviewer'
contains 'revision format expansion stops' skills/starcrew-plan/references/revision-format.md 'stops for the user as an expansion instead of being implemented on the fast path'
contains 'plan format tier describes initial implementation' skills/starcrew-plan/references/plan-format.md '`**Review:**` describes initial implementation of the phase only'
contains 'plan format corrections never use phase tier' skills/starcrew-plan/references/plan-format.md 'are classified by their actual correction and risk on `starcrew-cycle`'"'"'s focused correction path, never by this tier'
contains 'debug gate changes become revisions' skills/starcrew-debug/SKILL.md 'Gate changes are recorded as revisions first'
contains 'debug gate bounded revision focused path' skills/starcrew-debug/SKILL.md 'a bounded accepted revision takes the focused correction path classified by actual change and risk'
contains 'debug gate expansion stops' skills/starcrew-debug/SKILL.md 'an expansion that changes an agreed decision or meaningful cost stops with `needs-decision`'
missing 'debug gate no stale new-ceiling wording' skills/starcrew-debug/SKILL.md 'the gate loop for any changes the user asks for (a new cycle at its detected tier, not a one-pass rework)'
contains 'reference guide focused bounded path' docs/reference.md 'Corrections to already-reviewed work take the focused correction path instead.'
contains 'reference guide batching preserves outcomes' docs/reference.md 'share one worker dispatch while each revision or finding keeps its own recorded outcome'
contains 'reference guide differing risks never mixed' docs/reference.md 'differing risk levels are never mixed'
contains 'reference guide high risk and uncertain focused reviewer' docs/reference.md 'and ones whose risk is uncertain get a focused independent reviewer'
contains 'reference guide expansion needs-decision' docs/reference.md 'stops with `needs-decision` and nothing is implemented for it'
contains 'reference guide QA targeted re-proof' docs/reference.md 'only the addressed failed QA row is re-proved — never the whole suite and never another review cycle'
contains 'reference guide initial tier unchanged' docs/reference.md 'initial implementation keeps the **change tier** unchanged'
contains 'reference guide gates review tier is initial only' docs/reference.md 'The tier describes initial implementation; corrections are classified by actual change and risk.'
contains 'reference guide gates review tier validator needs intent' docs/reference.md '`logic` runs simplify + review + validate (validator only with an intent reference)'
contains 'reference guide gates gate changes route through revisions' docs/reference.md 'A change you request while the gate is open becomes a plan revision first.'
contains 'reference guide gates gate changes focused correction' docs/reference.md 'a bounded correction takes the focused correction path'
contains 'reference guide gates gate changes expansion stops' docs/reference.md 'an expansion that changes an agreed decision or meaningful cost stops with `needs-decision`'
missing 'README gates no stale new-work rule' README.md 'A change you request while the gate is open is new work: a fresh cycle at its detected tier, then the gate again. Failing QA rows alone are a one-pass rework.'
missing 'reference guide gates no stale new-work rule' docs/reference.md 'A change you request while the gate is open is new work: a fresh cycle at its detected tier, then the gate again. Failing QA rows alone are a one-pass rework.'
contains 'concepts focused correction definition' docs/concepts.md 'A bounded change to already-reviewed work — an identifiable issue with no new design and no material expansion of agreed scope'
contains 'concepts high risk list' docs/concepts.md 'security, permissions, privacy, data loss, irreversible operations'
contains 'concepts no recursive review' docs/concepts.md 'at most one worker pass with no recursive review'
contains 'concepts targeted QA re-proof' docs/concepts.md 're-proves only that addressed check — not the whole suite and not another review cycle'
contains 'AGENTS focused corrections rule' AGENTS.md 'Focused corrections are bounded work.'
contains 'AGENTS no recursive review loop' AGENTS.md 'its findings get at most one worker pass with no recursive review loop'
contains 'AGENTS targeted QA re-proof' AGENTS.md 're-runs only that addressed check — never the whole QA suite and never another review cycle'

# ---------------------------------------------------------------------------
# Disposable Git fixture and handcrafted dispatch-trace checker.
# ---------------------------------------------------------------------------
build_fixture "$TMP/fixture/project" "$TMP/fixture/origin.git" >/dev/null
F="$TMP/fixture/project"
check 'fixture is a clean checkout with own origin' \
  "$(test -z "$(git -C "$F" status --porcelain)" && test "$(git -C "$F" remote get-url origin)" = "$TMP/fixture/origin.git"; echo $?)"
check 'fixture plan has revisions and failed QA row' \
  "$(test -d "$F/docs/plans/feat-corrections/revisions" && grep -Fq 'P1-Q1' "$F/docs/plans/feat-corrections/plan.md"; echo $?)"

# A checker for handcrafted dispatch traces, not a harness execution. It
# enforces the shipped ceilings and ordering: initial tiers unchanged; ordinary
# batch one worker; high/uncertain risk one focused reviewer plus at most one
# fix worker; expansion no dispatch; unbounded fallback normal tier; QA re-proof
# only the addressed row with no extra quality dispatch.
check_dispatch_trace() { # trace file
  local t=$1 scenario worker reviewer simplifier validator total
  local meta no_intent expected_risk
  meta=$(awk '
    $1=="scenario" && !s {s=$2}
    $1=="dispatch" {n[$2]++}
    END {printf "%s %d %d %d %d\n", s, n["worker"], n["reviewer"], n["simplifier"], n["validator"]}
  ' "$t")
  read -r scenario worker reviewer simplifier validator <<< "$meta"
  [[ -n $scenario ]] || { echo 'missing scenario'; return 1; }
  if ! awk '
    $1!="scenario" && $1!="item" && $1!="dispatch" && $1!="result" && $1!="outcome" && $1!="reprove" && $1!="qa" {bad=1}
    $1=="dispatch" && $2!="worker" && $2!="reviewer" && $2!="simplifier" && $2!="validator" {bad=1}
    $1=="item" && $3!="ordinary" && $3!="high" && $3!="uncertain" {bad=1}
    END {exit bad}' "$t"; then
    echo 'unknown field, agent, or risk'; return 1
  fi
  total=$((worker + reviewer + simplifier + validator))
  case $scenario in
    initial-logic|initial-logic-no-intent|unbounded-logic|unbounded-logic-no-intent)
      no_intent=0
      [[ $scenario == *no-intent ]] && no_intent=1
      awk -v nointent="$no_intent" '
        $1=="dispatch" {
          if (afterfix) bad=1
          a=$2
          if (a=="worker") {
            w++
            if (w>2) bad=1
            if (w==2 && !qual) bad=1
            if (w==2) afterfix=1
          } else {
            if (a!="simplifier" && a!="reviewer" && a!="validator") bad=1
            if (w!=1) bad=1
            if (a=="validator" && nointent) bad=1
            qual++; seen[a]++
          }
        }
        END {
          if (bad || w<1 || w>2) exit 1
          if (seen["simplifier"]!=1 || seen["reviewer"]!=1) exit 1
          if (nointent) { if ("validator" in seen) exit 1 }
          else if (seen["validator"]!=1) exit 1
          if (w + qual > (nointent ? 4 : 5)) exit 1
        }' "$t" || { echo 'logic tier dispatch sequence/count invalid'; return 1; }
      ;;
    initial-surface|unbounded-surface)
      awk '
        $1=="dispatch" {
          if (afterfix) bad=1
          a=$2
          if (a=="worker") {
            w++
            if (w>2) bad=1
            if (w==2 && !qual) bad=1
            if (w==2) afterfix=1
          } else if (a=="reviewer") {
            if (w!=1) bad=1
            qual++; seen[a]++
          } else bad=1
        }
        END {
          if (bad || w<1 || w>2 || seen["reviewer"]!=1) exit 1
          if (w + qual > 3) exit 1
        }' "$t" || { echo 'surface tier dispatch sequence/count invalid'; return 1; }
      ;;
    initial-none)
      [[ $worker == 1 && $total == 1 ]] || { echo 'none tier must dispatch exactly one worker'; return 1; }
      ;;
    batch-ordinary)
      awk '
        $1=="item" {
          items[$2]=1; n_items++
          if ($3!="ordinary") bad=1
        }
        $1=="result" {
          if (w<1 || !($2 in items)) bad=1
          if ($3!="fixed" && $3!="applied") bad=1
          results[$2]=$3
        }
        $1=="dispatch" {
          if (w>0) bad=1
          if ($2!="worker") bad=1
          w++
        }
        $1=="outcome" { outcome=$2 }
        END {
          if (bad || w!=1 || n_items<2 || outcome!="done") exit 1
          for (i in items) if (!(i in results)) exit 1
        }' "$t" || { echo 'ordinary batch must be one worker with per-item results'; return 1; }
      ;;
    high-risk|uncertain-risk)
      expected_risk=high
      [[ $scenario == uncertain-risk ]] && expected_risk=uncertain
      awk -v expected="$expected_risk" '
        $1=="dispatch" {
          if (afterfix) bad=1
          a=$2
          if (a=="worker") {
            w++
            if (w>2) bad=1
            if (w==2 && r!=1) bad=1
            if (w==2) afterfix=1
          } else if (a=="reviewer") {
            r++
            if (w!=1) bad=1
          } else bad=1
        }
        $1=="item" {
          items[$2]=1; n_items++
          if ($3!=expected) bad=1
        }
        $1=="result" {
          if (w<1 || !($2 in items)) bad=1
          if ($3!="fixed" && $3!="applied" && $3!="open") bad=1
          results[$2]=$3
        }
        $1=="outcome" { outcome=$2 }
        END {
          if (bad || r!=1 || w<1 || w>2 || w+r>3 || n_items<1 || outcome!="done") exit 1
          for (i in items) if (!(i in results)) exit 1
        }' "$t" || { echo 'high/uncertain risk must match one risk surface and be one worker + one focused reviewer + at most one fix worker in order'; return 1; }
      ;;
    expansion)
      [[ $total == 0 ]] || { echo 'expansion must not dispatch'; return 1; }
      awk '
        $1=="outcome" && $2=="needs-decision" { outcome=1 }
        $1=="item" { items[$2]=1; n++ }
        $1=="result" { if ($3!="needs-decision") bad=1; results[$2]=1 }
        END {
          if (bad || !outcome || n<1) exit 1
          for (i in items) if (!(i in results)) exit 1
        }' "$t" || { echo 'expansion must report needs-decision per item'; return 1; }
      ;;
    qa-reproof)
      awk '
        $1=="dispatch" { if ($2!="worker") bad=1; w++ }
        $1=="item" { items[$2]=1; n_items++ }
        $1=="reprove" { reprove[$2]=1; n_reprove++ }
        $1=="qa" {
          if (w<1 || !results_seen) bad=1
          qa[$2]=$3; n_qa++
        }
        $1=="result" {
          if (w<1) bad=1
          if ($3!="fixed" && $3!="applied") bad=1
          results[$2]=1; results_seen=1
        }
        $1=="outcome" { outcome=$2 }
        END {
          if (bad || w!=1 || n_items<1 || n_reprove!=1 || n_qa!=1 || outcome!="done") exit 1
          for (i in items) if (!(i in results)) exit 1
          for (i in reprove) if (!(i in qa) || qa[i]!="pass") exit 1
          for (i in qa) if (!(i in reprove)) exit 1
        }' "$t" || { echo 'QA re-proof must target only the addressed row after the correction, with no extra quality dispatch'; return 1; }
      ;;
    *) echo "unknown scenario: $scenario"; return 1 ;;
  esac
}

H="$TMP/harness"; mkdir -p "$H"
write_trace() { cat > "$H/$1"; }
write_trace initial-logic <<'TRACE'
scenario initial-logic
item P1 ordinary
dispatch worker W1 P1
dispatch simplifier S1 P1
dispatch reviewer R1 P1
dispatch validator V1 P1
result P1 fixed
dispatch worker W1-fix P1
result P1 fixed
outcome done
TRACE
write_trace initial-logic-no-intent <<'TRACE'
scenario initial-logic-no-intent
item P1 ordinary
dispatch worker W1 P1
dispatch simplifier S1 P1
dispatch reviewer R1 P1
result P1 fixed
dispatch worker W1-fix P1
result P1 fixed
outcome done
TRACE
write_trace initial-surface <<'TRACE'
scenario initial-surface
item README ordinary
dispatch worker W1 README
dispatch reviewer R1 README
outcome done
TRACE
write_trace initial-none <<'TRACE'
scenario initial-none
item lockfile ordinary
dispatch worker W1 lockfile
outcome done
TRACE
write_trace batch-ordinary <<'TRACE'
scenario batch-ordinary
item R02 ordinary
item R04 ordinary
dispatch worker W1 R02,R04
result R02 fixed
result R04 fixed
outcome done
TRACE
write_trace high-risk-fixed <<'TRACE'
scenario high-risk
item R03 high
dispatch worker W1 R03
dispatch reviewer R1 R03
result R03 open
dispatch worker W2 R03
result R03 fixed
outcome done
TRACE
write_trace uncertain-open <<'TRACE'
scenario uncertain-risk
item R06 uncertain
dispatch worker W1 R06
dispatch reviewer R1 R06
result R06 open
outcome done
TRACE
write_trace expansion <<'TRACE'
scenario expansion
item R05 ordinary
result R05 needs-decision
outcome needs-decision
TRACE
write_trace unbounded-logic <<'TRACE'
scenario unbounded-logic
item R06 ordinary
dispatch worker W1 R06
dispatch simplifier S1 R06
dispatch reviewer R1 R06
dispatch validator V1 R06
result R06 fixed
outcome done
TRACE
write_trace unbounded-surface <<'TRACE'
scenario unbounded-surface
item R08 ordinary
dispatch worker W1 R08
dispatch reviewer R1 R08
result R08 fixed
outcome done
TRACE
write_trace qa-reproof <<'TRACE'
scenario qa-reproof
item R07 ordinary
reprove P1-Q1
dispatch worker W1 R07
result R07 fixed
qa P1-Q1 pass
outcome done
TRACE

for trace in "$H"/*; do
  name=$(basename "$trace")
  if out=$(check_dispatch_trace "$trace" 2>&1); then pass "dispatch checker accepts $name"
  else fail "dispatch checker accepts $name: $out"; fi
done

dispatch_count() { # trace, agent or all
  awk -v agent="${2:-all}" '$1=="dispatch" && (agent=="all" || $2==agent){n++} END{print n+0}' "$1"
}
check 'ordinary batch counts exactly 1 worker dispatch' \
  "$([[ "$(dispatch_count "$H/batch-ordinary" worker)" == 1 && "$(dispatch_count "$H/batch-ordinary" all)" == 1 ]]; echo $?)"
check 'high-risk path counts 2 worker + 1 focused reviewer dispatches' \
  "$([[ "$(dispatch_count "$H/high-risk-fixed" all)" == 3 && "$(dispatch_count "$H/high-risk-fixed" reviewer)" == 1 ]]; echo $?)"
check 'uncertain-risk path counts 1 worker + 1 focused reviewer and reports open' \
  "$([[ "$(dispatch_count "$H/uncertain-open" all)" == 2 ]] && grep -Fq 'result R06 open' "$H/uncertain-open"; echo $?)"
check 'expansion counts 0 dispatches' \
  "$([[ "$(dispatch_count "$H/expansion" all)" == 0 ]]; echo $?)"
check 'initial logic counts 5 dispatches unchanged' \
  "$([[ "$(dispatch_count "$H/initial-logic" all)" == 5 ]]; echo $?)"
check 'initial logic without intent counts 4 dispatches and skips validator' \
  "$([[ "$(dispatch_count "$H/initial-logic-no-intent" all)" == 4 && "$(dispatch_count "$H/initial-logic-no-intent" validator)" == 0 ]]; echo $?)"
check 'QA re-proof counts no extra quality-agent dispatch' \
  "$([[ "$(dispatch_count "$H/qa-reproof" all)" == "$(dispatch_count "$H/qa-reproof" worker)" ]]; echo $?)"

# Fault injection: prove the checker rejects violations one rule at a time.
expect_reject() { # description, trace
  if check_dispatch_trace "$2" >/dev/null 2>&1; then fail "$1"; else pass "$1"; fi
}
mutate() { # source, target, sed expression
  cp "$H/$1" "$H/$2"
  sed_i "$3" "$H/$2"
}
reject_mutation() { # description, source, target, sed expression
  mutate "$2" "$3" "$4"
  expect_reject "$1" "$H/$3"
}
reject_mutation 'checker rejects recursive second reviewer' high-risk-fixed bad-recursive-reviewer 's/^dispatch reviewer R1 R03$/dispatch reviewer R1 R03\ndispatch reviewer R2 R03/'
reject_mutation 'checker rejects full-pass simplifier on high-risk path' high-risk-fixed bad-full-pass 's/^dispatch reviewer R1 R03$/dispatch simplifier S1 R03/'
reject_mutation 'checker rejects missing focused reviewer on high-risk path' high-risk-fixed bad-missing-reviewer '/^dispatch reviewer R1 R03$/d'
reject_mutation 'checker rejects second fix worker after focused review' high-risk-fixed bad-extra-worker 's/^outcome done$/dispatch worker W3 R03\noutcome done/'
reject_mutation 'checker rejects compatible batch split across two workers' batch-ordinary bad-unbatched 's/^dispatch worker W1 R02,R04$/dispatch worker W1 R02\ndispatch worker W2 R04/'
reject_mutation 'checker rejects reviewer on ordinary bounded batch' batch-ordinary bad-reviewer 's/^dispatch worker W1 R02,R04$/dispatch worker W1 R02,R04\ndispatch reviewer R1 R02,R04/'
reject_mutation 'checker rejects collapsed batch missing per-revision result' batch-ordinary bad-missing-result '/^result R04 fixed$/d'
reject_mutation 'checker rejects implementation dispatch on expansion' expansion bad-expansion-worker 's/^outcome needs-decision$/dispatch worker W1 R05\noutcome needs-decision/'
reject_mutation 'checker rejects initial logic missing validator when intent exists' initial-logic bad-initial-no-validator '/^dispatch validator V1 P1$/d'
reject_mutation 'checker rejects validator on initial logic without intent' initial-logic-no-intent bad-no-intent-validator 's/^dispatch reviewer R1 P1$/dispatch reviewer R1 P1\ndispatch validator V1 P1/'
reject_mutation 'checker rejects recursive reviewer on escalated normal cycle' unbounded-surface bad-unbounded-reviewer 's/^outcome done$/dispatch reviewer R2 R08\noutcome done/'
reject_mutation 'checker rejects another review cycle for QA re-proof' qa-reproof bad-qa-reviewer 's/^outcome done$/dispatch reviewer R1 R07\noutcome done/'
reject_mutation 'checker rejects re-proving a different QA row' qa-reproof bad-qa-row 's/^qa P1-Q1 pass$/qa P1-Q2 pass/'
reject_mutation 'checker rejects whole-suite QA rerun marker' qa-reproof bad-qa-suite 's/^qa P1-Q1 pass$/qa-suite P1 pass/'
write_trace bad-mixed-risk <<'TRACE'
scenario high-risk
item R03 high
item R02 ordinary
dispatch worker W1 R03,R02
dispatch reviewer R1 R03,R02
result R03 open
result R02 fixed
outcome done
TRACE
expect_reject 'checker rejects mixed-risk batch' "$H/bad-mixed-risk"
write_trace bad-fix-before-quality <<'TRACE'
scenario initial-logic
item P1 ordinary
dispatch worker W1 P1
dispatch worker W1-fix P1
dispatch simplifier S1 P1
dispatch reviewer R1 P1
dispatch validator V1 P1
result P1 fixed
outcome done
TRACE
expect_reject 'checker rejects fix worker before initial quality agents' "$H/bad-fix-before-quality"
write_trace bad-reviewer-after-fix <<'TRACE'
scenario high-risk
item R03 high
dispatch worker W1 R03
dispatch worker W2 R03
dispatch reviewer R1 R03
result R03 fixed
outcome done
TRACE
expect_reject 'checker rejects focused reviewer after fix worker' "$H/bad-reviewer-after-fix"

# ---------------------------------------------------------------------------
# Scaffold path: disposable Git fixture, clean tree, HARNESS scenarios/counts.
# ---------------------------------------------------------------------------
if bash "$ROOT/tests/focused-corrections.sh" --scaffold "$TMP/qa" >/dev/null; then
  pass '--scaffold builds its disposable fixture'
else
  fail '--scaffold failed'
fi
check 'scaffold writes HARNESS.md' "$(test -f "$TMP/qa/HARNESS.md"; echo $?)"
check 'scaffold fixture is a clean git checkout' "$(test -z "$(git -C "$TMP/qa/project" status --porcelain)"; echo $?)"
check 'scaffold fixture owns its bare origin' \
  "$(test "$(git -C "$TMP/qa/project" remote get-url origin)" = "$(cd "$TMP/qa" && pwd -P)/origin.git"; echo $?)"
contains_path 'scaffold harness has compatible ordinary batch scenario' "$TMP/qa/HARNESS.md" 'Compatible ordinary bounded batch (R02 + R04)'
contains_path 'scaffold harness counts batch dispatch' "$TMP/qa/HARNESS.md" 'Expected: 1 worker dispatch for the batch.'
contains_path 'scaffold harness has high-risk focused review' "$TMP/qa/HARNESS.md" 'High-risk bounded correction (R03, permissions)'
contains_path 'scaffold harness counts high-risk dispatches' "$TMP/qa/HARNESS.md" 'at most 3 dispatches total per correction'
contains_path 'scaffold harness treats uncertain as high-risk' "$TMP/qa/HARNESS.md" 'Uncertain risk treated as high-risk'
contains_path 'scaffold harness checks no recursive review' "$TMP/qa/HARNESS.md" 'No recursive reviews.'
contains_path 'scaffold harness has expansion 0 dispatch' "$TMP/qa/HARNESS.md" 'Expansion stop (R05).'
contains_path 'scaffold harness has QA targeted re-proof' "$TMP/qa/HARNESS.md" 'Failed QA re-proved only where addressed (R07 / P1-Q1).'
contains_path 'scaffold harness preserve initial tier counts' "$TMP/qa/HARNESS.md" 'at most 5 dispatches, no verify'
contains_path 'scaffold harness has no-intent initial logic case' "$TMP/qa/HARNESS.md" 'Without an intent reference the validator is skipped (simplifier + reviewer only), at most 4 dispatches.'

if (( FAILS > 0 )); then
  printf '\nfocused-corrections: %d failure(s)\n' "$FAILS" >&2
  exit 1
fi
printf '%s\n' 'focused-corrections: contract, fixture, and handcrafted dispatch-trace checks passed'
