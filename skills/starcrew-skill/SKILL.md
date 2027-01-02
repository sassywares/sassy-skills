---
suite: sassy-skills
artifact: skill
generated_by: starcrew-skill@1.0.0
name: starcrew-skill
description: >-
  Create, retune, or improve an Agent Skill for the user. Places it in the
  project (preferred) or the user's own skills, asking when it can't infer
  which, then writes it there with the rules that location requires. Use when asked to create a
  skill, turn a workflow into a skill, fix a description or triggering,
  restructure a bloated skill, or retune an existing one.
argument-hint: "[mode:create|retune|verify] [name, idea, or skill path]"
---

# Starcrew Skill

**Outcome:** a well-formed Agent Skill at a location the user chose, an existing skill improved and re-verified, or a report on one — and the harness loads it with no diagnostics.

**Modes.** `mode:create` writes a new skill. `mode:retune` changes the smallest thing that fixes a named failure in an existing skill. `mode:verify` checks an existing skill against the checklist and reports — it edits nothing. Omitted, detect it from the argument: something that already resolves to a skill directory is `retune`, or `verify` when the user only asked whether it is any good; anything else is `create`. State the mode you picked and why; when both are plausible, ask instead of guessing.

**Locations are not interchangeable** — they decide who gets the skill and what it may be called. Infer it when the request makes it clear; otherwise ask, recommending the project.

**Scope:** skills only — not extensions, packages, or prompt templates.

**Harness.** Asking for a decision, loading another skill, dispatching an agent, and any command you hand the user follow the `starcrew-setup` skill's `references/harness.md`. Read it once per run, before the first of those.

## One mode, one reference

Each mode's mechanics live in its own file. Read the one you were dispatched to — **and only that one**. A `create` never reads `retune`'s failure map, and a `verify` never picks up a fix from it: that adjacency is exactly how a read-only check turns into an edit.

| Mode | Load | It ends with |
|---|---|---|
| `create` | `references/create.md` | a new skill on disk, installed and verified |
| `retune` | `references/retune.md` | the smallest edit that kills one named failure, re-verified |
| `verify` | `references/verify.md` | a report, and no file touched |

Everything below is shared by all three: the location table, the Agent Skills rules, the shape rule, the checklist, and the verification run. Read it once, then your one reference.

## Agent Skills rules (the essentials)

The suite targets the **Agent Skills specification** (agentskills.io), so a skill works in any harness that loads it — pi, Claude Code, and others. Write to the spec, not to one harness.

- A skill is a **directory containing `SKILL.md`**. Discovered recursively.
- **Name:** lowercase letters, numbers, hyphens; no leading/trailing/consecutive hyphens; ≤64 chars. Match the directory name.
- **Description:** required, ≤1024 chars. The harness advertises name + description up front; the body loads only when the skill is used, so the description alone decides whether the skill ever fires. Write **what it does and when to use it**, with concrete verbs and the words a user would actually say — "can't trigger" is almost always a description that named the topic and never the moment.
- **Frontmatter fields:** `name`, `description` (required); optional `license`, `compatibility`, `metadata`, `allowed-tools`, `disable-model-invocation`.
- Use `disable-model-invocation: true` for skills that should run only when the user invokes them. A harness may then hide the skill from the model entirely (for example, Claude Code's documentation describes that behavior), so a skill that loads another must read its `SKILL.md` — the `starcrew-setup` skill's `references/harness.md` defines that.
- **Reference other skills by name, never by absolute path.** The suite lives in a user skill directory or user package, not a project copy, so "load the starcrew-commit skill" is portable where a `~/…` path is not. Name a bundled file as "the starcrew-setup skill's `references/config.md`".
- Harnesses **validate when they load skills**; a malformed or descriptionless skill warns or is skipped. Reloading applies changes; consult the running harness's documentation for its reload step, as the `starcrew-setup` skill's `references/harness.md` requires.
- The spec at agentskills.io is authoritative when the rules here are not enough. Never rely on a field or behavior only one harness supports.
- **No harness-only machinery.** No harness-specific commands, extensions, tools, or paths in the workflow. Where harnesses genuinely differ, point at the `starcrew-setup` skill's `references/harness.md` instead of naming one.

## Where the skill lives

Infer it when the request makes it obvious; otherwise ask, recommending **project**. The answer changes the name and who gets it.

| Location | Path | Who gets it | Extra work |
|---|---|---|---|
| **Project** — team workflow | `<repo>/.agents/skills/<name>/` | Everyone who clones that repo | Commit it; prefix the project (`tap2-…`) so it can't collide with a suite skill or a harness built-in |
| **User** — personal workflow | `~/.agents/skills/<name>/` | Only this person, every repo on this machine | None — but nothing gates it either; never put something a teammate needs here |

Recommend by audience: the team needs it, or the audience is unclear → **project**; only the requester → **user**.

Avoid naming new skills `starcrew-…` or `sassy-…`. Check the exact current and historical suite names in the `starcrew-setup` skill’s `assets/roster` and `scripts/runtime/identity.mjs`; neither prefix alone establishes ownership.

Paths in the table are the suite's defaults, not a discovery guarantee. Before telling the user a skill is available, consult the running harness's documentation for the scopes and directories it discovers, their precedence and trust gates, and whether a refresh is needed — the `starcrew-setup` skill's `references/harness.md` owns that rule. For example, Claude Code's documentation describes `.claude/skills/` (project) and `~/.claude/skills/` (user), which is why `npx skills add` creates links there for installed skills. Harnesses also read `skills` arrays in settings and installed packages, so a skill may live elsewhere — write down where it actually went.

## Shape rule — split on outcomes, not on topics

- **One `SKILL.md` is the default, but it is a decision, not a reflex.** Length never decides the shape; the paths do.
- **Split whenever the skill branches into paths that end differently.** A mode, trigger, or branch that writes a different thing, forbids a different thing, or is never needed in the same run as its sibling gets its own `references/<path>.md` — **even at three paragraphs**. How small each path is does not matter: what matters is that a model running path A never reads path B's instructions next to A's. Divergent outcomes sharing one file bleed into each other, and the bleed looks like helpfulness until it has already written the wrong thing. Think ahead when you write it, not after the first misfire. This skill is shaped by its own rule.
- **Never split a shared surface.** What every path needs — ids, board or table values, hard rules, API quirks, house style — stays in `SKILL.md`, or each path pays to load it and they drift apart. One reference per **outcome**, never one per **section**: `references/` holding five short topic files is the oversplit, and it makes routing vaguer, not sharper.
- **A gate or a picker is not a path.** A mode that only changes *who* approves — `manual` asks, `auto` proceeds, `return` reports — while the steps and the artifacts stay the same belongs in the body, as a one-line gate table. So does a picker: mutually exclusive choices the user picks from, each a line that hands off to another skill or stops, is read as a whole on purpose, because presenting the choice is the work. Neither has path-specific instructions to bleed, so splitting them produces empty files and a vaguer body. `starcrew-review`, `starcrew-simplify`, `starcrew-validate`, `starcrew-ship`, `starcrew-compound`, and `starcrew-debug`'s Phase-2 options are shaped this way on purpose. Split when the steps or the ending differ and the user does not choose between them at read time.
- **Suite-wide facts live in one place, outside the body.** Config resolution, harness documentation lookup, and branch policy are read by every skill, and they live once in the `starcrew-setup` skill's `references/` (`config.md`, `harness.md`, `branching.md`, `worktree.md`, `dogfood.md`). Pointing a skill's body at them is correct; copying them into each body is the drift the shared-surface rule exists to prevent. `starcrew-dogfood` reading `references/dogfood.md` on every run is the same case, and these are not "topic files" for the oversplit rule — they are one surface owned by one skill.
- **`SKILL.md` becomes routing.** State the dispatch explicitly — a table naming exactly one reference per path, plus "read that one only". That sentence is what prevents the bleed; a pointer buried in a paragraph does not.
- A reference that is read on *every* run saves nothing and may cost a little, so it belongs in the body — unless it is a suite-wide surface, which stays where the suite keeps it.
- Keep `SKILL.md` an index: outcome → hard rules → workflow → explicit pointers ("read `references/x.md` before doing Y"). Never bury path-specific detail in a monolithic file.

## Self-check checklist

The gate for a new or edited skill, and the instrument in `mode:verify`.

- [ ] `name`: lowercase/hyphens, ≤64, matches the directory.
- [ ] `description`: states what **and** when, ≤1024, not vague.
- [ ] Frontmatter is valid YAML with the required fields.
- [ ] Every `references/…` path exists and is pointed to explicitly in the body.
- [ ] Each outcome path that ends differently has its own reference, and the body dispatches to exactly one of them per run.
- [ ] Gate-only modes (who approves) and pickers (the user chooses) stayed in the body; only paths that change the steps or the ending and are not chosen at read time were split.
- [ ] No reference exists merely because its content was a separate section — that is oversplitting, not shaping.
- [ ] A suite-wide surface is named as the `starcrew-setup` skill's reference, not copied into the body.
- [ ] The body is lean; no always-read detail needlessly hidden in a reference.
- [ ] No secrets, and no capability the skill cannot actually use.
- [ ] Check the project's documentation rules before a project skill change is committed. Identify the reader guide for any changed behavior and the workflows for changed handoffs; keep required updates in the same commit. Limit README changes to affected first-run steps, navigation or promises. For internal-only edits, supply any required skill-specific explanation for review, not a blanket waiver. Report missing work to the caller; this check grants no extra write or commit authority, and `verify` stays read-only.

## Verification — how every mode ends

- Reload the harness using the step its documentation defines (the `starcrew-setup` skill's `references/harness.md` explains how to consult it).
- Confirm the harness lists the skill with no load warning.
- Invoke it using the running harness's documented invocation spelling (consult the `starcrew-setup` skill's `references/harness.md` for the lookup and unknown-spelling rule) and confirm it loads and behaves.

`create` and `retune` are not finished until this passes; `verify` exists to run it and report.

## Hard rules

| Rule | Requirement |
|------|-------------|
| Location is clear before writing | Project or user — inferred from the request, never from the cwd alone; ask when unclear, recommending project. State the mode and location you picked. |
| Verify writes nothing | `mode:verify` ends with a report. If you spot a fix while verifying, name it and let the user ask for the retune. |
| Retune is minimal | One named failure, the smallest change that kills it. No drive-by rewrites, no tidy-ups nobody asked for. |
| Split by outcome | Divergent paths get their own reference even when tiny; shared surfaces stay in the body. |
| Name skills, not paths | Reference another skill by name so the suite stays portable across install locations. |
| Nothing untestable | No secrets, and no capability the skill cannot actually perform. |
