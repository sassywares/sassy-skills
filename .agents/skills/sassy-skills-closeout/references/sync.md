# sync

The third close-out step: refresh the projects that vendor the suite themselves.
A project that installs per project keeps its own committed copy in
`.agents/skills/` and a pin in `skills-lock.json`; it does not get the
maintainer's `~/.agents/skills` link, so a merge here reaches it only through
this run. `.sassywares/consumers` is the record of who vendors, one
`<path> <branch>` per line, and this step refreshes exactly those.

The engine is `scripts/sync` (next to this reference's skill), with
`scripts/lock.mjs` repinning the mirrored skills. `lock.mjs` reuses
`skills/sassy-setup/scripts/hash-skill.mjs`, so a repinned folder is one the
`skills` CLI calls clean.

## Hard rules

- **Never force a push.** A push rejected twice is reported as blocked with its
  kept checkout path and stops the close-out; a single rejection is retried once
  from a freshly fetched base, never by forcing.
- **Never write into a consumer's `.sassywares/`.** Setup belongs to the
  project. The run reports an out-of-date setup and which project; it never
  fixes it.
- **Never touch a skill outside the roster.** Mirror the roster's entries,
  delete one the lock says we installed and the roster no longer names, and
  leave every other directory byte for byte.
- **Never invent a consumer.** Only `.sassywares/consumers` names them. One that
  cannot be reached — missing path, not a repo, no config, no
  `origin/<branch>` — is reported as skipped with the reason, and the others
  still run.

## Running it

```bash
.agents/skills/sassy-skills-closeout/scripts/sync --write
```

Without `--write` it prints the plan and changes nothing — no checkout, no
commit, no marker. It runs only when a commit since
`.sassywares/last-synced-head` touched `skills/`; otherwise it says there is
nothing to do, which is the whole report.

Per consumer it fetches `origin/<branch>` first, cuts a checkout with this
repo's worktree toolbox from the refreshed ref, mirrors the roster, repins those
skills, commits `chore: sync sassy skills to v<version> (<head>)`, pushes
without force, and removes the checkout.

## Exit codes

| Exit | Meaning | What to do |
|---|---|---|
| 0 | ran, or nothing to sync, or a consumer was skipped and reported | relay the table |
| 1 | a consumer is **blocked** — a push was rejected twice and its checkout is kept | report it as a failure at the path the table names; the close-out stopped here. Never force |
| 2 | the registry or this repo is malformed | relay the message verbatim; fix the registry, then re-run |

The table to relay: consumer, branch, skills added/updated/deleted, commit, push
result, and the setup alert (clean, or the named drift or template note).
