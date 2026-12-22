# sync

The third close-out step reads `.sassywares/consumers`, one entry per line:

| Entry | What it does |
|---|---|
| `<path> <branch>` | Mirrors the suite into a consumer that vendors it, repins `skills-lock.json`, and pushes to the named branch. |
| `<path> --check` | Runs the suite's setup check against the named root. No branch, root Git repository, or vendored suite is required. Use this for a workspace like Knit that already uses the suite from user scope. |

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
- **Never invent a consumer.** Only `.sassywares/consumers` names them. A
  missing path or config is reported as skipped. Vendored entries also require
  a Git repo and `origin/<branch>`. A skipped entry does not stop the others.
- **Check-only means read-only.** No skill install, repin, fetch, worktree, or
  push. Setup findings are reported in the same table and do not fail the
  close-out.

## Running it

```bash
.agents/skills/sassy-skills-closeout/scripts/sync --write
```

Without `--write` it prints the plan and changes nothing — no checkout, no
commit, no marker. The marker `.sassywares/last-synced-head` gates vendored
updates: if no commit since it touched `skills/`, the step says there is
nothing to sync but still reports every check-only entry.

For each eligible vendored entry it fetches `origin/<branch>` first, cuts a checkout with this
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
result, and the setup alert (clean, or the named drift or action). A check-only
row has no branch or commit and says `check only` in the push column.
