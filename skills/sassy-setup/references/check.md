---
suite: sassy-skills
artifact: reference
generated_by: sassy-setup@0.17.3
---

# Mode: check — verify an existing setup, write nothing

Read the shared sections in `SKILL.md` first, including steps 7–9. This file is only what a check run does differently: it enters at step 7 and never runs steps 1–6.

1. **Enter at step 7.** No detection, no questions, no config write: a folder that is already wired is verified, never rebuilt from detection. Run `scripts/detect.sh --root <path> --check` exactly as step 7 says, and report each finding under its own class: every `drift:` line verbatim, every `action:` line together with the fix it prints, and every note line as context — or the `verdict:` line when the run found no drift. Drift prints no verdict line.
2. **Report the scope you found.** Check the skills and the agents exactly as step 5's **Installed** rules say, and report the scope each was found in or what is missing. **Check installs nothing** — a missing suite or roster is reported with the fix, and it does not block step 8.
3. **Commit only dirty setup-owned files.** Step 8 applies only when something setup already owns is uncommitted — an edited config, a scaffold nobody committed, a pin that drifted — and only when step 7 has no drift. Nothing dirty, nothing to commit.
4. **Report as step 9 says,** then name what closes each finding: the command an action printed, and for drift the entry to edit plus `mode:init`.

A check run never edits the config, never installs a skill or an agent, never rewrites the tree, and never scaffolds a recipe. A check that "just fixes it while it is there" has become an unapproved `init`.

| Rule | Requirement |
|------|-------------|
| Check reports, init repairs | Nothing is corrected in place, approved or not, and every finding names its own fix. A `drift:` line's fix is `mode:init`. An `action:` line carries the exact closing: `--sync --write` for template lag and a missing or stale routing block, the printed move plus both config lines for a legacy glossary, the move plus one config line for a legacy dogfood recipe in a `repo` (a `workspace` gets the split with no command), `sassy-strategy` for a `draft` or status-less strategy, and the entry to add, remove, or execute for a dead hook, an untracked `skills-lock.json`, or a declared worktree script that is gone. |
| The three classes are the script's, never the report's | `drift:` is the only blocking class. `action:` is a finding one command closes and a wired project is expected to satisfy. A note is the project's own choice or a hint with no command. Report each finding under the class it was printed with; never promote a note or demote an action. |
| Actions never block | An `action:` line never changes the exit status: the run exits `0`, and a release, a close-out, and a consumer sync proceed. `drift:` exits `1`; a broken install exits `2`. A caller that wants "fail when actions pile up" greps the verdict line. |
| The strategy's presence is a note, its status is an action | A file at `artifacts.strategy` whose frontmatter `status` is `draft` or absent is an action with `sassy-strategy` as its closing. No file at all is a note: nothing has been started, so nothing has failed. A `STRATEGY.md` at the root that is not the configured path is a location note — the suite never calls a deliberate placement wrong. |
| No detection | A check compares the file to the tree; it never re-derives the config from the tree and calls the difference drift. |

## The three classes

Each finding is one line, and the indented lines under an action are its two closings. `drift:` and `action:` carry a class prefix; a note is a plain indented line with no prefix, because there is no command to attach:

```text
  drift: <what breaks a rule, and the entry to edit>          exit 1, blocks step 8
  action: <label> — <what to do>                              exit 0, never blocks
    accept: add '<label>' to check.accept in .sassywares/config.yaml
  <plain indented context line>                               note, exit 0
```

`drift:` is frozen: no action was ever drift, and no note became drift. A node checker that reports a finding without a label still gets an action — named `node` — so a printed action and the verdict that counts it always agree.

## The verdict line

Every run with no drift ends on exactly one `verdict:` line, and it is the last line. It names the class first, so a caller can prefix-match it, and every action by label:

```text
verdict: clean — config matches the tree
verdict: clean — config matches the tree, 1 accepted: agents-md
verdict: 2 actions, not drift — config matches the tree: template, strategy
verdict: 1 action, not drift — config matches the tree: hooks — 1 accepted: agents-md
```

The count is emitted actions, not distinct labels: one label raised twice is two actions. The accepted clause trails the label list after an em dash when there are actions, and follows the clean phrase directly when there are none. A run with drift prints no verdict line at all.

## `check.accept` — a declined finding

`check.accept` is an inline list of labels in `.sassywares/config.yaml`:

```yaml
check:
  accept: [agents-md]
```

The eight labels the check's own findings raise are `template`, `agents-md`, `concepts path`, `strategy`, `lock`, `hooks`, `worktree-script`, and `dogfood.recipe path`. Two more can appear in the output without being members of that set: a finding from a node checker with no label is reported as `node` (an empty label matches nothing, so it can never be accepted), and a stale `check.accept` entry is reported as an action labelled with that entry. `strategy path` is in none of these, deliberately: a strategy's location is a note, so accepting it could only ever be a stale accept.

An accepted label is not printed as a finding and is not counted as an action; the run records that the accept was used and names it as *accepted* in the verdict line. Two hard rules:

- **It can never silence a `drift:` line.** Accept covers actions only; drift still prints, still exits `1`, and still blocks.
- **A label no finding raised is itself an action.** The check judges `check.accept` after every finding has had its chance, so a stale entry cannot lie about the tree: it is reported with the label named and exit `0`, and the fix is to clear the finding and drop the label, or remove the label.

The list survives `--sync --write` byte for byte, like every other value the check accepts. An invalid value — a block list, or anything that is not an inline list — is drift, reported with the shape to write.

## The one legacy row

There is exactly one legacy finding, the root `CONCEPTS.md`. The suite itself wrote the glossary there and abandoned the path when it moved the default under `docs/`, so a file at the old path is a row the suite is responsible for. Its action carries the topology-aware move (`git mv` when the file is tracked in a repo, `mv` when the root is not a repo) **and** both config lines — `artifacts.concepts: docs/concepts.md` and the matching `knowledge.read` entry — because moving the glossary alone leaves `knowledge.read` pointing at a file that no longer exists. If `docs/concepts.md` already exists the action says so and asks for a hand merge; the suite never overwrites a project's file.

A root `STRATEGY.md` is not legacy: it is a convention the suite never wrote, so its location is a note and only its status is reported. One fact, one row — there is no general deprecation engine, and no other path in the schema has a previous home to migrate from.

## What the template action means

A config can match the tree and still be behind the shipped template: a block, a key, a comment layer, or a commented example that a later version added is missing, so the next reader gets a thinner file than [`config.md`](config.md) documents. `--check` prints it as an action — `action: template — --sync --write would add worktrees, dogfood and refresh the comments (values the check accepts stay)` — and still exits `0`. It is never drift: every value the file declares is valid.

The fix is `bash scripts/detect.sh --root <path> --sync --write`, which merges the template onto the file; a project that declined the block takes the same merge with `--no-agents` (config only, `AGENTS.md` untouched), and `--agents` syncs only the block. It keeps the line of every leaf the check accepts — value and same-line trailing comment, byte for byte — so a project's `"*": main  # confirmed: …` stays exactly as written, and takes every block, key, comment, and example the file lacks from the proposal. A malformed value is not accepted, so it is replaced, the same judgement the check makes. Without `--write` it is a dry run that prints the merged file and writes nothing; a second run reports `already current` and touches nothing.

Report the action and the command; run the sync only when the user asks, the same as every other repair.

## What the strategy finding means

Check reads presence, and the frontmatter `status` when the file exists; it never reads the content for a verdict and never edits it. `active` reports the path and nothing else. `draft`, or a file with no `status`, is an action with `sassy-strategy` as its closing. `absent` is the note the artifacts pass prints: nothing has been started, and an unwritten strategy breaks nothing. The rules are [`anchors.md`](anchors.md), and the report line is step 9's.

## What a worktree finding means

`worktrees.create` and `worktrees.remove` are the project's own files, so a check never hashes them and never treats them as suite-owned. Five outcomes:

- **Declared and executable** — a note naming the path. Nothing to do.
- **Declared but missing or not executable** — an action, never drift:
  `action: worktree-script — worktrees.create 'scripts/worktrees/create' is missing or not executable — the built-in .sassywares/worktree/create is used instead. Fix: recreate 'scripts/worktrees/create', or remove the 'worktrees.create' key`.
- **A wrong shape** — whitespace, an absolute or `~/` path, `..`, a list, or a
  block — is drift: `--check` names the key and the value, and the fix is one
  relative path with no arguments.
- **No `sassywares:scaffold` header** — a note naming the file: it carries no
  header, so the run cannot tell whether it prints the `WT_*` block. Provenance,
  never drift.
- **A legacy key** — `up:`, `down:`, or `hooks.worktree` — a `drift:` line that
  names the key, says the lifecycle moved into the project's create/remove
  scripts, and gives the exact edit (delete the `up:`/`down:` line, or the
  `worktree:` block under `hooks`). The fix is `mode:init` and only when the user
  asks for it; a check never deletes the key itself.

A scaffold header's `version=` is provenance, not a pin, so an old scaffold
version is never drift — [`scaffold-header.md`](scaffold-header.md).
