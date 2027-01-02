# Setup: configure or check the suite

## When to use it

Use **Setup** (`starcrew-setup`) to inspect or configure how the suite works in your coding agent. Use [Overview](overview.md) for the project's own start and test commands. If the suite itself is missing, see [installation](../../README.md#installation); Setup doesn't install it.

## What you get

A report for one exact scope: personal defaults, a defaults-only folder, a workspace, or an individual project. Project and workspace reports list the harness's agent roles separately from configuration findings. Initialization proposes only necessary local settings and overrides you choose, not a copy of inherited defaults.

## Try it

> Use starcrew-setup to check this repository at project scope. Show the exact target, configuration findings, and role inventory. Don't change or commit anything.

To configure or repair it, request initialization for the intended scope and review its previews.

## What happens

Setup confirms the directory and scope first. With no explicit mode, a file at that target means check; a file inherited from elsewhere does not. Check reads the config, project layout, tooling, and applicable role definitions. Setup can consult the harness's official docs if installed help is insufficient. See [Configuration](../configuration.md) for how settings inherit. Init previews a new declaration file or targeted edits and separately previews eligible additions, such as a routing block in `AGENTS.md`, project scaffolds, and genuinely missing native role definitions. Personal and defaults-only setup touches no project wiring. Ask separately for read-only model advice or for a specific native model edit.

## What changes and when it asks

- **Configuration and wiring:** Writes need your approval of the exact target and preview. Check doesn't repair files or wire roles. Init doesn't overwrite existing role definitions or change models as part of wiring; a requested native model edit needs separate approval.
- **Git:** In a single repo, even check can offer to commit already-dirty, wholly setup-owned files after clean verification. It needs separate approval of the exact whole files; it never stages mixed work or pushes. Other scopes don't get a setup commit. Setup doesn't run hooks, start the app, create checkouts, or install tools.
- **Trust:** Init can separately offer to review standing permissions for configured project or workspace actions. If your host supports direct human permission choices in the agent window, review them there. Otherwise the agent explains why and pauses the review without opening a terminal or asking you to report back. Chat replies cannot grant permission. You can still start an interactive CLI review yourself. This review writes only private user permission records and runs no action. Declining leaves grants unchanged; a grant never replaces the workflow's own approval.

After a setup review is saved and verified in the terminal, the receipt confirms nothing ran. It lists allowed, unchanged, skipped and revoked permissions by project and settings source, explains any blocked permissions, and ends with totals. See [terminal permission review](../terminal.md#permission-review).

## If it goes wrong

If the scope is ambiguous, confirm the directory before any write. For drift, request a fresh init and review the proposed fix; existing settings are not silently replaced. Resolve role conflicts or stale definitions in your harness and recheck. If tooling is missing or shadowed, resolve the user installation first.

For an [upgrade from Sassy Skills](../../README.md#installation), your agent checks first. **Pi (tested with Pi 1.12.0 and dispatcher v0.4.10) and unverified hosts are preview-only.** The agent can show a read-only preview or explain why it can’t proceed. No live switch has been verified yet for any host and installation layout. Keep using Sassy Skills unchanged.

Even with a verified upgrade path, the agent must stop at the preview if it can’t switch the whole suite safely. You approve backups, private preparation, the switch, command changes and each project edit separately. Sassy Skills goes offline before Starcrew becomes visible. Old permissions don’t carry over.

If interrupted, pause workflows even if a command still works. Neither suite may be available. Ask your agent to check what’s active, verify the backups and show how to finish or restore Sassy Skills. Nothing rolls back automatically. Don’t run a fresh install over the interruption.

If your host can’t collect a required permission directly, the agent pauses only the affected action and its dependents. It won’t open a terminal for approval. You may independently start an interactive CLI review; the agent checks permissions afresh before acting.

## Related workflows and skills

- [Find project commands with Overview](overview.md)
- [Find out how to test a new checkout](../workflows/first-look.md)
