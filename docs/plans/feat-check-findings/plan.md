---
type: feat
status: done
created: 2026-12-06
updated: 2026-12-07
qa: off
---

# Check findings: say what is drifted, and what only looks like it

## Intent

`detect.sh --check` today has one verdict word — `drift:` — and everything else
lands in an undifferentiated note bucket that ends in `config matches the tree`,
exit 0. A run on knit read that as a clean bill of health while three real
findings sat underneath it: the glossary and the strategy still at the root
paths the suite abandoned in `d4066e6`, a strategy that is `draft`, and an
`AGENTS.md` with no routing block. The report then collected them under "Notes
(none of these are drift or block anything)". This plan gives the check a third
class — `action:` — so a finding the user should do something about can never be
presented as nothing, without a single new block, gate, or write.

## Decisions

- D1: Harden the check with a third finding class, `action:`, beside `drift:` and `note:` (user-approved: recommended, and accepted as "great").
- D2: Be upfront, never sugar-coat an unfavourable finding into a passing headline; and add no friction — no new gate, no new prompt, nothing that makes a run harder (user-directed, over a severity-only refactor: both constraints are the point, not a trade-off between them).
- D3: Borrow `ce-setup`'s report vocabulary — each finding names the workflow it serves and the one command that closes it, the run ends on a machine-readable last line, and "a note, not a project issue" is an explicit class rather than a tone — while keeping the `drift|action|note` shape this suite already has; CE is the backbone, never the spec (user-directed: "always doing our own thing", CE as inspiration only. Sources: `EveryInc/compound-engineering-plugin` `docs/guides/ce-setup.md`, `skills/ce-setup/SKILL.md`).
- D4: The cut line — an `action:` is a finding one command closes *and* a wired project is expected to satisfy: a suite legacy path, template lag, a missing or stale routing block, a `draft` strategy, an untracked `skills-lock.json`, a hook that can never fire, a declared `worktrees.create`/`remove` that is gone. A `note:` is the project's own choice or a hint with no command: `.claude/skills` not gitignored (an uncovered path is a note, per D3's CE precedent), dogfood off, a repo deliberately not dogfooded, aliases unwired, over-quota reports, a missing `knowledge.read` path, the built-in worktree fallback (user-approved: the four fence rows recommended one at a time, accepted whole with "Go ahead").
- D5: One `verdict:` line ends every non-drift run, prefix-parsable and carrying each action's label inline: `verdict: clean — config matches the tree`, or `verdict: N actions, not drift — config matches the tree: agents-md, concepts path, strategy` (labels: `template`, `agents-md`, `concepts path`, `strategy`, `lock`, `hooks`, `worktree-script`, `dogfood.recipe path`; `strategy path` is deliberately absent because D8 keeps a strategy's *location* a note, so accepting it could only ever be a stale accept). Drift keeps printing no phrase at all, so `tests/worktree-check.sh:134` and the roster test's greps stay meaningful, and a summariser that quotes the last line has quoted every finding by name (user-approved: option 1 of three).
- D6: Exit codes stay binary in meaning: `0` for clean *and* for actions-pending, `1` for drift, `2` for a broken install (the guards). `action:` is a report class, never a pipeline failure, so a release, a close-out, and a consumer sync are never blocked by an untidy tree (user-approved: option 1 of two; the counter — a CI job wanting "fail when actions pile up" — is the caller's `grep` on the verdict line, not a code).
- D7: A decline is recorded once in config, keyed by D5's label — `check.accept: [agents-md]` — and reported as *accepted* inside the verdict line (`verdict: clean — config matches the tree, 1 accepted: agents-md`), never as a note and never silently. Two hard rules: `accept:` can never silence a `drift:` line, and a label no finding currently raises is itself an action, so a stale accept cannot lie about the tree (user-approved: option 1 of three, over a narrow `agents_md: false`: O5's legacy path would otherwise spawn a second bespoke key).
- D8: Every action has two closings, and prints both: fix it (the exact command) or accept it (`check.accept`). The legacy table has exactly one row — `CONCEPTS.md`, the path the suite itself wrote and abandoned when `d4066e6` moved the default — and its action carries the topology-aware move (`git mv` in a repo, `mv` in a workspace whose root is not one) *and* both config lines, because moving the glossary alone leaves `knowledge.read` pointing at a file that no longer exists. A root `STRATEGY.md` is not legacy (CE's convention, never a path this suite wrote), so its location is a note and only its status is reported — the suite never tells a project that a deliberate placement is wrong, it discloses what the user cannot otherwise see (user-directed: "I wouldn't want to force users that have deliberately placed a file somewhere"; over a general deprecation engine: one fact, one row).
- D9: A `draft` strategy is an action (`sassy-strategy` closes it); an absent one is a note, because nothing has been started and `anchors.md` says an unwritten strategy breaks nothing. Both are read from the file's frontmatter inside `check.sh` — the suite has no frontmatter reader yet — so the `draft` line can no longer be a model paraphrase of a file it happened to open (user-approved: option 1 of three, over flagging `absent` too: that would nag every fresh project on day one).
- D10: The prose report gets three fixed sections in the order the classes rank, quoting each finding together with what closes it, and ends on a plain closing sentence; the `verdict:` line is the agent's own checklist and is never shown (D14, D15). Two hard rules in `check.md` and step 9: a finding is never reported under a heading that says nothing needs doing, and the script's class is never re-ranked by the report. `setup_alert` in `scripts/sync:170` learns the `action:` prefix so a consumer with pending actions stops reading as `clean`, and this repo records `check.accept: [agents-md]` so its own check is genuinely clean and `closeout`'s selfcheck stops printing a finding it will never fix (user-approved: option 1 of three, over keeping a permanent action here as a live demo: that is the nag D2 forbids).
- D11: The class sweep reaches the one existing note with the same fact pattern: `.sassywares/dogfood/recipe.md` with `dogfood.enabled: false` becomes an action with the same two closings, so "old home, nothing reads it" means the same thing for the recipe and the glossary; `enabled: true` stays drift, and a `docs/dogfood.md` left beside a written `recipes:` map stays a note untouched — that is a mid-migration state, not a finding (user-approved: option 1 of two).
- D12: The classification contract is proved by a new `tests/check-findings.sh` (own repo + bare `origin`, a fixture per label), `tests/consumer-sync.sh` gains the `setup_alert` case, and AGENTS.md's testing list goes from nine scripts to ten; the roster test keeps owning roster and pin (user-approved: option 1 of three, over growing the 1016-line roster test into the home of everything `--check` does).
- D13: The routing block's five outcomes are all actions: the four renderable ones name `--sync --write`, and the two malformed ones (an opening marker with no closing one, markers that disagree on the version) name the hand edit — delete both markers and run `--sync --write` — because "fix it by hand" is the clearest action there is, and a marker is not worth blocking a release over (user-approved: option 1 of three, over leaving them notes and over calling them drift).
- D14: The prose a person reads names **their** things and never this suite's control surface. Allowed: their files and paths, their config keys and values with what each does, their repos and branches, their harness's own tokens (`/reload`), and a public CLI they may choose to run (`npx skills add … -g`). Banned: every flag (`--check`, `--sync`, `--write`, `--no-agents`, `--agents`), every mode token (`mode:init`, `mode:check`), every path inside this suite (`detect.sh`, `scripts/…`), the script's class prefixes (`drift:`, `action:`, `note:`, `template:`) and its `verdict:` line, and the internal fallback paths (`built-in .sassywares/worktree/create`). A finding becomes a sentence about their project plus an offer: "your glossary is still at `CONCEPTS.md`, the old path — want me to move it?", never "run `detect.sh --sync --write`" (user-directed: "the files and the config keys being named is fine … internal vocab … should not be outputted").
- D15: The report's three headings are plain words — **Broken**, **Needs your call**, **Just so you know** — mapping one to one onto drift, action and note so a class still cannot be merged into another, and the report's last sentence is a plain sentence whose count and names must match the `verdict:` line exactly, with a mismatch meaning the report is wrong. The verbatim-quote device becomes that reconciliation rule instead of a quoted machine line (user-approved: option 1 of three, over keeping `Drift/Actions/Notes` and over a flat list: headings are what stop the flattening, and they need no vocabulary to do it).
- D16: This is a fifth phase, not part of the prose docs phase. P4 documents the mechanism (the classes as the script emits them, `check.accept`, the legacy row); P5 rewrites what a person reads — step 9's twelve-item sentence, `check.md`'s report section, `init.md`'s twelve question bullets, and `harness.md`'s command rule. README keeps its commands: it is documentation for an operator, not a report to a user (user-approved: option 1 of three, over folding it into P4).

**Superseded by R03:** the accept half of D7, D8, D10 and D16 is historical. `check.accept` was removed after the plan shipped; the third class, the verdict line, the label set and the prose report stand. R03 records the removal, the compatible nonblocking cleanup, and the explicit user-approved deletion. The decisions above are left as written.

## Constraints

- Severity only: `action:` changes what a check run *says*, never what it does. No new gate, no new write, no new prompt, and no new blocking of the close-out (D2).
- Drift semantics are frozen: no existing `drift:` line changes class, and nothing new becomes drift. The sweep stops at D4, D8, D9, D11 and D13 — a further note is a separate change. The one exception is R02, and it narrows rather than widens: the reports-ignore drift already existed for an explicit `dogfood.reports`, and it now fires only once a run could write there (`enabled: true` or that path exists). An omitted key is still not judged. No line changes class and no note becomes drift; same line, same class, same closing.
- No `--fix`, no repair, and no migration: the suite still never moves a project-owned file (D8).
- Risk: `check.accept` read as a blanket mute. Mitigated by the verdict line counting what is accepted, and by a label that no finding raises being an action itself.
- Gate-free by request (R01): no phase carries a QA table. The gate is one real run on a cloned repo in P6, judged by the user.

## Deferred

None — every branch the grill opened is a decision.

## Assumptions

None — every branch was answered explicitly; "Go ahead" and the numbered answers are user-approved decisions, recorded as such.

## Phase tracking

| Phase | Goal | Status |
|-------|------|--------|
| P1 | The class, the verdict line, and `check.accept` | Done |
| P2 | The findings themselves, promoted and named | Done |
| P3 | Consumers: the alert line and this repo's own accept | Done |
| P4 | The prose: check.md, SKILL.md step 7, config.md, README, AGENTS.md | Done |
| P5 | The words a person reads: step 9, check.md's report, init.md's questions, harness.md | Done |
| P6 | The run a person judges: clone a repo, run setup, present it (R01) | Done |

Status values: `Pending` | `In progress` | `Blocked` | `Done`

`Done` on a phase means its code was approved. There is no per-phase checklist: the whole plan is judged once, by P6's run (R01).

## Phases

### P1 — The class, the verdict line, and `check.accept`

**Goal:** `check.sh` can classify a finding as an action, end on one parseable verdict line, and honour an accepted finding — with no existing finding reclassified yet.

**Why this slice:** the machinery ships and is proven against a real action before any existing finding changes class, so a later regression is a finding problem, not a verdict problem.

**Review:** logic

**Work (vertical):**
- Shell: an `act()` helper beside `note()`/`bad()`, an action counter and label set, and the `verdict:` line replacing the final `config matches the tree` note (clean / N actions / rejected on drift). `check_with_node`'s protocol admits `action` too, so a node checker's finding can never vanish into an unknown kind.
- Config: the `check:` block (`accept: []`) in `lib/proposal.sh`'s template, validation of the accepted list, and `--sync`'s merge keeping it byte for byte in the same way it keeps every accepted value.
- Tests: `tests/check-findings.sh` opens with the stale-accept vehicle — the one action that exists before P2 — and proves the verdict line, `$? = 0`, no verdict line on drift, accept never silencing drift, and accept surviving `--sync --write`.

**Done when:** a fixture with `check.accept: [hooks]` and no declared hook prints one `action:` naming a stale accept and ends `verdict: 1 action, not drift — config matches the tree: hooks` with exit 0; the same fixture with an invalid value still prints `drift:`, exits 1, and prints no verdict line; `--sync --write` leaves the accepted list intact.

### P2 — The findings themselves

**Goal:** every finding D4, D8, D9, D11 and D13 names is reported as an action with both closings, and everything D4 lists as a note still reads as a note.

**Why this slice:** the classes exist after P1, so this is the change a user actually sees — the three knit findings and the five fence rows, each with the command that closes it.

**Review:** logic

**Work (vertical):**
- Shell: promote template lag, the routing block's five outcomes, a `draft` strategy, the untracked lock, dead hooks, a declared-but-gone worktree script, and the dogfood legacy recipe (D11); add the one-row legacy table for the glossary with the topology-aware move and both config lines; add the frontmatter reader for `artifacts.strategy`'s `status`.
- Shell: leave `.claude/skills`, dogfood off, a repo deliberately not dogfooded, aliases unwired, over-quota reports, a missing `knowledge.read` path, the built-in fallback, and the mid-migration recipe leftover as notes.
- Tests: a `tests/check-findings.sh` case per label, plus one negative case asserting the note list stayed notes.

**Done when:** a copy carrying a root `CONCEPTS.md`, a status-less strategy and no routing block prints exactly three actions naming `concepts path`, `strategy` and `agents-md`, exits 0, and its verdict line names all three; fixing each one clears its own action and nothing else's.

### P3 — Consumers

**Goal:** no caller reads pending actions as clean, and this repo's own deliberate no-block is recorded instead of reported forever.

**Why this slice:** the script and prose are honest by now; this is the part that keeps a *second* run from lying — the consumer sync and the close-out selfcheck.

**Review:** logic

**Work (vertical):**
- Shell: `setup_alert` in `.agents/skills/sassy-skills-closeout/scripts/sync` parses the `action:` prefix into its `out of date — …` line; `closeout`'s `run_check`/`has_line` usage is confirmed to ignore actions (no change to its gates).
- Config: this repo's `.sassywares/config.yaml` records `check.accept: [agents-md]`, and its own `--check` ends `verdict: clean — config matches the tree, 1 accepted: agents-md`.
- Tests: `tests/consumer-sync.sh` gains the case where a consumer with pending actions reports `out of date — action: …` while the sync still completes.

**Done when:** a consumer carrying a root glossary reports its action in the setup column and syncs anyway, this repo's own check exits 0 with one accepted entry, and the close-out selfcheck prints no `agents-md` finding.

### P4 — The prose

**Goal:** every document that teaches the old two-class vocabulary teaches the three-class one, with the two hard rules.

**Why this slice:** the script was never the whole bug — `check.md` and `SKILL.md` taught the tone that filed three findings under "none of these are drift or block anything".

**Review:** surface

**Work (vertical):**
- `skills/sassy-setup/references/check.md`: the classes as the script emits them, `check.accept` and its two hard rules, and the legacy row. The report's plain-word sections and its reconciliation rule are P5's.
- `skills/sassy-setup/SKILL.md` step 7: the class list and the verdict line as the check emits them — step 9's report is P5's.
- `skills/sassy-setup/references/config.md`: the `check.accept` key, its label set, the stale-label rule, and that it can never silence drift.
- `README.md`: the four sentences that call these findings notes (lines 36, 328, 335, 358) now name actions and exit 0.
- `AGENTS.md`: ten scripts in the testing list, and the close-out selfcheck sentence naming the accepted entry.

**Done when:** no shipped document tells a reader that a pending action is a note, and `config.md` alone is enough to write a correct `check.accept` list.

### P5 — The words a person reads

**Goal:** nothing this skill says to a person names a flag, a mode, a script path or a class — a finding is a sentence about their project, followed by an offer.

**Why this slice:** D14 and D15 act on the layer above the script. A check can be perfectly honest and still be answered with "I haven't run either sync — tell me if you want one", which is exactly what knit got back.

**Review:** surface

**Work (vertical):**
- `SKILL.md` step 9: replace the twelve-item single sentence with a short ordered report — what was checked, the three plain-word sections, one closing sentence, the harness reload, what is left over — naming their paths, keys and values and nothing of ours (D14, D15).
- `references/check.md`: the report section — the three headings, the reconciliation rule, the no-re-ranking rule, and offer-not-command: the agent offers, the user says yes, the agent runs whatever it needs and never prints it.
- `references/init.md`: the twelve question bullets rewritten as questions a person answers without reading `config.md` — "should I cut a branch before each change, or work where you are?" — keeping a key or value only where it clarifies (`pr.merge: true` means every green PR merges itself), and never naming `mode:init` as the fix for something.
- `references/harness.md`: scope its command rule — a public command the user runs (an install, `/reload`) is written out; this suite's scripts and flags are never written, they are offered.
- `SKILL.md` step 8: the workspace sentence about the pin and the snapshot said in plain words.

**Done when:** a report from `mode:check` on a project with a root glossary, a draft strategy and no routing block contains no `--` flag, no `detect.sh`, no class prefix and no `verdict:` — and still names all three items, each under the right heading.

### P6 — The run a person judges (R01)

**Goal:** prove the whole plan on a project nobody tuned, and let the user judge the report — the artifact this plan exists to fix.

**Why this slice:** P1–P5 are judged by reading rules, and rules are what produced the report knit got. This is the only phase whose output is a report someone actually reads, on a repo nobody prepared.

**Review:** surface — a fix that lands in `check.sh` here goes back through the phase that owns it.

**Work (vertical):**
- Clone a real repo the user picks into `$TMPDIR` — one with a glossary, a strategy and an `AGENTS.md`, or a mid-size public repo if they have no preference. It is throwaway, never theirs.
- Run `mode:init` end to end, answering its questions the way a person would, and keep every question verbatim in the order it was asked.
- Run `mode:check` on the result; then break one config value on purpose and re-run, so a real drift is seen in both places.
- Present: the questions asked, verbatim; the report as rendered; the config written; what was deliberately left alone; and the one judgement question.
- Throw it away: the clone, any worktree it made, `ls ~/.sassywares/worktrees`, and `git worktree list` in this repo.

**Done when:** the user has approved the presentation or asked for revisions, and the clone, its worktrees and its temp directory are gone.

## Revisions

| R | Date | Class | Target | Summary | Status |
|---|------|-------|--------|---------|--------|
| R01 | 2026-12-06 | scope | P1–P5, P6 | Drop every QA table (`qa: off`) and judge the whole plan once, on a cloned repo, by the user | applied |
| R02 | 2026-12-07 | gap | P2, P4, P5, P6 | P6 found the reports ignore fired before a run could write; judge an explicit key only once `enabled` or its path exists, keep an omitted key unjudged, and reconcile the prose | applied |
| R03 | 2026-12-07 | scope | P1, P3, P4, P5, P6 | Remove `check.accept` and the generated check block; keep every finding visible, make an older block a nonblocking cleanup deleted only on request, and prove the documented legacy shapes survive a sync | applied |
