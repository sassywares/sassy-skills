# release

The first close-out step. `bin/release` decides everything — bump, commit, push,
tag — and this reference says only what to do when it stops. Never improvise a
release by hand.

## Cutover hold

Automatic close-out is active. `FIRST_STARCREW_RELEASE` pins the supervised
v1.0.0 commit, not the annotated tag object. Never update it for later
releases. No tag, environment variable or argument can replace it. An empty
or invalid pin stops live runs before base detection or fetch.

The pinned commit must identify `@sassywares/starcrew` and
match origin’s peeled tag for its package version. It must be in the selected
base’s history and strictly precede run HEAD. Check before creating or
advancing a checkout, even with `--base`. The actual run HEAD, fetched tip
and any local base branch must identify `@sassywares/starcrew`. The highest
release on origin and the highest origin release strictly preceding the run
HEAD in its ancestry must identify that package, match their tag versions and be ancestors of
the fetched tip. Local-only tags do not count. Missing or conflicting proof
stops the hook. A dry run only previews routing.

Report the hold and stop. Resolve any history mismatch or old base checkout
separately under supervision. Never replay the original cutover PR, move a tag
or bypass the pin. Only a later PR descended from the first release is eligible.

## Publication preflight

Dispatcher activation alone creates no tag and is not publication clearance.
Before a release-triggering merge or resumed release-producing hook, verify
that `starcrew-publish` has one required human reviewer, environment-wide
**Prevent self-review** off, no admin bypass, and only the tag glob `v*.*.*`
admitting the expected tag. That glob neither validates SemVer nor restricts
the workflow. Verify npm’s exact trusted publisher binding to
`sassywares/starcrew`, `publish.yml`, and `starcrew-publish`.

The standing policy is not evidence of live settings or approval for any
deployment. The sole reviewer may approve a release they triggered, but must
explicitly approve every deployment in GitHub’s protected review UI after
verifying the pending run is for the intended release, from
`.github/workflows/publish.yml`, with the exact expected tag. Chat and
automation do not count. Stop on drift or unverified controls; never bypass
them. Further policy changes need separate explicit authorization.
Hold other updates to `main` through registry verification: the workflow
requires tag name `v<package.json version>` and checks that the tag’s commit
equals fetched `origin/main`. Reruns cannot publish.

## What it decides

- A patch bump when consumer-facing files changed since the highest `v*` tag on
  origin: it bumps `package.json`, commits `chore: release v<version>`, pushes
  the base, creates the annotated tag, and pushes only that tag.
- A version already above the highest tag is tagged as-is (a hand-written minor
  or major, or an interrupted subsequent release).
- Nothing to do when no consumer-facing file changed since that tag.
- Provenance: it stamps `generated_by: <skill>@<version>` into the files it
  ships — YAML frontmatter in Markdown, a `#`/`//` comment elsewhere — in its own
  commit, before the tag. Assets and third-party `vendor/` trees are never stamped.
- Only `skills/`, `README.md`, `LICENSE`, and `package.json` count as
  consumer-facing. `bin/release-ignore` lists everything else: root-anchored
  path prefixes and bash globs (`*` may cross `/`), `#` comments; `!` and `**`
  lines are errors. A custom file *replaces* the defaults
  (`AGENTS.md docs/ tests/ .sassywares/ .github/ .agents/ .claude/ scripts/
  bin/release bin/release-ignore`), so re-list the ones you still want ignored.

## When it stops

| How it stops | Why | What to do |
|---|---|---|
| `working tree is dirty` | something was left uncommitted in the base checkout | report the paths; commit or stash them in that checkout, then re-run the close-out. Never `git checkout -- .` on the user's work |
| base lookup failed, or checkout diverged or is ahead | the reviewed remote tip could not be established safely | report the diagnostic and stop; resolve the mapping or reconcile local work separately |
| `detached HEAD` | the base checkout is not on a branch | the close-out guarantees a branch; if you see this, run it again rather than working around it |
| version is below the highest tag | `package.json` was set lower than a tag on origin | report both versions; hand-setting the version is the user's call, then re-run |
| prerelease already tagged and consumer files changed | a prerelease is never auto-bumped | report it; the next version is hand-set in `package.json` |
| `could not push` | a non-fast-forward, or no access | report verbatim. Never force; never rebase a rewritten remote |
| `bin/release` missing or not executable | not vendored | FAILURE, not a skip: copy `release.sh` from https://github.com/sassywares/sassy-release to `bin/release` and `chmod +x` it |

A tag push requests the protected `starcrew-publish` job, not approval or
proof of npm publication. On an uncertain outcome, stop for read-only
reconciliation of Git, workflow and registry state and a new recovery
decision. Never retag or republish on assumption; workflow reruns are
read-only.

## Refreshing the vendored copy

The first lines of `bin/release` read `# sassy-release vN`. Compare that N with
the latest tag (or `main`) of https://github.com/sassywares/sassy-release. If it
is higher, tell the user and — only when asked — replace `bin/release` with the
source's `release.sh` (keep it executable), preserving this project’s `vendor/` stamping exclusion. Prove it with `tests/closeout.sh`. Never
refresh during a close-out: it is a network action and a review, not a hook step.

## Applies to

This is Sassywares' own release, not a suite skill. Nothing here ships to a
consumer.
