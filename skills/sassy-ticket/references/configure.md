---
suite: sassy-skills
artifact: reference
generated_by: sassy-ticket@0.17.5
---

# Configure the tracker the user chose

The user asked to set up ticket/issue tracking: this is `mode:config`. They
already have a tracker in mind — a product, a board, or the project's own app.
This mode records that choice and how the project should connect to it. It never
helps pick a tracker, never ranks or names a product, and starts no ticket work.

Read the `sassy-setup` skill's `references/tickets.md` for the `tickets` schema,
the five operations, the override forms, and the operation contract. This file
is the order.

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

## 2. Ask how the project should connect

Ask one question: **"How should this project connect to <tracker>?"** Offer the
ways in plain words, one line each, and take the answer they give:

| Connection | What it means |
|---|---|
| A harness MCP | the tracker's tools already connected in this harness |
| Project scripts | small scripts the project owns and we write with you |
| A project skill | a project skill we create with `sassy-skill` |
| A path you already have | an existing skill, script, or command you point at |

Do not ask which tools or ticket operations the project needs: the five
operations are the suite's contract, not a questionnaire for the person. Ask
about an operation only when the user or the project raises one — a project rule
that reads or writes tickets differently — and then configure that one override
through the form below. Everything else uses the connection they chose.

Both override forms are first-class, per operation:

| Form | Means | Requirement |
|-------|-------|-------------|
| `skill:<project-skill> [args…]` | load a skill in the project's `.agents/skills/` | the skill exists; a suite `sassy-*` skill is never an override |
| `script:<relative-path>` | execute one file inside the project | the file exists, is executable, and stays inside the project |

Never invent an override, an argument, or a target. If the project raises no
operation, configure the connection alone — that is complete.

### A harness MCP

Inspect the tools actually available in this harness, and only those: what the
harness has connected right now, not a catalog and not a guess about the
product. Each harness exposes its connected tools its own way; never infer one
from the repository or the tracker's documentation.

- **Present** — say so and continue. Nothing is installed, configured, or
  changed.
- **Absent** — say plainly that this harness has no connected `<tracker>` tools,
  explain how *this harness* connects or installs an MCP, and leave that action
  to the user. Never install or configure a harness MCP yourself, never copy a
  provider's setup commands, and never recommend a provider or a different
  product. Offer to continue once they have connected it, or to take another
  connection from the table.

If the user declines to pursue the connection, stop setup there. Do not write an
operation override, and leave ticket operations unavailable. Retaining the
tracker label alone is allowed only when the user explicitly approves keeping
it: ask a plain yes or no, and write nothing without that yes. With the
approval, the tracker is the whole change and the pending connection is not
recorded.

### Project scripts

Explain that the project owns the script, then write it only with the user's
consent, following the project's own conventions: the folder and language its
other scripts use (read `AGENTS.md` and the repo before choosing), an executable
file, and the request/result contract in `references/tickets.md` — argv
`--operation <op>`, the JSON request on stdin, one JSON result on stdout. Write
only the operations the project actually needs, never a credential, and point
`tickets.operations.<op>` at it with `script:<relative-path>`. The project keeps
and edits the script afterwards.

### A project skill

Create it through `sassy-skill` (`mode:create`), in project scope, following
that skill's rules and its approval gates — its files are written only after the
user approves them there. Name it `<project>-<what-it-does>`, where the project
part is the project's own name and the rest says what the skill does to tickets
(for example `type-2-ticket` or `type-2-issue-sync`). Then point the operations
it serves at `skill:<name> [args…]`.

### A path the user supplies

Accept the integration path the user gives — an existing project skill or one
executable file inside the project — and point the operation at it through the
form in the table. Do not rewrite their file to fit, and do not invent arguments.
The bundled script validates the pointer; report its reason in the user's words
and let them correct the path.

## 3. Preview only the proposed change

Run the bundled script **without** `--write`. It prints only the addition or
change being proposed to `.sassywares/config.yaml` — never the project's whole
config — and writes nothing:

```bash
bash <sassy-ticket skill>/scripts/ticket-config --root <project> --tracker <name>
```

Add one `--op <operation>=<entry>` per override the project raised. To remove an
override, use `--unset-op <operation>`; entries not named are preserved. An
operation already set to the value you pass is a no-op: the preview says there
is no change instead of re-proposing it, and the write leaves the file alone. A
changed line keeps its existing indentation and inline comment, and removing the
last operation removes the now-empty `operations:` map rather than leaving it
behind.

Show the user that fragment, and explain what each line will be used for and
where:

- `tickets.tracker` — makes a run with no supplied ticket offer the
  existing/create/skip choice;
- `tickets.operations.<op>` — takes over that one operation, with when a run
  asks for it (a supplied ticket is read, a search is chosen, a draft is
  approved, the closeout is approved, an upload is approved);
- an operation left generic — uses whatever `<tracker>` tools the harness has
  connected.

Then say that every other key and comment in the file stays as it is and is not
shown because it does not change. Ask plainly whether to write it. A no, a
cancel, or an unclear answer ends the mode with the file untouched. The script
refuses a missing target, an absolute or escaping script path, a suite skill, an
unknown operation, a malformed `tickets:` block, and operations without a
tracker; report its reason and let the user correct the choice. Never write a
config by hand to get past a refusal.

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
| Connection-first, never a questionnaire | Ask how the project should connect — harness MCP, project scripts, project skill, or a path the user supplies — and never make the person enumerate tools or ticket operations. Per-operation overrides exist only for one the project raises (D37). |
| The MCP is checked, never installed | Inspect the current harness for connected `<tracker>` tools. If they are absent, explain the harness's connection and leave it to the user; never install, configure, or recommend a provider, and never invent a capability (D38). |
| A stop is the user's | Declining the connection ends setup with ticket operations unavailable. The tracker label survives only on an explicit yes to keeping it; otherwise the config is untouched (D38). |
| Creation is consensual | Scripts are written only with the user's consent, in the project's own conventions, and the skill is created through `sassy-skill` as `<project>-<what-it-does>` with its gates. Nothing is created behind their back (D39). |
| Preview the proposed change only | Show only the config addition or change being proposed and what it is used for, never the project's whole config. Nothing is written on an inferred yes, and a cancelled run leaves the file byte for byte (D40). |
| No ticket work in this mode | Configuration changes pointers only. It does not read, search, create, comment on, or upload anything, and it does not engage ticket handling for the current run. |
| Preserve the rest | Every key and comment outside the changed lines is untouched, and existing operations not named are kept. The script owns the merge; do not rewrite the file around it. |
| Pointers, never secrets | A tracker label and an operation entry only. Never write a token, password, or key into the config, and never shell-evaluate an entry. |
| Ticket-less work is unchanged | Leaving `tickets:` absent, or cancelling this mode, changes nothing: no tracker offer, no ticket handling, and no altered workflow (D2, D5, D34). |
