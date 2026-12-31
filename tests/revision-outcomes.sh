#!/usr/bin/env bash
# Offline contract for starcrew-work's revision scheduler: one scheduler for
# gate-accepted and resumed revisions, default one revision per worker, tiny
# ordinary 2-3 exception, hard cap 3, deterministic ready waves and disjoint
# scopes, dependency eligibility, per-item outcomes, applying commit before a
# single seal checkpoint, safe fail-closed resume, and goal document-only.
# Also generates a 20-revision trace and fault-injects rule violations.
# --scaffold builds a disposable Git fixture and HARNESS.md for manual harness
# QA; this script never executes a harness or claims those conversations ran.
set -uo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd -P)

if [[ ${1:-} == --scaffold ]]; then
  [[ $# == 2 && ! -e $2 ]] || { echo 'usage: tests/revision-outcomes.sh --scaffold <new dir>' >&2; exit 2; }
  out=$2
  mkdir -p "$out"
  project="$out/project"
  origin="$out/origin.git"
  git init -q --bare --initial-branch=main "$origin"
  git init -q --initial-branch=main "$project"
  git -C "$project" config user.name Fixture
  git -C "$project" config user.email fixture@example.invalid
  git -C "$project" remote add origin "$origin"
  mkdir -p "$project/.sassywares" "$project/src" \
    "$project/docs/plans/feat-revision-dispatch/revisions" \
    "$project/docs/goals/feat-goal/revisions"
  printf 'README\n' > "$project/README.md"
  printf 'export const seed = 0\n' > "$project/src/a.ts"
  printf 'artifacts:\n  plans: docs/plans\ngoals: docs/goals\ngit:\n  repo: origin\n  base_map:\n    "*": main\ncommit:\n  branch: new\nworktrees:\n  enabled: false\n' \
    > "$project/.sassywares/config.yaml"
  # The plan the fixture uses, with status/Done when and 20 open revisions.
  {
    cat <<'PLAN'
---
type: feat
status: active
created: 2026-01-01
updated: 2026-01-20
---

### P1 — dispatch fixture

**Review:** logic
**Status:** Done
**Done when:** fixture work is complete.

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
PLAN
    for n in $(seq 1 20); do
      id=$(printf 'R%02d' "$n")
      printf '| %s | 2026-01-02 | amend | P1 | fixture change %s | open |\n' "$id" "$id"
    done
  } > "$project/docs/plans/feat-revision-dispatch/plan.md"
  for n in $(seq 1 20); do
    id=$(printf 'R%02d' "$n")
    if (( n <= 3 )); then
      dep='[]'
      status='open'
      extra=''
      if (( n == 1 )); then dep='[]'; extra='- **R01.1 — amend · P1.** One tiny edit.\n- **R01.2 — amend · P1.** Another tiny edit.'; fi
    else
      dep='[R01]'
      status='open'
      extra=''
      if (( n % 4 == 0 )); then extra="- **$id.1 — gap · P1.** Item for $id."; fi
    fi
    {
      printf -- '---\nartifact: revision\nr: %d\ndate: 2026-01-02\nstatus: %s\nsupersedes: []\nphases: [P1]\ncommit: null\nconfirmed: true\ndepends_on: %s\n---\n\n' "$n" "$status" "$dep"
      printf '## Asked\n\n> fixture change %s\n\n## Items\n\n' "$id"
      printf '%b\n\n' "${extra:-"- **$id.1 — amend · P1.** Fixture change."}"
      printf '## Recorded\n'
    } > "$project/docs/plans/feat-revision-dispatch/revisions/$id-fixture.md"
  done
  cat > "$project/docs/goals/feat-goal/goal.md" <<'GOAL'
---
type: goal
status: active
created: 2026-01-01
updated: 2026-01-02
---

## Revisions

| R | Date | Class | Slices | Summary | Status |
|---|------|-------|--------|---------|--------|
| R01 | 2026-01-02 | amend | - | document-only goal change | open |
GOAL
  cat > "$project/docs/goals/feat-goal/revisions/R01-goal-fixture.md" <<'GREV'
---
artifact: revision
r: 1
date: 2026-01-02
status: open
supersedes: []
phases: []
commit: null
confirmed: true
depends_on: []
---

## Asked

> document-only goal amendment

## Items

- **R01.1 — amend.** Goal amendments stay document-only and never become a worker queue.
GREV
  git -C "$project" add -A
  git -C "$project" commit -q -m 'fixture: initial dispatch plan'
  cat > "$out/HARNESS.md" <<'HARNESS'
# Manual harness QA — revision scheduling

This is a disposable fixture, not proof that harness QA ran. Exercise the real
skills from this repo against `project/`.

- One coherent revision per worker by default: with R01/R02 accepted, confirm
  the default is one revision per implementing worker unless the tiny ordinary
  same-area exception applies.
- Tiny ordinary batch (2–3 max): let R01 + R02 share one worker brief only when
  tiny, ordinary, low-risk, same area, dependency-free and non-conflicting, with
  per-revision and per-item results. A fourth revision must be rejected from the
  brief; never bundle high, uncertain, unbounded, or large revisions.
- Hard cap 3 on any revision worker/fix brief: a focused-review fix brief stays
  inside its own unit and never pulls in another revision unit.
- Deterministic ready waves: accepted pending revisions run after landing, with
  at most 8 parallel worker tasks; a dependent waits until its prerequisite's
  applying commit and seal exist. Prepare overlapping or unknown write scopes
  and verify the scheduler runs those tasks serially; prepare disjoint scopes
  and verify safe parallel leaf dispatch, or sequential complete units when the
  harness cannot coordinate independent leaf agents.
- Scope reservation and worker boundaries: each brief names its write scope and
  forbids plan/revision edits, staging/committing, and a new worktree per
  revision.
- Apply first, then seal: verify the applying commit lands before the single
  seal edit checkpoint naming its actual hash; no self-hash and no new status
  or frontmatter. Interrupt after the applying commit and before the seal, then
  resume: the work is not reapplied and the seal is completed. Interrupt with
  unreconcilable bytes and verify fail-closed reporting; never seal a failure
  or include unowned edits.
- Independent progress and holds: make one revision fail and watch independent
  safe work proceed while its dependents/scope wait, failures stay open and
  unsealed, and outcomes are reported per revision and per item.
- Existing gates and phase selector: accepted pending revisions against an
  otherwise Done phase run when selected; phase commit/code-approval/QA gates
  stand; mode:ship does not auto-ship over unresolved selected work.
- Re-entry after every boundary: after a phase boundary commit, verify the
  scheduler runs before any mode:phase gate, next phase, or end gate; a Done
  phase carrying accepted pending revisions is selected and its initial content
  is preserved, never double-implemented. Accepted plan-only pending revisions
  on resume are persisted with the same apply-before-seal order and no cycle.
- git.repo topology: verify none cannot apply, seal, or unblock and preserves
  the no-persistence stop; workspace seals only after every affected repo
  commit plus the root snapshot, naming a missing snapshot script as blocker.
- Goal revisions are document-only through starcrew-goal mode:next/check and slice
  plans, never dispatched by starcrew-work as workers.
- Non-revision QA/findings keep their existing safe batching; revision rules do
  not narrow them. No second QA cycle and no extra focused-review budget.
HARNESS
  exit 0
fi

TMP=$(mktemp -d "${TMPDIR:-/tmp}/sassy-revision-outcomes.XXXXXX")
trap 'rm -rf "$TMP"' EXIT
FAILS=0

pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1" >&2; FAILS=$((FAILS + 1)); }
check() { # description, command status
  if [[ $2 == 0 ]]; then pass "$1"; else fail "$1"; fi
}
contains() { # description, file, literal
  if grep -Fq -- "$3" "$2"; then pass "$1"; else fail "$1 (missing: $3 in $2)"; fi
}
not_contains() { # description, file, literal
  if grep -Fq -- "$3" "$2"; then fail "$1 (unexpected: $3 in $2)"; else pass "$1"; fi
}

# ---------------------------------------------------------------------------
# Text contract across the scheduler, callers, docs, and project rules.
# ---------------------------------------------------------------------------
W=$ROOT/skills/starcrew-work/SKILL.md
R=$ROOT/skills/starcrew-work/references/revision-outcomes.md
C=$ROOT/skills/starcrew-cycle/references/corrections.md
CS=$ROOT/skills/starcrew-cycle/SKILL.md
RF=$ROOT/skills/starcrew-plan/references/revision-format.md
GUIDE=$ROOT/docs/reference.md
CONCEPTS=$ROOT/docs/concepts.md
AGENTS=$ROOT/AGENTS.md
GOALREV=$ROOT/skills/starcrew-goal/references/revise.md
GOALNEXT=$ROOT/skills/starcrew-goal/references/next.md
GOALCHECK=$ROOT/skills/starcrew-goal/references/check.md

contains 'work body points at the one scheduler reference' "$W" 'references/revision-outcomes.md'
contains 'work scheduler covers accepted and resumed revisions' "$W" 'one scheduler for both newly accepted revisions at a gate and already-open confirmed revisions found on resume'
contains 'work default one coherent revision per worker' "$R" 'Default is one coherent confirmed code-reaching revision per implementing worker/unit.'
contains 'work explicit tiny exception 2-3' "$R" 'Explicit tiny-batch exception: 2–3 revisions, never more.'
contains 'work hard cap 3 on revision brief' "$R" 'Hard cap of 3 revisions on any revision worker brief.'
contains 'work cap revisions not items' "$R" 'This caps revisions, not the items inside one revision'
contains 'work never bundles high uncertain unbounded' "$R" 'Never bundle an unbounded, high-risk, or uncertain-risk revision with any other revision'
contains 'work fix brief cannot pull other units' "$R" 'Never use a fix brief to add revisions from another unit'
contains 'work non-revision batching unchanged' "$R" 'Non-revision batching is not narrowed.'
contains 'work one scheduler for gate and resume' "$R" 'One scheduler, two entry points.'
contains 'work only executable confirmed runs' "$R" 'Only executable revisions run.'
contains 'work blocked dropped unconfirmed never run' "$R" '`confirmed: false`, `blocked`, and `dropped` revisions are never dispatched, never applied, and never sealed.'
contains 'work dependency requires applied seal and commit' "$R" 'A `depends_on` revision or item is satisfied only once that prerequisite is sealed `applied` in this artifact'
contains 'work goal revisions not worker queue' "$R" 'Goal revisions are not a worker queue.'
contains 'work stage and land first' "$R" 'Stage and land first.'
contains 'work no auto-ship over unresolved selected work' "$R" '`mode:ship` never enters close-out while selected work is unresolved'
contains 'work runs accepted revisions against Done phases' "$R" 'A pending revision targeting the selected phase still runs when that phase is `Done`'
contains 'work Done phase selection explicit' "$R" 'A `Done` phase is selected for revision work whenever it carries an executable pending revision'
contains 'work deterministic ready waves max 8' "$R" 'at most the existing ceiling of 8 parallel worker tasks'
contains 'work proves disjoint repo-relative scopes' "$R" 'Prove disjoint write scopes before parallelizing.'
contains 'work scope includes tests generated shared side effects' "$R" 'including tests, fixtures, generated files, lockfiles, snapshots, migrations, and shared side effects'
contains 'work unknown or overlapping runs serial' "$R" 'Unknown scope, overlapping scope, or a shared side effect means those tasks run serially'
contains 'work bounded scout evidence' "$R" 'Use compact bounded `scout` evidence when the revision text does not establish the scope; never run a broad discovery pass.'
contains 'work independent leaf wave or sequential fallback' "$R" 'If the harness cannot coordinate independent leaf agents in parallel or scoped proof cannot be obtained, run complete units sequentially.'
contains 'work worker boundary plan/revision no mutation' "$R" 'No worker mutates `plan.md`, `goal.md`, `revisions/`, or other plan/revision files; no worker stages or commits; no worker creates a worktree per revision.'
contains 'work existing review budget preserved' "$R" 'no unit gets more than the original focused-correction budget'
contains 'work no second QA cycle' "$R" 'Never add a second QA cycle'
contains 'work exact attribution only' "$R" 'Exact attribution only.'
contains 'work applying commit first' "$R" 'Applying commit first.'
contains 'work seal edit checkpoint actual hash' "$R" 'Then one seal edit checkpoint.'
contains 'work no new status or frontmatter' "$R" 'Do not invent a new status or frontmatter key'
contains 'work resume never reapply committed work' "$R" 'If a unique applying commit matching this path and revision exists and its attributable content matches, do not reapply or redispatch the work'
contains 'work resume fail closed' "$R" 'fail closed: stop that revision, report the exact inconsistency and leave the tree untouched.'
contains 'work per-revision per-item report' "$R" 'The structured report returns each revision'\''s outcome separately, each item'\''s outcome when the revision has items or shared a worker'
contains 'work no auto-ship phrasing in body' "$W" 'do not auto-ship'
contains 'work keeps focused-corrections batch phrase' "$W" 'compatible approved bounded fixes share one worker dispatch while each revision keeps its own record and result'
contains 'work goal not worker queue wording' "$W" 'never a `starcrew-work` worker queue'
contains 'cycle corrections defer revision units to scheduler' "$C" 'Revision units come from the scheduler.'
contains 'cycle corrections hard cap fix brief' "$C" 'No revision worker brief — implementing or fix — may carry more than three revisions'
contains 'cycle corrections cap revisions not items' "$C" 'this caps revisions only, so one coherent revision with four or more items remains one unit'
contains 'cycle corrections non-revision batching unchanged' "$C" 'Non-revision findings and QA corrections keep the batching rules here unchanged,'
contains 'cycle body owns cap note' "$CS" '3 revisions per revision worker or fix brief, not items'
contains 'cycle body sole tiny-batch owner' "$CS" 'starcrew-work` is the sole tiny-batch grouping owner'
contains 'revision format dependency applied commit seal' "$RF" 'its `applied` seal, applying commit, and (for an item ID) that item'\''s applied outcome exist'
contains 'revision format apply then seal checkpoint' "$RF" 'Apply the verified successful revision'\''s exact attributable content first in an applying commit'
contains 'revision format no self hash' "$RF" 'A file cannot carry the hash of the commit that writes it'
contains 'revision format resume fail closed' "$RF" 'fail closed and report instead of reapplying or guessing'
contains 'revision format goal document only' "$RF" 'Goal revisions are document-only through `starcrew-goal`'\''s modes and slice plans, never scheduled as a worker queue.'
contains 'goal revise document-only no queue' "$GOALREV" 'Queue a goal revision as worker work.'
contains 'goal next routes via slice plan' "$GOALNEXT" 'never `goal.md`'\''s log directly'
contains 'goal check document-only no queue' "$GOALCHECK" 'never to a `goal.md` worker queue'
if awk '/^## What it may not do/{f=1;next} /^## /{f=0} f' "$GOALREV" | grep -Fq 'Queue a goal revision as worker work.'; then
  pass 'goal revise prohibition anchored under What it may not do'
else
  fail 'goal revise prohibition anchored under What it may not do'
fi

contains 'reference guide scheduler default and cap' "$GUIDE" 'one coherent revision per worker by default, a tiny 2–3 ordinary low-risk same-area exception, and a hard cap of 3 on any revision worker brief'
contains 'reference guide apply and seal checkpoint' "$GUIDE" 'an applying commit first marked with the artifact path and revision ID, then one seal edit checkpoint referencing its actual hash'
contains 'reference guide no auto-ship unresolved selected' "$GUIDE" '`mode:ship` never auto-ships over unresolved selected work'
contains 'reference guide goal not worker queue' "$GUIDE" 'Goal amendments stay document-only through `starcrew-goal` and slice plans, never a worker queue.'
contains 'concepts revision scheduling term' "$CONCEPTS" '## Revision scheduling'
contains 'concepts hard cap' "$CONCEPTS" 'A hard cap of 3 revisions applies to every revision worker brief'
contains 'concepts seal after apply' "$CONCEPTS" 'For code-reaching and plan-only work the applying commit lands first without the seal, then the seal edit names that actual commit as its checkpoint'
contains 'AGENTS scheduling rule' "$AGENTS" 'Revision scheduling is one deterministic path.'
contains 'AGENTS hard cap' "$AGENTS" 'with a hard cap of 3 revisions on any revision worker or fix brief'
contains 'AGENTS apply seal resume' "$AGENTS" 'applying commit first marked with artifact path plus revision ID, then one seal checkpoint naming its actual hash and current confirmed lines'
contains 'AGENTS goal document-only' "$AGENTS" 'Goal revisions stay document-only through `starcrew-goal` and slice plans, never a worker queue.'
contains 'AGENTS names durable test' "$AGENTS" 'bash tests/revision-outcomes.sh'
# Existing focused-correction and revision contracts still intact.
contains 'work re-enters after boundary before gate or next phase' "$W" 'Re-enter the scheduler immediately after the boundary commit'
contains 'work boundary re-entry ordering explicit' "$W" 'before any `mode:phase` gate below, before moving to the next phase or the end gate'
contains 'work boundary preserves initial phase content' "$W" 'preserves it, never double-implemented by the later revision'
contains 'work plan-only accepted pending persisted on resume' "$W" 'accepted plan-only pending revisions on resume are persisted too rather than stranded'
contains 'work plan-only apply then seal no cycle' "$W" 'Commit exactly that revision'\''s plan hunks as the applying commit, then make the single seal edit checkpoint'
contains 'work none topology never seals' "$W" '`none` cannot commit, never falsely seals or unblocks and keeps the no-persistence stop'
contains 'work workspace topology complete delivery' "$W" 'workspace` requires every affected repo'\''s applying commit plus the root snapshot via the existing format before sealing'
contains 'work pre-dispatch scope and stage safety' "$W" 'checks the reserved scope and stage/index are safe before dispatch'
contains 'work dirty residue holds only affected while independent proceeds' "$W" 'hold its revision, dependents, and overlapping or unknown scopes without discarding user edits, let independent safe work proceed'
contains 'work resume path plus revision identity' "$W" 'path+revision identity, treating a clean never-started revision as normal'
contains 'work shared metadata does not leak' "$W" 'shared plan/index metadata commits only that revision'\''s own record'
contains 'scheduler re-enter after every boundary' "$R" 'Re-enter after every boundary.'
contains 'scheduler re-enter before mode phase gate or end gate' "$R" 'before any `mode:phase` gate, before moving to the next phase or the end gate in `mode:ship`'
contains 'scheduler Done phase selected with pending revision' "$R" 'A `Done` phase is selected for revision work whenever it carries an executable pending revision'
contains 'scheduler initial phase preserved no double implementation' "$R" 'The initial phase cycle builds that phase'\''s content once and preserves it'
contains 'scheduler plan-only pending resume persisted' "$R" 'an accepted plan-only pending revision found on resume is persisted there too'
contains 'scheduler sole tiny-batch owner' "$R" '`starcrew-work` is the sole tiny-batch grouping owner'
contains 'scheduler hard cap revisions not items' "$R" 'This caps revisions, not the items inside one revision'
contains 'scheduler non-revision high-risk batches unaffected' "$R" 'including compatible same-risk high-risk or uncertain batches'
contains 'scheduler parallel harness reference cited' "$R" 'per the `starcrew-setup` skill'\''s `references/harness.md`'
contains 'scheduler leaf worker never reviewer' "$R" 'never let an implementing or fix worker act as its reviewer'
contains 'scheduler reserved scope stage index checked' "$R" 'Before dispatching any worker, verify its reserved write scope has no unowned or pre-existing dirty edits and the stage/index is safe'
contains 'scheduler scoped review fix while siblings edit' "$R" 'A reviewer or fix brief reviews and fixes only its own unit'\''s scoped paths, hunks, and diff even while unrelated units have edited other scopes.'
contains 'scheduler failure dirty isolation' "$R" 'While a failed worker'\''s residue or a dirty scope exists, hold that revision, its dependents, and every overlapping or unknown scope'
contains 'scheduler global unknown write can stop' "$R" 'An unexpected global change or unknown write can stop that scope or the run when attribution is not proven safe.'
contains 'scheduler shared metadata no leak' "$R" 'Shared document-only metadata cannot leak unrelated records'
contains 'scheduler plan-only same order no cycle' "$R" 'Plan-only revisions use the same order.'
contains 'scheduler plan-only starcrew-plan authority' "$R" '`starcrew-plan` remains the sole authority for approved document edits'
contains 'scheduler none topology no commit no unblock' "$R" 'Never mark a revision `applied`/sealed or unblock a dependent; keep it open and unsealed'
contains 'scheduler workspace complete attributable delivery' "$R" 'A revision may be sealed only after the complete attributable delivery exists: every affected repo'\''s applying commit and the required root snapshot.'
contains 'scheduler workspace snapshot blocker named' "$R" 'A missing snapshot script, failed repo commit, or failed snapshot is a named blocker'
contains 'scheduler resume path and revision match' "$R" 'Match applying commits by artifact path plus revision identity, never by bare `R<nn>` alone'
contains 'scheduler clean never-started normal' "$R" 'Clean and never started is normal.'
contains 'scheduler ignores unrelated artifact same-ID on clean resume' "$R" 'A commit for the same `Rxx` under another artifact path is ignored for an otherwise clean never-started revision'
contains 'scheduler holds only inconclusive selected evidence' "$R" 'Hold only when the selected revision'\''s own evidence is inconclusive or mismatched'
contains 'scheduler blocked retains its state' "$R" 'a `blocked` revision retains its `blocked` state and is not sealed by the executor'
not_contains 'scheduler no blocked-stays-open contradiction' "$R" 'blocked, or held revision stays open and unsealed'
contains 'revision format plan-only order no cycle' "$RF" 'Plan-only revisions follow the same order without a cycle.'
contains 'revision format starcrew-plan sole authority' "$RF" '`starcrew-plan` remains the sole authority for approved document edits'
contains 'revision format shared metadata no leak' "$RF" 'cannot leak another revision'\''s record'
contains 'revision format path and revision scope' "$RF" 'matching commits to the artifact path plus revision identity, never bare `R<nn>` alone'
contains 'revision format clean never-started normal' "$RF" 'a clean never-started revision with no applying commit is normal, not a hold'
contains 'revision format goal apply-before-seal' "$GOALREV" 'seal `applied` in the single follow-up seal checkpoint naming that actual applying commit'
contains 'revision format plan-only seal no double edit' "$RF" 'the document-body edit itself landed in the applying commit'
contains 'reference guide boundary re-entry' "$GUIDE" 'Re-enter the scheduler immediately after each phase boundary commit before any gate, next phase, or end gate'
contains 'reference guide topology and plan-only resume' "$GUIDE" 'Plan-only revisions use the same apply-before-seal ordering without a cycle'
contains 'reference guide failure isolation' "$GUIDE" 'failed or dirty residue holds only its revision, dependents, and overlapping or unknown scopes without discarding user edits'
contains 'reference guide parallel harness reference cited' "$GUIDE" '`references/harness.md`'
contains 'concepts boundary re-entry' "$CONCEPTS" 'The scheduler re-enters immediately after every phase boundary commit'
contains 'concepts topology none and workspace' "$CONCEPTS" '`git.repo: none` never applies, seals, or unblocks and keeps the no-persistence stop'
contains 'concepts plan-only apply-before-seal' "$CONCEPTS" 'plan-only revisions use the same order without a cycle and starcrew-plan remains sole authority for approved document edits'
contains 'AGENTS boundary re-entry' "$AGENTS" 're-entering immediately after each phase boundary commit before any gate, next phase, or end gate'
contains 'AGENTS topology honor' "$AGENTS" '`git.repo` topology is honored: `none` never applies/seals/unblocks and keeps the no-persistence stop'
contains 'AGENTS plan-only persisted' "$AGENTS" 'accepted plan-only pending revisions on resume persisted too'
contains 'AGENTS shared metadata no leak' "$AGENTS" 'no sibling record leak in shared document metadata'
contains 'AGENTS path revision identity' "$AGENTS" 'by path plus revision identity'
contains 'AGENTS clean never-started normal' "$AGENTS" 'treats a clean never-started revision as normal'
contains 'newly recorded revision wording' "$CONCEPTS" 'Each newly recorded revision is opened immediately as `open` with `confirmed: false`'
contains 'work skeleton scaffold no generated header' "$R" 'artifact: reference'
contains 'cycle preserves focused review budget' "$C" 'no recursive loop'
contains 'revision format keeps confirmation marker' "$RF" '`confirmed: true` only when the revision is cleared for application'
contains 'work keeps unconfirmed sibling nonblocking' "$W" 'do not let an unrelated sibling stop ordinary phase work or a confirmed independent revision'

# ---------------------------------------------------------------------------
# Fault-injected trace checker. A trace is handcrafted/fixture evidence, not
# harness QA. It enforces the scheduler invariant and rejects mutations.
# ---------------------------------------------------------------------------
cat > "$TMP/checker.mjs" <<'JS'
import { readFileSync } from 'node:fs'

const file = process.argv[2]
const raw = readFileSync(file, 'utf8').split(/\r?\n/)
const lines = raw.map((text, i) => ({ text: text.trim(), no: i + 1 }))
  .filter(l => l.text && !l.text.startsWith('#'))

const fail = (l, msg) => { throw new Error(`${file}:${l ? l.no : 0}: ${msg}`) }
const revNum = id => {
  const m = /^R(\d+)$/.exec(id)
  if (!m) fail(null, `bad revision id ${id}`)
  return Number(m[1])
}
const tokenNum = id => {
  const m = /^R(\d+)(?:\..+)?$/.exec(id)
  if (!m) fail(null, `bad token ${id}`)
  return Number(m[1])
}

const revs = new Map()
const items = new Map()
const scopes = new Map()
const sideeffects = new Map()
const unrelatedCommits = new Map()
for (const l of lines) {
  const t = l.text.split(/\s+/)
  if (t[0] === 'revision') {
    // revision R01 ordinary tiny area=a status=open confirmed=true deps=-
    const [_, id, risk, size, areaK, statusK, confirmedK, depsK] = t
    if (revs.has(id)) fail(l, `duplicate revision ${id}`)
    const area = areaK?.replace(/^area=/, '')
    const status = statusK?.replace(/^status=/, '')
    const confirmed = confirmedK?.replace(/^confirmed=/, '')
    const deps = (depsK?.replace(/^deps=/, '') || '-') === '-' ? [] : depsK.replace(/^deps=/, '').split(',')
    if (!['ordinary', 'high', 'uncertain', 'unbounded'].includes(risk)) fail(l, `bad risk ${risk}`)
    if (!['tiny', 'large'].includes(size)) fail(l, `bad size ${size}`)
    if (!['open', 'blocked', 'dropped'].includes(status)) fail(l, `bad status ${status}`)
    if (!['true', 'false', 'legacy'].includes(confirmed)) fail(l, `bad confirmed ${confirmed}`)
    revs.set(id, { id, num: revNum(id), risk, size, area, status, confirmed, deps })
  } else if (t[0] === 'item') {
    // item R01 R01.1 [R01.2...]
    const rev = t[1]
    if (t.length < 3) fail(l, 'item needs revision and item ids')
    for (const item of t.slice(2)) {
      if (!item.startsWith(rev + '.')) fail(l, `item ${item} not under ${rev}`)
      if (!items.has(rev)) items.set(rev, [])
      items.get(rev).push(item)
    }
  } else if (t[0] === 'scope') {
    // scope R01 src/a.ts,tests/a.ts (or ?)
    const rev = t[1], value = t[2]
    if (!rev || !value) fail(l, 'scope needs revision and paths')
    scopes.set(rev, value === '?' ? null : value.split(',').sort())
  } else if (t[0] === 'sideeffect') {
    const rev = t[1], token = t[2]
    if (!rev || !token) fail(l, 'sideeffect needs revision and token')
    sideeffects.set(rev, token)
  } else if (t[0] === 'unrelated-commit') {
    const artifact = t[1], rev = t[2], commit = t[3]?.replace(/^commit=/, '')
    if (!artifact || !rev || !commit) fail(l, 'unrelated-commit needs artifact, revision, commit')
    if (!unrelatedCommits.has(rev)) unrelatedCommits.set(rev, new Set())
    unrelatedCommits.get(rev).add(commit)
  }
}

const result = new Map()
const itemResult = new Map()
const priorWaveRevs = new Set()
const dispatched = new Map()
const unitOf = new Map()
const reviewed = new Set()
const applied = new Map()
const sealed = new Map()
const failed = new Set()
const held = new Set()
const resumedApplied = new Set()
const sealedResume = new Set()
const unreconcilable = new Set()
let currentWave = 0
let waveTaskCount = 0
let lastAppliedNum = 0
let openApplied = []
const waveDispatches = new Map()

const terminal = rev => sealed.has(rev) || failed.has(rev) || held.has(rev) || unreconcilable.has(rev)
const successful = state => state === 'fixed' || state === 'applied'

function depsSatisfied(rev, batchSet, l) {
  for (const dep of rev.deps) {
    const base = dep.includes('.') ? dep.split('.')[0] : dep
    if (batchSet.has(base)) fail(l, `${rev.id} depends on ${dep} in the same brief`)
    if (dep.includes('.')) {
      if (!sealed.has(base)) fail(l, `${rev.id} dependency ${dep} is not sealed applied`)
      if (!successful(itemResult.get(dep))) fail(l, `${rev.id} item dependency ${dep} has no applied successful outcome`)
    } else if (!sealed.has(dep)) {
      fail(l, `${rev.id} dependency ${dep} is not sealed applied`)
    }
  }
}

function checkEligible(rev, l) {
  if (!rev) fail(l, 'unknown revision')
  if (rev.status !== 'open') fail(l, `${rev.id} is ${rev.status}, not executable`)
  if (!['true', 'legacy'].includes(rev.confirmed)) fail(l, `${rev.id} is unconfirmed`)
  if (sealed.has(rev.id) || resumedApplied.has(rev.id) || sealedResume.has(rev.id)) fail(l, `${rev.id} already applied or resumed; cannot dispatch again`)
  if (unreconcilable.has(rev.id)) fail(l, `${rev.id} is fail-closed unreconcilable`)
  if (failed.has(rev.id) || held.has(rev.id)) fail(l, `${rev.id} is held/failed`)
}

function checkBatch(ids, l) {
  if (ids.length === 0) fail(l, 'dispatch needs revisions')
  if (ids.length > 3) fail(l, `hard cap 3 exceeded: ${ids.length} revisions`)
  if (new Set(ids).size !== ids.length) fail(l, 'duplicate revision in brief')
  const sorted = [...ids].sort((a, b) => revNum(a) - revNum(b))
  if (ids.join(',') !== sorted.join(',')) fail(l, 'batch revisions must be in deterministic ascending order')
  if (ids.length > 1) {
    const batch = ids.map(id => revs.get(id))
    if (!batch.every(r => r && r.risk === 'ordinary')) fail(l, 'only ordinary low-risk revisions may share a brief')
    if (!batch.every(r => r.size === 'tiny')) fail(l, 'only tiny revisions may share a brief')
    if (!batch.every(r => r.area === batch[0].area)) fail(l, 'batched revisions must share the same area')
    const set = new Set(ids)
    for (const r of batch) {
      for (const dep of r.deps) {
        if (set.has(dep.split('.')[0])) fail(l, `dependent revision ${r.id} cannot share a brief with ${dep}`)
      }
    }
  }
}

function scopeConflict(a, b, l) {
  for (const pair of [[a, b], [b, a]]) {
    const [x, y] = pair
    const sx = scopes.get(x), sy = scopes.get(y)
    if (sx === undefined || sy === undefined || sx === null || sy === null) {
      fail(l, `unknown write scope for ${x} or ${y}; parallel wave rejected`)
    }
    for (const p of sx) if (sy.includes(p)) fail(l, `overlapping write scope ${p} between ${x} and ${y}`)
    const ex = sideeffects.get(x), ey = sideeffects.get(y)
    if (ex !== undefined && ey !== undefined && ex === ey) fail(l, `shared side effect ${ex} between ${x} and ${y}`)
  }
}

for (const l of lines) {
  const t = l.text.split(/\s+/)
  const cmd = t[0]
  if (cmd === 'revision' || cmd === 'item' || cmd === 'scope' || cmd === 'sideeffect' || cmd === 'unrelated-commit') continue
  if (cmd === 'wave') {
    const n = Number(t[1])
    if (!Number.isInteger(n) || n <= currentWave) fail(l, 'wave numbers must increase')
    for (const rev of priorWaveRevs) {
      if (!terminal(rev)) fail(l, `wave ${n} starts before ${rev} is sealed or held in wave ${currentWave}`)
    }
    currentWave = n
    waveTaskCount = 0
    waveDispatches.set(n, [])
  } else if (cmd === 'dispatch') {
    // dispatch worker W1 R01,R02  |  dispatch reviewer RV1 R04  |  dispatch fix W2 R11
    const kind = t[1]
    if (!['worker', 'reviewer', 'fix'].includes(kind)) fail(l, `bad dispatch kind ${kind}`)
    const ids = t[3].split(',')
    if (kind === 'worker') {
      if (currentWave === 0) fail(l, 'initial dispatch must be inside a wave')
      waveTaskCount++
      if (waveTaskCount > 8) fail(l, `parallel worker task ceiling 8 exceeded in wave ${currentWave}`)
      checkBatch(ids, l)
      const batchSet = new Set(ids)
      for (const id of ids) {
        const r = revs.get(id)
        checkEligible(r, l)
        if (dispatched.has(id)) fail(l, `${id} dispatched twice`)
        depsSatisfied(r, batchSet, l)
      }
      const waveList = waveDispatches.get(currentWave)
      for (const id of ids) {
        for (const prior of waveList) scopeConflict(id, prior, l)
        for (const failedId of failed) {
          const fs = scopes.get(failedId), rs = scopes.get(id)
          if (fs === undefined || fs === null || rs === undefined || rs === null || fs.some(p => rs.includes(p))) {
            fail(l, `scope for ${id} is held by failed/dirty residue ${failedId}`)
          }
        }
      }
      for (const id of ids) {
        dispatched.set(id, 1)
        priorWaveRevs.add(id)
        waveList.push(id)
        unitOf.set(id, `${currentWave}:${t[2]}`)
      }
    } else if (kind === 'reviewer') {
      for (const id of ids) {
        const r = revs.get(id)
        if (!r || !['high', 'uncertain'].includes(r.risk)) fail(l, `reviewer only for high/uncertain ${id}`)
        if (!dispatched.has(id) || dispatched.get(id) !== 1) fail(l, `reviewer before initial worker for ${id}`)
        if (reviewed.has(id)) fail(l, `recursive second reviewer for ${id}`)
        reviewed.add(id)
      }
    } else {
      for (const id of ids) {
        const r = revs.get(id)
        if (!r || !['high', 'uncertain'].includes(r.risk)) fail(l, `fix pass only for high/uncertain ${id}`)
        if (!reviewed.has(id)) fail(l, `fix pass before focused reviewer for ${id}`)
        if (dispatched.get(id) !== 1) fail(l, `more than one fix pass for ${id}`)
        if (ids.some(x => unitOf.get(x) !== unitOf.get(id))) fail(l, 'fix brief pulls in another revision unit')
      }
      checkBatch(ids, l)
      for (const id of ids) dispatched.set(id, 2)
    }
  } else if (cmd === 'result') {
    const rev = t[1], state = t[2]
    if (!revs.has(rev)) fail(l, `result for unknown ${rev}`)
    if (!['fixed', 'applied', 'not-fixed', 'skipped', 'needs-decision', 'held'].includes(state)) fail(l, `bad result ${state}`)
    result.set(rev, state)
    if (!successful(state) && !['not-fixed', 'skipped', 'needs-decision', 'held'].includes(state)) fail(l, `bad failure ${state}`)
  } else if (cmd === 'item-result') {
    const item = t[1], state = t[2]
    const parent = item.split('.')[0]
    if (!revs.has(parent)) fail(l, `item-result for unknown ${item}`)
    if (!successful(state) && !['not-fixed', 'skipped', 'needs-decision', 'held'].includes(state)) fail(l, `bad item result ${state}`)
    itemResult.set(item, state)
  } else if (cmd === 'apply') {
    const rev = t[1], commit = t[2]?.replace(/^commit=/, '')
    const r = revs.get(rev)
    if (!r) fail(l, `apply unknown ${rev}`)
    if (resumedApplied.has(rev) || sealedResume.has(rev)) fail(l, `resume already recorded ${rev}; reapply forbidden`)
    if (unreconcilable.has(rev)) fail(l, `fail-closed ${rev} cannot be applied`)
    if (failed.has(rev) || held.has(rev)) fail(l, `held/failed ${rev} cannot be applied`)
    if (!successful(result.get(rev))) fail(l, `only verified successful ${rev} may apply (got ${result.get(rev)})`)
    for (const item of items.get(rev) || []) {
      if (!successful(itemResult.get(item))) fail(l, `apply ${rev} missing successful per-item outcome for ${item}`)
    }
    if (applied.has(rev)) fail(l, `duplicate apply ${rev}`)
    if (sealed.has(rev)) fail(l, `already sealed ${rev}`)
    if (!commit) fail(l, `apply ${rev} missing commit hash`)
    if (unrelatedCommits.get(rev)?.has(commit)) fail(l, `apply ${rev} cannot use unrelated artifact same-ID commit ${commit}`)
    if (openApplied.length > 0) fail(l, `apply ${rev} while ${openApplied[0]} still awaits its seal checkpoint`)
    if (r.num <= lastAppliedNum) fail(l, `apply order not deterministic ascending at ${rev}`)
    if (waveOf(rev) !== currentWave) fail(l, `apply ${rev} outside its wave`)
    applied.set(rev, commit)
    openApplied.push(rev)
    lastAppliedNum = r.num
  } else if (cmd === 'seal') {
    const rev = t[1], commit = t[2]?.replace(/^commit=/, ''), checkpoint = t[3]?.replace(/^checkpoint=/, '')
    const r = revs.get(rev)
    if (!r) fail(l, `seal unknown ${rev}`)
    if (unreconcilable.has(rev)) fail(l, `fail-closed ${rev} cannot be sealed`)
    if (failed.has(rev) || held.has(rev)) fail(l, `failure/held ${rev} cannot be sealed`)
    if (!successful(result.get(rev))) fail(l, `only verified successful ${rev} may seal (got ${result.get(rev)})`)
    if (!applied.has(rev)) fail(l, `seal ${rev} before applying commit exists`)
    if (applied.get(rev) !== commit) fail(l, `seal ${rev} commit ${commit} does not name actual applying commit ${applied.get(rev)}`)
    if (!checkpoint) fail(l, `seal ${rev} missing checkpoint commit`)
    if (checkpoint === commit) fail(l, `self-hash contradiction: seal checkpoint equals applying commit for ${rev}`)
    if (sealed.has(rev)) fail(l, `duplicate seal ${rev}`)
    for (const item of items.get(rev) || []) {
      if (!successful(itemResult.get(item))) fail(l, `seal ${rev} missing successful per-item outcome for ${item}`)
    }
    sealed.set(rev, commit)
    openApplied = openApplied.filter(x => x !== rev)
  } else if (cmd === 'resume') {
    const rev = t[1], state = t[2], commit = t[3]?.replace(/^commit=/, '')
    const r = revs.get(rev)
    if (!r) fail(l, `resume unknown ${rev}`)
    if (sealed.has(rev) || sealedResume.has(rev)) fail(l, `resume after seal ${rev}`)
    if (state === 'applied-no-seal' || state === 'partial-seal') {
      if (!commit) fail(l, `resume ${rev} needs applying commit`)
      if (unrelatedCommits.get(rev)?.has(commit)) fail(l, `resume ${rev} cannot treat unrelated artifact same-ID commit ${commit} as applying commit`)
      if (!successful(result.get(rev))) fail(l, `resume ${rev} needs recorded successful result`)
      if (applied.has(rev) && applied.get(rev) !== commit) fail(l, `resume ${rev} commit conflicts with trace apply`)
      applied.set(rev, commit)
      resumedApplied.add(rev)
      if (!openApplied.includes(rev)) openApplied.push(rev)
    } else if (state === 'sealed') {
      if (!commit) fail(l, `resume ${rev} sealed needs commit`)
      if (unrelatedCommits.get(rev)?.has(commit)) fail(l, `resume ${rev} cannot treat unrelated artifact same-ID commit ${commit} as sealed applying commit`)
      sealedResume.add(rev)
      sealed.set(rev, commit)
    } else if (state === 'never-started') {
      if (applied.has(rev) || sealed.has(rev) || sealedResume.has(rev) || successful(result.get(rev))) {
        fail(l, `resume ${rev} never-started conflicts with existing progress`)
      }
    } else if (state === 'unreconcilable') {
      unreconcilable.add(rev)
    } else {
      fail(l, `bad resume state ${state}`)
    }
  } else if (cmd === 'fail') {
    const rev = t[1]
    if (!revs.has(rev)) fail(l, `fail unknown ${rev}`)
    failed.add(rev)
  } else if (cmd === 'hold') {
    const rev = t[1]
    if (!revs.has(rev)) fail(l, `hold unknown ${rev}`)
    held.add(rev)
  } else if (cmd === 'end') {
    for (const rev of openApplied) fail(l, `${rev} applied without seal checkpoint`)
  } else {
    fail(l, `unknown trace command ${cmd}`)
  }
}

function waveOf(rev) {
  const first = unitOf.get(rev)
  return first ? Number(first.split(':')[0]) : -1
}

const unsealedFailures = [...failed].filter(r => sealed.has(r))
if (unsealedFailures.length) throw new Error(`${file}: failure sealed: ${unsealedFailures.join(',')}`)
JS

check_trace() { # trace file
  node "$TMP/checker.mjs" "$1" >/dev/null 2>&1
}
expect_accept() { if check_trace "$2"; then pass "$1"; else fail "$1"; fi; }
expect_reject() { if check_trace "$2" >/dev/null 2>&1; then fail "$1"; else pass "$1"; fi; }

# ---------------------------------------------------------------------------
# Generated 20-revision trace: 7 initial tasks (including a 2-revision tiny
# batch), then 8 ready tasks in wave 2, then 4 dependents in wave 3. Includes
# high/uncertain focused review, a fix pass, item dependencies, and per-item
# results.
# ---------------------------------------------------------------------------
G=$TMP/generated.trace
{
  echo '# generated 20-revision scheduler trace (handcrafted fixture, not harness QA)'
  echo 'revision R01 ordinary tiny area=a status=open confirmed=true deps=-'
  echo 'item R01 R01.1 R01.2'
  echo 'revision R02 ordinary tiny area=a status=open confirmed=true deps=-'
  echo 'revision R03 ordinary tiny area=b status=open confirmed=true deps=-'
  echo 'item R03 R03.1'
  echo 'revision R04 high tiny area=c status=open confirmed=true deps=-'
  echo 'revision R05 ordinary tiny area=d status=open confirmed=true deps=-'
  echo 'revision R06 ordinary tiny area=e status=open confirmed=true deps=-'
  echo 'revision R07 ordinary tiny area=f status=open confirmed=true deps=-'
  echo 'revision R08 ordinary tiny area=g status=open confirmed=true deps=-'
  for n in $(seq 9 16); do
    id=$(printf 'R%02d' "$n")
    case $n in
      10) dep='R01.1' ;;
      11) dep='R04' ;;
      12) dep='R03' ;;
      14) dep='R02' ;;
      15) dep='R05' ;;
      16) dep='R06' ;;
      *) dep='R01' ;;
    esac
    if (( n == 11 )); then
      echo "revision $id uncertain tiny area=h status=open confirmed=true deps=$dep"
    else
      echo "revision $id ordinary tiny area=h status=open confirmed=true deps=$dep"
    fi
    if (( n == 9 || n == 12 )); then echo "item $id $id.1"; fi
  done
  echo 'revision R17 ordinary tiny area=i status=open confirmed=true deps=R09'
  echo 'revision R18 ordinary tiny area=j status=open confirmed=true deps=R10'
  echo 'revision R19 ordinary tiny area=k status=open confirmed=true deps=R11'
  echo 'revision R20 ordinary tiny area=l status=open confirmed=true deps=R13'
  for n in $(seq 1 20); do
    id=$(printf 'R%02d' "$n")
    echo "scope $id src/$id.ts,tests/$id.test.ts"
  done
  echo 'wave 1'
  echo 'dispatch worker W1 R01,R02'
  echo 'dispatch worker W2 R03'
  echo 'dispatch worker W3 R04'
  echo 'dispatch worker W4 R05'
  echo 'dispatch worker W5 R06'
  echo 'dispatch worker W6 R07'
  echo 'dispatch worker W7 R08'
  echo 'dispatch reviewer RV4 R04'
  for id in R01 R02 R03 R04 R05 R06 R07 R08; do
    echo "result $id fixed"
  done
  echo 'item-result R01.1 fixed'
  echo 'item-result R01.2 fixed'
  echo 'item-result R03.1 fixed'
  for n in $(seq 1 8); do
    id=$(printf 'R%02d' "$n")
    echo "apply $id commit=apply-$id"
    echo "seal $id commit=apply-$id checkpoint=seal-$id"
  done
  echo 'wave 2'
  echo 'dispatch worker W9 R09'
  echo 'dispatch worker W10 R10'
  echo 'dispatch worker W11 R11'
  echo 'dispatch worker W12 R12'
  echo 'dispatch worker W13 R13'
  echo 'dispatch worker W14 R14'
  echo 'dispatch worker W15 R15'
  echo 'dispatch worker W16 R16'
  echo 'dispatch reviewer RV11 R11'
  echo 'dispatch fix W11b R11'
  for n in $(seq 9 16); do
    id=$(printf 'R%02d' "$n")
    echo "result $id fixed"
  done
  echo 'item-result R09.1 fixed'
  echo 'item-result R12.1 fixed'
  for n in $(seq 9 16); do
    id=$(printf 'R%02d' "$n")
    echo "apply $id commit=apply-$id"
    echo "seal $id commit=apply-$id checkpoint=seal-$id"
  done
  echo 'wave 3'
  echo 'dispatch worker W17 R17'
  echo 'dispatch worker W18 R18'
  echo 'dispatch worker W19 R19'
  echo 'dispatch worker W20 R20'
  for n in $(seq 17 20); do
    id=$(printf 'R%02d' "$n")
    echo "result $id fixed"
  done
  for n in $(seq 17 20); do
    id=$(printf 'R%02d' "$n")
    echo "apply $id commit=apply-$id"
    echo "seal $id commit=apply-$id checkpoint=seal-$id"
  done
  echo 'end'
} > "$G"
expect_accept 'checker accepts generated 20-revision trace with max-8 waves, tiny batch, review and fix budget' "$G"

# Verify the generated trace actually has 20 revisions and 3 waves (so deleting rows isn't silent).
check 'generated trace has 20 revisions' "$([[ $(grep -c '^revision R' "$G") == 20 ]]; echo $?)"
check 'generated trace has 3 deterministic waves' "$([[ $(grep -c '^wave ' "$G") == 3 ]]; echo $?)"
check 'generated trace exercises an 8-task parallel wave' "$([[ $(awk '/^wave 2/{w=1;next} /^wave 3/{w=0} w&&/^dispatch worker/{n++} END{print n+0}' "$G") == 8 ]]; echo $?)"

# Accepted 3-revision tiny exception, and rejection of a 4th item/brief.
T3=$TMP/tiny3.trace
cat > "$T3" <<'TRACE'
revision R01 ordinary tiny area=a status=open confirmed=true deps=-
revision R02 ordinary tiny area=a status=open confirmed=true deps=-
revision R03 ordinary tiny area=a status=open confirmed=true deps=-
scope R01 src/a1.ts
scope R02 src/a2.ts
scope R03 src/a3.ts
wave 1
dispatch worker W1 R01,R02,R03
result R01 fixed
result R02 fixed
result R03 fixed
apply R01 commit=aaa
seal R01 commit=aaa checkpoint=aaa-seal
apply R02 commit=bbb
seal R02 commit=bbb checkpoint=bbb-seal
apply R03 commit=ccc
seal R03 commit=ccc checkpoint=ccc-seal
end
TRACE
expect_accept 'checker accepts explicit 3-revision tiny ordinary same-area exception' "$T3"
sed 's/dispatch worker W1 R01,R02,R03/dispatch worker W1 R01,R02,R03,R04/' "$T3" > "$TMP/tiny4.trace"
printf 'revision R04 ordinary tiny area=a status=open confirmed=true deps=-\nscope R04 src/a4.ts\nresult R04 fixed\napply R04 commit=ddd\nseal R04 commit=ddd checkpoint=ddd-seal\n' >> "$TMP/tiny4.trace"
expect_reject 'checker rejects oversized 4-revision worker brief' "$TMP/tiny4.trace"

# A coherent revision with four or more items stays one unit: the cap is revisions, not items.
CO4=$TMP/coherent4.trace
cat > "$CO4" <<'TRACE'
revision R01 ordinary large area=a status=open confirmed=true deps=-
item R01 R01.1 R01.2 R01.3 R01.4
scope R01 src/a.ts
wave 1
dispatch worker W1 R01
result R01 fixed
item-result R01.1 fixed
item-result R01.2 fixed
item-result R01.3 fixed
item-result R01.4 fixed
apply R01 commit=apply-R01
seal R01 commit=apply-R01 checkpoint=seal-R01
end
TRACE
expect_accept 'checker accepts one coherent 4-item revision as one unit' "$CO4"

# Positive mixed-failure wave: failed residue holds its dependent and overlapping
# scope while an independent disjoint revision proceeds and seals.
MIX=$TMP/mixed-failure.trace
cat > "$MIX" <<'TRACE'
revision R01 ordinary tiny area=a status=open confirmed=true deps=-
revision R02 ordinary tiny area=b status=open confirmed=true deps=R01
revision R03 ordinary tiny area=c status=open confirmed=true deps=-
revision R04 ordinary tiny area=d status=open confirmed=true deps=-
scope R01 src/a.ts
scope R02 src/b.ts
scope R03 src/a.ts
scope R04 src/d.ts
wave 1
dispatch worker W1 R01
result R01 not-fixed
fail R01
wave 2
dispatch worker W2 R04
result R04 fixed
apply R04 commit=apply-R04
seal R04 commit=apply-R04 checkpoint=seal-R04
hold R02
hold R03
end
TRACE
expect_accept 'checker accepts mixed failure trace with independent work continuing and dirty/dependent held' "$MIX"
sed 's/^hold R02$/dispatch worker W3 R02/' "$MIX" > "$TMP/bad-mixed-dependent.trace"
expect_reject 'checker rejects dispatching dependent of failed residue' "$TMP/bad-mixed-dependent.trace"
sed 's/^hold R03$/dispatch worker W3 R03/' "$MIX" > "$TMP/bad-mixed-dirty-scope.trace"
expect_reject 'checker rejects dispatching scope overlapping failed dirty residue' "$TMP/bad-mixed-dirty-scope.trace"

# Mutations of the generated trace: each breaks one invariant.
sed 's/^dispatch worker W1 R01,R02$/dispatch worker W1 R01,R02,R03/' "$G" > "$TMP/bad-oversized.trace"
expect_reject 'checker rejects >3 revisions in one worker brief' "$TMP/bad-oversized.trace"
sed 's/^dispatch worker W1 R01,R02$/dispatch worker W1 R01,R04/' "$G" > "$TMP/bad-mixed-high.trace"
expect_reject 'checker rejects bundling high-risk revision with another revision' "$TMP/bad-mixed-high.trace"
sed 's/^dispatch worker W2 R03$/dispatch worker W2 R03\ndispatch worker W2b R03/' "$G" > "$TMP/bad-double.trace"
expect_reject 'checker rejects double dispatch of a revision' "$TMP/bad-double.trace"

sed 's/^scope R03 src\/R03.ts,tests\/R03.test.ts$/scope R03 src\/R01.ts,tests\/R03.test.ts/' "$G" > "$TMP/bad-overlap.trace"
expect_reject 'checker rejects parallel wave with overlapping write scope' "$TMP/bad-overlap.trace"
sed 's/^scope R03 src\/R03.ts,tests\/R03.test.ts$/scope R03 ?/' "$G" > "$TMP/bad-unknown-scope.trace"
expect_reject 'checker rejects parallel wave with unknown write scope' "$TMP/bad-unknown-scope.trace"
sed 's/^scope R03 src\/R03.ts,tests\/R03.test.ts$/scope R03 src\/R03.ts,tests\/R03.test.ts\nsideeffect R01 db\nsideeffect R03 db/' "$G" > "$TMP/bad-sideeffect.trace"
expect_reject 'checker rejects parallel wave sharing a side effect' "$TMP/bad-sideeffect.trace"
sed '/^scope R03 /d' "$G" > "$TMP/bad-missing-scope.trace"
expect_reject 'checker rejects parallel wave with missing scope evidence' "$TMP/bad-missing-scope.trace"

awk '{print} /^wave 1$/{print "dispatch worker W0 R09"}' "$G" > "$TMP/bad-dependency-wave.trace"
expect_reject 'checker rejects dependent revision dispatched before prerequisite seal' "$TMP/bad-dependency-wave.trace"
sed 's/^dispatch worker W1 R01,R02$/dispatch worker W1 R01,R09/' "$G" > "$TMP/bad-dependency-batch.trace"
expect_reject 'checker rejects dependent revision in same brief as prerequisite' "$TMP/bad-dependency-batch.trace"
sed '/^item-result R01.2 fixed$/d' "$G" > "$TMP/bad-per-item.trace"
expect_reject 'checker rejects apply/seal missing per-item outcome' "$TMP/bad-per-item.trace"
sed '/^result R02 fixed$/d' "$G" > "$TMP/bad-per-revision.trace"
expect_reject 'checker rejects apply/seal missing per-revision result' "$TMP/bad-per-revision.trace"

sed 's/^seal R01 commit=apply-R01 checkpoint=seal-R01$/seal R01 commit=apply-R01 checkpoint=apply-R01/' "$G" > "$TMP/bad-self-hash.trace"
expect_reject 'checker rejects self-hash seal checkpoint equal to applying commit' "$TMP/bad-self-hash.trace"
sed 's/^seal R01 commit=apply-R01 checkpoint=seal-R01$/seal R01 commit=wrong-hash checkpoint=seal-R01/' "$G" > "$TMP/bad-wrong-hash.trace"
expect_reject 'checker rejects seal naming wrong applying commit' "$TMP/bad-wrong-hash.trace"
sed '/^seal R01 /d' "$G" > "$TMP/bad-apply-no-seal.trace"
expect_reject 'checker rejects apply without its seal before next wave/apply' "$TMP/bad-apply-no-seal.trace"
sed 's/^result R05 fixed$/result R05 needs-decision/' "$G" > "$TMP/bad-seal-failure.trace"
expect_reject 'checker rejects sealing a failed/needs-decision revision' "$TMP/bad-seal-failure.trace"
sed 's/^result R05 fixed$/result R05 fixed\nfail R05/' "$G" > "$TMP/bad-failure-marked.trace"
expect_reject 'checker rejects applying/sealing a failed revision' "$TMP/bad-failure-marked.trace"
sed 's/^apply R01 commit=apply-R01$/apply R02 commit=apply-R02/' "$G" > "$TMP/bad-nondeterministic-apply.trace"
expect_reject 'checker rejects nondeterministic/out-of-order apply' "$TMP/bad-nondeterministic-apply.trace"

# 9 parallel initial tasks violates the existing max-8 ceiling.
N9=$TMP/nine.trace
{
  for n in $(seq 1 9); do
    id=$(printf 'R%02d' "$n")
    echo "revision $id ordinary tiny area=$id status=open confirmed=true deps=-"
    echo "scope $id src/$id.ts"
  done
  echo 'wave 1'
  for n in $(seq 1 9); do id=$(printf 'R%02d' "$n"); echo "dispatch worker W$n $id"; done
  for n in $(seq 1 9); do id=$(printf 'R%02d' "$n"); echo "result $id fixed"; done
  for n in $(seq 1 9); do id=$(printf 'R%02d' "$n"); echo "apply $id commit=apply-$id"; echo "seal $id commit=apply-$id checkpoint=seal-$id"; done
  echo 'end'
} > "$N9"
expect_reject 'checker rejects 9 parallel worker tasks above max-8 ceiling' "$N9"

# Resume: interrupted after applying commit; finish seal without reapplying.
RES=$TMP/resume.trace
cat > "$RES" <<'TRACE'
revision R01 ordinary tiny area=a status=open confirmed=true deps=-
item R01 R01.1
scope R01 src/a.ts
result R01 fixed
item-result R01.1 fixed
resume R01 applied-no-seal commit=apply-R01
seal R01 commit=apply-R01 checkpoint=seal-R01
end
TRACE
expect_accept 'checker accepts safe resume finishing the seal without reapplying' "$RES"
cat > "$TMP/bad-resume-reapply.trace" <<'TRACE'
revision R01 ordinary tiny area=a status=open confirmed=true deps=-
scope R01 src/a.ts
result R01 fixed
resume R01 applied-no-seal commit=apply-R01
apply R01 commit=apply-R01
seal R01 commit=apply-R01 checkpoint=seal-R01
end
TRACE
expect_reject 'checker rejects reapplying already committed work on resume' "$TMP/bad-resume-reapply.trace"
cat > "$TMP/bad-resume-dispatch.trace" <<'TRACE'
revision R01 ordinary tiny area=a status=open confirmed=true deps=-
scope R01 src/a.ts
result R01 fixed
resume R01 applied-no-seal commit=apply-R01
wave 2
dispatch worker W1 R01
result R01 fixed
seal R01 commit=apply-R01 checkpoint=seal-R01
end
TRACE
expect_reject 'checker rejects redispatching an already applied revision on resume' "$TMP/bad-resume-dispatch.trace"
cat > "$TMP/bad-resume-hash.trace" <<'TRACE'
revision R01 ordinary tiny area=a status=open confirmed=true deps=-
scope R01 src/a.ts
result R01 fixed
resume R01 applied-no-seal commit=apply-R01
seal R01 commit=seal-other checkpoint=seal-R01
end
TRACE
expect_reject 'checker rejects resume seal not naming actual applying hash' "$TMP/bad-resume-hash.trace"
cat > "$TMP/bad-resume-unreconcilable.trace" <<'TRACE'
revision R01 ordinary tiny area=a status=open confirmed=true deps=-
scope R01 src/a.ts
result R01 fixed
resume R01 unreconcilable
seal R01 commit=apply-R01 checkpoint=seal-R01
end
TRACE
expect_reject 'checker rejects seal after fail-closed unreconcilable resume' "$TMP/bad-resume-unreconcilable.trace"
cat > "$TMP/good-resume-unreconcilable.trace" <<'TRACE'
revision R01 ordinary tiny area=a status=open confirmed=true deps=-
scope R01 src/a.ts
result R01 fixed
resume R01 unreconcilable
hold R01
end
TRACE
expect_accept 'checker accepts fail-closed hold without sealing unreconcilable revision' "$TMP/good-resume-unreconcilable.trace"
cat > "$TMP/good-resume-clean.trace" <<'TRACE'
revision R01 ordinary tiny area=a status=open confirmed=true deps=-
scope R01 src/a.ts
resume R01 never-started
wave 1
dispatch worker W1 R01
result R01 fixed
apply R01 commit=apply-R01
seal R01 commit=apply-R01 checkpoint=seal-R01
end
TRACE
expect_accept 'checker accepts clean never-started resume dispatching normally' "$TMP/good-resume-clean.trace"
cat > "$TMP/good-resume-unrelated.trace" <<'TRACE'
revision R01 ordinary tiny area=a status=open confirmed=true deps=-
scope R01 src/a.ts
unrelated-commit docs/plans/other/plan.md R01 commit=other-apply-R01
resume R01 never-started
wave 1
dispatch worker W1 R01
result R01 fixed
apply R01 commit=apply-R01
seal R01 commit=apply-R01 checkpoint=seal-R01
end
TRACE
expect_accept 'checker accepts clean never-started selected ID despite unrelated artifact same-ID commit' "$TMP/good-resume-unrelated.trace"
cat > "$TMP/bad-resume-unrelated.trace" <<'TRACE'
revision R01 ordinary tiny area=a status=open confirmed=true deps=-
scope R01 src/a.ts
unrelated-commit docs/plans/other/plan.md R01 commit=other-apply-R01
resume R01 applied-no-seal commit=other-apply-R01
seal R01 commit=other-apply-R01 checkpoint=seal-R01
end
TRACE
expect_reject 'checker rejects falsely applying unrelated artifact same-ID commit to selected revision' "$TMP/bad-resume-unrelated.trace"
cat > "$TMP/bad-resume-clean-conflict.trace" <<'TRACE'
revision R01 ordinary tiny area=a status=open confirmed=true deps=-
scope R01 src/a.ts
resume R01 applied-no-seal commit=apply-R01
resume R01 never-started
seal R01 commit=apply-R01 checkpoint=seal-R01
end
TRACE
expect_reject 'checker rejects never-started resume conflicting with existing applying commit' "$TMP/bad-resume-clean-conflict.trace"


# ---------------------------------------------------------------------------
# Scaffold path: disposable Git fixture, goal revision fixture, clean tree,
# and HARNESS manual-QA scenarios (never claimed as executed).
# ---------------------------------------------------------------------------
if bash "$ROOT/tests/revision-outcomes.sh" --scaffold "$TMP/qa" >/dev/null; then
  pass '--scaffold builds its disposable fixture'
else
  fail '--scaffold failed'
fi
check 'scaffold writes HARNESS.md' "$(test -f "$TMP/qa/HARNESS.md"; echo $?)"
check 'scaffold fixture is a clean git checkout' "$(test -z "$(git -C "$TMP/qa/project" status --porcelain)"; echo $?)"
check 'scaffold fixture owns its bare origin' "$(test "$(cd "$(git -C "$TMP/qa/project" remote get-url origin)" && pwd -P)" = "$(cd "$TMP/qa" && pwd -P)/origin.git"; echo $?)"
check 'scaffold plan has 20 revisions' "$([[ $(find "$TMP/qa/project/docs/plans/feat-revision-dispatch/revisions" -name 'R*.md' | wc -l | tr -d ' ') == 20 ]]; echo $?)"
scaffold_index_ids=$(awk -F'|' '/^\| R[0-9][0-9] /{gsub(/^ +| +$/, "", $2); print $2}' "$TMP/qa/project/docs/plans/feat-revision-dispatch/plan.md" | sort)
scaffold_file_ids=$(find "$TMP/qa/project/docs/plans/feat-revision-dispatch/revisions" -name 'R*.md' -exec basename {} \; | sed 's/-.*//' | sort)
check 'scaffold plan index matches every revision file' "$([[ "$scaffold_index_ids" == "$scaffold_file_ids" && $(printf '%s\n' "$scaffold_index_ids" | wc -l | tr -d ' ') == 20 ]]; echo $?)"
check 'scaffold goal has a document-only revision' "$(test -f "$TMP/qa/project/docs/goals/feat-goal/revisions/R01-goal-fixture.md"; echo $?)"
contains_path() { if grep -Fq -- "$3" "$2"; then pass "$1"; else fail "$1"; fi; }
contains_path 'scaffold harness covers default one revision per worker' "$TMP/qa/HARNESS.md" 'One coherent revision per worker by default'
contains_path 'scaffold harness covers tiny 2-3 exception' "$TMP/qa/HARNESS.md" 'Tiny ordinary batch (2–3 max)'
contains_path 'scaffold harness covers hard cap 3' "$TMP/qa/HARNESS.md" 'Hard cap 3 on any revision worker/fix brief'
contains_path 'scaffold harness covers ready waves and scopes' "$TMP/qa/HARNESS.md" 'Deterministic ready waves'
contains_path 'scaffold harness covers apply-first seal resume' "$TMP/qa/HARNESS.md" 'Apply first, then seal'
contains_path 'scaffold harness covers boundary re-entry' "$TMP/qa/HARNESS.md" 'Re-entry after every boundary'
contains_path 'scaffold harness covers topology' "$TMP/qa/HARNESS.md" 'git.repo topology: verify none cannot apply, seal, or unblock'
contains_path 'scaffold harness covers goal document-only' "$TMP/qa/HARNESS.md" 'Goal revisions are document-only'
contains_path 'scaffold harness states it is not proof QA ran' "$TMP/qa/HARNESS.md" 'not proof that harness QA ran'

if (( FAILS > 0 )); then
  printf '\nrevision-outcomes: %d failure(s)\n' "$FAILS" >&2
  exit 1
fi
printf '%s\n' 'revision-outcomes: contract, 20-revision trace, fault injection, and scaffold checks passed'
