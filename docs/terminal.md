# Starcrew in the terminal

The CLI handles configuration, worktrees and workspace operations. Requests like [Overview](skills/overview.md) go to your coding agent instead. See [Installation](../README.md#installation) for the included CLI. If you chose another name or the command directory isn't on your PATH, use the bootstrap's absolute path result instead of `starcrew`, for example `"$SASSY_CLI" config check`.

From outside a harness, use the current directory or put `--root DIR` before the command group. Examples:

```bash
starcrew config init --scope project           # preview only
starcrew config init --scope project --write   # after approval, missing file only
starcrew config check
starcrew config explain worktrees.enabled
starcrew worktree list
starcrew --root /path/to/workspace workspace branches
```

**Terminal guide.** `starcrew --help` prints a quick reference and exits. `starcrew help` opens a read-only guide in a terminal: choose **1** config, **2** worktree or **3** workspace, then Enter. **D** shows examples, **?** explains, **B** goes back and **Q** closes it. Nothing in the guide runs a command. For one topic, try `starcrew help workspace reconcile`.

With input, output and errors on the same terminal, commands use your terminal’s standard ANSI colors: magenta for headings and choice numbers, green for success, yellow for warnings and red for errors. Your theme sets the shades. Secondary text uses the default foreground, dimmed where supported. `config check` marks problems to **Fix** separately from **Optional** actions. `config explain KEY` shows the winning source and any overridden values. Use `NO_COLOR=1` for plain text; dumb terminals use it automatically. Permission review still needs a live terminal and an explicit decision and confirmation. Cancelling saves no choices.

For automation, capture stdout rather than parsing the display. Piped or redirected commands retain their script formats (including JSON queries and checkout identity lines), as do list lookups with `--env` or `--path`, version queries and context `--stats`. Diagnostics stay on stderr.

## Permission review

The agent uses direct in-window human input where supported. If a new decision is needed but unavailable, only the affected work pauses. Interactive CLI review is a separate option you start yourself.

For agent-run lifecycle and automatic cleanup commands, scope `STARCREW_NO_TERMINAL_REVIEW=1` to the command and its children and use nonterminal stdin. This suppresses the lifecycle permission prompt, not the permission check. A missing grant withholds the action. It doesn't change the standalone review command.

In `config trust-review`, each question shows the action, its consequences and the project requesting it. Numbered choices are separate from help and navigation. Review the choices before confirming.

Once the setup review is saved and verified, the reviewing terminal confirms that nothing ran. The receipt groups decisions by project and settings source and labels them **Allowed**, **Unchanged**, **Skipped** or **Revoked**. It then explains any blocked permissions and ends with totals for allowed, not allowed and blocked permissions. If you redirect stdout, it still returns the JSON result, not the receipt. Redirecting stdout alone doesn't suppress or answer a permission prompt; use nonterminal stdin for unattended runs.

## Setup and direct commands

For fresh init, add `--settings '{"pr":{"babysit":false}}'` to both preview and approved write for a specific override. Setup rejects out-of-scope declarations before preview or creation. Workspace setup also needs confirmed `repos` and `git.remote`. `config sync` previews, `--write` applies routing and `--no-agents` excludes it. Direct commands are explicit requests: confirm targets, selection and any destructive options before invoking them. Never automate an affirmative answer to trust review. Workspace `pull`, `checkout-bases` and `snapshot` are standalone actions too. Snapshot syncs and pushes to the mirror unless given `--dry-run` or `--no-push`; only request `--create-remote` after approving creation of the named private GitHub repository.

See [configuration and permissions](configuration.md) for scope, inheritance, project actions and their trust boundaries.
