---
suite: sassy-skills
artifact: reference
generated_by: sassy-ticket@0.17.5
---

# Configure the tracker the user chose

The user asked to set up ticket/issue tracking: this is `mode:config`. They
already have a tracker in mind — a product, a board, or the project's own app.
This mode records that choice and the operations it serves. It never helps pick
one, never ranks or names a product, and starts no ticket work.

Read the `sassy-setup` skill's `references/tickets.md` for the `tickets` schema,
the five operations, and the override forms. This file is the order.

## 1. Ask for the tracker the user already uses

Ask one question: **"Which tracker or issue system does this project already
use?"**

- A name or short label is the answer, as the user says it. It is a label, not an
  integration: it selects no provider, authorizes no tool, and stores no
  credential.
- If they have not chosen one, stop here. Do not suggest products, do not
  compare boards, and do not infer one from connected tools or the repository.
  Say ticket-less work is unchanged and that they can run this mode again once
  they have chosen. Choosing a tracker happens outside this suite.
- If they name something ambiguous, ask which single label the project should
  record. Never record two trackers as one run.

## 2. Ask which operations need a project override

The five operations are `read`, `search`, `create`, `comment`, and `upload`.
An operation with no override uses whatever tracker tools the harness has
connected; that is the normal case and needs no adapter. Ask whether any of them
should instead go through the project's own skill or script — for example a
project rule that reads or writes tickets differently.

Both forms are first-class, per operation:

| Form | Means | Requirement |
|-------|-------|-------------|
| `skill:<project-skill> [args…]` | load a skill in the project's `.agents/skills/` | the skill exists; a suite `sassy-*` skill is never an override |
| `script:<relative-path>` | execute one file inside the project | the file exists, is executable, and stays inside the project |

Never invent an override, an argument, or a target. If the user names none,
configure the tracker alone — that is complete and uses the connected tools.
Take the entry exactly as the user says it, then let the script validate it.

## 3. Preview the exact change

Run the bundled script **without** `--write`. It prints the merged config and
writes nothing:

```bash
bash <sassy-ticket skill>/scripts/ticket-config --root <project> --tracker <name>
```

Add one `--op <operation>=<entry>` per override the user named. To remove an
override, use `--unset-op <operation>`; entries not named are preserved.

Show the user the change in the file they will get — not a summary of it:

- the path, `.sassywares/config.yaml`;
- the `tickets:` block that changes, with the tracker and any operations;
- that every other key and comment in the file stays as it is, and existing
  operations not named are kept.

Then ask plainly whether to write it. A no, a cancel, or an unclear answer ends
the mode with the file untouched. The script refuses a missing target, an
absolute or escaping script path, a suite skill, an unknown operation, a
malformed `tickets:` block, and operations without a tracker; report its reason
in the user's words and let them correct the choice. Never write a config by
hand to get past a refusal.

## 4. Write only on approval

After an explicit yes, run the same command with `--write`. It writes only
`.sassywares/config.yaml` and prints the path it wrote. Then run setup's check:

```bash
bash <sassy-setup skill>/scripts/detect.sh --root <project> --check
```

Report the tracker it now names and any drift it raises. The check's
"ticket/issue tracking: not configured" note disappears once the tracker is
written. A drift line about an override is fixed by correcting or removing that
entry, not by falling back to the connected tools.

## Rules

| Rule | Requirement |
|------|-------------|
| The user chooses the tracker | Record the label they named. Never propose, rank, compare, or select a product, and never infer one from a connected tool, the repo, or a previous run (D10, D30, D36). |
| No ticket work in this mode | Configuration changes pointers only. It does not read, search, create, comment on, or upload anything, and it does not engage ticket handling for the current run. |
| Preview and approval first | The exact merged config is shown and approved before `--write`. Nothing is written on an inferred yes, and a cancelled run leaves the file byte for byte. |
| Preserve the rest | Every key and comment outside the `tickets:` block is untouched, and existing operations not named are kept. The script owns the merge; do not rewrite the file around it. |
| Pointers, never secrets | A tracker label and an operation entry only. Never write a token, password, or key into the config, and never shell-evaluate an entry. |
| Ticket-less work is unchanged | Leaving `tickets:` absent, or cancelling this mode, changes nothing: no tracker offer, no ticket handling, and no altered workflow (D2, D5, D34). |
