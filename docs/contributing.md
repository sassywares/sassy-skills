# Contributing to Starcrew

## While editing the suite

`.pi/settings.json` here loads `./skills` for source development only. It does not register a user command. Prove delivery in an isolated user home. The Skills CLI reads the source on `main`; the npm route follows tagged releases.


## Repository maintenance

Changes land on `main` by reviewed PR. The approved `sassy-skills-closeout` after-merge hook leaves the PR checkout alone, finds a clean checkout of the base or creates a temporary one, and fast-forwards it to the remote tip. It runs exactly two steps:

1. **Release.** On `main`, `bin/release` bumps the patch when shipped files changed, stamps first-party skill provenance and tags the release. Assets and vendored dependencies stay byte-identical. The tag triggers npm publication.
2. **Self-check.** Validate this repository’s configuration against the released tree without changing it. Missing overrides remain omitted. Drift, an incomplete check or an outstanding `template` action stops close-out; the release is not rolled back. Other actions, such as the absent routing block here, are nonblocking.

The former template auto-fill is retired: `--sync` preserves existing YAML. If even a legacy detector requests template repair, review the detector and any required local declarations in a separate approved PR, then retry. Never copy inherited defaults into the file. Only the maintenance check of the active linked base at the published tip exempts that holder; an ordinary check still reports it.

The hook removes only a checkout it created, including on failure. It never checks or updates other projects. See [AGENTS.md](../AGENTS.md) for the maintainer guide.
