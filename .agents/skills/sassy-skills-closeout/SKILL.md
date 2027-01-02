---
name: sassy-skills-closeout
description: After a merged PR in this repository, run release and config self-check on the base branch. Use as the starcrew after_merge hook.
metadata:
  internal: true
---

# sassy-skills-closeout

**Outcome:** release from the merged base, validate this repo's configuration
there, and leave the PR checkout untouched. Internal to this repository.

## Hard rules

- Only after a confirmed merge and the hook's trust and workflow gates. Use
  the verified skill snapshot for the dispatcher and recovery references,
  never a fresh lookup of this hook. Stop if the host cannot bind those reads.
- Never switch, stash, reset or clean the PR checkout. Use a clean base holder
  or make a temporary checkout. Fast-forward only; never publish local commits
  ahead of the remote, force a push or manufacture a version or tag.
- Automatic close-out is active for PRs following the supervised v1.0.0
  release. Never change or override the immutable `FIRST_STARCREW_RELEASE`
  commit pin. Activation alone creates no tag and does not clear future
  publication. A tag requests the protected workflow; it neither approves
  the job nor proves npm publication.
- Before a release-triggering merge or resumed release-producing hook,
  verify `starcrew-publish` admits the exact expected next tag (`v1.0.0`-only
  does not admit a later tag). Require human review with self-review
  prevention, an eligible required reviewer distinct from the triggering
  actor, and no admin bypass. A sole reviewer cannot approve their own
  deployment. Stop if unverified; never bypass controls. Policy changes
  need separate explicit authorization. Hold other updates to `main`
  through registry verification: the tag commit must equal `origin/main`
  and workflow reruns are read-only.
- Require that pin to match the origin tag for its Starcrew package version,
  lie in base history and strictly precede run HEAD. Stop on a hold; never
  bootstrap a tag, advance an old checkout or treat a dry run as clearance.
- After the identity check, the base's `bin/release` runs first. Only on success run the base's read-only
  config check. Never fill in missing overrides or add routing here.
- Dispose only a checkout this run created, even on failure. Report any failure;
  a failed check does not undo a release.

## Workflow

1. From this repo, run the verified `scripts/closeout`. Pass `--head <branch>`
   for a resumed run, or `--base <branch>` for an explicit base. `--dry-run`
   reports the base, checkout and order without running either step.
2. Relay the checkout, step results and final commit. Stop on any nonzero exit.
   Read **only** the reference for the failed step; do not rerun earlier steps by hand.

| Stop | Recovery |
|---|---|
| Cutover hold, base checkout or release | `references/release.md` |
| Configuration self-check | `references/selfcheck.md` |
| Usage or unwired repository (exit 2) | Correct the argument or working directory; no recovery step |
