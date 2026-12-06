#!/usr/bin/env bash
# Dogfood behaviour shared by `sassy-dogfood mode:run` and
# `sassy-setup detect.sh --check`: a workspace's default target set, the
# `repo:` refusals, retention counted per bucket, the workspace `recipes:` map,
# and the report path a run files under. Self-contained, offline, bash 3.2.
#
# The run path is prose, not an executable, so a run-prescribed rule is held as
# the exact line in `sassy-dogfood/references/run.md`; everything the checker
# can execute is proven on a throwaway fixture with real directories. The split:
# this file owns the workspace fixtures — the target set, the three `repo:`
# refusals, per-bucket retention (including the legacy flat bucket), the
# `recipes:` map shape, and the prune snippet — while
# `tests/sassy-setup-roster.sh` owns the recipe lint, the map-value cases, and
# the workspace legacy-recipe states (`enabled` on and off, and a finished
# split). A `--check`-only case is not automatically that file's: it stays where
# it was first built.
set -u

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/sassy-dogfood.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; [[ -n "${2:-}" ]] && printf '%s\n' "$2" | sed 's/^/     /'; fails=$((fails + 1)); }

LOCK="$REPO/tests/hash-lock.mjs"
RUN_MD="$REPO/skills/sassy-dogfood/references/run.md"
DOGFOOD_STEPS='## catalog — a search returns products

1. **Do** `true`
   **Expect** exit 0

**Prove it:** step 1'

mkproject() { # mkproject <dir> <config>
  local p="$1"
  mkdir -p "$p/.agents/skills" "$p/.sassywares"
  cp -R "$REPO"/skills/* "$p/.agents/skills/"
  # shellcheck disable=SC2046
  node "$LOCK" "$p/.agents/skills" $(ls "$REPO/skills") > "$p/skills-lock.json"
  git -C "$p" init -q 2>/dev/null
  git -C "$p" remote add origin https://example.invalid/x.git 2>/dev/null
  printf '%s\n' "$2" > "$p/.sassywares/config.yaml"
}

mkworkspace() { # mkworkspace <dir> <config>
  local p="$1" r
  mkproject "$p" "$2"
  # A workspace root is not a repo; nested repos make the topology real.
  rm -rf "$p/.git"
  for r in fe urs api web; do
    mkdir -p "$p/$r"
    git -C "$p/$r" init -q 2>/dev/null
  done
  mkdir -p "$p/.sassywares/workspace"
  cp -R "$REPO/skills/sassy-setup/assets/workspace/." "$p/.sassywares/workspace/"
  cp "$REPO/skills/sassy-setup/assets/snapshot" "$p/.sassywares/workspace/snapshot"
  chmod +x "$p"/.sassywares/workspace/*
  printf '{\n  "name": "fixture",\n  "scripts": {\n    "workspace:branches": "bash .sassywares/workspace/branches",\n    "workspace:pull": "bash .sassywares/workspace/pull"\n  }\n}\n' > "$p/package.json"
}

writerecipe() { # writerecipe <dir> <path>
  mkdir -p "$(dirname "$1/$2")"
  printf '# Dogfood — fixture\n\n%s\n' "$DOGFOOD_STEPS" > "$1/$2"
}

mkruns() { # mkruns <dir> <bucket-prefix> <count>
  local p="$1" prefix="$2" n="$3" i d
  mkdir -p "$p/.sassywares/dogfood/reports/$prefix"
  for ((i = 1; i <= n; i++)); do
    d="$(printf '%s/.sassywares/dogfood/reports/%s202601%02d-1200%02d' "$p" "$prefix" "$i" "$i")"
    mkdir -p "$d/steps" "$d/artifacts"
  done
}

runcheck() { # runcheck <dir> — sets CHECK_OUT/CHECK_RC
  CHECK_OUT="$(bash "$1/.agents/skills/sassy-setup/scripts/detect.sh" --root "$1" --check 2>&1)"
  CHECK_RC=$?
}

count_bucket() { # count_bucket <reports> <repo-or-empty>
  # The same run-id shape the shipped selector uses (`run.md` and the checker's
  # `is_run_id`), so a labelled legacy directory cannot be miscounted: a helper
  # with its own narrower glob would disagree with the rule it is counting.
  local root="$1"
  [[ -n "$2" ]] && root="$1/$2"
  [[ -d "$root" ]] || { printf '0'; return 0; }
  ls -1 "$root" 2>/dev/null \
    | grep -E '^[0-9]{8}-[0-9]{6}(-[A-Za-z0-9][A-Za-z0-9._-]*)?$' \
    | grep -c . || true
}

WS_CFG='git:
  repo: workspace
  remote: origin
  mirror_branch: main
repos:
  fe: main
  urs: main
  api: main
  web: main
dogfood:
  enabled: true'

# (a) The workspace default is every repo whose recipes entry is a path. A
# `false` entry is a recorded decision and a repo with no entry is simply not
# dogfooded: neither is run, neither is a rollup line, and neither is drift.
A="$TMP/a"; mkworkspace "$A" "$WS_CFG"
printf '  recipes:\n    fe: docs/dogfood/fe.md\n    urs: false\n' >> "$A/.sassywares/config.yaml"
writerecipe "$A" docs/dogfood/fe.md
runcheck "$A"
if [[ "$CHECK_RC" -eq 0 ]] \
   && ! printf '%s' "$CHECK_OUT" | grep -q 'drift:' \
   && printf '%s' "$CHECK_OUT" | grep -q 'dogfood.recipes.urs: false (deliberately not dogfooded)' \
   && printf '%s' "$CHECK_OUT" | grep -q "dogfood.recipes has no entry for 'api'" \
   && ! printf '%s' "$CHECK_OUT" | grep -q "no entry for 'fe'" \
   && grep -Fq 'The default covers **every repo whose `dogfood.recipes` entry is a path**' "$RUN_MD" \
   && grep -Fq 'a repo declared `false`, or absent from the map, is not run and is not a failure, and it is not a rollup line' "$RUN_MD"; then
  pass "(a) the workspace default is every path entry; false and unmapped are not run"
else fail "(a) the workspace default is every path entry; false and unmapped are not run" "rc=$CHECK_RC
$CHECK_OUT"; fi

# (b1–b3) The three `repo:` refusals are literal text: an unknown name, a name
# declared false, and an empty set. A fallback to all repos would pass a grep
# for "not a repo" by luck, so each sentence is matched whole.
B="$TMP/b"; mkworkspace "$B" "$WS_CFG"
printf '  recipes:\n    fe: docs/dogfood/fe.md\n    urs: false\n' >> "$B/.sassywares/config.yaml"
writerecipe "$B" docs/dogfood/fe.md
if grep -Fq 'repo:<name> is not a repo with a recipe — fe, urs have one.' "$RUN_MD"; then
  pass "(b1) an unknown repo: name is refused with the prescribed line"
else fail "(b1) an unknown repo: name is refused with the prescribed line" "run.md no longer carries the refusal"; fi
if grep -Fq 'repo:<name> is declared false — it is deliberately not dogfooded; change its recipes: entry, or run another repo.' "$RUN_MD"; then
  pass "(b2) a false repo: name is refused with its decision, not 'missing'"
else fail "(b2) a false repo: name is refused with its decision, not 'missing'" "run.md no longer carries the false refusal"; fi
if grep -Fq 'no repo in this workspace is dogfooded — dogfood.recipes maps none of repos: to a path.' "$RUN_MD"; then
  pass "(b3) an empty target set is refused with the prescribed line"
else fail "(b3) an empty target set is refused with the prescribed line" "run.md no longer carries the empty-set refusal"; fi
# (b4) All three stops happen before §2 opens a directory. The assertion is the
# order in `run.md` itself: each refusal line sits above the `## 2.` heading
# that owns `<reports>/<repo>/<run-id>/`, so nothing a refused target does can
# create one. A plain `[[ ! -d reports ]]` after a `--check` would be vacuous —
# the check creates nothing whether the rule holds or not.
b4_last_refusal="$(awk '/not a repo with a recipe|is declared false|no repo in this workspace is dogfooded/ { n = NR } END { print n + 0 }' "$RUN_MD")"
b4_section2="$(awk '/^## 2\./ { print NR; exit }' "$RUN_MD")"
if grep -Fq 'stops **before any run starts**' "$RUN_MD" \
   && grep -Fq 'The invocation owns exactly one directory per repo it runs' "$RUN_MD" \
   && [[ -n "$b4_section2" ]] && (( b4_last_refusal > 0 && b4_last_refusal < b4_section2 )) \
   && [[ ! -d "$B/.sassywares/dogfood/reports" ]]; then
  pass "(b4) a refused target stops before §2 and leaves no report directory"
else fail "(b4) a refused target stops before §2 and leaves no report directory" "run.md no longer stops before §2, or the fixture grew a reports directory: refusal@${b4_last_refusal:-none} section2@${b4_section2:-none}"; fi

# (c) Retention is per bucket and only for buckets a run can touch. Exactly at
# quota is silent, over quota names that bucket, and a `false` or unmapped
# repo's bucket is neither counted nor pruned. The check never deletes, so the
# directories are still there afterwards.
C="$TMP/c"; mkworkspace "$C" "$WS_CFG"
printf '  recipes:\n    fe: docs/dogfood/fe.md\n    web: docs/dogfood/web.md\n    urs: false\n' >> "$C/.sassywares/config.yaml"
writerecipe "$C" docs/dogfood/fe.md; writerecipe "$C" docs/dogfood/web.md
mkruns "$C" "" 10; mkruns "$C" "fe/" 11; mkruns "$C" "web/" 10; mkruns "$C" "urs/" 11; mkruns "$C" "api/" 11
runcheck "$C"
C_REPORTS="$C/.sassywares/dogfood/reports"
if [[ "$CHECK_RC" -eq 0 ]] \
   && ! printf '%s' "$CHECK_OUT" | grep -q 'drift:' \
   && printf '%s' "$CHECK_OUT" | grep -q 'dogfood.reports/fe holds 11 runs' \
   && ! printf '%s' "$CHECK_OUT" | grep -q 'dogfood.reports/web holds' \
   && ! printf '%s' "$CHECK_OUT" | grep -q 'dogfood.reports/urs holds' \
   && ! printf '%s' "$CHECK_OUT" | grep -q 'dogfood.reports/api holds' \
   && ! printf '%s' "$CHECK_OUT" | grep -q 'dogfood.reports holds' \
   && [[ "$(count_bucket "$C_REPORTS" '')" -eq 10 ]] \
   && [[ "$(count_bucket "$C_REPORTS" fe)" -eq 11 ]] \
   && [[ "$(count_bucket "$C_REPORTS" web)" -eq 10 ]] \
   && [[ "$(count_bucket "$C_REPORTS" urs)" -eq 11 ]] \
   && [[ "$(count_bucket "$C_REPORTS" api)" -eq 11 ]] \
   && grep -Fq 'Retention is per repo, never per workspace' "$RUN_MD" \
   && grep -Fq 'A repo the invocation did not run is never measured' "$RUN_MD"; then
  pass "(c) keep is per bucket: exactly-at-quota silent, over named, false/unmapped untouched"
else fail "(c) keep is per bucket: exactly-at-quota silent, over named, false/unmapped untouched" "rc=$CHECK_RC
$CHECK_OUT"; fi

# (d) The map is one map, never one value: a scalar `recipes:` is a hard stop
# naming the shape to write, not a path a run would silently follow.
D="$TMP/d"; mkworkspace "$D" "$WS_CFG"
printf '  recipes: docs/dogfood.md\n' >> "$D/.sassywares/config.yaml"
runcheck "$D"
if [[ "$CHECK_RC" -ne 0 ]] && printf '%s' "$CHECK_OUT" | grep -q "dogfood.recipes 'docs/dogfood.md' is one value — write a map keyed by repo"; then
  pass "(d) a scalar workspace recipes: is drift naming the map shape"
else fail "(d) a scalar workspace recipes: is drift naming the map shape" "rc=$CHECK_RC
$CHECK_OUT"; fi

# (e) A workspace's flat `reports/<run-id>/` bucket is legacy: a run now files
# `reports/<repo>/<run-id>/`, so the flat bucket stays loud instead of being
# skipped like a repo that is not dogfooded. It is counted and named, and the
# path is the run's identity in both topologies.
E="$TMP/e"; mkworkspace "$E" "$WS_CFG"
printf '  recipes:\n    fe: docs/dogfood/fe.md\n    urs: false\n' >> "$E/.sassywares/config.yaml"
writerecipe "$E" docs/dogfood/fe.md
mkruns "$E" "" 11; mkruns "$E" "fe/" 2
runcheck "$E"
if [[ "$CHECK_RC" -eq 0 ]] \
   && ! printf '%s' "$CHECK_OUT" | grep -q 'drift:' \
   && printf '%s' "$CHECK_OUT" | grep -q 'dogfood.reports holds 11 runs' \
   && ! printf '%s' "$CHECK_OUT" | grep -q 'dogfood.reports/fe holds' \
   && grep -Fq '<reports>/<repo>/<run-id>/' "$RUN_MD" \
   && grep -Fq '<reports>/<run-id>/' "$RUN_MD"; then
  pass "(e) a legacy flat bucket is still reported in a workspace, and the path is identity"
else fail "(e) a legacy flat bucket is still reported in a workspace, and the path is identity" "rc=$CHECK_RC
$CHECK_OUT"; fi

# (f) A run id is the 15-character clock plus an optional legacy `-<label>`.
# Older releases wrote `20261204-215042-messages`, and the documented prune must
# count it as one run and delete it when it is the oldest. `current` is the
# bucket's oldest name, over quota, so the "never the run being written" guard is
# the only thing that keeps it: delete the guard and it goes first. The snippet
# is read out of `run.md` and executed, so dropping the label from its selector
# leaves the labelled directory behind and this case fails too.
F="$TMP/f"; FBUCKET="$F/reports"; mkdir -p "$FBUCKET"
for fname in 20251201-120001-messages 20260101-120001 20260102-120002 20260103-120003 \
             20260104-120004 20260105-120005 20260106-120006 20260107-120007 \
             20260108-120008 20260109-120009 20260110-120010 20260111-120011-od; do
  mkdir -p "$FBUCKET/$fname/steps" "$FBUCKET/$fname/artifacts"
done
prune_snippet="$(awk '
  /^```bash$/ { inblock=1; block=""; next }
  inblock && /^```$/ { if (block ~ /ids=\$\(ls -1/) { printf "%s", block; exit } inblock=0; next }
  inblock { block=block $0 "\n" }
' "$RUN_MD")"
if [[ -n "$prune_snippet" ]]; then
  prune_body="$(printf '%s\n' "$prune_snippet" | tail -n +2)"
  bucket="$FBUCKET" keep=10 current='20260101-120001' bash -c "$prune_body"
fi
fdirs="$(find "$FBUCKET" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l | tr -d ' ')"
if [[ -n "$prune_snippet" ]] \
   && grep -Fq '^[0-9]{8}-[0-9]{6}(-[A-Za-z0-9][A-Za-z0-9._-]*)?$' "$RUN_MD" \
   && grep -Fq 'A new run never writes a label.' "$RUN_MD" \
   && [[ ! -d "$FBUCKET/20251201-120001-messages" ]] \
   && [[ ! -d "$FBUCKET/20260102-120002" ]] \
   && [[ -d "$FBUCKET/20260101-120001" ]] \
   && [[ -d "$FBUCKET/20260111-120011-od" ]] \
   && [[ "$fdirs" -eq 10 ]]; then
  pass "(f) the documented prune counts a labelled run as one and removes it oldest-first"
else fail "(f) the documented prune counts a labelled run as one and removes it oldest-first" "snippet=$([[ -n "$prune_snippet" ]] && echo found || echo missing) dirs=$fdirs
$(ls -1 "$FBUCKET" 2>/dev/null)"; fi

(( fails == 0 )) && echo "all passed" || { echo "$fails failed"; exit 1; }
