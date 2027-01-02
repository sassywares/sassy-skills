# .sassywares

This repository's `config.yaml` holds explicit workflow choices. Omitted
values inherit; the schema lives in the `starcrew-setup` skill's
`references/config.md`. The registered user CLI's `config check` is
read-only. Its verdict does not grant trust or verify native agents.

The `sassy-skills-closeout` project hook runs release and config self-check
on the merged base. The lifecycle scripts in `scripts/worktrees/` are
project-owned. Git mechanics come from the user suite; legacy project tools
are not an installation or fallback.

See [Installation](../README.md#installation) for user delivery and transition,
and [AGENTS.md](../AGENTS.md#close-out) for repository maintenance.
