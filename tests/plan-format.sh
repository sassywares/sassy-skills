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

# --- the checker -----------------------------------------------------------
# Prints one line per violation. Empty output means the tree satisfies the
# contract. Deliberately textual: the artifacts are the contract, not code.
check_tree() {
  local root="$1" dir name revs nums plan out=""
  [[ -d "$root/docs/plans" ]] || { echo "no docs/plans"; return; }

  for dir in "$root"/docs/plans/*/; do
    [[ -d "$dir" ]] || continue
    name="$(basename "$dir")"
    plan="$dir/plan.md"
    [[ -f "$plan" ]] || continue   # a goal folder is not a plan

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
    if grep -q '^## Revisions' "$plan"; then
      local rows
      rows="$(awk '/^## Revisions/{f=1;next} f && /^\| R[0-9]/{print $2}' "$plan" | sort)"
      local have
      have="$(find "$dir/revisions" -maxdepth 1 -type f -name 'R[0-9][0-9]-*.md' 2>/dev/null \
              | sed -E 's#.*/R([0-9]{2})-.*#R\1#' | sort)"
      [[ "$rows" == "$have" ]] || out+="$name: ## Revisions index does not match revisions/ (index: $(echo $rows | tr '\n' ' ')| files: $(echo $have | tr '\n' ' '))"$'\n'
    elif [[ -d "$dir/revisions" && -n "$(ls -A "$dir/revisions" 2>/dev/null)" ]]; then
      out+="$name: has revisions but no ## Revisions index"$'\n'
    fi

    # 5. a withdrawal names a revision that exists
    local w
    for w in $(grep -oE 'Withdrawn — R[0-9]{2}' "$plan" | sed -E 's/.*R([0-9]{2})/\1/' | sort -u); do
      ls "$dir"/revisions/R"$w"-*.md >/dev/null 2>&1 \
        || out+="$name: Withdrawn names R$w, which has no file"$'\n'
    done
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

# --- (k) the real plans still resolve to both shapes --------------------
# v2: a directory resolves to <dir>/plan.md, and the file exists.
for d in "$ROOT"/docs/plans/*/; do
  [[ -d "$d" ]] || continue
  [[ -f "$d/plan.md" ]] && { printf 'ok   (k) %s resolves to plan.md\n' "$(basename "$d")"; continue; }
  printf 'FAIL (k) %s is a directory with no plan.md\n' "$(basename "$d")"; FAILS=$((FAILS+1))
done
# v1: a flat plan has no revisions/ and is still read as a plan.
for f in "$ROOT"/docs/plans/*.md; do
  [[ -f "$f" ]] || continue
  [[ -d "${f%.md}" ]] && { printf 'FAIL (k) %s exists as both a file and a directory\n' "$(basename "$f")"; FAILS=$((FAILS+1)); }
  printf 'ok   (k) %s is a v1 flat plan\n' "$(basename "$f")"
done

# --- (l) a legacy write migrates without a log; its first revision adds one
L="$TMP/migration"; mkdir -p "$L/docs/plans"
git -C "$L" init -q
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
