---
suite: sassy-skills
artifact: reference
generated_by: starcrew-setup@1.0.0
---

# Harness conventions

The suite runs in any harness that loads Agent Skills — pi, Claude Code, and others. No skill assumes one. When a skill says to load a skill, dispatch an agent, or hand the user a command, this file is how.

## Loading a skill

"Load the `starcrew-x` skill and follow it" means: read `starcrew-x/SKILL.md` from the same skills directory as the skill you are running (its sibling, `../starcrew-x/SKILL.md`), then follow it. "The `starcrew-x` skill's `references/y.md`" is `../starcrew-x/references/y.md`.

This sibling rule is only for the user-installed suite. Never run a project copy. Configured project hooks and ticket extensions follow the verified snapshot-only contract in `config.md`; no native or sibling fallback.

Read the file; do not rely on the harness's skill-invocation tool. Not every harness exposes one, and those that do differ in how they resolve names. Reading the sibling file works everywhere.

A missing sibling means the suite is incomplete: stop and point at `starcrew-setup`.

## Agent choices

Before asking for a decision in any skill, name the exact action, target and consequences. Give each available answer a distinct number, including declines and yes/no answers. Keep labels short; put a recommendation first when appropriate, never preselect it. For example: “Move the glossary from `CONCEPTS.md` to `docs/concepts.md`? **1** Move it · **2** Leave it.” Apply this even to abbreviated examples and native blocking pickers. If a picker cannot do that, ask in chat and wait **except for permission review below**.

A single displayed number is enough. Accept clear natural language too. Show only useful helpers: **D** details · **?** explanation · **B** back · **Q** cancel. Details and explanations return to the same question; back and cancel never approve anything or undo completed work. Keep genuine free-text questions open. For a custom choice ask only for the missing information. Never require a command, token, challenge string or repeated instructions as the answer.

Bind each answer to one current question and its displayed scope. Ask one decision at a time. In a report with several offers, number them once across the report and make clear which one a reply selects. Never treat item labels, examples or machine tokens as shortcuts. No default consent: silence, ambiguity, an unknown key or a stale reply means stop and clarify. If the target, options or preview change, ask again. A choice never authorizes later gates or substitutes for direct human permission review. Keep required confirmations, workflow stops and unattended rules intact.

## Permission review

Keep review in the current agent window. Check the running harness’s documented capabilities: use its **direct human** UI only if a trusted host can synchronously bind each response to the current runtime prompt without passing through the model. An ordinary chat question, a picker returning text to the agent, or access to a terminal is not that capability. The trusted host supplies `ask = hostReview(pick)` from `scripts/runtime/permission-ui.mjs`. For each synchronous `pick({title, lines, choices})`, show all text literally, including every numbered action and letter key, with no default. Return the exact chosen option object from that screen or nothing on cancellation. **D** shows details, **?** explains why, **B** goes back and **Q** cancels. Choices stay pending through the final confirmation. Never transcribe chat, generate an answer, replay a selection, or use a model-controlled terminal as the human UI.

- **Setup:** offer `reviewTrust({start, scope}, ask)` from `scripts/runtime/trust.mjs`. It reviews standing permissions only. Check mode does not request grants. On verified return show `reviewLines(result)` and `blockedLines(result.blocked)` from `permission-ui.mjs` literally. Say nothing ran. Cancellation is not completion. If verification throws, report that some changes may have been saved; check the folder, scope and private storage before another review. Never expose internal prompts, replies or raw errors.
- **Standing permission requested by a waiting workflow:** use `reviewAction` as in `config.md` with that in-window picker. Keep the requesting call open; on return show any verified review as above. Resume the workflow gates only on `ready`; otherwise report why the action was withheld. Never ask the person to relay completion.
- **At use:** after separate workflow approval, use `useAction` as in `config.md`. Keep verification and command execution behind the scenes. Only the requested action can receive one-time permission, inline at use. Never convert a denial into a different route.
- **Lifecycle and automatic cleanup:** the registered CLI checks permissions itself and cannot receive the host picker across a process boundary. For missing permissions, offer a separate in-window standing review via `reviewTrust(options, ask)` only if wanted; never substitute it for once. For remove and prune, use `options = {start: primaryRoot, scope, cleanup: true}` for both review and fresh `inspectTrust(options)`: the exact primary checkout root with `scope: 'project'` or the primary workspace root with `scope: 'workspace'` (including member hooks), never a linked checkout, managed copy, member directory or overrides. For create and expand, use the CLI’s actual start and matching scope without cleanup mode. Recheck the target, permissions and workflow gates before starting. Scope `STARCREW_NO_TERMINAL_REVIEW=1` to each agent-run command that can reach these checks, including enclosing scripts and descendants, and use nonterminal stdin. If prompt suppression cannot be ensured or the required permission is still absent, pause before the protected step. Never pass answers or grants to a command.
- **No trusted picker:** omit `ask`. Existing matching grants still require fresh checks. When input is needed, explain the missing capability and affected operation in chat. Pause only that action and its dependents; continue independent work. Never fall through to a terminal, ask for a reply as permission or request a completion report. Interactive CLI review remains separate, only if the person initiates it independently. No exit code, transcript or chat message proves permission. On a later request, recheck from scratch.

## Dispatching an agent

The suite supplies the five canonical role instructions — `scout`, `worker`, `reviewer`, `simplifier`, `validator` — in `starcrew-setup`'s `assets/roles/` with their upstream notice. They are harness-neutral assets delivered by the suite install, not native agent registrations, and they need no second download. The suite supplies the role instructions, the task brief, and the expected result; the running harness supplies its documented definition format, scopes, loading, dispatch mechanism, and any alternatives. There is no suite runner, fallback matrix, or per-harness definition template.

### Inspect the harness before wiring or dispatching

Consult the running harness's documentation — installed help or docs, or its official documentation when installed docs are unavailable. Establish the facts for this harness; never infer a path, format, precedence, or capability from another harness or from this suite:

- the native agent-definition format and where definitions may live for every applicable scope — managed, session or CLI, project (including nested directories), user, and plugin;
- the precedence between those scopes, and how a definition's name is resolved to the effective role;
- whether each scope needs trust or another gate before the harness loads it, and whether that gate is satisfied for this run;
- how a role is dispatched by name, what alternatives are documented, and whether the child gets a fresh independent context or shares the caller's;
- which tool or permission restrictions are actually enforced by the harness, and how they apply to a role.

If any fact needed for a role cannot be established, that capability is **unavailable**: write nothing and do not guess. Never edit harness settings, trust state, permissions, model, or provider to make a role load.

### Model choices stay separate from wiring

For inspection or recommendations follow `references/role-models.md` read-only; for explicitly requested changes follow `references/apply-role-models.md` with separate approval. Neither inherits wiring approval. Identify the running harness and version and evidence source; establish documented native fields, scopes, precedence, inheritance, trust, effective source and current availability without guessing or reading credentials. Report unknown or unavailable facts and never substitute another choice. Optional provider-neutral team guidance is advice only, never configuration or permission.

### Resolve the effective role and classify it

Resolve the role across every applicable scope reachable from this run before considering a destination. A name in a lower-precedence scope is not genuinely missing when a higher-precedence definition already occupies it, and adding a lower-precedence copy would be shadowed; adding a higher-precedence copy would shadow an existing definition. In either case, leave the existing resolution in place and write nothing.

| Report | Meaning | Route |
|---|---|---|
| **already present** | The effective definition is the current canonical role: its frontmatter name matches and its body matches the bundled asset after the harness's own frontmatter. | Leave it untouched. Report the effective scope; no addition is offered. |
| **stale** | A bundled earlier copy is verifiably the effective definition — its origin is established by recorded setup provenance or by matching an earlier bundled asset. Differing content alone proves nothing. | Leave it active and byte-for-byte untouched; never auto-refresh or overwrite. Report its provenance and that the user resolves it explicitly through their harness outside setup (update, replace, or remove as they choose), then reruns setup to re-evaluate. Deletion is never presented as the only route. |
| **conflict** | The name is occupied by a custom or unverifiable definition, more than one definition competes at the same precedence, scope precedence is ambiguous, or a candidate destination would shadow an existing definition or be shadowed by one. | Preserve every byte; report the conflict and effective definition; setup writes nothing and chooses no winner. The user resolves it explicitly through their harness outside setup (edit, replace, remove, or resolve the scope as their harness documents), then reruns setup to re-evaluate. Never suggest deletion as the only path. Scope ambiguity for one role name blocks only that name: resolve and add other genuinely missing roles whose scope and capability are unambiguous and safe. |
| **unavailable** | The harness documents no native definition mechanism or format for the requested scope, the required trust or effective state cannot be established, a required native field cannot be filled without choosing a model or provider, or dispatch cannot be verified. | Write nothing speculative and offer no fresh-init addition for that role/scope. Report the unavailable capability and the exact fact that could not be established; once the user establishes it outside setup, a rerun inspects again. |
| **newly wired** | The role was genuinely missing across all applicable scopes and a definition was written in the approved supported scope. | Report the exact scope and files created after post-write verification. |

A genuinely missing role that is eligible for an approved addition is reported as **proposed** during init before approval and as **missing** in a check report; only a verified write makes it **newly wired**. Missing is the only role status that setup may offer to add from the bundle in an approved fresh init. Stale and conflict/occupied roles are never refreshed, overwritten, or added by setup; unavailable roles are not offered a speculative write. Check mode only inspects and reports these classes. It never previews a write as approval, never wires, and never changes a definition.

### Preview, approve, and add only missing definitions

In init, after reporting the classification of all five roles, preview each proposed addition with its exact scope, destination path, and the complete native definition to be written. Explain which documented format fields it uses. Ask once, explicitly, before creating any proposed definition.

Only an explicit yes authorizes that preview's genuinely missing definitions. A decline writes nothing and reports each proposed role as declined; existing definitions stay byte-for-byte unchanged. Scope ambiguity for one role name does not cancel or block writing other approved roles that are genuinely missing with an unambiguous, safe scope. On approval:

- **Re-inspect immediately before each write.** For each role, re-resolve its effective name across every applicable scope, re-confirm the approved scope, trust gate, destination path, and that the role is still genuinely missing. Use the harness's documented write operation when it provides one, or an atomic exclusive/no-clobber create so an existing destination cannot be overwritten. Never truncate, overwrite, merge into, rename, move, or refresh an existing or stale definition, and never create a second same-name definition in another scope.
- **Stop the changed role, not the whole set.** If resolution or trust changed since the preview, the name became occupied/stale/conflicting/ambiguous, or the destination now exists, make no speculative write for that role, leave every byte unchanged, and report it as **blocked/conflict** with what changed and the user route above. Continue with other approved genuinely missing roles whose scope remains unambiguous and safe; do not retry-loop the blocked role.
- Derive the native definition from the canonical role asset. Adapt only what the harness's documented format requires; keep the role body intact and do not add harness-neutral instructions of your own. Set no model or provider. Use documented native tool or permission restrictions only where they preserve both the role's read-only boundary and every capability its instructions require (for example a read-only role that needs shell commands must not lose shell access merely to express read-only); if the restriction cannot preserve both, leave the role instruction-only. Never widen permissions.
- Write in the approved project or user scope using the documented path. Never clone an external definitions repository, run an install script, or add a second download. Project-scope definitions setup creates join the setup commit; user-scope definitions do not.
- **Verify after writing; claim no transaction across scopes.** There is no guarantee that resolving or writing several roles or scopes is atomic against another process or user changing a scope in between; each write is independently re-inspected before creation and verified afterwards by re-reading and re-resolving it through the harness's documented scopes. If a write fails partway, report a **partial write** naming exactly which definitions were created, which failed, which remain missing, and any changed or blocked role; never report the whole set as wired. A retry re-inspects disk and effective resolution first, writes only still-missing approved definitions, and leaves everything else unchanged. A repeat run or check-only run changes no agent file.

### The dispatch boundary

"Dispatch a `worker`" (or `scout`, `reviewer`, `simplifier`, `validator`) means: resolve that role as current and canonical through the harness's documented mechanism, then invoke it through the documented dispatch path or a documented alternative that preserves every capability the calling workflow requires. The task brief supplies the task-specific work, scope, inputs, constraints, and the expected result contract; the canonical role asset owns the role instructions and result format.

Before dispatch, establish that the effective role is the current canonical definition, not missing, stale, custom, ambiguous, or unavailable. If it is not current canonical, stop and point at `starcrew-setup`; never silently use another definition for the name and never substitute a generic agent. Check this again on each run, not only when setup wrote the file. For a stale, conflicting, or unavailable role, the stop names the user route above (resolve outside setup and re-run setup); setup itself never overwrites or auto-refreshes it.

- **Load the role once.** Prefer the harness's documented way to load the selected canonical role directly in the child. If the harness only supports an embedded system prompt in a native definition, a single embedded copy of the canonical role in that definition is the acceptable last resort. Never also paste the role into the task brief. When the harness already supplies the role, send only the task-specific brief and expected result.
- **Grounding path, not contents.** Pass the shared `/tmp/sassywares/grounding/<key>.md` path when the caller already has a usable brief, rather than pasting the brief into every dispatch. A missing, unsafe, or stale brief is reported honestly and never consumed, as described below. The child reads the file.
- **Documented alternatives only.** Identify the properties the workflow needs — a fresh independent context, parallel dispatch, write access, read-only access, and whether read-only must be enforced. Use another mechanism only when the current harness documents it and it preserves every required property. Report which mechanism ran when it is not the ordinary named dispatch. Do not invent a runner, a fallback matrix, or an undocumented workflow. "In parallel" means several dispatches in one turn when the harness documents that; otherwise run them sequentially and do not claim parallel execution.
- **Independence is documented, not assumed.** A fresh child explicitly documented as isolated has independent context. A same-context step, a resumed agent that retains the caller's history, or an inline step is not independent context; never present it as independent review or validation. Report independent context and enforced access as separate properties.
- **Instructions are not a permission boundary.** Role text saying read-only is instruction-only unless the harness documents and applies a native tool or permission restriction for that role in this run. Ordinary review may proceed with instruction-only read-only behavior when disclosed as instruction-only. A workflow that explicitly requires enforced read-only access stops and reports it unavailable when the harness cannot provide it. Never widen existing permissions or trust to make a dispatch run.

- **Agent not installed** — stop and point at `starcrew-setup`, which wires the current bundle's genuinely missing role for the running harness when its documented mechanism is available. Never substitute a generic agent silently. The one exception is a bounded inline fallback that the calling skill itself names for a read-only step — ticket setup's `scout` evidence is that case, defined in its `references/configure.md`. It is not a general licence: without that explicit fallback in the calling skill, an uninstalled agent is still a stop.
- **Cannot dispatch** — you are yourself a subagent and the harness does not let subagents dispatch, or the harness has no documented dispatch mechanism. Run that step inline with the same brief and constraints only when the calling workflow does not require independent context or enforced access; say in your result that it ran inline and that it is neither independent context nor enforced access. Never call an inline step independent review or validation. If the workflow requires either property, stop and report the required capability unavailable. Never skip the step.

## Instructions for the user

Consult the running harness's documentation before writing a command, reload step, next-step instruction, or discovery claim for the user. That documentation is the only authority for invocation spelling, reload behavior, skill discovery, and available question mechanisms; never infer them from another harness, from a suite asset, or from a guess.

- **Invocation.** When the running harness's own documentation verifies how to invoke a skill by name with arguments in this environment, render one fenced, copyable command in that spelling with the skill name and arguments in place. When that spelling is not verified, give the skill name and its arguments without a prefix (`sassy-<name> <arguments>`) and let the user invoke it their way. Never invent a slash prefix or copy another harness's command. A verified example is presentation for that harness, not a required syntax for any other.
- **Unknown spelling is not a missing capability.** An unverified invocation spelling limits only the copyable command. It never makes the skill unavailable and never excuses skipping a step. Report a missing capability only when the workflow requires something the harness does not document or provide — dispatch, a blocking answer, independent context, enforced read-only access, write access, or a required tool. Name the missing capability; never present a spelling gap as unavailable.
- **Reload.** Give the reload step the running harness documents for picking up new or changed skills and agents — a command, a fresh session, immediate re-read from disk, or another documented refresh. If no reload step is documented, say the change must be picked up as the harness documents and that you cannot confirm it yet; never guess a reload command or claim an unconfirmed refresh loaded.
- **Discovery.** Before telling the user a skill or native agent definition is available, consult the running harness's documentation for the scopes and directories it discovers, their precedence and trust gates, and whether a refresh is needed. Files on disk are not proof the harness lists or loads them; never infer what this harness will discover from another harness or from the installer's storage paths. Project extension lookup for hooks and ticket overrides is the suite's own `.agents/skills/` contract in the `starcrew-setup` skill's `references/config.md`, not the harness's personal or native skill search.
- **Questions.** A request for a decision blocks until the user answers, with or without a dedicated question tool. Use a blocking question tool only when the running harness documents one that waits for the answer; otherwise give numbered options or an open question in chat, recommendation first where allowed, and stop there. A prompt that does not wait, silence, or a non-answer is not a decision; never continue on an assumption. A question tool never replaces a workflow's explicit approval gate, and a missing question tool never waives one or turns it into an automatic yes. When guidance reports drift or a pending decision, show it and wait for the user's answer before continuing.

Everything else is the agent's work. When a fix needs a command, offer it in plain words as above, wait for explicit approval, say what you will change, run it yourself, and report the outcome. Never print a flag, an option, a mode, or one of this suite's script paths for the person to type — not even as a fix line. They answer by number or in their own words; they never have to learn the suite's control surface.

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
| Handoff files | `handoffs/` | `starcrew-handoff` |
| Commit messages | `commits/` | `starcrew-commit` |
| PR bodies | `prs/` | `starcrew-commit-push-pr` |
| Anything else — clones, captured output, drafts | `scratch/` | any skill or agent |

Name files so a run can find its own: a UTC timestamp, a short slug, and a short random suffix (`20261027T101500Z-fix-checkout-4f2a.txt`). The suffix keeps two harnesses writing in the same second apart, now that they share a folder. A clone or any temporary tree gets its own `mktemp -d` under `scratch/` for the same reason. Delete scratch you no longer need; `/tmp` clearing on reboot covers the rest. A new purpose gets a new row here, not a new top-level folder.

**A recipe may use fixed paths.** The timestamp-plus-suffix rule exists so two runs
never collide. A file a *recipe* re-runs — a dev-server log, a pid — must have the
same path every time, so a step may use a fixed name under `scratch/`, keyed by
`$WT_NAMESPACE` when the project uses worktrees (`scratch/<namespace>-dev.log`).
Predictability is the point there; uniqueness is the point everywhere else.

**Grounding briefs are shared.** All five roles and `starcrew-scout` use `/tmp/sassywares/grounding/<sha256 of the absolute repo/worktree root>.md`; never a harness-scoped or legacy folder. A brief is usable only when `repo` matches the absolute worktree root, `scope` covers the consumer's task, and in a Git checkout `head` matches current `HEAD` and `dirty` matches the digest of `git status --porcelain`, `git diff`, and `git diff --cached` combined. Outside Git, `head` and `dirty` are `none`, and `written` is recorded metadata that does not prove freshness: a non-Git brief cannot be verified as fresh and is treated as stale. A missing, unsafe, or stale brief is reported honestly and never consumed; consumers may make at most 5 bounded reads, and wait up to 60 seconds for a stale brief to refresh. The scout writes the heading and sections in its canonical role asset. Never read a brief in a harness-scoped or legacy location.

**Harness is not a path segment.** It is recorded inside the file where it still matters — a handoff carries `**Harness:**` so a reader knows which agent wrote it — and the resume command is generated for whoever is reading, not for the writer. When a file needs it:

```bash
HARNESS="${SASSY_HARNESS:-$(if [ -n "${CLAUDECODE:-}" ]; then echo claude; elif [ -n "${PI_CODING_AGENT:-}" ]; then echo pi; else echo other; fi)}"
```

## Durable state

`/tmp` is for files a run produces and forgets. Anything that must survive a reboot lives under **`~/.sassywares/<purpose>/`**: `worktrees/` holds checkouts that carry uncommitted work (see `worktree.md`), and `plans/<project>/` holds staged plans and goals until execution lands them (see `plan-staging.md`). Never put working state under `/tmp`, and never bury durable state inside a checkout — `/tmp` clearing is harmless for a handoff and fatal for a worktree.
