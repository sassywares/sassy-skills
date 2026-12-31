# Contributing to Starcrew

## While editing the suite

`.pi/settings.json` here loads `./skills` for source development only. It does not register a user command. Prove delivery in an isolated user home. The Skills CLI reads the source on `main`; the npm route follows tagged releases.
## Upgrade verification

The [offline upgrade tests](../AGENTS.md#testing) require the Sassy v0.19.16 Git commit `2e0dcb22ee7f92947fdfef02a15abd5b21356e6c` locally for the CLI and discovery comparisons. Use private temporary homes, copied installations and disposable projects with no competing writers.

- `tests/starcrew-upgrade-cli.mjs` switches registration and back, checking representative CLI output, exit codes and script environment. It does not test network installation or live harness discovery.
- `tests/starcrew-upgrade-project.mjs` previews and rechecks exact references in a selected file. An edited or ambiguous managed block stops as a unit; matching a name alone is not evidence.
- `tests/starcrew-upgrade-proof.mjs` checks the installation against independent release and installer records. Synthetic records test comparison, not authenticity or permission to remove anything.
- `tests/starcrew-upgrade-recovery.mjs` rehearses retirement and rollback inside the fixture, not a general migration command. It verifies backups before edits, refuses to overwrite changed or occupied paths and checks that custom extensions and historical records survive. Its optional `--scaffold` creates history in an isolated `TMPDIR` for a separate harness check: read and safely resume historical plans, goals and revisions without rewriting old names or executing them as aliases. The scaffold does not run that check. Remove the printed fixture after review.

For the discovery rehearsal, set `PI_SDK_INDEX` to the absolute path of a trusted, actually installed Pi SDK's `dist/index.js` (replace the example path). An unset variable skips the test and provides no evidence.

```sh
PI_SDK_INDEX=/absolute/path/to/dist/index.js timeout 90 node --test tests/starcrew-upgrade-discovery.mjs
```

This runs the SDK's `loadSkills` in fresh processes with explicit skill paths and defaults disabled. Copied skill-directory and package layouts exercise old-only selection, overlap, interrupted retirement, restoration and new-only selection. It checks the exact roster, paths, skill and setup helper bytes and five bundled role files, rejecting wrong or duplicate sources, damage and redirection. It tests neither package registration nor a live session. Reading role files is not native role resolution or dispatch; restarting a loader does not prove a persistent guard.

**Release and cutover are blocked.** Require trusted evidence for the target harness: exclusive selection in one isolated upgrade session, no other discovery or sessions, no effective stale native definitions and all dispatch disabled throughout overlap, even across interruptions. After the switch verify normal discovery and enforced native role selection, including child dispatch. Do not edit roles or settings to make the rehearsal pass. SDK results cannot establish these guarantees or support in other harnesses.

Both human checks are pending: rehearse the upgrade and rollback with local artifacts (P4-Q1), then personally review fresh Starcrew permissions in a trusted human interface in an isolated installation (P4-Q2). Confirm actual harness resolution and historical plan, goal and revision handling; structural tests alone cannot establish these. Neither old grants nor upgrade approval authorize configured actions.

## Repository maintenance

Changes land on `main` by reviewed PR. The approved `sassy-skills-closeout` after-merge hook leaves the PR checkout alone, finds a clean checkout of the base or creates a temporary one, and fast-forwards it to the remote tip. It runs exactly two steps:

1. **Release.** On `main`, `bin/release` bumps the patch when shipped files changed, stamps first-party skill provenance and tags the release. Assets and vendored dependencies stay byte-identical. The tag triggers npm publication.
2. **Self-check.** Validate this repository’s configuration against the released tree without changing it. Missing overrides remain omitted. Drift, an incomplete check or an outstanding `template` action stops close-out; the release is not rolled back. Other actions, such as the absent routing block here, are nonblocking.

The former template auto-fill is retired: `--sync` preserves existing YAML. If even a legacy detector requests template repair, review the detector and any required local declarations in a separate approved PR, then retry. Never copy inherited defaults into the file. Only the maintenance check of the active linked base at the published tip exempts that holder; an ordinary check still reports it.

The hook removes only a checkout it created, including on failure. It never checks or updates other projects. See [AGENTS.md](../AGENTS.md) for the maintainer guide.
