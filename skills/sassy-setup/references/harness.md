---
suite: sassy-skills
artifact: reference
generated_by: sassy-setup@0.19.0
---

# Harness conventions

The suite runs in any harness that loads Agent Skills — pi, Claude Code, and others. No skill assumes one. When a skill says to load a skill, dispatch an agent, or hand the user a command, this file is how.

## Loading a skill

"Load the `sassy-x` skill and follow it" means: read `sassy-x/SKILL.md` from the same skills directory as the skill you are running (its sibling, `../sassy-x/SKILL.md`), then follow it. "The `sassy-x` skill's `references/y.md`" is `../sassy-x/references/y.md`.

Read the file; do not rely on the harness's skill-invocation tool. Not every harness exposes one, and those that do differ in how they resolve names. Reading the sibling file works everywhere.

A missing sibling means the suite is incomplete: stop and point at `sassy-setup`.

## Dispatching an agent

"Dispatch a `worker`" (or `scout`, `reviewer`, `simplifier`, `validator`) means: start that subagent by name through the harness's own mechanism — the `subagent` tool in pi, the Agent tool with that agent type in Claude Code, `delegate_task` in Hermes Agent with `~/.hermes/agents/<name>.md`'s body, frontmatter stripped, as the child's context. "In parallel" means several dispatches in one turn.

The five canonical role definitions ship with `sassy-setup` under `assets/roles/` (`scout.md`, `worker.md`, `reviewer.md`, `simplifier.md`, `validator.md`), with their upstream notice. They are harness-neutral assets, not native agent registrations, and carrying them requires no second install. Until setup's native wiring uses the bundle, setup still installs the running harness's definitions from [sassy-agents](https://github.com/sassywares/sassy-agents), and dispatch still requires those installed agents.

- **Agent not installed** — stop and point at `sassy-setup`, which installs the roster for the running harness. Never substitute a generic agent silently. The one exception is a bounded inline fallback that the calling skill itself names for a read-only step — ticket setup's `scout` evidence is that case, defined in its `references/configure.md`. It is not a general licence: without that explicit fallback in the calling skill, an uninstalled agent is still a stop.
- **Cannot dispatch** — you are yourself a subagent and the harness does not let subagents dispatch (Claude Code; in Hermes Agent a child cannot call `delegate_task`), or the harness has no subagents at all. Do that step inline with the same brief and constraints, and say in your result that it ran inline. Never skip it.

## Commands the user types

A command the user chooses to run themselves — installing or updating the suite, reloading the harness — is written out in their harness's own words:

| Harness | Invoke a skill | Pick up new or changed skills and agents |
|---|---|---|
| pi | `/skill:<name> <args>` | `/reload` |
| Claude Code | `/<name> <args>` | restart the session |
| Hermes Agent | `/sassy-plan <args>` | a new session for the `/` menu; a skill is read from disk on every load, so a changed file takes effect immediately |

For any other harness, give the skill name and its arguments and let the user invoke it their way.

Everything else is the agent's work. When a fix needs a command, offer it in plain words ("want me to move your glossary to `docs/concepts.md`?"), wait for the yes, say what you will change, run it yourself, and report the outcome. Never print a flag, an option, a mode, or one of this suite's script paths for the person to type — not even as a fix line. They answer in their own words; they never have to learn the suite's control surface.

## Temp files

Every temporary file a skill or agent writes goes under **`/tmp/sassywares/<purpose>/`** — never loose in `/tmp`, never inside the working tree. For files that need to survive a reboot, see Durable state below. One folder per purpose, shared by every harness: a handoff written in one harness has to be findable from another, which is the whole point of the file.

```bash
SW=/tmp/sassywares
DIR="$SW/<purpose>"
for d in "$SW" "$DIR"; do [ -L "$d" ] && { echo "unsafe symlink: $d" >&2; exit 1; }; done
(umask 077; mkdir -p "$DIR")
[ -O "$SW" ] || { echo "not owned by you: $SW" >&2; exit 1; }
[ -O "$DIR" ] || { echo "not owned by you: $DIR" >&2; exit 1; }
```

| Purpose | Folder | Written by |
|---|---|---|
| Grounding briefs | `grounding/` | `scout` (read by every role) |
| Handoff files | `handoffs/` | `sassy-handoff` |
| Commit messages | `commits/` | `sassy-commit` |
| PR bodies | `prs/` | `sassy-commit-push-pr` |
| Anything else — clones, captured output, drafts | `scratch/` | any skill or agent |

Name files so a run can find its own: a UTC timestamp, a short slug, and a short random suffix (`20261027T101500Z-fix-checkout-4f2a.txt`). The suffix keeps two harnesses writing in the same second apart, now that they share a folder. A clone or any temporary tree gets its own `mktemp -d` under `scratch/` for the same reason. Delete scratch you no longer need; `/tmp` clearing on reboot covers the rest. A new purpose gets a new row here, not a new top-level folder.

**A recipe may use fixed paths.** The timestamp-plus-suffix rule exists so two runs
never collide. A file a *recipe* re-runs — a dev-server log, a pid — must have the
same path every time, so a step may use a fixed name under `scratch/`, keyed by
`$WT_NAMESPACE` when the project uses worktrees (`scratch/<namespace>-dev.log`).
Predictability is the point there; uniqueness is the point everywhere else.

**Grounding briefs are shared.** All five roles and `sassy-scout` use `/tmp/sassywares/grounding/<sha256 of the absolute repo/worktree root>.md`; never a harness-scoped or legacy folder. A brief is usable only when `repo` matches the absolute worktree root, `scope` covers the consumer's task, and in a Git checkout `head` matches current `HEAD` and `dirty` matches the digest of `git status --porcelain`, `git diff`, and `git diff --cached` combined. Outside Git, `head` and `dirty` are `none`, and `written` is recorded metadata that does not prove freshness: a non-Git brief cannot be verified as fresh and is treated as stale. A missing, unsafe, or stale brief is reported honestly and never consumed; consumers may make at most 5 bounded reads, and wait up to 60 seconds for a stale brief to refresh. The scout writes the heading and sections in its canonical role asset. Never read a brief in a harness-scoped or legacy location.

**Harness is not a path segment.** It is recorded inside the file where it still matters — a handoff carries `**Harness:**` so a reader knows which agent wrote it — and the resume command is generated for whoever is reading, not for the writer. When a file needs it:

```bash
HARNESS="${SASSY_HARNESS:-$(if [ -n "${CLAUDECODE:-}" ]; then echo claude; elif [ -n "${PI_CODING_AGENT:-}" ]; then echo pi; else echo other; fi)}"
```

## Durable state

`/tmp` is for files a run produces and forgets. Anything that must survive a reboot lives under **`~/.sassywares/<purpose>/`**: `worktrees/` holds checkouts that carry uncommitted work (see `worktree.md`), and `plans/<project>/` holds staged plans and goals until execution lands them (see `plan-staging.md`). Never put working state under `/tmp`, and never bury durable state inside a checkout — `/tmp` clearing is harmless for a handoff and fatal for a worktree.
