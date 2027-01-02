#!/usr/bin/env bash
# Offline checks for split feedback, targeted interviews, dependencies, and
# independent plan/goal revision lifecycles. --scaffold builds a disposable Git
# fixture and HARNESS.md for manual harness QA; offline checks do not execute a harness.
set -uo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd -P) || exit 1
source "$ROOT/tests/runtime-user-fixture.sh" --fixture-only revision-feedback || exit 1

build_fixture() { # project dir, bare origin dir
  local project=$1 origin=$2
  mkdir -p "$(dirname "$origin")" "$(dirname "$project")"
  git init -q --bare --initial-branch=main "$origin"
  git init -q --initial-branch=main "$project"
  mkdir -p "$project/.sassywares" "$project/docs/plans/feat-demo/revisions" \
    "$project/docs/plans/goal-demo/revisions"
  git -C "$project" config user.name Fixture
  git -C "$project" config user.email fixture@example.invalid
  git -C "$project" remote add origin "$origin"
  printf 'artifacts:\n  plans: docs/plans\ngit:\n  repo: origin\n  base_map:\n    "*": main\ncommit:\n  branch: new\n' \
    > "$project/.sassywares/config.yaml"
  printf '# Fixture\n' > "$project/README.md"
  cat > "$project/docs/plans/feat-demo/plan.md" <<'EOF'
---
type: feat
status: active
created: 2026-01-01
updated: 2026-01-02
---

### P1 — sign in

**Status:** Done
**Done when:** a user can sign in.

### P2 — account settings

**Status:** Pending
**Done when:** a user can change their name.

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
| R01 | 2026-01-02 | amend | P1 | legacy one-per-turn note | applied |
EOF
  cat > "$project/docs/plans/feat-demo/revisions/R01-legacy.md" <<'EOF'
---
artifact: revision
r: 1
date: 2026-01-02
status: applied
supersedes: []
phases: [P1]
commit: 1111111
---

## Asked

> remember the signed-in email on the sign-in screen

## Items

- **R01.1 — amend · P1.** Sign-in pre-fills the last email.

## Recorded

- Applied in 1111111.
EOF
  cat > "$project/docs/plans/goal-demo/goal.md" <<'EOF'
---
type: goal
status: active
created: 2026-01-01
updated: 2026-01-02
---

# Account foundations

## Intent

People can manage their account.

## Done when

- Sign in works.
- Account settings work.

## Slice table

| ID | Slice | Status |
|----|-------|--------|
| S1 | Sign in | Done |
| S2 | Account settings | Pending |

## Carry-forward

- S1 — shipped sign in.
EOF
  # A legacy goal revision without depends_on, Shared context, or Interview.
  cat > "$project/docs/plans/goal-demo/revisions/R01-legacy.md" <<'EOF'
---
artifact: revision
r: 1
date: 2026-01-02
status: applied
supersedes: []
commit: 2222222
---

## Asked

> keep sign-in simple

## Items

- **R01.1 — amend.** Sign-in keeps one method.

## Recorded

- Applied in 2222222.
EOF
  git -C "$project" add .
  git -C "$project" commit -qm 'chore: initialize revision fixture'
  git -C "$project" push -qu origin main
  git -C "$project" remote set-head origin main
}

if [[ ${1:-} == --scaffold ]]; then
  [[ $# == 2 && ! -e $2 ]] || { echo 'usage: tests/revision-feedback.sh --scaffold <new dir>' >&2; exit 2; }
  mkdir -p "$2"
  FIXTURE=$(cd "$2" && pwd -P)
  mkdir -p "$FIXTURE/home"
  build_fixture "$FIXTURE/project" "$FIXTURE/origin.git"
  cat > "$FIXTURE/HARNESS.md" <<EOF
# Revision feedback fixture

Checkout: $FIXTURE/project
Isolated HOME: $FIXTURE/home
Use the working-copy skills and only this fixture's local bare origin. Never touch a real consumer.

## Representative harness cases

1. **Split one message immediately.** On \`docs/plans/feat-demo/plan.md\`, run
   \`starcrew-plan <path> mode:revise\` with one message asking for three changes:
   rename the sign-in button to "Continue" (simple), add sign-up (consequential),
   and add password reset (consequential, depending on sign-up). Verify before
   any answer: R02, R03, and R04 exist as separate contiguous open revisions,
   each with confirmed: false; each Asked is the exact relevant words; each
   Shared context is the full original message verbatim; plan.md has not been
   amended yet.
2. **Targeted interview and independent outcomes.** Answer only sign-up's open
   choices; confirm sign-up but decline password reset. Verify R03 sets confirmed: true
   and records the Q/A and confirmation in its own Interview before plan.md
   changes; R04 seals dropped with its reason and commit null; R02 takes the
   short path with confirmed: true and applies without an invented
   interview/confirmation. Siblings do not
   decide each other.
3. **Ambiguous grouping.** Send feedback whose grouping is genuinely unclear
   (e.g. "make onboarding and billing simpler"). Verify only the grouping
   question is asked, with a proposed split; when clear, no grouping permission
   is requested.
4. **Interrupt and resume.** Start a consequential revision, answer one of two
   unresolved choices, stop the session, and resume mode:revise. Verify it
   continues at the second unanswered choice, never re-asks the first, and
   still does not amend plan.md before final confirmation.
5. **Dropped prerequisite blocks the dependent.** With R04 accepted and
   depending on dropped R03, verify R04 becomes blocked with commit null, carries
   confirmed: true, explains itself under ## Blocked with the
   rescope-or-reconsider question, and plan.md is untouched.
   Answer "rescope without sign-up": verify R04 returns open; withdrawing it
   seals dropped; history remains intact. Do not implement R04 while blocked or
   dropped.
6. **Legacy plan remains readable.** Verify legacy R01 with no Shared context,
   Interview, or depends_on reads normally, and nothing rewrites it.
7. **Independent goal lifecycle and legacy goal.** On
   \`docs/plans/goal-demo/goal.md\` (no Revisions index yet), send two goal
   changes: one simple, one consequential. Verify the first write appends the
   Revisions index last, opens separate R02/R03 in the goal's own revisions/,
   preserves legacy R01, applies the simple change, and holds the consequential
   one until confirmed; plan.md and its revisions/ stay byte-identical. Verify a
   goal interview continues independently of any slice-plan revision, and a
   declined prerequisite blocks its dependent in the goal log too.
EOF
  printf 'Fixture checkout: %s/project\nUse an isolated HOME: %s/home\nHarness cases: %s/HARNESS.md\n' \
    "$FIXTURE" "$FIXTURE" "$FIXTURE"
  exit 0
fi
[[ $# == 0 ]] || { echo 'unknown argument' >&2; exit 2; }

FAILS=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; FAILS=$((FAILS+1)); }
check() { # description, condition exit status
  if [[ "$2" == 0 ]]; then pass "$1"; else fail "$1"; fi
}
contains_path() { # description, file, literal
  local desc=$1 file=$2 needle=$3
  if grep -Fq -- "$needle" "$file"; then pass "$desc"
  else fail "$desc ($file missing: $needle)"; fi
}
contains() { contains_path "$1" "$ROOT/$2" "$3"; }
sed_i() { # expression, file
  sed -i.bak "$1" "$2" && rm -f "$2.bak"
}
rejects() { # description, artifact dir
  if check_revision_tree "$2" >/dev/null 2>&1; then fail "$1"; else pass "$1"; fi
}
accepts() { # description, artifact dir
  local out
  if out=$(check_revision_tree "$2"); then pass "$1"
  else fail "$1: $out"; fi
}

# A real checker for the revision artifacts, not just fixture text: it enforces
# contiguous files, valid status/commit/confirmed invariants, existing
# dependencies, the blocked section, index agreement, and goal-index placement.
check_revision_tree() { # artifact dir
  local dir=$1 doc f base r status confirmed has_conf commit deps dep n nums expect_n out=""
  local rows have rn st
  if [[ -f "$dir/plan.md" ]]; then doc="$dir/plan.md"
  elif [[ -f "$dir/goal.md" ]]; then doc="$dir/goal.md"
  else echo "no plan.md or goal.md"; return 1; fi

  if [[ -d "$dir/revisions" ]]; then
    nums="$(find "$dir/revisions" -maxdepth 1 -type f -name 'R[0-9][0-9]-*.md' \
      | sed -E 's#.*/R([0-9]{2})-.*#\1#' | sort)"
    expect_n=1
    for n in $nums; do
      [[ "$n" == "$(printf '%02d' "$expect_n")" ]] || out+="revisions not contiguous at R$n"$'\n'
      expect_n=$((expect_n+1))
    done
    for f in "$dir"/revisions/R[0-9][0-9]-*.md; do
      [[ -f "$f" ]] || continue
      base=$(basename "$f")
      r=$(sed -nE 's/^r:[[:space:]]*([0-9]+).*/\1/p' "$f" | head -n1)
      status=$(sed -nE 's/^status:[[:space:]]*([a-z]+).*/\1/p' "$f" | head -n1)
      commit=$(sed -nE 's/^commit:[[:space:]]*(.*)$/\1/p' "$f" | head -n1)
      deps=$(sed -nE 's/^depends_on:[[:space:]]*\[(.*)\].*/\1/p' "$f" | head -n1)
      has_conf=$(grep -c '^confirmed:' "$f" || true)
      confirmed=$(sed -nE 's/^confirmed:[[:space:]]*([a-z]+).*/\1/p' "$f" | head -n1)
      [[ "$r" == "$(echo "$base" | sed -E 's/^R([0-9]{2})-.*/\1/' | sed 's/^0//')" ]] \
        || out+="$base: r: $r does not match file name"$'\n'
      case "$status" in
        open|blocked) [[ "$commit" == "null" ]] || out+="$base: $status but has commit $commit"$'\n' ;;
        applied) [[ -n "$commit" && "$commit" != "null" ]] || out+="$base: applied but no commit"$'\n' ;;
        dropped) [[ "$commit" == "null" ]] || out+="$base: dropped but has commit $commit"$'\n' ;;
        *) out+="$base: status '$status' is not open/blocked/applied/dropped"$'\n' ;;
      esac
      if (( has_conf > 0 )); then
        [[ "$confirmed" == true || "$confirmed" == false ]] \
          || out+="$base: confirmed must be true or false"$'\n'
        [[ "$status" == applied && "$confirmed" == false ]] \
          && out+="$base: applied with confirmed false"$'\n'
      fi
      if [[ "$status" == blocked ]]; then
        [[ -n "$(echo "$deps" | tr -d '[:space:],')" ]] || out+="$base: blocked with no depends_on"$'\n'
        grep -q '^## Blocked' "$f" || out+="$base: blocked without ## Blocked"$'\n'
      fi
      for dep in $(echo "$deps" | tr ',' ' '); do
        [[ -z "$dep" ]] && continue
        if [[ "$dep" == R[0-9][0-9] ]]; then
          ls "$dir"/revisions/"$dep"-*.md >/dev/null 2>&1 \
            || out+="$base: depends_on $dep missing"$'\n'
        else
          grep -qrF -- "**$dep" "$dir/revisions" \
            || out+="$base: depends_on $dep missing"$'\n'
        fi
      done
    done
  fi

  if grep -q '^## Revisions' "$doc"; then
    rows="$(awk -F'|' '/^\| R[0-9]/{r=$2; s=$7; gsub(/[[:space:]]/,"",r); gsub(/[[:space:]]/,"",s); print r":"s}' "$doc" | sort)"
    have="$(for f in "$dir"/revisions/R[0-9][0-9]-*.md; do
      [[ -f "$f" ]] || continue
      base=$(basename "$f")
      rn=$(echo "$base" | sed -E 's/^(R[0-9]{2})-.*/\1/')
      st=$(sed -nE 's/^status:[[:space:]]*([a-z]+).*/\1/p' "$f" | head -n1)
      echo "$rn:$st"
    done | sort)"
    [[ "$rows" == "$have" ]] \
      || out+="index does not match revisions (index: $(echo $rows) | files: $(echo $have))"$'\n'
    if [[ "$(basename "$doc")" == goal.md ]]; then
      awk 'BEGIN{s=0} /^## Revisions/{s=NR} /^## / && !/^## Revisions/ && s>0 {bad=1} END{exit bad}' "$doc" \
        || out+="goal Revisions index is not last"$'\n'
    fi
  elif [[ -d "$dir/revisions" ]]; then
    if grep -qE '^(confirmed:|depends_on:)' "$dir"/revisions/*.md 2>/dev/null \
      || grep -qr '^## Shared context' "$dir/revisions" 2>/dev/null; then
      out+="new revisions without a ## Revisions index"$'\n'
    fi
  fi
  if [[ -n "$out" ]]; then printf '%s' "$out"; return 1; fi
  return 0
}

# --- prose contract: split, interview, dependencies, independent lifecycles --
contains 'split contract names independent decisions' skills/starcrew-plan/references/revision-format.md 'one file per **coherent, independently decidable change**'
contains 'shared context carries full verbatim message' skills/starcrew-plan/references/revision-format.md '`## Shared context`'
contains 'grouping is asked only when ambiguous' skills/starcrew-plan/references/revision-format.md 'show the proposed split and ask only about grouping'
contains 'record before asking' skills/starcrew-plan/references/revision-format.md '**Record before asking.**'
contains 'record opens unconfirmed' skills/starcrew-plan/references/revision-format.md '`status: open`, `confirmed: false`, and `commit: null`'
contains 'durable confirmation marker is single-writer' skills/starcrew-plan/references/revision-format.md '**Confirmation is durable and single-writer.**'
contains 'legacy open reads as confirmed' skills/starcrew-plan/references/revision-format.md 'legacy `open` revision means confirmed'
contains 'straightforward correction short path' skills/starcrew-plan/references/revision-format.md '**Straightforward correction**'
contains 'consequential needs confirmation' skills/starcrew-plan/references/revision-format.md 'Interview and confirm before applying'
contains 'confirmation recorded before document changes' skills/starcrew-plan/references/revision-format.md 'before the document changes'
contains 'answers stay with revision' skills/starcrew-plan/references/revision-format.md '**Answers stay with the revision.**'
contains 'resume asks confirmation after answers' skills/starcrew-plan/references/revision-format.md 'When every choice has an answer but confirmation is not recorded, ask for confirmation next.'
contains 'blocked never implemented or dropped' skills/starcrew-plan/references/revision-format.md 'Never implement it and never silently drop it.'
contains 'blocked has its own section' skills/starcrew-plan/references/revision-format.md 'Only for a blocked revision'
contains 'sealed Recorded excludes blocked' skills/starcrew-plan/references/revision-format.md 'Filled only when the revision is sealed.'
contains 'legacy revision readable' skills/starcrew-plan/references/revision-format.md '**Legacy is still valid.**'
contains 'plan/goal logs independent' skills/starcrew-plan/references/revision-format.md 'plan and goal revisions live in their own artifact'
contains 'plan mode delegates revision protocol to reference' skills/starcrew-plan/SKILL.md 'it owns splitting, exact words and shared context, the `confirmed` marker'
contains 'plan mode opens unconfirmed revisions' skills/starcrew-plan/SKILL.md 'Open each revision immediately as `status: open` and `confirmed: false`'
contains 'plan done stays done until accepted amendment applied' skills/starcrew-plan/SKILL.md 'A `done` plan stays `done` while revisions are unconfirmed, open, blocked, or dropped'
contains 'plan index includes blocked' skills/starcrew-plan/references/plan-format.md '`open`, `blocked`, `applied`, or `dropped`'
contains 'plan-format done reopens only via revise' skills/starcrew-plan/references/plan-format.md '`starcrew-plan mode:revise` records revisions against it without reopening it'
contains 'goal revision splits independently' skills/starcrew-goal/references/revise.md '**One revision per coherent, independently decidable change.**'
contains 'goal revise follows shared contract' skills/starcrew-goal/references/revise.md "Follow the \`starcrew-plan\` skill's \`references/revision-format.md\` for the short path, targeted interview, durable \`confirmed: true\` marker"
contains 'goal revision has own folder/log' skills/starcrew-goal/references/revise.md 'goal revision and a slice-plan revision are independent records with independent lifecycles'
contains 'goal legacy index compatibility' skills/starcrew-goal/references/goal-format.md 'first write that opens a revision appends it last'
contains 'goal-format done reopening owned by revise' skills/starcrew-goal/references/goal-format.md '`mode:revise` records unconfirmed, blocked, or dropped revisions against it without reopening it'
contains 'goal write routes settled feedback to revise' skills/starcrew-goal/references/write.md 'route the feedback to `references/revise.md`'
contains 'goal next distinguishes unconfirmed open from confirmed' skills/starcrew-goal/references/next.md 'an `open` revision with `confirmed: false` awaits its interview or confirmation'
contains 'goal next honors unrelated siblings' skills/starcrew-goal/references/next.md 'do not let an unrelated sibling stop a ready slice'
contains 'goal next keeps done gate' skills/starcrew-goal/references/next.md '`done` → say so and stop'
contains 'work distinguishes confirmation marker' skills/starcrew-work/SKILL.md 'an `open` revision with `confirmed: true` — or a legacy `open` with no `confirmed:` key — is accepted and executable'
contains 'work honors confirmed independent revisions' skills/starcrew-work/SKILL.md 'do not let an unrelated sibling stop ordinary phase work or a confirmed independent revision'
contains 'work handles revisions independently' skills/starcrew-work/SKILL.md 'act on each accepted revision independently'
contains 'work leaves unconfirmed revisions untouched' skills/starcrew-work/SKILL.md '**Unconfirmed, dropped, or blocked**'
contains 'work sibling does not block independent revision' skills/starcrew-work/SKILL.md 'An unconfirmed, dropped, or blocked sibling never blocks a confirmed revision'
contains 'reference guide documents split and targeted interview' docs/reference.md 'A straightforward correction takes the short path'
contains 'reference guide documents confirmation marker' docs/reference.md 'records `confirmed: true` and your confirmation in that revision before touching the document'
contains 'reference guide documents blocked dependencies' docs/reference.md 'If an accepted revision depends on a dropped one, it stays `blocked`'
contains 'reference guide documents done reopening' docs/reference.md '`done` stays `done` while revisions are unconfirmed, blocked, or dropped and reopens to `active` only when an accepted amendment is applied'
contains 'concepts documents independent logs' docs/concepts.md 'plan and goal revisions have independent lifecycles in their own logs'
contains 'concepts documents blocked section' docs/concepts.md 'A blocked revision explains itself in `## Blocked`'
contains 'AGENTS keeps legacy compatibility' AGENTS.md 'legacy one-per-turn revisions remain readable'
contains 'AGENTS documents confirmation marker' AGENTS.md 'records `confirmed: true` and the confirmation before editing the document'

# --- disposable artifact fixtures ------------------------------------------
F="$TMP/fixture"
mkdir -p "$F/docs/plans/feat-split/revisions" "$F/docs/plans/goal-legacy/revisions" \
  "$F/docs/plans/goal-split/revisions" "$F/docs/plans/feat-slice/revisions"
FULL='Rename the sign-in button to Continue, add sign-up with email verification, and keep a password-reset audit log.'
cat > "$F/docs/plans/feat-split/plan.md" <<EOF
---
type: feat
status: active
created: 2026-02-01
updated: 2026-02-04
---

### P1 — sign in

**Status:** Done
**Done when:** a user can sign in with Continue (R02).

### P2 — account growth

**Status:** Pending
**Done when:** sign-up works.

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
| R01 | 2026-02-01 | amend | P1 | legacy one-per-turn note | applied |
| R02 | 2026-02-02 | amend | P1 | button says Continue | applied |
| R03 | 2026-02-02 | scope | P2 | adds sign-up | dropped |
| R04 | 2026-02-03 | amend | P2 | audit log | blocked |
EOF
cat > "$F/docs/plans/feat-split/revisions/R01-legacy.md" <<'EOF'
---
artifact: revision
r: 1
date: 2026-02-01
status: applied
supersedes: []
phases: [P1]
commit: aaa1111
---

## Asked

> pre-fill the last email

## Items

- **R01.1 — amend · P1.** Sign-in pre-fills the last email.

## Recorded

- Applied in aaa1111.
EOF
cat > "$F/docs/plans/feat-split/revisions/R02-button.md" <<EOF
---
artifact: revision
r: 2
date: 2026-02-02
status: applied
confirmed: true
supersedes: []
depends_on: []
phases: [P1]
commit: bbb2222
---

# R02 — sign-in button label

## Asked

> Rename the sign-in button to Continue

## Shared context

> $FULL

## Items

- **R02.1 — amend · P1.** Button says Continue.

## Recorded

- Applied in bbb2222.
EOF
cat > "$F/docs/plans/feat-split/revisions/R03-signup.md" <<EOF
---
artifact: revision
r: 3
date: 2026-02-02
status: dropped
confirmed: false
supersedes: []
depends_on: []
phases: [P2]
commit: null
---

# R03 — add sign-up

## Asked

> add sign-up with email verification

## Shared context

> $FULL

## Items

- **R03.1 — scope · P2.** Adds sign-up.

## Interview

- **R03-Q1 — verify email before access?** Recommendation: yes.
  - Answer: declined; sign-up is out of scope.

## Recorded

- Dropped: the user declined sign-up this phase.
EOF
cat > "$F/docs/plans/feat-split/revisions/R04-audit.md" <<EOF
---
artifact: revision
r: 4
date: 2026-02-03
status: blocked
confirmed: true
supersedes: []
depends_on: [R03]
phases: [P2]
commit: null
---

# R04 — password-reset audit log

## Asked

> keep a password-reset audit log

## Shared context

> $FULL

## Items

- **R04.1 — amend · P2.** Password reset writes an audit log.

## Interview

- **R04-Q1 — who can read the audit log?** Recommendation: admins.
  - Answer: admins only.

## Blocked

- Depends on R03, which was dropped. Ask whether to rescope without sign-up or reconsider R03.
EOF
# Legacy goal: no Revisions index, old one-per-turn revision.
cat > "$F/docs/plans/goal-legacy/goal.md" <<'EOF'
---
type: goal
status: active
created: 2026-02-01
updated: 2026-02-02
---

# Legacy goal

## Slice table

| ID | Slice | Status |
|----|-------|--------|
| S1 | Sign in | Done |
EOF
cat > "$F/docs/plans/goal-legacy/revisions/R01-old.md" <<'EOF'
---
artifact: revision
r: 1
date: 2026-02-02
status: applied
supersedes: []
commit: ccc3333
---

## Asked

> keep sign-in simple

## Items

- **R01.1 — amend.** Sign-in keeps one method.

## Recorded

- Applied in ccc3333.
EOF
# Goal with its own split revisions, a confirmation marker, and index ending the file.
cat > "$F/docs/plans/goal-split/goal.md" <<'EOF'
---
type: goal
status: active
created: 2026-02-01
updated: 2026-02-03
---

# Goal split

## Slice table

| ID | Slice | Status |
|----|-------|--------|
| S1 | Account | Done |

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
| R01 | 2026-02-02 | scope | Slice table | adds profile slice | open |
| R02 | 2026-02-02 | amend | Done when | clarifies done-when | dropped |
| R03 | 2026-02-02 | scope | Slice table | adds settings slice | open |
| R04 | 2026-02-03 | amend | Done when | keeps settings audit trail | blocked |
EOF
cat > "$F/docs/plans/goal-split/revisions/R01-profile.md" <<EOF
---
artifact: revision
r: 1
date: 2026-02-02
status: open
confirmed: false
supersedes: []
depends_on: []
commit: null
---

## Asked

> add a profile slice

## Shared context

> add a profile slice and clarify the done-when

## Items

- **R01.1 — scope · slice table.** Adds a profile slice.
EOF
cat > "$F/docs/plans/goal-split/revisions/R02-donewhen.md" <<EOF
---
artifact: revision
r: 2
date: 2026-02-02
status: dropped
confirmed: false
supersedes: []
depends_on: []
commit: null
---

## Asked

> clarify the done-when

## Shared context

> add a profile slice and clarify the done-when

## Items

- **R02.1 — amend · done when.** Clarifies the done-when.

## Recorded

- Dropped: the user declined the done-when change.
EOF
cat > "$F/docs/plans/goal-split/revisions/R03-settings.md" <<'EOF'
---
artifact: revision
r: 3
date: 2026-02-02
status: open
confirmed: true
supersedes: []
depends_on: []
commit: null
---

## Asked

> add a settings slice

## Items

- **R03.1 — scope · slice table.** Adds a settings slice.
EOF
cat > "$F/docs/plans/goal-split/revisions/R04-audit.md" <<'EOF'
---
artifact: revision
r: 4
date: 2026-02-03
status: blocked
confirmed: true
supersedes: []
depends_on: [R02]
commit: null
---

## Asked

> keep an audit trail of settings changes

## Items

- **R04.1 — amend · done when.** Settings changes leave an audit trail.

## Blocked

- Depends on R02, which was dropped. Ask whether to rescope without the done-when clarification or reconsider R02.
EOF
# A slice plan's revision log is separate from the goal log.
cat > "$F/docs/plans/feat-slice/plan.md" <<'EOF'
---
type: feat
status: active
created: 2026-02-01
updated: 2026-02-02
---

### P1 — slice

**Done when:** slice works.

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
| R01 | 2026-02-02 | amend | P1 | slice wording | applied |
EOF
cat > "$F/docs/plans/feat-slice/revisions/R01-slice.md" <<'EOF'
---
artifact: revision
r: 1
date: 2026-02-02
status: applied
confirmed: true
supersedes: []
depends_on: []
commit: ddd4444
---

## Asked

> tweak the slice wording

## Items

- **R01.1 — amend · P1.** Tweaks wording.
EOF

# Check the artifact fixtures with the real checker before asserting details.
accepts 'plan split fixture satisfies revision checker' "$F/docs/plans/feat-split"
accepts 'goal split fixture satisfies revision checker' "$F/docs/plans/goal-split"
accepts 'legacy goal without an index satisfies revision checker' "$F/docs/plans/goal-legacy"

# Split records share full context, keep exact excerpts, and have independent statuses.
while IFS='|' read -r name excerpt; do
  contains_path "($name) has exact Asked excerpt" "$F/docs/plans/feat-split/revisions/$name.md" "$excerpt"
  contains_path "($name) carries full verbatim shared context" "$F/docs/plans/feat-split/revisions/$name.md" "> $FULL"
done <<'EOF'
R02-button|> Rename the sign-in button to Continue
R03-signup|> add sign-up with email verification
R04-audit|> keep a password-reset audit log
EOF
contains_path 'applied sibling has commit' "$F/docs/plans/feat-split/revisions/R02-button.md" 'commit: bbb2222'
contains_path 'dropped sibling has null commit' "$F/docs/plans/feat-split/revisions/R03-signup.md" 'commit: null'
contains_path 'blocked dependent names dropped prerequisite' "$F/docs/plans/feat-split/revisions/R04-audit.md" 'depends_on: [R03]'
contains_path 'blocked explanation lives in ## Blocked' "$F/docs/plans/feat-split/revisions/R04-audit.md" '## Blocked'
contains_path 'dropped reason is recorded' "$F/docs/plans/feat-split/revisions/R03-signup.md" 'Dropped: the user declined sign-up'
contains_path 'legacy revision remains readable without new keys' "$F/docs/plans/feat-split/revisions/R01-legacy.md" '## Asked'
check 'legacy revision lacks newer optional keys' \
  "$(! grep -qE '^(depends_on:|confirmed:|## Shared context|## Interview)' "$F/docs/plans/feat-split/revisions/R01-legacy.md"; echo $?)"
check 'legacy goal without Revisions index remains readable' \
  "$(! grep -q '^## Revisions' "$F/docs/plans/goal-legacy/goal.md"; echo $?)"
check 'goal index is last in goal.md' \
  "$(awk 'BEGIN{s=0} /^## Revisions/{s=NR} /^## / && !/^## Revisions/ && s>0 {bad=1} END{exit bad}' "$F/docs/plans/goal-split/goal.md"; echo $?)"
check 'goal and slice logs are separate files' \
  "$(test -f "$F/docs/plans/goal-split/revisions/R02-donewhen.md" && test -f "$F/docs/plans/feat-slice/revisions/R01-slice.md"; echo $?)"
while IFS='|' read -r name excerpt; do
  contains_path "goal ($name) has exact Asked excerpt" "$F/docs/plans/goal-split/revisions/$name.md" "$excerpt"
done <<'EOF'
R01-profile|> add a profile slice
R02-donewhen|> clarify the done-when
R03-settings|> add a settings slice
R04-audit|> keep an audit trail of settings changes
EOF
contains_path 'goal unconfirmed open has confirmed false' "$F/docs/plans/goal-split/revisions/R01-profile.md" 'confirmed: false'
contains_path 'goal accepted open has confirmed true' "$F/docs/plans/goal-split/revisions/R03-settings.md" 'confirmed: true'
contains_path 'goal dropped sibling is independent' "$F/docs/plans/goal-split/revisions/R02-donewhen.md" 'status: dropped'
contains_path 'goal blocked dependent names prerequisite' "$F/docs/plans/goal-split/revisions/R04-audit.md" 'depends_on: [R02]'
contains_path 'goal blocked explanation lives in ## Blocked' "$F/docs/plans/goal-split/revisions/R04-audit.md" '## Blocked'

# Fault injection: each mutation breaks one rule and the checker must reject it.
G="$TMP/goal-bad-index"; cp -R "$F/docs/plans/goal-split" "$G"
sed_i '/^| R03 /d' "$G/goal.md"
rejects 'checker rejects goal index mismatch' "$G"
G="$TMP/goal-bad-commit"; cp -R "$F/docs/plans/goal-split" "$G"
sed_i 's/^commit: null$/commit: abc1234/' "$G/revisions/R01-profile.md"
rejects 'checker rejects goal open with commit' "$G"
G="$TMP/goal-bad-confirmed"; cp -R "$F/docs/plans/goal-split" "$G"
sed_i 's/^confirmed: true$/confirmed: maybe/' "$G/revisions/R03-settings.md"
rejects 'checker rejects non-boolean confirmed' "$G"
G="$TMP/plan-bad-applied"; cp -R "$F/docs/plans/feat-split" "$G"
sed_i 's/^confirmed: true$/confirmed: false/' "$G/revisions/R02-button.md"
rejects 'checker rejects applied with confirmed false' "$G"
G="$TMP/goal-bad-dependency"; cp -R "$F/docs/plans/goal-split" "$G"
sed_i 's/^depends_on: \[R02\]$/depends_on: [R09]/' "$G/revisions/R04-audit.md"
rejects 'checker rejects dangling goal dependency' "$G"
G="$TMP/goal-bad-blocked"; cp -R "$F/docs/plans/goal-split" "$G"
sed_i 's/^## Blocked$/## Notes/' "$G/revisions/R04-audit.md"
rejects 'checker rejects blocked without ## Blocked' "$G"

# Build and exercise the disposable scaffold itself (without any real remote).
build_fixture "$TMP/scaffold/project" "$TMP/scaffold/origin.git" >/dev/null
check 'scaffold fixture has legacy plan revision' "$(test -f "$TMP/scaffold/project/docs/plans/feat-demo/revisions/R01-legacy.md"; echo $?)"
check 'scaffold fixture has legacy goal without index' \
  "$(! grep -q '^## Revisions' "$TMP/scaffold/project/docs/plans/goal-demo/goal.md"; echo $?)"

# Exercise the --scaffold path itself on a disposable directory.
if bash "$ROOT/tests/revision-feedback.sh" --scaffold "$TMP/qa" >/dev/null; then
  printf 'ok   --scaffold builds its disposable fixture\n'
else
  printf 'FAIL --scaffold failed\n'; FAILS=$((FAILS+1))
fi
check 'scaffold writes HARNESS.md' "$(test -f "$TMP/qa/HARNESS.md"; echo $?)"
check 'scaffold fixture is a clean git checkout' "$(test -z "$(git -C "$TMP/qa/project" status --porcelain)"; echo $?)"
contains_path 'scaffold harness includes split scenario' "$TMP/qa/HARNESS.md" 'sign-in button'
contains_path 'scaffold harness describes confirmation marker' "$TMP/qa/HARNESS.md" 'confirmed: false'


if (( FAILS > 0 )); then
  printf '\nrevision-feedback: %d failure(s)\n' "$FAILS" >&2
  exit 1
fi
printf '%s\n' 'revision-feedback: contract and fixture checks passed'
