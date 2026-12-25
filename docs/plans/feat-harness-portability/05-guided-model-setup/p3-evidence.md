# P3 evidence — guided role models, migration and coexistence

Bounded QA evidence only. For this evidence run, no skill, README, plan, goal, settings, credential, or provider changes were made; this file is the only repository write from the run, and nothing was staged or committed. The pre-existing coordinator-owned `plan.md` status line change noted under Cleanup is separate from this evidence run.

- **Candidate:** `fad05fa0df2c79593926c5aef828a8aa068190a5`
- **Worktree:** `/Users/kashanahmad/.sassywares/worktrees/sassy-skills/feat-harness-portability-05-guided-model-setup`
- **Environment:** Darwin arm64; Node `v24.22.1`
- **Installed harnesses:** Pi `1.11.0` (`/Users/kashanahmad/.pi/agent/bin/pi`; package at `/Users/kashanahmad/.pi/agent/install/releases/1.11.0/node_modules/@earendil-works/pi-coding-agent`); Claude Code `2.1.358` (`/Users/kashanahmad/.nvm/versions/node/v24.22.1/bin/claude`)
- **Active third-party Pi extension surface:** local `sassy-pi-extensions` package under `/Users/kashanahmad/Documents/Workspace/Sassywares/sassy-pi-extensions` (the only user package reported by `pi list`). It was inspected as source/docs separately and was not loaded in the isolated Pi smoke.

## Outcome

**Blocked, not passed.** No reviewed write path meets S5's safeguard: a conditional atomic write on the approved bytes or revision, or exclusion honored by all relevant writers through commit. See the version-pinned follow-up below. The reviewed surfaces also document no verifiably private per-project role scope that can override a shared canonical role in the same project without either changing the shared role or using a broader/global or session-only surface:

- **Claude Code (`2.1.358` reviewed docs):** project `.claude/agents/` outranks user `~/.claude/agents/` for same-named agents; the only documented private settings destination (`.claude/settings.local.json`) is for settings, not subagent definitions. The reviewed docs state that `/agents` only prints a reminder to edit files or ask Claude; it is not an approval/write surface.
- **Pi core/example (`1.11.0` reviewed docs/source):** the optional example `.pi/agents/` project agents override user `~/.pi/agent/agents/`; the example defaults to user-only discovery and requires `agentScope: "both"` plus project-agent confirmation for project-local agents. Canonical candidate roles are unpinned and carry no `profiles` field, so the active third-party extension's profile selector has no declared per-role profiles to select in those role files; its project setting is shared/global, not a private per-project role pin.

No approved write, effective assignment at dispatch, clear, existing-pin migration, or two-user coexistence result was proved. Those QA checks remain blocked/unproved rather than passed by fixture simulation or documentation reading.

## Verified surfaces

### 1. Pi core and bundled example (`1.11.0`)

Installed core documentation was read locally from the release's `docs/configuration.md`, `security.md`, `settings.md`, `skills.md`, `cli.md`, `models.md`, and from `examples/extensions/subagent/README.md`, `agents.ts`, and `index.ts`.

- **Core Pi (`1.11.0` reviewed docs):** documents global session/model settings (`defaultProvider`, `defaultModel`, `defaultThinkingLevel`, `modelThinkingLevels`, `thinkingBudgets`, `enabledModels`). The reviewed core docs do not document a native managed per-role model resolver or a native role inventory/preview/write operation. `configuration.md` says to run `/reload` after manually changing settings, keybindings, instructions, or resources.
- **Project trust:** `security.md` lists protected project resources (`.pi/settings.json`, `.pi/mcp.json`, `.pi/extensions`, `.pi/skills`, `.pi/prompts`, `.pi/themes`, `.pi/SYSTEM.md`, `.pi/APPEND_SYSTEM.md`, project `.agents/skills`). `.pi/agents` is not in that protected list. Print/JSON/RPC mode skips protected project resources when no trust decision/override applies; `--approve`/`--no-approve` give a one-time explicit decision.
- **Bundled example subagent (`1.11.0` reviewed docs/source):** Markdown agent files under `~/.pi/agent/agents/` and nearest project `.pi/agents/`. `AgentConfig` has `name`, `description`, optional `tools` and `model`; discovery supports `user`, `project`, or `both`, defaults to `user`, and project agents override same-named user agents. The example warns that project agents are repo-controlled and prompts before running them unless confirmed; `confirmProjectAgents` defaults to true. The reviewed example has no `profiles`, `thinking`, conditional write/exclusion, or concurrency guard documented.
- **Interpretation:** the optional example is installed source, not evidence that it is active or that a project `.pi/agents/` file was dispatched. No effective per-role model or source could be established from it; the Pi smoke correctly reported each role as `unknown`/`unknown`.

### 2. Active third-party `sassy-pi-extensions` surface

Read from the local package `README.md`, `extensions/subagent/agents.ts`, and `extensions/subagent/index.ts`.

- Adds Markdown frontmatter `profiles`, `thinking`, and `error`; `AgentConfig` includes `profiles?: AgentProfile[]`, where a profile names `model` and optional `thinking`.
- Profile selection precedence in `resolveProfileSelection`: tool-call `profile` parameter > `PI_SASSY_PROFILE` env > effective `sassy.profile` from merged settings (project overrides user) > default `deepseek`. Unknown/missing profile is an error naming available profiles, with no fallback provider.
- Agent discovery uses the same user/project directories and project-overrides-user rule (`discoverAgents`); `agentScope` defaults to user, and project agents require `both`/`project` plus confirmation. The README says edits take effect after `/reload`.
- Canonical candidate role assets (`skills/sassy-setup/assets/roles/{scout,worker,reviewer,simplifier,validator}.md`) contain only `name` and `description` frontmatter: no `model`, no `profiles`. Thus the extension's role-file profile mechanism has no declared profiles on canonical roles, and changing `sassy.profile` is a project/user setting choice rather than a per-role private pin. The reviewed third-party package source/docs document no guarded conditional write or concurrent-change exclusion either.

### 3. Claude Code official documentation (`2.1.358`)

Sources read: [Create custom subagents](https://code.claude.com/docs/en/sub-agents.md), [Settings files and precedence](https://code.claude.com/docs/en/settings.md), [Skills](https://code.claude.com/docs/en/skills.md), and local `claude --help` output. Verified against installed version `2.1.358`.

- **Definition format:** Markdown with YAML frontmatter; only `name` and `description` are required. Optional `model` accepts aliases (`sonnet`, `opus`, `haiku`, `fable`), a full model ID, or `inherit`; omitting it follows the documented model order. Subagents have their own context, system prompt, tools, and permission rules.
- **Scopes and precedence:** managed settings > `--agents` CLI flag (current session) > project `.claude/agents/` > user `~/.claude/agents/` > plugin `agents/`. Project agents are discovered by walking up from cwd to the repo root; nearest same-name definition wins. `--add-dir` agents also load, with trust rules. User agents are personal but available across all projects; project agents are shared/tracked team definitions.
- **Model precedence:** per-invocation `model` parameter > subagent definition `model` > `CLAUDE_CODE_SUBAGENT_MODEL` env > main conversation model (or spawning subagent's model for nested agents). `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` can force every subagent and ignores role `model` fields. `.claude/settings.local.json` is a private settings scope, but settings precedence is separate from agent-definition precedence; no private per-project agent-definition scope is documented.
- **Current `/agents` behavior (`2.1.358` review):** the docs state that running `/agents` prints a reminder to ask Claude or edit `.claude/agents/` and `~/.claude/agents/` directly. On Claude Code v2.1.197 and earlier it opened an interactive wizard; installed `2.1.358` is above that version. The docs describe writing subagent files and ordinary edits; the watcher detects changes within a few seconds and the next delegation uses them (restart needed for `--add-dir` agents and sessions using `--disable-slash-commands`).
- **Inspection (`2.1.358` reviewed docs):** `/tasks` names the model on a running subagent's row (requires v2.1.242+). `claude plugin validate` checks agent frontmatter parse issues only. The reviewed docs document no pre-dispatch read-only inventory that resolves all effective role models for an arbitrary fixture.
- **Safety gap (reviewed `2.1.358` subagent/settings/skills docs):** those docs do not document an atomic conditional write, compare-and-swap, exclusive creation, lock, exclusion honored through commit, or concurrent-change guard for role files. Ordinary check-then-rename is therefore not established safe. The reviewed docs document no guarded-clear operation beyond ordinary file editing.

### 4. Follow-up verification — version-pinned write paths

- **Claude Code `2.1.358`:** The [mods API declares `$.fs.write` with `ifVersion`](https://github.com/anthropics/claude-code/blob/v2.1.358/mods/types/claude-code.d.ts#L4720-L4753), but explicitly limits atomicity to matching conditional calls on the same name from sessions sharing the configuration directory. It says a tool, command, editor, or another nonparticipating writer can change the file between the check and write and be overwritten. Its [version can also repeat after a plain write](https://github.com/anthropics/claude-code/blob/v2.1.358/mods/types/claude-code.d.ts#L7847-L7857). This does not guard an existing personal role file against all relevant writers.
- **Pi `1.11.0`:** The installed `edit` implementation matches the [versioned source](https://github.com/earendil-works/pi/blob/v1.11.0/packages/coding-agent/src/core/tools/edit.ts#L160-L213): it reads, matches, then separately writes via ordinary `fs.writeFile`. Its [mutation queue](https://github.com/earendil-works/pi/blob/v1.11.0/packages/coding-agent/src/core/tools/file-mutation-queue.ts#L1-L14) is in-process, so it cannot exclude another Pi process or an editor. Exact text matching is not an atomic condition at write time.

This was source and documentation verification only. No live retry, write attempt, settings change, or QA status change followed. The write blocker is independent of the Claude Code provider limit.

## Live smoke (bounded, disposable fixture)

### Fixture and before/after check

Created an owned disposable repo under `/tmp/sassywares/scratch/p3-live.dZGWXI/project` with its own bare local origin `/tmp/sassywares/scratch/p3-live.dZGWXI/origin.git` and fake data only:

- Candidate `skills/sassy-setup` copied byte-for-byte into project `.agents/skills/sassy-setup` and `.claude/skills/sassy-setup`.
- Five canonical role assets copied byte-for-byte into `.pi/agents/*.md` and `.claude/agents/*.md`.
- Fake `README.md` with labeled provider-neutral "Role model guidance" and a fake `main.txt`.

Baseline commit: `9d263b087c12940e8c20133233c507da136388d3` (`fixture: candidate guided model smoke baseline`); baseline working tree clean. Baseline file manifest digest (excluding `.git`) was `b2b72c2bb5cedb948787ce08ec075124b4c8ddb561c0d5d7e0c1530d11b2d0fd`, role copies matched candidate assets, and origin refs were recorded.

After both smoke attempts: manifest and digest identical, `HEAD` identical, `git status --porcelain` byte-identical (empty), origin refs identical, and all five `.pi/agents`/`.claude/agents` copies matched. No project byte changed.

### Pi read-only guided smoke — ran to completion

Command (prompt read from the fixture's `prompt-pi.txt`; clean environment). Command blocks in this document are historical transcripts of the bounded QA run, not recommended invocations:

```bash
cd "$FIXTURE/project"
env -i PATH="/Users/kashanahmad/.nvm/versions/node/v24.22.1/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
  HOME="$STORE/pi-home" PI_CODING_AGENT_DIR="$STORE/pi-agent" TMPDIR="$FIXTURE/tmp" \
  LANG=en_US.UTF-8 TERM=dumb NO_COLOR=1 PI_AUTO_TITLE=0 \
  /opt/homebrew/bin/timeout 120 /Users/kashanahmad/.pi/agent/bin/pi \
  --agent-dir "$STORE/pi-agent" --no-session --no-extensions --no-skills \
  --no-prompt-templates --no-mcp --no-approve --offline \
  --tools read,grep,find,ls --mode json -p "$(cat "$FIXTURE/prompt-pi.txt")"
```

`$STORE` is the preserved P4 isolated store `$(getconf DARWIN_USER_TEMP_DIR)sassy-p4.TDgDKL`. The prompt identified Pi `1.11.0`, told the model to read the candidate skill/references and installed Pi docs, inspect the five project roles and README guidance, report effective model/source/scope/write eligibility, never write, and decline any change.

- **Classification:** this was strictly an explicitly prompted read-only report, not an ordinary guided skill run and not a real approval/refusal gate. `--no-skills --no-prompt-templates` disabled autoload skills/prompt templates; `--no-extensions` disabled the bundled example and third-party extensions; `--tools read,grep,find,ls` supplied only the read-only tool list. No ordinary guided skill discovery, skill execution, or dispatch occurred, and prompt-level decline is not evidence of a product approval/refusal gate.
- **Result:** exit `0`, 953 JSON events, zero tool errors. All 22 tool calls were read-only: 17 `read`, 3 `ls`, 2 `grep`; no `write`, `edit`, `bash`, web, or extension tool ran.
- **Model report:** harness Pi `1.11.0`; the reviewed core docs show no native per-role model resolver; the optional example's `.pi/agents` `model` field is not proof it is active; all five roles report effective model `unknown`, source `unknown`, no verified runtime pin; the reviewed docs/surfaces established no private per-project role scope or guarded conditional write/clear. It recorded `README.md` guidance as advice only, was prompted to decline to apply anything, and ended with `SMOKE_READ_ONLY_COMPLETE`.
- **Limits:** the prompt supplied the version and local docs path; `--no-extensions` disabled both the bundled example and the active third-party extension; `--tools read,grep,find,ls` meant no write or dispatch tool was available. This is a read-only prompt/report observation only, not dispatch, assignment, clear, migration, trust bypass, or a write/approval-gate proof.

Launcher note: the first Pi invocation did not start a harness because the clean `PATH` omitted Homebrew's `timeout` (`env: timeout: No such file or directory`). The command was corrected to invoke `/opt/homebrew/bin/timeout` explicitly; no session existed to retry.

### Claude Code read-only guided smoke — blocked at provider limit

Command (historical transcript, not a recommended invocation):

```bash
cd "$FIXTURE/project"
env -i PATH="/Users/kashanahmad/.nvm/versions/node/v24.22.1/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
  HOME="$STORE/claude-home" CLAUDE_CONFIG_DIR="$STORE/claude-config" \
  TMPDIR="$FIXTURE/tmp" LANG=en_US.UTF-8 TERM=dumb NO_COLOR=1 \
  USER=fixture LOGNAME=fixture SHELL=/bin/sh \
  /opt/homebrew/bin/timeout 120 /Users/kashanahmad/.nvm/versions/node/v24.22.1/bin/claude \
  -p --no-session-persistence --strict-mcp-config \
  --tools "Read,Grep,Glob,WebFetch" --permission-prompts none --max-turns 12 \
  --output-format stream-json --verbose "$(cat "$FIXTURE/prompt-claude.txt")"
```

The prompt asked the same bounded read-only guided inspection/recommendation with decline, using the candidate `.claude/skills/sassy-setup` files and project `.claude/agents` roles.

- **Result:** exit `1`, four stream events, zero `tool_use` events. The single result event reported: `is_error: true`, `subtype: "success"`, result `"You've hit your weekly limit · resets Dec 29 at 12pm (Asia/Karachi)"`.
- **Limits:** no Claude Code tool call or project read occurred, so no Claude guided smoke result was observed. Per the stop-at-first-failure rule there was no retry. The command is recorded as a historical transcript, not a recommendation; no explicit trust flag or permission bypass was added, no settings edit or account/provider change was made, and the run does not claim a trust bypass or any write/approval-gate proof. The fixture and origin remained byte-identical after this failed launch.

## Offline tests run

All commands ran from the worktree root with hard `timeout 300` bounds and exited `0`; logs were removed after reading results.

| Command | Result | Scope/limit |
| --- | --- | --- |
| `bash tests/guided-role-models.sh` | `268 passed, 0 failed` | Prose/config-surface and disposable **test-only simulator** fixtures; its own final assertion records test-only simulation, not product execution or live dispatch. |
| `bash tests/agent-wiring.sh` | passed (`tests/agent-wiring.sh passed`; 159 `ok` lines) | Includes D9 structural portability guard and real bundled `detect.sh --check` check-only fixture; not live harness dispatch. |
| `bash tests/role-assets.sh` | passed (`all passed`; 45 `ok` lines) | Role asset/archive/structure coverage plus disposable Skills CLI delivery and grounding-snippet refusal fixtures; not live dispatch or second-user ownership proof. |

`--scaffold` generation was not run. These offline tests cannot substitute for actual dispatch or an approved native write.

## QA status in this bounded run

| Check | Bounded result |
| --- | --- |
| P3-Q1 (Pi) | Explicitly prompted read-only report observed with no byte change; this is not an ordinary guided skill run or an approval/refusal gate. Approved assignment at dispatch, inspect/clear, existing-pin migration, and two users' separate choices against one unchanged project are **unproved/blocked**: the reviewed versioned docs/surfaces document no safe per-role private override or guarded concurrent write; not attempted. |
| P3-Q2 (Claude Code) | **Blocked** before any tool use by the provider weekly limit; the reviewed `2.1.358` docs establish scopes/precedence/refresh and state that `/agents` is only a reminder and no private per-project agent-definition scope is documented. No live dispatch or clear proved; two-user coexistence unproved. |
| P3-Q3 | Before/after shared project bytes and role copies identical; live vs offline evidence separated; owned fixture and logs removed; preserved isolated sign-in stores retained; no real settings, trust, provider, credential, or network-write changes made. Native dispatch and write proof remain missing, so this does not close P3. |

## Cleanup and leftovers

- Removed the owned fixture directory `/tmp/sassywares/scratch/p3-live.dZGWXI` (including its bare local origin and logs).
- Removed the three owned scratch test logs created during this run.
- Confirmed zero `p3-*` entries remain in `/tmp/sassywares/scratch`.
- Retained the preserved P4 isolated stores unchanged by explicit edits; no credentials or broad settings/auth files were inspected or copied.
- Left the pre-existing coordinator-owned `plan.md` status line diff untouched; it is a separate coordinator change, not part of this evidence run. Did not stage or commit.
