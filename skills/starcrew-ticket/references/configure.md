---
suite: sassy-skills
artifact: reference
generated_by: starcrew-ticket@1.0.0
---

# Configure the tracker the user chose

The user asked to set up ticket/issue tracking: this is `mode:config`. They
already have a tracker in mind — a product, a board, or the project's own app.
This mode first discovers what the project already uses, then records the
tracker and, when the connection needs them, the operation pointers that take
its place. It never helps pick a tracker, never ranks or names a product, never
presents a fixed connection menu, and starts no ticket work.

Read the `starcrew-setup` skill's `references/tickets.md` for the `tickets` schema,
the five operations, the override forms, and the operation contract. Read its
`references/harness.md` once for dispatch, temp-file, and harness detection
mechanics. This file is the order.

## 1. Discover what the project already uses

Discovery is read-only and comes **before any tracker question**. Its scope is
the project's ticket configuration, plans, project docs, ticket references, and
local tooling evidence.

Dispatch one `scout` through the harness, as `harness.md` says, with exactly
that scope and what you intend to do with the answer. The dispatch writes
nothing in the project: its brief is a grounding artifact under
`/tmp/sassywares/grounding/`, not a project file. Take the returned gist and
brief as the evidence base; do not re-read the same files ad hoc.

When `scout` is not available in this harness — it is not installed, or the
harness cannot dispatch from this run — do the same bounded inspection yourself
inline, over the same surfaces, and say in your answer that it ran inline and
has neither independent context nor enforced read-only access. Never substitute a generic agent, and never use an unavailable scout as a reason to ask for a
tracker the project already records. The inline inspection writes nothing
either.

Look for evidence such as:

- the caller’s effective `tickets.tracker` and override names from `--get tickets` (never hand raw settings or credentials to the scout);
- plans and goals — a `ticket_tracker` in plan frontmatter, ticket ids or URLs,
  and agreed scopes in landed plans under `artifacts.plans` or the current project's private store (see the `starcrew-setup` skill's `references/plan-staging.md`);
- project docs — `AGENTS.md`, `README.md`, `docs/`, contribution or process
  pages that name a tracker or linking rule;
- local tooling evidence — the project's own skills and scripts, package
  manifests, lockfiles, and a read-only look at what commands exist on `PATH`.
  Finding a command name is evidence that a tool may be available; it is not
  permission to run it.

## 2. Inspect this harness and public docs yourself

A dispatched subagent may not see the tools the parent run has connected, so the
orchestrating run gathers this half itself and never assumes the scout's brief
contains it.

Inspect the tools actually connected in **this** harness — the ones available
right now, not a catalog and not an inference from the repository. Keep the two
sources distinct in what you tell the user:

- **Project evidence** — what the scout's brief, or the inline inspection, found.
- **This harness** — the tracker tools connected here, if any.
- **Public documentation** — what you read, and only when it was needed.

Read public documentation only to ground a tracker the user has named, or a
connection the project's own evidence is too thin to explain. It is evidence
about what the product supports, not a menu and not an instruction to install
anything. Never assume a generic CLI exists, never invent a command, and never
turn a product's documentation into a recommended setup.

## 3. Reconcile the evidence

**An already-configured tracker is named, not re-asked.** When the project
already records `tickets.tracker`, say so and ask the user to confirm it — for
example, "This project records `acme` as its tracker. Is that the tracker this
setup should configure? **1** Yes · **2** No." Do not ask which tracker they want as if nothing were
there. The same applies when the project's docs or plans name one unambiguously.

**If the user names a different tracker, evidence conflicts.** Show both pieces
of evidence plainly, ask which single tracker the project intends, and require
an approval before any config change. Never quietly prefer the file, the docs,
or the user's latest sentence.

**When there is no evidence at all**, ask one question: **"Which tracker or issue system does this project already use?"** That question is allowed only here. Do
not suggest products, compare boards, or infer one from connected tools. If they have not chosen one, stop:
ticket-less work is unchanged, and they can run this mode again once they have
chosen. Choosing a tracker happens outside this suite.

**When evidence names a tracker but no usable connection for it**, stop. Do not
invent an integration and do not fall back to an unconfigured generic tool.
Offer to investigate the product's public documentation, or to set up a
project-owned connection, or to record **tracker-only** configuration — the
tracker label with no operations — and that last option only after the user
explicitly approves retaining the tracker alone. A product with no MCP or direct
connection is considered on its evidenced merits, not assumed away.

If the user names something ambiguous, ask which single label the project should
record. Never record two trackers as one run.

## 4. Present only evidenced connection options

Once the tracker is confirmed, present only the connection options the evidence
supports, in plain words, and take the answer the user gives. There is no fixed
menu and no MCP-first order. Depending on the evidence, that might be:

- the tracker's tools already connected in this harness;
- an existing CLI the project already uses;
- a project-owned script or project skill;
- an existing skill, script, or command the user points at.

If the evidence supports none of these, say so and offer to investigate public
docs, set something up, or stop with tracker-only after explicit approval. Never
assume a connected MCP is the answer, and never offer a connection you have no
evidence for.

Do not ask which tools or ticket operations the project needs: the five
operations are the suite's contract, not a questionnaire for the person. Ask
about an operation only when the user or the project raises one — a project rule
that reads or writes tickets differently — and then configure that one override
through the form below. Everything else uses the connection they chose.

Both override forms are first-class, per operation:

| Form | Means | Requirement |
|-------|-------|-------------|
| `skill:<project-skill> [args…]` | load a project skill in the project's `.agents/skills/`, inside the configured project/workspace root | the skill resolves nearest-first from the project context through that root inclusive; never a personal/harness copy; a current or historical suite name is never an override |
| `script:<relative-path>` | execute one file inside the project | the file exists, is executable, and stays inside the project |

Never invent an override, an argument, or a target. If the project raises no
operation, configure the connection alone — that is complete.

### The tracker's tools are already connected here

Say so and continue. Nothing is installed, configured, or changed. If the
evidence pointed to a harness MCP that is **not** connected, say plainly that
this harness has no connected `<tracker>` tools, explain how *this harness*
connects or installs an MCP, and leave that action to the user. Never install or
configure a harness MCP yourself, never copy a provider's setup commands, and
never recommend a provider or a different product. Offer to continue once they
have connected it, or to take another evidenced connection.

If the user declines to pursue the connection, stop setup there. Do not write an
operation override, and leave ticket operations unavailable. Retaining the
tracker label alone is allowed only when the user explicitly approves keeping
it: ask a plain yes or no, and write nothing without that yes. With the
approval, the tracker is the whole change and the pending connection is not
recorded.

### An existing CLI becomes a project-owned adapter

A discovered CLI is evidence, not an integration the resolver may run. Explain
that the project will own a small adapter, then create it only with the user's
consent and under the same creation gate: follow the project's own conventions
(the folder and language its other scripts use — read `AGENTS.md` and the repo
before choosing), write an executable file, and follow the request/result
contract in `references/tickets.md` — argv `--operation <op>`, the JSON request
on stdin, one JSON result on stdout. Point `tickets.operations.<op>` at it with
`script:<relative-path>`. The existing generic resolver continues to run only
configured operations; setup never wires an arbitrary discovered CLI into it.
The project keeps and edits the adapter afterwards.

### Project scripts

Explain that the project owns the script, then write it only with the user's
consent, following the project's own conventions: the folder and language its
other scripts use, an executable file, and the request/result contract in
`references/tickets.md`. Write only the operations the project actually needs,
never a credential, and point `tickets.operations.<op>` at it with
`script:<relative-path>`. The project keeps and edits the script afterwards.

### A project skill

Create it through `starcrew-skill` (`mode:create`), in project scope, following
that skill's rules and its approval gates — its files are written only after the
user approves them there. Name it `<project>-<what-it-does>`, where the project
part is the project's own name and the rest says what the skill does to tickets
(for example `type-2-ticket` or `type-2-issue-sync`). Place it at
`.agents/skills/<name>/SKILL.md` inside the configured project or workspace root,
or in a nested directory on the run's context path; the bounded resolver never
searches personal or ancestor scopes. Then point the operations it serves at
`skill:<name> [args…]`.

### A path the user supplies

Accept the integration path the user gives — an existing project skill or one
executable file inside the project — and point the operation at it through the
form in the table. Do not rewrite their file to fit, and do not invent arguments.
The bundled script validates the pointer; report its reason in the user's words
and let them correct the path.

## 5. One probe, only with permission

A stored observation is evidence, never proof that the tooling still works. If
verifying the chosen connection needs a read-only probe, ask the user's
permission first, plainly: what you would check, that it is read-only, and that
it writes nothing. The answer is theirs.

- **Yes** — run exactly **one** read-only probe. It must not create, comment,
  upload, or move anything, and it must not retain ticket contents. Inspect the
  result, not a transcript.
- **No** — run none, and continue with the connection as evidenced. Never probe
  by default.
- **No second probe** — a further probe needs a new, explicit approval. Setup
  never re-probes automatically, and neither a past observation nor a stale
  success is a reason to run one. A re-probe happens only when the user asks or
  to diagnose a failure they reported.

After the one probe, record its result as one timestamped observation in the
project's local, gitignored history, scoped to the tracker, the harness, and the
account or workspace where identifiable:

```bash
bash <starcrew-ticket skill>/scripts/ticket-observe --root <project> \
  --tracker <name> --harness <harness> \
  [--account <id>|--workspace <name>] [--tool <label>] \
  --result ok|failed [--detail "<one short result line>"]
```

It appends one JSON line to
`.sassywares/tickets/sessions/observations.jsonl` — inside a local,
ignored ticket session folder — and writes nothing else. The history is
append-only: never edit or delete a line. It holds no credentials and no ticket
contents, and the script refuses a result line that looks like either. It also
refuses to write when the session path is not gitignored. In a repo topology
setup writes the `/tickets/sessions/` line into `.sassywares/.gitignore`; in a workspace
or any other non-repo root there is no checkout whose ignore rules cover the
store, so the script fails closed with that reason instead of writing private
scope data beside the project. The script never writes the ignore file itself.
Older observations at `.sassywares/session/tickets/observations.jsonl` are not
moved or read automatically; tell the user where they remain. Existing repos
must ignore the new path before recording. Show the user the line you recorded. `--show` prints the history, read-only,
when they ask to see it.

## 6. Preview only the proposed change

Run the bundled script **without** `--write`. It prints only the addition or
change being proposed to `.sassywares/config.yaml` — never the project's whole
config — and writes nothing:

```bash
bash <starcrew-ticket skill>/scripts/ticket-config --root <project context> --tracker <name>
```

Use the same runtime start and scope (`--scope workspace` only for coordinated work). Preview and write only the existing active root’s declaration file. Never edit an inherited source or pass an inherited tracker as `--tracker` unless explicitly pinning it. With no local source, stop for scoped setup. Unsetting a local entry may expose an inherited one; explain that effect before approval.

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

## 7. Write only on approval

After an explicit yes, run the same command with `--write`. It writes only
`.sassywares/config.yaml` and prints the path it wrote. Then run setup's check:

```bash
bash <starcrew-setup skill>/scripts/detect.sh --root <project> --check
```

Report the tracker it now names and any drift it raises. The check's
"ticket/issue tracking: not configured" note disappears once the tracker is
written. A drift line about an override is fixed by correcting or removing that
entry, not by falling back to the connected tools.

## Rules

| Rule | Requirement |
|------|-------------|
| Evidence before the question | Discover the project's ticket configuration, plans, docs, ticket references, and local tooling before asking for a tracker, and skip the question when the project already records one (D41, D51). |
| Scout first, inline fallback | Use one read-only `scout` dispatch as the project-evidence base; when `scout` is unavailable, do the same bounded inspection inline, say so, and still never ask for a tracker the project records (D51, D52). |
| Two sources, never assumed | Inspect this harness's connected tools and any public documentation yourself, present them separately from the scout's project evidence, and never assume the subagent saw the parent run's tools (D53). |
| The user chooses the tracker | Confirm the tracker the project records or the user names. Never propose, rank, compare, or select a product, and never infer one from a connected tool, the repo, or a previous run (D10, D30, D36, D42). |
| Evidence, not a menu | Present only connection options the evidence supports — an existing CLI, a connected harness MCP, a project skill/script, or a supplied path — and never a fixed menu or a hardcoded MCP-first sequence (D43). |
| No invented integration | Conflicting evidence is shown and resolved with the user before a config change; missing evidence stops setup and offers tracker-only only after explicit approval (D47, D48). |
| One probe, with permission | Ask before a read-only probe; with approval run exactly one, and run no further probe without a new approval (D44). |
| Observation is evidence, not proof | Store one timestamped line, local and gitignored, scoped to the tracker, harness, and account or workspace, holding no credentials and no ticket contents (D45). |
| No automatic re-probe | The history is append-only. Re-probe only when the user asks or to diagnose a failure, never because time passed or setup ran again (D46). |
| The MCP is checked, never installed | Inspect only connected `<tracker>` tools. If absent, explain the harness's connection and leave it to the user; never install, configure, or recommend a provider (D50). |
| A CLI is a project-owned adapter | Create an approved script or skill under the existing creation gate; the generic resolver runs only configured operations, never an arbitrary discovered CLI (D49). |
| A stop is the user's | Declining the connection ends setup with ticket operations unavailable. The tracker label survives only on an explicit yes to keeping it; otherwise the config is untouched (D48). |
| Creation is consensual | Scripts are written only with the user's consent, in the project's own conventions, and the skill is created through `starcrew-skill` as `<project>-<what-it-does>` with its gates. Nothing is created behind their back (D39). |
| Preview the proposed change only | Show only the config addition or change being proposed and what it is used for, never the project's whole config. Nothing is written on an inferred yes, and a cancelled run leaves the file byte for byte (D40, D50). |
| No ticket work in this mode | Configuration changes pointers only. It does not read, search, create, comment on, or upload anything, and it does not engage ticket handling for the current run. |
| Preserve the rest | Every key and comment outside the changed lines is untouched, and existing operations not named are kept. The script owns the merge; do not rewrite the file around it. |
| Pointers, never secrets | A tracker label and an operation entry only. Never write a token, password, or key into the config or an observation, and never shell-evaluate an entry. |
| Ticket-less work is unchanged | With no effective tracker, cancelling this mode or omitting `tickets:` leaves ticket-less work unchanged (D2, D5, D34). |
