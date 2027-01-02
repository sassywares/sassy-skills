<!--
agents-md.md — the routing block starcrew-setup writes into a project's AGENTS.md.

One file, two uses:
  * a project with no AGENTS.md gets this block as the whole file;
  * a project that already has one gets the block appended, and every later run
    replaces only the lines between the markers.
The version lives in the markers, so a later shipped version can find and
replace an older block. `detect.sh --check` reports a missing or stale block as
an exit-0 action (never drift); `detect.sh --sync --write` creates, appends, or replaces
it and leaves every byte outside the markers alone.
`{{artifacts.*}}` placeholders are rendered by detect.sh from the resolved
config, so nothing in the block may hardcode a configured path.
-->
<!-- sassywares:skills v7 -->
# Starcrew — how this project works

This project is wired for the Starcrew suite. Load a skill when a request
matches its trigger below, using each skill's name and arguments the way your
harness documents — no single spelling is assumed. Use the user runtime for effective settings and paths;
`.sassywares/config.yaml` holds only local declarations.

## Anchors

The documents that say what this project is. Read them before deciding what to
build, not while writing the build:

- **Strategy** — `{{artifacts.strategy}}`: what the product is for, who it is
  for, and what it refuses. Written and revised by the `starcrew-strategy` skill;
  it may not exist yet, and that absence is not a blocker.
- **Glossary** — `{{artifacts.concepts}}`: the shared vocabulary, maintained by
  the `starcrew-compound` skill.
- **Plans** — a plan or goal is staged privately under
  `~/.sassywares/plans/<project>/` as `<type>-<slug>/plan.md` or
  `<type>-<slug>/goal.md`, and lands under `{{artifacts.plans}}` when work
  starts. Both locations are part of the ledger's life, not two kinds of plan.
- **Sketches** — `{{artifacts.sketches}}`: standalone low-fidelity HTML boards explicitly kept by the `starcrew-sketch` skill; plan-linked boards live beside their plan under `<plan-directory>/sketches/`. Both are created only when one is explicitly kept, and exact approved requirements stay in plan text.
- **Learnings** — `{{artifacts.solutions}}`: durable notes from solved problems.
- **Handbooks** — `{{artifacts.handbooks}}`: team-facing references written by
  the `starcrew-docs` skill.

## Skills

| Skill | What it does | When it runs |
| --- | --- | --- |
| `starcrew-plan` | Grills the request into a phased plan, writing the plan file as it goes. | Asked to brainstorm, scope, or plan. |
| `starcrew-ticket` | Reads a supplied ticket, or offers find/create/skip when the project has a tracker, and returns its identity and agreed scope; re-reads a carried ticket at an execution or ship handoff. | A request carries a ticket, a project with a configured tracker starts work without one, or a run with a settled ticket reaches execution. |
| `starcrew-work` | Runs a plan: every phase, then the close-out — or one phase at a time with `mode:phase`. | A settled plan or brief is ready to build. |
| `starcrew-goal` | Splits work too large for one plan into slices that plan, ship, and check on their own. | A migration, epic, milestone, or multi-PR effort. |
| `starcrew-cycle`, `starcrew-scout` | The quality loop for one unit of work; the grounding brief other agents read. | Called by plan, fix, and review runs; before work needs verified project evidence. |
| `starcrew-debug` | Diagnoses to root cause, gets the fix approved, then fixes and ships it. | A bug, failing test, or unexplained failure. |
| `starcrew-review`, `starcrew-simplify`, `starcrew-validate` | Review a diff, find behavior-preserving simplifications, check work against a plan's intent. | Asked to review, tidy, or verify; or after a feature lands. |
| `starcrew-ship`, `starcrew-commit`, `starcrew-commit-push-pr` | Close out approved work: learnings, docs, commit, push, PR. | Work is approved and ready to land. |
| `starcrew-babysit` | Watches an open PR until it looks merge-ready. | A PR needs watching over time, not a one-shot fix. |
| `starcrew-docs` | Keeps README, glossary, plans, and handbooks true; writes team handbooks. | A feature lands, docs may be stale, or a handover is due. |
| `starcrew-compound` | Writes a durable learning and maintains the glossary. | A bug is fixed or a fresh finding is worth keeping. |
| `starcrew-strategy` | Writes and revises `{{artifacts.strategy}}`; gives a read-only fit verdict on work. | Direction is set or changed, or a plan needs a fit check. |
| `starcrew-setup` | Detects topology and wires the project; advises on or applies requested native role-model choices. | A new project, setup may be out of date, or role-model choices are requested. |
| `starcrew-overview` | Reads the project's stack, install, run, test, and env facts, with a source for each. | Facts are needed before acting — never guessed. |
| `starcrew-skill` | Creates, retunes, or restructures an Agent Skill. | Asked to create or fix a skill. |
| `starcrew-sketch` | Turns a UI question into a temporary, self-contained low-fidelity HTML sketch board for chat review; keeps a reviewed standalone or plan-linked board only on explicit request and revises a locked board as a fresh temporary candidate. | Asked to sketch, wireframe, preview, keep, or revise a UI idea or flow. |
| `starcrew-worktree` | Runs a second line of work in its own checkout with its own namespace. | More than one agent or branch is active. |
| `starcrew-dogfood` | Uses the product the way a user does and writes a verdict. | A change must be proven at runtime, or QA needs setting up. |
| `starcrew-handoff` | Writes or reads a self-contained handoff between sessions. | Asked to hand off or pick up a handoff. |

## Gates and controls

- Reads are free; writes, commits, pushes, and PRs have their own gates.
  `starcrew-ship` stops for approval before it writes anything unless given
  `mode:auto`; the commit and PR skills act when you invoke them.
- Configuration is permission, not automation: a switch such as
  `worktrees.enabled` lets a run offer a checkout, never take one unasked.
- When the suite reports drift or asks for a decision, show it and wait for your
  answer before continuing; never work around it silently.
- Resolve `commit.branch`, `git.base_map`, and `hooks` through the runtime.
  Workflow approval and fresh source trust are separate requirements.
- This block is the only part of this file the suite maintains. Every other
  line is the project's and is never rewritten.
<!-- /sassywares:skills v7 -->
