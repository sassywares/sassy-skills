# .sassywares

Project configuration and local state. The suite, runtime and Git tools belong to the user installation. See the suite README's Installation section for delivery and transition instructions. Do not run legacy project copies or overwrite local scripts or locks.

## Agents

The skills dispatch five subagents by name — `scout`, `worker`, `reviewer`,
`simplifier`, `validator`. Their canonical role definitions ship inside the
installed `starcrew-setup` skill under `assets/roles/` as harness-neutral assets
with the shared grounding contract; they arrive with the suite install and are
not native registrations by themselves. `starcrew-setup` consults the running
harness's documented definition format, scopes, precedence, and trust gates,
reports each role as already present, stale, conflicting, unavailable, or
missing, previews any proposed native definition with its exact destination
and contents, and writes only explicitly approved roles that are genuinely
missing. It never overwrites or shadows an existing definition, guesses a path,
edits harness settings, or chooses a model or provider. Check mode reports and
never wires; the config check (`detect.sh --check`) validates config and suite
skills only, not role definitions.

## Config

`config.yaml` contains explicit local choices. Missing keys inherit. Use the registered CLI's `config check` for consistency, `config explain KEY` for provenance and `config trust-review` for a separate interactive permission review. Setup never runs the configured actions.

## Workspace

The user CLI supplies `workspace branches`, `pull`, `checkout-bases` and `snapshot`. Only the primary workspace can snapshot. Keep project excludes in `.sassywares/workspace/.gitignore`; the local mirror is excluded automatically.

Selective workspace checkouts use the same CLI's `workspace` commands and optional project lifecycle hooks. Create a confirmed selection with
`create <branch> --working … --supporting … [--group …] [--exclude …]`; it makes
linked checkouts in a managed root outside this workspace without switching
primary checkouts, copies only approved paths declared in the root `create` script with a baseline,
and prints `WT_*` plus `WW_*` identity. `list` and `resume` verify a managed root.
Preview an expansion with `expand <branch> --promote <repo> --add-working <repo>`
(read-only, including current edits), confirm it, then re-run with `--apply`;
occupied refs, foreign checkouts, changed bases, and a different pending selection
refuse before mutation. Runtime is separate: projects own independent start/stop commands, using
verified identity from `list --env`. `worktrees.repos` enables members;
configured root and repo-local create/remove hooks prepare and tear down,
declared as a pair per scope (both `create` and `remove`, or neither; use an
explicit no-op counterpart when one side has no work). A single-sided
declaration is drift and refuses new lifecycle work; existing managed groups
keep their pinned hook paths for retry, verified `list`/`resume` and safe
removal. Leave pinned paths in place for retained groups, restore exact approved
paths if changed, and plan an authorized retirement while the old paths are still
active before changing config — no automatic migration or private-state edits. The workspace toolbox
owns Git.

## Hooks

`hooks.pr` names project skills that run inside the PR pipeline, keyed by the PR's **head** branch: `"*"` for every PR, an exact branch, or a family such as `release/*`, overriding per point (`before_create`, `after_create`, `before_merge`, `after_merge`). An entry is `<skill> <args…>`; the args mean whatever that skill says they mean — `mode:auto` cannot grant trust or waive the workflow’s approval gates. The runtime checks the selected extension immediately before use and supplies only the inspected files. Hooks are ordinary skills in `.agents/skills/`, which makes them **code**: review them like code, and never point a hook at a copy of a suite skill. Under `commit.branch: current` there is no PR, so these hooks do not run; `hooks.push` (one point, `after_push`, keyed by the pushed branch) runs there instead, right after a successful push. `hooks.work` runs before implementation: one `before_start` point, keyed by the branch `starcrew-work` resolved, under either branch policy. Its brief has the branch, base, checkout, plan or brief, and ticket identity when present, but no commit or PR yet, and it may inspect and report without changing the checkout. `hooks.goal` is the same mechanism around a goal, keyed by the goal folder's full name — `<type>-<slug>`, staged or landed — instead of a branch: `before_slice` runs as `starcrew-goal` starts a slice and `after_close` after it persists the goal's status. Neither touches the goal itself, every base ends level with its remote, and `current` does not suppress them.
