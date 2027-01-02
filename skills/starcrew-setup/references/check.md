---
suite: sassy-skills
artifact: reference
generated_by: starcrew-setup@1.0.0
---

# Mode: check — verify an existing setup

Read the shared sections in `SKILL.md` first, including steps 7–9. This file is only what a check run does differently: it enters at step 7 and never runs steps 1–6.

1. **Enter at step 7.** No detection, no questions, no config write: a folder that is already wired is verified, never rebuilt from detection. Run `scripts/detect.sh --root <target> --scope <scope> --check` exactly as step 7 says. **`detect.sh --check` validates config and the suite skills only; it does not inspect, classify, or write role definitions.** Its three classes are your own checklist, not the report's prose: the `drift:` lines are step 9's **Broken**, the `action:` lines its **Needs your call**, and the plain note lines its **Just so you know**. Keep the class vocabulary to yourself; the verdict line is never shown, and neither a class prefix nor a flag ever reaches the person.
2. **Report the scope you found.** Inspect the skills and the agents separately exactly as step 5 and `references/harness.md` say. For each role, report already present, stale, conflict, unavailable, or missing with its effective scope and provenance when known; a custom or shadowed definition is a conflict, and an unsupported or untrusted capability is unavailable. **Check inspects and reports only** — it installs, previews for approval, and wires nothing, and changes no agent definition. Role inventory/status notes are separate from config findings: they are not `detect.sh` actions, never enter the config verdict or action count, and are reported in step 9's separate **Role inventory** block, not duplicated under **Needs your call** or **Just so you know**. Only a genuinely missing role may carry a fresh-init addition offer, once in that block; a stale or conflict role says the user resolves it explicitly through their harness outside setup then reruns setup to re-evaluate (never overwrite, auto-refresh, or deletion-only), and an unavailable role names the missing capability with no write offer. None of it blocks step 8.
3. **Commit only dirty setup-owned files.** Apply step 8 only to approved, attributable project-specific material when there is no drift. Inspect the complete diff, untracked contents and index. Block mixed or uncertain files and revalidate immediately before delegation. Never stage skills, locks or shared tooling. Global and defaults scopes never commit.
4. **Report as step 9 says,** then offer what closes each finding: for drift, the config entry to edit and a fresh setup run; for an action, the supported change or manual recovery that would close it. The detector and role inspection write nothing; the separate step 8 commit gate may commit already-dirty setup-owned files. For a supported write the person accepts, open a setup run that shows exactly that one change, writes only it, and reports it. For manual recovery, leave the file alone and offer to recheck after the owner resolves it. Never hand them a flag or a script path to type.

A check run never edits the config, never installs a skill or an agent, never rewrites the tree, and never scaffolds a recipe. A check that "just fixes it while it is there" has become an unapproved `init`.

| Rule | Requirement |
|------|-------------|
| Check reports, init repairs | Nothing is corrected in place, approved or not, and every finding has its own closing. A `drift:` line's closing is a fresh setup run. An `action:` line carries the exact change the check prints: approved routing sync for a missing block or manual review for a refused replacement (below), the printed move plus both config lines for a legacy glossary, the move plus one config line for a legacy dogfood recipe in a `repo` (a `workspace` gets the split with no command), `starcrew-strategy` for a `draft` or status-less strategy, and the entry to add, remove, or execute for a dead hook or a declared worktree script that is gone. |
| The three classes are the script's, never the report's | `drift:` is the only blocking class. `action:` is a nonblocking finding with a specific next step, which may require the owner’s judgment. A note is the project's own choice or a hint with no command. Report each finding under the class it was printed with; never promote a note or demote an action. |
| Actions never block | An `action:` line never changes the exit status: the run exits `0`, and a release and close-out proceed. `drift:` exits `1`; a broken install exits `2`. A caller that wants "fail when actions pile up" greps the verdict line. |
| The strategy's presence is a note, its status is an action | A file at `artifacts.strategy` whose frontmatter `status` is `draft` or absent is an action with `starcrew-strategy` as its closing. No file at all is a note: nothing has been started, so nothing has failed. A `STRATEGY.md` at the root that is not the configured path is a location note — the suite never calls a deliberate placement wrong. |
| No detection | A check compares the file to the tree; it never re-derives the config from the tree and calls the difference drift. |

## The three classes

Each finding is one line. An action carries its fix in the same line, because there is not a second closing to attach. `drift:` and `action:` carry a class prefix; a note is a plain indented line with no prefix, because there is no command to attach:

```text
  drift: <what breaks a rule, and the entry to edit>          exit 1, blocks step 8
  action: <label> — <what to do>                              exit 0, never blocks
  <plain indented context line>                               note, exit 0
```

`drift:` is frozen: no action was ever drift, and no note became drift. A node checker that reports a finding without a label still gets an action — named `node` — so a printed action and the verdict that counts it always agree.

Labels are the fixed set the findings raise: `agents-md`, `concepts path`, `strategy`, `hooks`, `dogfood.recipe path`, `check.accept` (a legacy block being cleaned up), and `node`. The label is the verdict line's vocabulary, never a config key: no label can be accepted or silenced.

## The report a person reads

The check's own output is for the run, not for the person: its class prefixes and its verdict line are the agent's checklist and are never shown. Step 9 turns each finding into a sentence about their project, in this order:

| Heading | What belongs under it |
|---|---|
| **Role inventory** | Separate from the config findings: one line per role naming already present, stale, conflict, unavailable, or missing, its effective scope, and provenance when known. A genuinely missing role alone may carry one fresh-init addition offer; stale, conflict, and unavailable roles state their distinct user route or missing capability and never an overwrite, refresh, or deletion-only suggestion. This block is not counted in the config verdict or action count and is not repeated in the sections below. |
| **Broken** | Every drift. What is wrong in their files or configuration, where, and what fixing it changes. One bullet each, ending in an offer to fix it. |
| **Needs your call** | Every action. What the project could do next, in their words, with an offer that closes it: the move or edit, the interview that finishes the strategy, adding a missing routing block or reviewing an existing one without overwriting it, the dogfood recipe still at its old path, the leftover `check:` block an older setup wrote. An action that records a decision already made — a repo that keeps no routing block, a block its owner means to keep — is named as their choice, without an offer; a declined decision is not reopened on every run. |
| **Just so you know** | Every note. Their own choices and harmless context — a scope a skill was found in, agent QA off, a missing folder they do not read. One short line each, with no offer and no suggestion attached. Role statuses belong in **Role inventory**, not here. |

Two hard rules, for every run:

- **Never file a finding under a heading that says nothing needs doing.** An action under *Just so you know* is the flattening this report exists to prevent; a note under *Broken* is the same lie in reverse.
- **Never re-rank the class the check assigned.** The report chooses their words, never a different class. If a finding reads like drift, it is drift; if it has a fix to offer, it is an action; if it is their own choice, it is a note.
- **Keep role status and config findings apart.** Role inventory is its own block; it neither adds to nor changes the config verdict/action tally, and its missing-role offer appears exactly once, never duplicated or contradicted elsewhere in the report.

**The offer convention.** A finding is a sentence about their project followed by an offer — "your glossary is still at `CONCEPTS.md`, the old path — want me to move it? **1** Move it · **2** Leave it." — unless it is a decision already made, which is named without one. The agent offers, the user says yes, and then — because a check run never writes — the agent opens a setup run that shows exactly that one change, writes only it, and reports the outcome. It never hands the person a flag to type or a script path to run. The only commands written out are the reload step the running harness documents (per `references/harness.md`) and a public command the user may choose themselves (see README Installation).

**Reconciliation.** The report's last sentence says in plain words what was found and what was left alone. It reconciles against the findings, never against notes: notes are not counted by the verdict line at all, so a clean run that printed them does not mean nothing was found. Where there is a verdict line, the count and names must match it exactly — a mismatch means the report is wrong, not the check — and the line itself is never shown. A drift run prints no verdict line, so its **Broken** bullets reconcile against the `drift:` lines the run did print.

## The verdict line

Every run with no drift ends on exactly one `verdict:` line, and it is the last line. It names the class first, so a caller can prefix-match it, and every action by label:

```text
verdict: clean — config matches the tree
verdict: 2 actions, not drift — config matches the tree: strategy, agents-md
verdict: 1 action, not drift — config matches the tree: hooks
```

The count is emitted actions, not distinct labels: one label raised twice is two actions. A run with drift prints no verdict line at all.

## `check.accept` — removed

The key is gone, and there is no replacement. Every finding is reported on
every run; declining an action does not suppress it or record a decision in
config. The cleanup action is nonblocking; separately reported drift remains
blocking, and notes remain notes.

An older config may still carry the block. That is compatible, never drift: the
check reports one action labelled `check.accept` naming the deletion, and
`--sync --write` leaves the block byte for byte, in whatever shape it was
written — inline list, block list, or a header with a trailing comment. Deleting
the `check:` block is the whole cleanup. Setup deletes it only when the user
asks, never as part of a sync or template merge; no check block is ever
generated. Once it is gone, a config written by that older setup still passes —
the key was the only difference.

## The one legacy row

There is exactly one legacy finding, the root `CONCEPTS.md`. The suite itself wrote the glossary there and abandoned the path when it moved the default under `docs/`, so a file at the old path is a row the suite is responsible for. Its action carries the topology-aware move (`git mv` when the file is tracked in a repo, `mv` when the root is not a repo) **and** both config lines — `artifacts.concepts: docs/concepts.md` and the matching `knowledge.read` entry — because moving the glossary alone leaves `knowledge.read` pointing at a file that no longer exists. If `docs/concepts.md` already exists the action says so and asks for a hand merge; the suite never overwrites a project's file.

A root `STRATEGY.md` is not legacy: it is a convention the suite never wrote, so its location is a note and only its status is reported. One fact, one row — there is no general deprecation engine, and no other path in the schema has a previous home to migrate from.

## What the dogfood reports finding means

`dogfood.reports` is judged only when the key is explicit. In a `repo` topology
that path must be gitignored once a run could write there — `enabled` is `true`,
or the path already exists — because a run's logs and screenshots would
otherwise be committed without anyone noticing. With dogfood off and no reports
directory the check is silent: nothing can be written yet.

An omitted key is **not** judged, even when dogfood is enabled or the
`.sassywares/dogfood/reports` default already exists. The default still applies
to a run and setup writes its ignore line on every `repo` run, but the check
never assumes a key the user did not write; it must not invent drift for a path
nobody configured. That is a known limitation, not a clean bill — a project that
removes the line or skips setup is not flagged until it writes the key. A custom
path is likewise the project's to ignore: setup's fixed `/dogfood/reports/` line
covers only the default. The finding is drift, and its closing is the ignore
line, never an edit by the check. Ownership and the ignore file's lines are in
[`dogfood.md`](dogfood.md).

## What the ticket observation store finding means

The ticket probe store at `.sassywares/tickets/sessions/` is judged like any
other suite-written path: once that directory exists in a `repo` topology it
must be gitignored, because a committed observation leaks the tracker, harness,
and account or workspace scope into history. An ignored store is a note; an
unignored one is drift whose only closing is the ignore line. A workspace or
non-repo root has no ignored checkout, so `scripts/ticket-observe` refuses to
write there and the check has nothing to judge. Ownership and the append-only
rules are in [`tickets.md`](tickets.md).

## Routing-block recovery

Offer an approved create or append only when the file or block is missing. An older marker alone does not prove that the block is unmodified. If sync refuses replacement (including an unrecognized older block), never offer to overwrite it, even with approval. Show the differences when available. The owner can keep the block or manually reconcile it with the current template, preserving project instructions, then rerun check. Leave newer blocks alone. Malformed or ambiguous markers need manual repair before retrying.

## What a routing-block read or comparison error means

If reading or scanning an existing `AGENTS.md` or the bundled template fails — including its markers, version, or block — or copying the existing file for an append fails, the check reports an `agents-md` action without calling the block stale or suggesting replacement. Report that it could not be checked and offer to rerun once the file and template can be read. Sync leaves `AGENTS.md` untouched and exits nonzero on that error.

## Sparse configuration

Missing optional keys or comments do not need a refresh. Sync never fills them in. Use effective decisions for checks and explain a single key when requested. Report missing user tooling and unsupported project copies separately. Never install, remove or repin anything.

## What the ticket configuration note means

With no `tickets.tracker`, the check prints one note naming the route to set it
up. The note reads `ticket/issue tracking: not configured` and names
`starcrew-ticket` for the tracker the project already uses. Nothing else is said.
It is never an action, never drift, and never a gate: ticket work is optional,
so an unconfigured project is complete. The note prints with drift and actions
too, because a note is not conditional on a clean run, and it names no product.
It names no mode or flag either: the report is written for the person, and the
route is a skill they can ask for, not a token they type. When the person asks
to set ticket tracking up, run `starcrew-ticket`'s `mode:config`; the note itself
never says so. A configured tracker is the `tickets.tracker: <name>` note the
tickets pass already prints, and the note is absent. The mode's discovery,
tracker confirmation, evidenced connections, permission-gated probe, and
preview/approval/preservation rules are in `starcrew-ticket`'s
`references/configure.md`.

## What the strategy finding means

Check reads presence, and the frontmatter `status` when the file exists; it never reads the content for a verdict and never edits it. `active` reports the path and nothing else. `draft`, or a file with no `status`, is an action with `starcrew-strategy` as its closing. `absent` is the note the artifacts pass prints: nothing has been started, and an unwritten strategy breaks nothing. The rules are [`anchors.md`](anchors.md), and the report line is step 9's.

## What a worktree finding means

`worktrees.create` and `worktrees.remove` are the project's own files, so a check never hashes them and never treats them as suite-owned. Shared tooling is required at user scope only. A legacy toolbox is diagnosed, never loaded or replaced. Workspace-only `worktrees.repos` and `worktrees.groups` are drift outside workspace topology. In a workspace, a check validates the allowlist, dependency groups, executable in-bound hooks, `create`/`remove` pairing at root and repo-local scopes, and root copy directives without running hooks. A single-sided lifecycle declaration is drift naming the present key, its missing counterpart, and the no-op option; `--sync` preserves it as written. Existing managed groups' pinned legacy paths are not rewritten or loosened by an unchanged config, and there is no automatic migration or private-state edit: leave pinned paths in place for retained groups, restore the exact approved paths if changed, or plan an authorized retirement while the old paths are active before changing config — a changed path blocks lifecycle work until restored. An invalid or missing configured hook is drift, with no fallback to a different script. The standalone wrapper has five outcomes:

- **Declared and executable** — a note naming the path. Nothing to do.
- **Declared but missing or not executable** — drift. No fallback: restore the approved file or explicitly remove the declaration.
- **A wrong shape** — whitespace, an absolute or `~/` path, `..`, a list, or a
  block — is drift: `--check` names the key and the value, and the fix is one
  relative path with no arguments.
- **No `sassywares:scaffold` header** — a note naming the file: it carries no
  header, so the run cannot tell whether it prints the `WT_*` block. Provenance,
  never drift.
- **A legacy key** — `up:`, `down:`, or `hooks.worktree` — a `drift:` line that
  names the key, says the lifecycle moved into the project's create/remove
  scripts, and gives the exact edit (delete the `up:`/`down:` line, or the
  `worktree:` block under `hooks`). Closing it is a fresh setup run, and only when
  the user asks for it; a check never deletes the key itself.

A scaffold header's `version=` is provenance, not a pin, so an old scaffold
version is never drift — [`scaffold-header.md`](scaffold-header.md).
