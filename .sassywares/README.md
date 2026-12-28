# .sassywares

Project config and tooling for the Sassy Skills suite. Written by `sassy-setup`.

## Skills

Installed from upstream with the open `skills` CLI, in one of two scopes:

- **Project** — vendored into `.agents/skills/` and pinned in `skills-lock.json`,
  both committed, so every clone runs the same skills.
- **User** — `~/.agents/skills/`, for one person across every project on their
  machine. Nothing is committed here. The global lock defaults to
  `~/.agents/.skill-lock.json`, or `$XDG_STATE_HOME/skills/.skill-lock.json`
  when `XDG_STATE_HOME` is set.

Before a frozen restore, inspect and preserve edits in all affected installed copies, including unrelated skills. It covers the whole project lock and can replace locally edited files. Frozen mode validates fetched content against locked hashes, failing on missing hashes or a mismatch; it does not preserve local edits.

```bash
npx skills add sassywares/sassy-skills -p -y  # project install or repin
npx skills add sassywares/sassy-skills -g -y  # user install
npx skills update -p -y --source sassywares/sassy-skills  # update project suite only
npx skills update -g -y --source sassywares/sassy-skills  # update user suite only
npx skills install --frozen-lockfile           # restore project lock after preserving edits
```


Refreshing the suite is your decision — nothing here updates itself. With both
scopes installed, which copy a harness runs follows its documented scope
precedence and trust rules — check your harness's documentation.

Depending on selected agents and install mode, the installer may create per-agent links or copies such as `.claude/skills/`; they are not guaranteed. Consult your harness's documentation for the directories it discovers, their precedence and trust gates, and how it picks up new or changed skills and agents; no single reload command is assumed (the installed `sassy-setup` skill's `references/harness.md` has the shared rule).

## Agents

The skills dispatch five subagents by name — `scout`, `worker`, `reviewer`,
`simplifier`, `validator`. Their canonical role definitions ship inside the
installed `sassy-setup` skill under `assets/roles/` as harness-neutral assets
with the shared grounding contract; they arrive with the suite install and are
not native registrations by themselves. `sassy-setup` consults the running
harness's documented definition format, scopes, precedence, and trust gates,
reports each role as already present, stale, conflicting, unavailable, or
missing, previews any proposed native definition with its exact destination
and contents, and writes only explicitly approved roles that are genuinely
missing. It never overwrites or shadows an existing definition, guesses a path,
edits harness settings, or chooses a model or provider. Check mode reports and
never wires.

## Missing skills

If a skill tells you another skill is missing, use the scope-specific add command above, or consider the frozen restore only after the whole-lock inspection and preservation above. Then refresh your harness as its documentation says.

## Config

`config.yaml` holds the project's paths, git topology, and PR defaults. Every key is documented inline, including its allowed values, and the full schema is in the `sassy-setup` skill's `references/config.md`. Verify the setup still matches the tree — the config, the hooks it names, and the vendored pin when the suite is installed in project scope:

```bash
.agents/skills/sassy-setup/scripts/detect.sh --root . --check   # ~/.agents/skills/... for user scope
```

The detector is offline and read-only. You can also ask for `mode:check` on the setup skill: it runs the detector and reports findings, and may commit already-dirty setup-owned files under its commit gate. Neither moves the pin. Separately, skills CLI 1.12.2 `npx skills check -p --source sassywares/sassy-skills` checks upstream and local changes without installing in project scope; use `npx skills check -g --source sassywares/sassy-skills` for user scope. Neither is the setup config check.

## Workspace scripts

In a `workspace` project, `.sassywares/workspace/` holds the scripts that work
across the sibling repos, next to the `snapshot` that versions the glue:

```bash
.sassywares/workspace/branches          # branch + dirty marker per repo
.sassywares/workspace/pull              # fetch, then ff-only per repo
.sassywares/workspace/checkout-bases    # put each repo on its base
.sassywares/workspace/snapshot          # commit + push the glue
```

Run them by path from the root — that is all they need, and it works in every
shell. If this project already had a file carrying named commands, the same
scripts are also wired into it as `workspace:<script>` (`workspace:pull`,
`workspace:snapshot`, …), so your runner reaches them too. The aliases are a
convenience; the paths are the contract.

They read the repo inventory and the PR bases from `repos:` in `config.yaml`, so
there is no second base map to keep in step. They are this project's files:
extend them freely — just run the snapshot afterwards, since they live in the
mirrored tree. The `sassy-*` skills do their own git and never call them.

## Hooks

`hooks.pr` names project skills that run inside the PR pipeline, keyed by the PR's **head** branch: `"*"` for every PR, an exact branch, or a family such as `release/*`, overriding per point (`before_create`, `after_create`, `before_merge`, `after_merge`). An entry is `<skill> <args…>`; the args mean whatever that skill says they mean — `mode:auto` pre-authorizes the step. Hooks are ordinary skills in `.agents/skills/`, which makes them **code**: review them like code, and never point a hook at a copy of a suite skill. Under `commit.branch: current` there is no PR, so these hooks do not run; `hooks.push` (one point, `after_push`, keyed by the pushed branch) runs there instead, right after a successful push. `hooks.goal` is the same mechanism around a goal, keyed by the goal folder's full name — `<type>-<slug>`, staged or landed — instead of a branch: `before_slice` runs as `sassy-goal` starts a slice and `after_close` after it persists the goal's status. Neither writes the tree, and `current` does not suppress them.
