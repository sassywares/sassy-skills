# Starcrew

**You're the star. We're the crew.**

A suite of agent skills that takes software from an idea to a verified release. You make the decisions. Starcrew handles the execution.

## Installation

**Before installing:** These instructions target the Starcrew release. Until the repository rename and package publication are verified, use the installation guide for your released version instead.

**Already using Sassy Skills?** Starcrew is the new name for Sassy Skills. Instead of installing from scratch, ask your coding agent:

```text
Upgrade Sassy Skills to Starcrew.
```

**Upgrades are preview-only for now.** No live switch has been verified yet, including on Pi. Keep using Sassy Skills. Don’t rerun its installer or updater or accept deletion prompts after the rename.

If your agent can’t verify a safe switch and recovery, it stops at the preview. On a supported upgrade path, approve each change separately. Both suites may be unavailable during the switch.

The commands below are for a **first install** and follow the current source branch or npm’s latest release. They don’t pin a version. If you need to stay on a specific release, don’t use them.

Choose **one** global route for your coding agent, not both. You need Node.js 18+, npm, Bash and Git (also rsync for snapshots). Run these commands in a terminal outside any project. Both routes register `~/.local/bin/starcrew`. Continue to the matching bootstrap block only after the installer succeeds and you've verified the destination.

<a name="user-installation"></a>

### Skills CLI (recommended)

```bash
npx skills add sassywares/starcrew -g
```

Select the **full suite** in user scope for your agent. Review the source and destinations before approving; don’t overwrite existing skills. Check the actual destination before continuing. Use **only the block matching the physical copy** you just verified, not a project copy or a link into a development checkout. If neither matches or the source is ambiguous, stop.

**For a copy in `~/.agents/skills`:**

```bash
SETUP="$HOME/.agents/skills/starcrew-setup"
INSTALL_HOME="$(CDPATH= cd -P -- "${HOME:?HOME is not set}" && pwd -P)" &&
  test "$(CDPATH= cd -P -- "$SETUP/scripts" && pwd -P)" = "${INSTALL_HOME%/}/.agents/skills/starcrew-setup/scripts" &&
  test -f "$SETUP/scripts/bootstrap.mjs" && test ! -L "$SETUP/scripts/bootstrap.mjs" &&
  SASSY_CLI="$(node "$SETUP/scripts/bootstrap.mjs" install)" &&
  CLI_HELP="$("$SASSY_CLI" --help)" &&
  printf '%s\n' "$CLI_HELP" | grep '^Usage: starcrew ' >/dev/null &&
  printf '%s\n' 'Starcrew’s terminal command is ready.' \
    'Reload or restart your coding agent, then open a project and ask:' \
    'Explain how this project runs and show me where you found each command.' ||
  { printf '%s\n' 'Could not verify Starcrew. Stop and see Installation help below.' >&2; false; }
```

**For a copy in `~/.claude/skills` instead:**

```bash
SETUP="$HOME/.claude/skills/starcrew-setup"
INSTALL_HOME="$(CDPATH= cd -P -- "${HOME:?HOME is not set}" && pwd -P)" &&
  test "$(CDPATH= cd -P -- "$SETUP/scripts" && pwd -P)" = "${INSTALL_HOME%/}/.claude/skills/starcrew-setup/scripts" &&
  test -f "$SETUP/scripts/bootstrap.mjs" && test ! -L "$SETUP/scripts/bootstrap.mjs" &&
  SASSY_CLI="$(node "$SETUP/scripts/bootstrap.mjs" install)" &&
  CLI_HELP="$("$SASSY_CLI" --help)" &&
  printf '%s\n' "$CLI_HELP" | grep '^Usage: starcrew ' >/dev/null &&
  printf '%s\n' 'Starcrew’s terminal command is ready.' \
    'Reload or restart your coding agent, then open a project and ask:' \
    'Explain how this project runs and show me where you found each command.' ||
  { printf '%s\n' 'Could not verify Starcrew. Stop and see Installation help below.' >&2; false; }
```

### npm (alternative for package-aware agents)

```bash
npm install --global --prefix "$HOME/.local" @sassywares/starcrew
```

Select that package in your agent's user scope. Verify it's the package in this user prefix, not a project dependency, then finish in the terminal:

```bash
SETUP="$HOME/.local/lib/node_modules/@sassywares/starcrew/skills/starcrew-setup"
INSTALL_HOME="$(CDPATH= cd -P -- "${HOME:?HOME is not set}" && pwd -P)" &&
  test "$(CDPATH= cd -P -- "$SETUP/scripts" && pwd -P)" = "${INSTALL_HOME%/}/.local/lib/node_modules/@sassywares/starcrew/skills/starcrew-setup/scripts" &&
  test -f "$SETUP/scripts/bootstrap.mjs" && test ! -L "$SETUP/scripts/bootstrap.mjs" &&
  SASSY_CLI="$(node "$SETUP/scripts/bootstrap.mjs" install)" &&
  CLI_HELP="$("$SASSY_CLI" --help)" &&
  printf '%s\n' "$CLI_HELP" | grep '^Usage: starcrew ' >/dev/null &&
  printf '%s\n' 'Starcrew’s terminal command is ready.' \
    'Reload or restart your coding agent, then open a project and ask:' \
    'Explain how this project runs and show me where you found each command.' ||
  { printf '%s\n' 'Could not verify Starcrew. Stop and see Installation help below.' >&2; false; }
```

### After either route

The short success message confirms the terminal command works; it doesn't confirm skill discovery in your agent. **Reload or restart your coding agent** following its own instructions. Confirm it finds the full suite from that one installation, without a competing project copy. Native agent roles and project extensions are separate.

### Try Overview

Open a project and send this to **your coding agent**, not the terminal:

```text
Explain how this project runs and show me where you found each command.
```

[Overview](https://github.com/sassywares/starcrew/blob/main/docs/skills/overview.md) links project facts to their source files and reports undeclared answers as `unknown`. It reads files without running project commands or writing changes. It doesn't need or start project setup.

[Walk through a new checkout](https://github.com/sassywares/starcrew/blob/main/docs/workflows/first-look.md) to see how to check a test command before running it.

### What are you trying to do?

- [Plan and deliver a feature](https://github.com/sassywares/starcrew/blob/main/docs/workflows/plan-and-deliver.md) — use Plan for one coordinated team accounts launch.
- [Coordinate a larger initiative](https://github.com/sassywares/starcrew/blob/main/docs/workflows/coordinate-an-initiative.md) — use Goal when the same team accounts scope can ship in independent slices.
- [Investigate a bug](https://github.com/sassywares/starcrew/blob/main/docs/workflows/investigate-a-bug.md) — use Debug to find the cause before choosing a fix.
- [Review existing changes](https://github.com/sassywares/starcrew/blob/main/docs/workflows/review-changes.md) — use Review to decide which findings to address.
- [Pick up interrupted work](https://github.com/sassywares/starcrew/blob/main/docs/workflows/resume-work.md) — use a saved plan or check a Handoff against the current files.

### Installation help

<details>
<summary>Command registration, alternate names and recovery</summary>

The bootstrap creates `~/.local/bin/starcrew`. The examples capture its absolute path in `SASSY_CLI` for this shell. The bootstrap refuses occupied names and competing PATH commands and never edits shell startup files. **Only after the bootstrap block reports success**, run `"$SASSY_CLI" --help` when you want terminal usage. If you choose another name or `~/.local/bin` isn’t on `PATH`, use the verified `"$SASSY_CLI"` in the [terminal examples](https://github.com/sassywares/starcrew/blob/main/docs/terminal.md), as in `"$SASSY_CLI" config check`.

If verification fails, stop. A new link may already exist, and `SASSY_CLI` may still point to an earlier registration. Don’t use that variable or rerun the block blindly. Inspect the command link and the install path first. If you need to remove a partial registration, use the removal step below only after confirming that you own both the installation and that link.

To use another name, pass it after `install` (for example, `install mycrew`) and use the same name with `remove`. Remove the old registration before renaming or moving installations. Project scripts should use the supplied `SASSY_CLI`, not a hardcoded name or installation path.

If a location check fails, confirm the physical path and file ownership. Don't bypass the check, overwrite another command or execute a bootstrap of uncertain origin. If your agent installs elsewhere, stop rather than guessing a path or installing a second suite.

</details>

<details>
<summary>Update or remove</summary>

### Update or remove

Use the same route and the matching `SETUP` assignment above in your current shell. Check it points to the installation you own before making changes.

**Starcrew only.** Don’t use these steps to switch from Sassy Skills. Preserve local changes first.

**Skills CLI:** In the examples below, replace `NAMES` with the full list of installed Starcrew skill names, separated by spaces. Verify ownership and match the [official roster](https://github.com/sassywares/starcrew/blob/main/skills/starcrew-setup/assets/roster) first. Never omit the names, use a wildcard or substitute a repository name. Stop if names changed, the selection includes unrelated skills, or the CLI reports missing or deleted skills. “No matches” can exit successfully without doing anything.

**Update deliberately.** Review `npx skills check -g NAMES`. Only after approving the selection, run `npx skills update -g NAMES`. For the npm route instead, use `npm install --global --prefix "$HOME/.local" @sassywares/starcrew@latest`. Re-run the matching bootstrap block, refresh the harness and verify resolution. If the update fails, stop; restore the previous known-good user installation and verify it before resuming. Setup and releases never update your installation.

**Remove in reverse order.** Confirm the installation and command you own. Run `node "$SETUP/scripts/bootstrap.mjs" remove` **before** removing the user suite. It removes only its own link; stop on a mismatch. Use `npx skills remove -g NAMES` or `npm uninstall --global --prefix "$HOME/.local" @sassywares/starcrew` for your route. Check the exact selection before approving removal. Refresh the harness and confirm the old command and suite are no longer selected. Keep project files, personal config, trust, roles, plans and worktrees intact.

</details>

<details>
<summary>Existing projects and older agent definitions</summary>

### Existing projects

These steps cover old project copies, not an upgrade from Sassy Skills. Never run a vendored suite as a fallback. Setup reports legacy files but does not remove, replace or repin them.

1. Inventory old suite directories, harness links, shared tools, project scripts and active worktrees. Compare the installed roster with the suite source and inspect ownership and local changes, including mixed `skills-lock.json` entries. A name alone is not proof. Back up affected files and link targets privately outside discovery. Preserve custom code and unrelated project skills.
2. Verify the user installation outside the project. Obtain explicit approval for the exact project changes. If an old copy shadows the user suite, set aside only the identified copy and links after approval. Keep project-owned hooks and ticket adapters. For custom standalone wrappers, delegate Git to `"$SASSY_WORKTREE_GIT" "$@"`; use the supplied `SASSY_ROOT` and `SASSY_CLI`, not paths inside an installation. Preserve retained groups’ approved lifecycle paths until safely retired.
3. Refresh the harness, verify user-only resolution inside the project and check the configuration. Review trust separately before consequential operations. If verification fails, stop; restore only approved backups to vacant destinations without overwriting newer work. Do not resume with a project suite. Retire obsolete copies and suite-only lock entries manually after approval; leave unrelated entries and project artifacts intact.

**Existing YAML needs no migration.** All explicit values stay pinned, even if they equal an inherited value. Remove an override yourself only when you want to inherit it. Use `config explain KEY` to inspect the result.

<a name="one-time-upgrade-from-legacy-agents"></a>

Already using separate role definitions? Read the [legacy agent guide](https://github.com/sassywares/starcrew/blob/main/docs/legacy-agents.md) before changing any links or personal settings.

</details>

## Go further

<a name="project-config"></a><a name="dogfooding-a-project"></a><a name="the-routing-block"></a><a name="role-model-guidance"></a><a name="working-in-parallel"></a><a name="extending-the-pipeline"></a>
<a name="repository-maintenance"></a><a name="while-editing-the-suite"></a>
<a name="skills"></a><a name="why-this-suite"></a><a name="quick-start"></a><a name="workflows"></a><a name="from-idea-to-ship"></a><a name="from-goal-to-done"></a><a name="from-bug-to-ship"></a><a name="gates-and-controls"></a><a name="branching"></a>

- [Skill guides by task](https://github.com/sassywares/starcrew/blob/main/docs/skills/README.md) · [Full skill reference](https://github.com/sassywares/starcrew/blob/main/docs/reference.md#skills) · [Workflows](https://github.com/sassywares/starcrew/blob/main/docs/reference.md#workflows) · [Approvals and controls](https://github.com/sassywares/starcrew/blob/main/docs/reference.md#gates-and-controls)
- Skill categories: <a name="planning-and-execution"></a>[Planning and execution](https://github.com/sassywares/starcrew/blob/main/docs/reference.md#planning-and-execution) · <a name="code-quality"></a>[Code quality](https://github.com/sassywares/starcrew/blob/main/docs/reference.md#code-quality) · <a name="shipping"></a>[Shipping](https://github.com/sassywares/starcrew/blob/main/docs/reference.md#shipping) · <a name="knowledge-and-docs"></a>[Knowledge and docs](https://github.com/sassywares/starcrew/blob/main/docs/reference.md#knowledge-and-docs) · <a name="meta"></a>[Meta](https://github.com/sassywares/starcrew/blob/main/docs/reference.md#meta)
- [Terminal commands](https://github.com/sassywares/starcrew/blob/main/docs/terminal.md) · [Configuration and permissions](https://github.com/sassywares/starcrew/blob/main/docs/configuration.md)
- [Contributing](https://github.com/sassywares/starcrew/blob/main/docs/contributing.md) · [Release maintenance](https://github.com/sassywares/starcrew/blob/main/docs/contributing.md#repository-maintenance) · [Publication controls](https://github.com/sassywares/starcrew/blob/main/docs/contributing.md#publication-controls)
