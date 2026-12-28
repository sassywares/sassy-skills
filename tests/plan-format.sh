#!/usr/bin/env bash
# Proves the plan/revision contract: a plan is a directory with an append-only
# revision log created with the first revision, the log is contiguous and sealed once, and a line is only
# replaced by a revision that names what it replaced. Runs over this repo's real
# plans and over fixtures that break exactly one rule each, so a rule that stops
# being checked fails the test instead of passing quietly.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
FAILS=0
# All Git commands in this checker target disposable fixtures.
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR GIT_CONFIG_COUNT GIT_CONFIG_PARAMETERS

expect() { # description, expected, actual
  if [[ "$2" == "$3" ]]; then printf 'ok   %s\n' "$1"
  else printf 'FAIL %s\n  expected: %s\n  actual:   %s\n' "$1" "$2" "$3"; FAILS=$((FAILS+1)); fi
}
expect_contains() { # description, needle, haystack
  if [[ "$3" == *"$2"* ]]; then printf 'ok   %s\n' "$1"
  else printf 'FAIL %s\n  expected to contain: %s\n  actual: %s\n' "$1" "$2" "$3"; FAILS=$((FAILS+1)); fi
}
expect_empty() { # description, haystack
  if [[ -z "$2" ]]; then printf 'ok   %s\n' "$1"
  else printf 'FAIL %s\n  expected nothing, got:\n%s\n' "$1" "$2"; FAILS=$((FAILS+1)); fi
}
sed_i() { # expression, file
  sed -i.bak "$1" "$2" && rm -f "$2.bak"
}

# Only tracking rows are candidates; a historical note is not a status.
withdrawn_rows() {
  awk -F'|' '
    /^## Phase tracking$/{f=1;next}
    /^## /{f=0}
    f && /^\|[[:space:]]*P[0-9]+[[:space:]]*\|/{
      phase=$2; status=$(NF-1)
      gsub(/[[:space:]]/, "", phase)
      if (status ~ /^[[:space:]]*Withdrawn — R[0-9][0-9][[:space:]]*$/)
        print phase, substr(status, match(status, /R[0-9][0-9]/), 3)
    }' "$@"
}

# --- the checker -----------------------------------------------------------
# Prints one line per violation. Empty output means the tree satisfies the
# contract. Structural by default; the disposable Git fixture also checks history.
check_tree() {
  local root="$1" dir name revs nums plan out=""
  [[ -d "$root/docs/plans" ]] || { echo "no docs/plans"; return; }

  for dir in "$root"/docs/plans/*/ "$root"/docs/plans/*/[0-9][0-9]-*/; do
    [[ -d "$dir" ]] || continue
    name="${dir#"$root"/docs/plans/}"
    name="${name%/}"
    case "$name" in
      */*) [[ -f "$root/docs/plans/${name%/*}/goal.md" ]] || continue ;;
      *) [[ ! -f "$dir/goal.md" ]] || continue ;;  # the goal container is not a plan
    esac
    plan="${dir%/}/plan.md"
    if [[ ! -f "$plan" ]]; then
      out+="$name: directory has no plan.md"$'\n'
      continue
    fi

    # 2. no integer format key (provenance is per-skill, never a schema number)
    awk '/^---$/{n++;next} n==1 && /^format:[[:space:]]*[0-9]+$/{print}' "$plan" \
      | grep -q . && out+="$name: plan.md declares a format integer"$'\n'

    # 3. revisions are contiguous from R01, no gaps, no reuse
    if [[ -d "$dir/revisions" ]]; then
      nums="$(find "$dir/revisions" -maxdepth 1 -type f -name 'R[0-9][0-9]-*.md' \
              | sed -E 's#.*/R([0-9]{2})-.*#\1#' | sort)"
      local dupes expect_n=1 n
      dupes="$(printf '%s\n' "$nums" | sort | uniq -d)"
      [[ -n "$dupes" ]] && out+="$name: revision numbers reused: $(echo $dupes)"$'\n'
      for n in $nums; do
        [[ "$n" == "$(printf '%02d' "$expect_n")" ]] \
          || out+="$name: revision numbers are not contiguous at R$n"$'\n'
        expect_n=$((expect_n+1))
      done

      local f r status commit sup deps
      for f in "$dir"/revisions/R[0-9][0-9]-*.md; do
        [[ -f "$f" ]] || continue
        r="$(sed -nE 's/^r:[[:space:]]*([0-9]+).*/\1/p' "$f" | head -n1)"
        status="$(sed -nE 's/^status:[[:space:]]*([a-z]+).*/\1/p' "$f" | head -n1)"
        commit="$(sed -nE 's/^commit:[[:space:]]*(.*)$/\1/p' "$f" | head -n1)"
        sup="$(sed -nE 's/^supersedes:[[:space:]]*\[(.*)\].*/\1/p' "$f" | head -n1)"
        deps="$(sed -nE 's/^depends_on:[[:space:]]*\[(.*)\].*/\1/p' "$f" | head -n1)"

        [[ -n "$r" ]] || out+="$(basename "$f"): no r: key"$'\n'
        [[ "$r" == "$(basename "$f" | sed -E 's/^R([0-9]{2})-.*/\1/' | sed 's/^0//')" ]] \
          || out+="$(basename "$f"): r: $r does not match its file name"$'\n'
        case "$status" in
          open|blocked) [[ "$commit" == "null" || -z "$commit" ]] || out+="$(basename "$f"): $status but has commit $commit"$'\n' ;;
          applied) [[ "$commit" == "null" || -z "$commit" ]] && out+="$(basename "$f"): applied but no commit"$'\n' ;;
          dropped) [[ "$commit" == "null" || -z "$commit" ]] || out+="$(basename "$f"): dropped but has commit $commit"$'\n' ;;
          *) out+="$(basename "$f"): status '$status' is not open/blocked/applied/dropped"$'\n' ;;
        esac
        if [[ "$status" == "blocked" && -z "$(echo "$deps" | tr -d '[:space:],')" ]]; then
          out+="$(basename "$f"): blocked with no depends_on"$'\n'
        fi
        # every superseded item must exist, in some revision in this log
        local item
        for item in $(echo "$sup" | tr ',' ' '); do
          [[ -z "$item" ]] && continue
          grep -qrF -- "**$item" "$dir/revisions" \
            || out+="$(basename "$f"): supersedes $item, which no revision defines"$'\n'
        done
        # every dependency must exist in this artifact's revision log
        local dep
        for dep in $(echo "$deps" | tr ',' ' '); do
          [[ -z "$dep" ]] && continue
          if [[ "$dep" == R[0-9][0-9] ]]; then
            ls "$dir"/revisions/"$dep"-*.md >/dev/null 2>&1 \
              || out+="$(basename "$f"): depends_on $dep, which no revision defines"$'\n'
          else
            grep -qrF -- "**$dep" "$dir/revisions" \
              || out+="$(basename "$f"): depends_on $dep, which no revision defines"$'\n'
          fi
        done
      done
    fi

    # 4. the index in plan.md matches the folder, one row per revision
    local index=""
    if grep -q '^## Revisions' "$plan"; then
      local rows
      index="$(awk -F'|' '
        /^## Revisions$/{f=1;next}
        /^## /{f=0}
        f && /^\|/{
          id=$2
          gsub(/^[[:space:]]+|[[:space:]]+$/, "", id)
          if (id ~ /^\[R[0-9][0-9]\]\(revisions\//) id=substr(id,2,3)
          status=$(NF-1)
          gsub(/^[[:space:]]+|[[:space:]]+$/, "", status)
          if (id ~ /^R[0-9][0-9]$/) print id " " status
        }' "$plan" | sort)"
      rows="$(printf '%s\n' "$index" | cut -d ' ' -f1)"
      local have
      have="$(find "$dir/revisions" -maxdepth 1 -type f -name 'R[0-9][0-9]-*.md' 2>/dev/null \
              | sed -E 's#.*/R([0-9]{2})-.*#R\1#' | sort)"
      [[ "$rows" == "$have" ]] || out+="$name: ## Revisions index does not match revisions/ (index: $(echo $rows | tr '\n' ' ')| files: $(echo $have | tr '\n' ' '))"$'\n'
    elif [[ -d "$dir/revisions" && -n "$(ls -A "$dir/revisions" 2>/dev/null)" ]]; then
      out+="$name: has revisions but no ## Revisions index"$'\n'
    fi

    # 5. preserve historical references, and verify tracking-table withdrawals
    local w
    for w in $(grep -oE 'Withdrawn — R[0-9]{2}' "$plan" | sed -E 's/.*R([0-9]{2})/\1/' | sort -u); do
      ls "$dir"/revisions/R"$w"-*.md >/dev/null 2>&1 \
        || out+="$name: Withdrawn names R$w, which has no file"$'\n'
    done
    local phase revision rev phases applied rel
    while read -r phase revision; do
      [[ -n "$phase" ]] || continue
      local matches=("$dir"/revisions/"$revision"-*.md)
      if [[ ${#matches[@]} -ne 1 || ! -f "${matches[0]}" ]]; then
        out+="$name: $phase withdrawal has no unique $revision file"$'\n'
        continue
      fi
      rev="${matches[0]}"
      if ! grep -qx 'status: applied' "$rev" || ! grep -qxF "$revision applied" <<< "$index"; then
        out+="$name: $phase withdrawal needs an applied $revision in the index and file"$'\n'
        continue
      fi
      phases="$(awk '/^phases:/{gsub(/[][ ,]+/, " "); print " " $0 " "}' "$rev")"
      if [[ "$phases" != *" $phase "* ]] || ! grep -qE "^- \*\*${revision}\.[0-9]+ — scope · ${phase}\.\*\*" "$rev"; then
        out+="$name: $revision has no scope item for $phase"$'\n'
        continue
      fi
      # The disposable Git fixture owns history. Normal source-tree assertions
      # must also work in a shallow checkout, without claiming history proof.
      if [[ ${2-} == check-withdrawal-history ]]; then
        applied="$(awk '/^commit:/{print $2; exit}' "$rev")"
        rel="${plan#"$root"/}"
        if [[ ! "$applied" =~ ^[[:xdigit:]]{7,64}$ ]] ||
          ! git -C "$root" merge-base --is-ancestor "$applied" HEAD 2>/dev/null ||
          ! git -C "$root" show "$applied:$rel" 2>/dev/null | withdrawn_rows | grep -qxF "$phase $revision" ||
          ! git -C "$root" cat-file -e "$applied^:$rel" 2>/dev/null ||
          git -C "$root" show "$applied^:$rel" 2>/dev/null | withdrawn_rows | grep -qxF "$phase $revision"; then
          out+="$name: $applied does not verify the withdrawal of $phase"$'\n'
        fi
      fi
    done <<< "$(withdrawn_rows "$plan")"
  done
  printf '%s' "$out"
}

# --- (a) this repo satisfies it -------------------------------------------
expect_empty "(a) this repo's plans and revisions satisfy the contract" "$(check_tree "$ROOT")"

# --- (b) a v1 flat plan is a legal resident, never a violation -------------
B="$TMP/legacy"; mkdir -p "$B/docs/plans"
cat > "$B/docs/plans/feat-legacy.md" <<'EOF'
---
type: feat
status: active
created: 2025-01-01
updated: 2025-01-02
---

## Phase tracking

| Phase | Status |
|---|---|
| P1 | Done |
EOF
expect_empty "(b) a flat v1 plan is not a violation" "$(check_tree "$B")"

# --- (c) a directory plan with a sealed log passes ------------------------
C="$TMP/good"; mkdir -p "$C/docs/plans/feat-good/revisions"
cat > "$C/docs/plans/feat-good/plan.md" <<'EOF'
---
type: feat
status: active
created: 2025-01-01
updated: 2025-01-03
---

### P1 — the thing

**Status:** Done
**Done when:** it works.

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
| R01 | 2025-01-02 | amend | P1 | names the label | applied |
| R02 | 2025-01-03 | scope | P2 | drops the export | applied |
EOF
cat > "$C/docs/plans/feat-good/revisions/R01-label.md" <<'EOF'
---
artifact: revision
r: 1
date: 2025-01-02
status: applied
supersedes: []
phases: [P1]
commit: 3a4e9f3
---

## Items

- **R01.1 — amend · P1.** The label names the workspace.
EOF
cat > "$C/docs/plans/feat-good/revisions/R02-drop.md" <<'EOF'
---
artifact: revision
r: 2
date: 2025-01-03
status: applied
supersedes: [R01.1]
phases: [P2]
commit: 3a4e9f4
---

## Items

- **R02.1 — scope · P2.** Withdrawn — R02. The export goes.
EOF
expect_empty "(c) a directory plan with a sealed log passes" "$(check_tree "$C")"

# --- (d) a gap in the numbering is caught ---------------------------------
D="$TMP/gap"; cp -R "$C" "$D"
mv "$D/docs/plans/feat-good/revisions/R02-drop.md" "$D/docs/plans/feat-good/revisions/R03-drop.md"
out="$(check_tree "$D")"
expect_contains "(d) a numbering gap is a violation" "not contiguous at R03" "$out"

# --- (e) an open revision carrying a commit is caught ---------------------
E="$TMP/opencommit"; cp -R "$C" "$E"
sed_i 's/^status: applied$/status: open/' "$E/docs/plans/feat-good/revisions/R01-label.md"
out="$(check_tree "$E")"
expect_contains "(e) an open revision with a commit is a violation" "open but has commit" "$out"

# --- (f) an index that disagrees with the folder is caught ---------------
F="$TMP/index"; cp -R "$C" "$F"
sed_i '/^| R02 /d' "$F/docs/plans/feat-good/plan.md"
out="$(check_tree "$F")"
expect_contains "(f) a stale index is a violation" "index does not match revisions/" "$out"

# --- (g) a supersedes that names nothing is caught -----------------------
G="$TMP/supersedes"; cp -R "$C" "$G"
sed_i 's/^supersedes: \[R01.1\]$/supersedes: [R01.9]/' "$G/docs/plans/feat-good/revisions/R02-drop.md"
out="$(check_tree "$G")"
expect_contains "(g) a dangling supersedes is a violation" "no revision defines" "$out"

# --- (h) a revision-free plan needs no log directory -----------------------
H="$TMP/norevs"; mkdir -p "$H/docs/plans/feat-bare"
cp "$C/docs/plans/feat-good/plan.md" "$H/docs/plans/feat-bare/plan.md"
awk '!/^\| R[0-9]/' "$H/docs/plans/feat-bare/plan.md" > "$H/plan" && mv "$H/plan" "$H/docs/plans/feat-bare/plan.md"
expect_empty "(h) a revision-free plan needs no revisions/" "$(check_tree "$H")"
mkdir "$H/docs/plans/feat-bare/revisions"
expect_empty "(h1) an existing empty revisions/ is valid" "$(check_tree "$H")"
rmdir "$H/docs/plans/feat-bare/revisions"
printf '| R01 | 2025-01-02 | amend | P1 | missing revision | open |\n' >> "$H/docs/plans/feat-bare/plan.md"
out="$(check_tree "$H")"
expect_contains "(h2) an indexed revision without a log is caught" "index does not match revisions/" "$out"

# --- (i) a Withdrawn naming no revision is caught ------------------------
I="$TMP/withdrawn"; cp -R "$C" "$I"
sed_i 's/^\*\*Status:\*\* Done/**Status:** Withdrawn — R07/' "$I/docs/plans/feat-good/plan.md"
out="$(check_tree "$I")"
expect_contains "(i) a withdrawal with no revision is caught" "Withdrawn names R07" "$out"

# Workflow instructions are text, not a harness run. Hold each caller to the
# plan format rule so one gate cannot strand a phase that another gate withdrew.
withdrawal_contract="$ROOT/skills/sassy-plan/references/plan-format.md"
expect_contains "withdrawal requires a sealed exact-phase change" 'a `scope` item targeting that exact phase records its withdrawal' "$(<"$withdrawal_contract")"
expect_contains "withdrawal requires applying history" 'is verifiable as the change that withdrew that phase' "$(<"$withdrawal_contract")"
expect_contains "no vacuous done with every phase withdrawn" 'at least one in-scope phase is `Done` and every in-scope phase is `Done`' "$(<"$withdrawal_contract")"
for caller in sassy-work/SKILL.md sassy-work/references/revision-outcomes.md sassy-ship/SKILL.md sassy-goal/references/check.md sassy-validate/SKILL.md; do
  expect_contains "$caller delegates phase scope to plan format" 'the `sassy-plan` skill'"'s "'`references/plan-format.md`' "$(grep -E 'withdrawal rule|phase completion rule' "$ROOT/skills/$caller")"
done
expect_contains "ship still gates all unproven in-scope Auto rows" 'any in-scope `Auto` row is not `Done` from a passing' "$(<"$ROOT/skills/sassy-ship/SKILL.md")"
expect_contains "an incomplete slice cannot acquire Shipped" 'do not set either `done` or `Shipped`' "$(<"$ROOT/skills/sassy-ship/references/slice.md")"
expect_contains "explicit withdrawn selection stops before branch" 'explicitly names one, report the withdrawal and stop before branch or work' "$(<"$ROOT/skills/sassy-work/SKILL.md")"
check="$ROOT/skills/sassy-goal/references/check.md"
expect_contains "already-merged check keeps the work and ship gates" 'finish the real work/QA and run `sassy-ship` on the recovery branch first' "$(<"$check")"
expect_contains "already-merged check passes the original range to the validator" 'or the verified original delivery range for already-merged recovery' "$(<"$check")"
expect_contains "already-merged check requires original delivery evidence" 'an evidence-only recovery diff is not evidence that the feature shipped' "$(<"$check")"
expect_contains "recovery checks the published head" 'its published head commit must match the recovery checkout' "$(<"$check")"
expect_contains "original delivery must be in the remote base and the recovery head" 'an ancestor of both the refreshed remote base and the recovery head' "$(<"$check")"
expect_contains "already-merged check keeps both PR links and the delivery range" 'Keep both PR links and the original delivery range in Carry-forward' "$(<"$check")"
expect_contains "next slice waits for recovery merge" 'do not start the next slice until that PR merges' "$(<"$check")"
# Delivery and hook instructions are structural assertions, not a live harness run.
close="$ROOT/skills/sassy-goal/references/close.md"
config="$ROOT/skills/sassy-setup/references/config.md"
expect_contains "check watches only an actual open updated PR" 'only for an actual open PR updated by persistence' "$(<"$check")"
expect_contains "check never invents a PR link" 'Never invent a link for PR-less delivery' "$(<"$check")"
expect_contains "close reports actual persistence" 'the actual persistence and delivery' "$(<"$close")"
expect_contains "close watches only an actual open updated PR" 'only for an actual open PR updated by persistence' "$(<"$close")"
expect_contains "no repo reports uncommitted changes" 'uncommitted changes under `none`' "$(<"$close")"
expect_contains "after merge permits observed earlier merge" 'including one already merged when' "$(<"$config")"
expect_contains "before merge requires this run to merge" 'fires only when this run will merge a ready PR' "$(<"$config")"
expect_contains "completed hook not repeated in same run" 'hook already completed in the same run' "$(<"$config")"
expect_contains "hook identity includes PR entry and head" 'same PR, hook entry, and head' "$(<"$config")"
expect_contains "changed head and PR remain distinct" 'A changed head or another PR is a distinct invocation' "$(<"$config")"
expect_contains "workspace hook fan-out is not globally suppressed" 'fan-out track each applicable repo and PR separately' "$(<"$config")"
expect_contains "check branches before PR probes" 'Resolve topology and delivery first.' "$(<"$check")"
expect_contains "check none avoids Git and PR probes" 'do not probe Git, a remote, or a PR' "$(<"$check")"
expect_contains "check direct push avoids PR probes" 'use Git for the direct-push delivery but do not probe a PR' "$(<"$check")"
expect_contains "check none does not invent a range" 'do not invent a range; establish available non-Git evidence' "$(<"$check")"
expect_contains "check does not infer a validator pass" 'stop rather than infer a pass' "$(<"$check")"
expect_contains "check workspace resolves each working repo" 'resolve the applicable delivery path separately for each affected working repo' "$(<"$check")"
expect_contains "close branches before PR probes" 'Resolve topology and delivery before probing.' "$(<"$close")"
expect_contains "close none avoids Git and PR probes" 'do not probe Git, remotes, or PRs' "$(<"$close")"
expect_contains "close direct push avoids PR probes" 'use Git as needed for direct-push delivery, not PR probes' "$(<"$close")"
expect_contains "close workspace resolves each working repo" 'resolve and check each affected working repo' "$(<"$close")"
expect_contains "close keeps PR state gates" 'every earlier applicable PR must be `MERGED`' "$(<"$close")"

# --- (j) the format integer is never a plan key --------------------------
J="$TMP/format"; cp -R "$C" "$J"
sed_i 's/^type: feat$/type: feat\nformat: 2/' "$J/docs/plans/feat-good/plan.md"
out="$(check_tree "$J")"
expect_contains "(j) a format integer is a violation" "declares a format integer" "$out"

# --- (q) optional Sketches reference and plan-targeted link revision --------
Q="$TMP/sketches"; mkdir -p "$Q/docs/plans/feat-ui/sketches" "$Q/docs/plans/feat-ui/revisions"
printf '<!doctype html>\n' > "$Q/docs/plans/feat-ui/sketches/flow.html"
printf 'old\n' > "$Q/docs/plans/feat-ui/sketches/old.html"
cat > "$Q/docs/plans/feat-ui/plan.md" <<'EOF'
---
type: feat
status: active
created: 2026-01-01
updated: 2026-01-02
---

### P1 — the thing

**Status:** Pending
**Done when:** it works.

## Sketches

- [Flow v2](sketches/flow.html) — optional visual aid; not requirements. (R01)

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
| R01 | 2026-01-02 | amend | plan | advances the board link | applied |
EOF
cat > "$Q/docs/plans/feat-ui/revisions/R01-link.md" <<'EOF'
---
artifact: revision
r: 1
date: 2026-01-02
status: applied
supersedes: []
depends_on: []
phases: [plan]
commit: abc1234
---

## Asked

> Use the revised board.

## Items

- **R01.1 — amend · plan.** Replace [old](sketches/old.html) with [Flow v2](sketches/flow.html); the old file stays at `sketches/old.html`.
EOF
expect_empty "(q) optional Sketches reference and plan-targeted link revision pass existing format rules" "$(check_tree "$Q")"

# A first reference-only attachment has no revision at all and still passes.
Q1="$TMP/sketches-first"; mkdir -p "$Q1/docs/plans/feat-first/sketches"
printf '<!doctype html>\n' > "$Q1/docs/plans/feat-first/sketches/flow.html"
cat > "$Q1/docs/plans/feat-first/plan.md" <<'EOF'
---
type: feat
status: active
created: 2026-01-01
updated: 2026-01-02
---

### P1 — the thing

**Status:** Pending
**Done when:** it works.

## Sketches

- [Flow](sketches/flow.html) — optional visual aid; not requirements.

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
EOF
expect_empty "(q1) first reference-only Sketches attachment needs no revision or index row" "$(check_tree "$Q1")"

# --- (k) resolve a goal's child plan without mistaking the goal for a plan
K="$TMP/goal-container"; mkdir -p "$K/docs/plans/feat-goal"
printf '# Goal fixture\n' > "$K/docs/plans/feat-goal/goal.md"
cp -R "$C/docs/plans/feat-good" "$K/docs/plans/feat-goal/01-slice"
sed_i 's/^| R02 /| [R02](revisions\/R02-drop.md) /' "$K/docs/plans/feat-goal/01-slice/plan.md"
expect_empty "(k) a goal container and a slice with a linked revision row are valid" "$(check_tree "$K")"
slice="docs/plans/feat-goal/01-slice"
plan="$slice/plan.md"
rev="$slice/revisions/R02-drop.md"
awk '/^## Revisions$/{print "## Phase tracking\n\n| Phase | Goal | Status |\n|---|---|---|\n| P1 | Label | Done |\n| P2 | Export | Pending |\n"} {print}' "$K/$plan" > "$K/phase-table"
mv "$K/phase-table" "$K/$plan"
git -C "$K" init -q -b main --template= && git init --bare -q --template= "$TMP/goal-origin.git" &&
  git -C "$K" remote add origin "$TMP/goal-origin.git" && git -C "$K" add docs &&
  git -C "$K" -c user.name=Fixture -c user.email=fixture@example.test commit -qm fixture || exit 2
git -C "$K" push -q origin main && git -C "$K" checkout -qb slice-recovery || exit 2
sed_i 's/^| P2 | Export | Pending |$/| P2 | Export | Withdrawn — R02 |/' "$K/$plan"
git -C "$K" -c user.name=Fixture -c user.email=fixture@example.test commit -qm 'apply withdrawal R02' -- "$plan" || exit 2
applying="$(git -C "$K" rev-parse HEAD)"
original="$(git -C "$K" rev-parse HEAD^)"
sed_i "s/^commit: .*/commit: $applying/" "$K/$rev"
git -C "$K" -c user.name=Fixture -c user.email=fixture@example.test commit -qm 'seal withdrawal R02' -- "$rev" || exit 2
seal="$(git -C "$K" rev-parse HEAD)"
expect_empty "(k) a valid nested withdrawal has an applied scope item and a real applying change" "$(check_tree "$K" check-withdrawal-history)"
sed_i 's/^status: applied$/status: open/; s/^commit: .*/commit: null/' "$K/$rev"
expect_contains "(k) a withdrawal cannot use an open revision" 'P2 withdrawal needs an applied R02 in the index and file' "$(check_tree "$K" check-withdrawal-history)"
git -C "$K" restore -- "$rev" || exit 2
sed_i 's/— scope · P2/— scope · P1/' "$K/$rev"
expect_contains "(k) a scope item for a different phase is insufficient" 'R02 has no scope item for P2' "$(check_tree "$K" check-withdrawal-history)"
git -C "$K" restore -- "$rev" || exit 2
sed_i 's/^phases: \[P2\]/phases: [P1]/' "$K/$rev"
expect_contains "(k) a scope item cannot override an inconsistent phase list" 'R02 has no scope item for P2' "$(check_tree "$K" check-withdrawal-history)"
git -C "$K" restore -- "$rev" || exit 2
sed_i "s/^commit: .*/commit: $original/" "$K/$rev"
expect_contains "(k) an ancestor that did not withdraw the phase is insufficient" 'does not verify the withdrawal of P2' "$(check_tree "$K" check-withdrawal-history)"
sed_i "s/^commit: .*/commit: $seal/" "$K/$rev"
expect_contains "(k) seeing the marker at the seal is not proof the seal introduced it" 'does not verify the withdrawal of P2' "$(check_tree "$K" check-withdrawal-history)"
git -C "$K" restore -- "$rev" || exit 2
sed_i '/^| \[R02\]/s/applied/open/' "$K/$plan"
expect_contains "(k) an applied file cannot override an unsealed index" 'P2 withdrawal needs an applied R02 in the index and file' "$(check_tree "$K" check-withdrawal-history)"
rm "$K/$plan"
expect_contains "(k) a malformed slice is not silently skipped" 'feat-goal/01-slice: directory has no plan.md' "$(check_tree "$K")"
# v1: a flat plan has no revisions/ and is still read as a plan.
for f in "$ROOT"/docs/plans/*.md; do
  [[ -f "$f" ]] || continue
  [[ -d "${f%.md}" ]] && { printf 'FAIL (k) %s exists as both a file and a directory\n' "$(basename "$f")"; FAILS=$((FAILS+1)); }
  printf 'ok   (k) %s is a v1 flat plan\n' "$(basename "$f")"
done

# --- (l) a legacy write migrates without a log; its first revision adds one
L="$TMP/migration"; mkdir -p "$L/docs/plans"
git -C "$L" init -q --template=
cp "$B/docs/plans/feat-legacy.md" "$L/docs/plans/feat-legacy.md"
git -C "$L" add docs/plans/feat-legacy.md
mkdir -p "$L/docs/plans/feat-legacy"
git -C "$L" mv docs/plans/feat-legacy.md docs/plans/feat-legacy/plan.md
expect "(l) migration leaves revisions/ absent" "absent" "$([[ -d "$L/docs/plans/feat-legacy/revisions" ]] && echo present || echo absent)"
expect_empty "(l1) migrated plan without a revision is valid" "$(check_tree "$L")"
mkdir "$L/docs/plans/feat-legacy/revisions"
cp "$C/docs/plans/feat-good/revisions/R01-label.md" "$L/docs/plans/feat-legacy/revisions/R01-label.md"
printf '\n## Revisions\n\n| R | Date | Class | Target | Summary | Status |\n|---|---|---|---|---|---|\n| R01 | 2025-01-02 | amend | P1 | label | applied |\n' >> "$L/docs/plans/feat-legacy/plan.md"
expect_empty "(l2) migrated plan with its first revision and index is valid" "$(check_tree "$L")"

# --- (m) split revisions, independent outcomes, interview, and blocked deps --
M="$TMP/split"; mkdir -p "$M/docs/plans/feat-split/revisions"
cat > "$M/docs/plans/feat-split/plan.md" <<'EOF'
---
type: feat
status: active
created: 2026-01-01
updated: 2026-01-04
---

### P1 — the thing

**Done when:** it works.

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
| R01 | 2026-01-02 | amend | P1 | shows the label | applied |
| R02 | 2026-01-02 | scope | P1 | adds export | dropped |
| R03 | 2026-01-03 | amend | P1 | export audit log | blocked |
EOF
cat > "$M/docs/plans/feat-split/revisions/R01-label.md" <<'EOF'
---
artifact: revision
r: 1
date: 2026-01-02
status: applied
supersedes: []
depends_on: []
phases: [P1]
commit: abc1234
---

## Asked

> show the label

## Shared context

> show the label, add export, and keep an audit log

## Items

- **R01.1 — amend · P1.** Shows the label.

## Interview

- **R01-Q1 — keep the label?** Recommendation: yes.
  - Answer: yes.

## Recorded

- Applied in abc1234.
EOF
cat > "$M/docs/plans/feat-split/revisions/R02-export.md" <<'EOF'
---
artifact: revision
r: 2
date: 2026-01-02
status: dropped
supersedes: []
depends_on: []
phases: [P1]
commit: null
---

## Asked

> add export

## Shared context

> show the label, add export, and keep an audit log

## Items

- **R02.1 — scope · P1.** Adds export.

## Interview

- **R02-Q1 — export format?** Recommendation: CSV.
  - Answer: declined; export is out of scope.

## Recorded

- Dropped: the user declined the export.
EOF
cat > "$M/docs/plans/feat-split/revisions/R03-audit.md" <<'EOF'
---
artifact: revision
r: 3
date: 2026-01-03
status: blocked
supersedes: []
depends_on: [R02]
phases: [P1]
commit: null
---

## Asked

> keep an audit log

## Shared context

> show the label, add export, and keep an audit log

## Items

- **R03.1 — amend · P1.** Keeps an audit log on export.

## Interview

- **R03-Q1 — audit scope?** Recommendation: export only.
  - Answer: export only.

## Blocked

- Depends on R02, which was dropped. Ask whether to rescope without export or reconsider R02.
EOF
expect_empty "(m) split revisions with interview, independent outcomes, and a blocked dependency pass" "$(check_tree "$M")"

N="$TMP/split-bad"; cp -R "$M" "$N"
sed_i 's/^depends_on: \[R02\]$/depends_on: []/' "$N/docs/plans/feat-split/revisions/R03-audit.md"
out="$(check_tree "$N")"
expect_contains "(n) a blocked revision with no dependency is caught" "blocked with no depends_on" "$out"

O="$TMP/split-dangling"; cp -R "$M" "$O"
sed_i 's/^depends_on: \[R02\]$/depends_on: [R09]/' "$O/docs/plans/feat-split/revisions/R03-audit.md"
out="$(check_tree "$O")"
expect_contains "(o) a dangling dependency is caught" "depends_on R09, which no revision defines" "$out"

P="$TMP/split-dropped-commit"; cp -R "$M" "$P"
sed_i 's/^commit: null$/commit: abc1234/' "$P/docs/plans/feat-split/revisions/R02-export.md"
out="$(check_tree "$P")"
expect_contains "(p) a dropped revision carrying a commit is caught" "dropped but has commit" "$out"

echo
if [[ "$FAILS" -eq 0 ]]; then echo "all plan-format checks passed"; exit 0; fi
echo "$FAILS failed"; exit 1
