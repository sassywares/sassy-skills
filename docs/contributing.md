# Contributing to Starcrew

## While editing the suite

`.pi/settings.json` here loads `./skills` for source development only. It does not register a user command. Prove delivery in an isolated user home. The Skills CLI reads the source on `main`; the npm route follows versions actually available in the registry.

## Guide review

Update the skill’s guide in the **same commit** as a user-visible change, even when the change lives in a helper or reference. If a handoff changes, update the affected workflow guides in that commit too. For example, a new approval before delivery belongs in the skill guide and in each workflow that reaches that decision. Edit the README only for first-run changes, navigation or a promise it makes. Keep installation steps there alone.

Give each public skill one short guide. Explain when to use it or choose something else, what the reader gets, the inputs and decisions, what can change and when it asks, recovery and related workflows or skills. Include a copyable request for direct use; for an internal skill, explain how the caller reaches it instead. Never omit the effect and approval boundary. Link to detail rather than listing every option.

For a genuinely internal-only change with no guide edit, put one line per affected skill in the **body of the commit changing it**, using `Guide-impact: <full-skill-name> — <specific reason>`. For example:

```text
Guide-impact: starcrew-overview — renamed a local variable without changing detection order or results.
Guide-impact: starcrew-plan — fixed a comment typo in a helper; prompts and saved plans are unchanged.
```

No blanket exemption, shortened name, PR-only note or generic “internal cleanup”. A visible change requires a real guide update, not an explanation.

From the repository root, substitute the actual base and head commits for the review range:

```sh
python3 tests/skill-guides.py
python3 tests/guide-impact-fixture.py
python3 tests/guide-impact.py --base <commit> --head <commit>
```

For P5-Q1, `python3 tests/guide-impact-fixture.py --scaffold` prepares disposable history for a human to review. Inspect the changing commits, compare the range check with the actual guide impact, and remove the fixture afterwards. Creating it is not a passing review.

The first check above covers guide structure, roster coverage and links. The fixture exercises the impact check in disposable history. The last checks for guide changes or explanations **across the committed range**; it cannot see uncommitted work or prove that the right edits landed together. A reviewer inspects each changing commit, follows links and examples, compares diagrams and handoffs with the actual workflow, and accepts or rejects each explanation. A later guide edit, a timestamp or a passing check cannot establish same-commit compliance or semantic accuracy.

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

This runs the SDK's `loadSkills` in fresh processes with explicit skill paths and defaults disabled. It checks the exact roster, paths, skill and setup helper bytes and five bundled role files in copied skill-directory and package layouts, rejecting wrong or duplicate sources, damage and redirection. Historical overlap and interrupted retirement cases are controls for selector behavior only, **not** upgrade paths or evidence of safe default discovery.

On macOS, run [the no-overlap regression](../tests/starcrew-upgrade-isolation.py) from the checkout with the same local commit and trusted SDK:

```sh
PI_SDK_INDEX=/absolute/path/to/pi-coding-agent/dist/index.js /opt/homebrew/bin/timeout --foreground -k 30s 120s python3 -IB tests/starcrew-upgrade-isolation.py
```

The runner uses a private physical directory in `/private/tmp` and one `sandbox-exec` policy, with an empty starting environment, local Git only, no network and writes limited to that fixture and `/dev/null`. It copies just the suite into the fixture’s `~/.agents/skills`, keeping an unrelated skill in `~/.pi/agent/skills`. Fresh Pi SDK `DefaultResourceLoader` processes use ordinary discovery, with no added paths or filters. The lower-level `loadSkills` defaults alone miss the user’s `.agents` directory in the tested SDK.

Check exact origins through Sassy 24 → none → Starcrew 24 → none → restored Sassy 24, plus the custom skill throughout. The fixture runs each generation’s actual bootstrap, checks the physical command target and `--help`, and requires the command absent in both gaps. Discovery repeats after each registration change. Before and after each exclusive directory move the driver kills a controller; a fresh interpreter classifies the two on-disk endpoints against the original manifest without a receipt. The test also checks private copies, backup restoration, changed bytes, occupied and dangling destinations, and an intentionally unsafe 48-skill control. On termination the launcher waits for the sandbox group to disappear before deleting the verified fixture; uncertain cleanup retains it.

**Fresh-install release readiness (R08).** Require the evidence below and human sign-off before release; neither replaces the supervised cutover gates or explicit authorization. In disposable homes, perform real fresh installs from both candidate delivery routes and verify discovery and command registration. With Sassy Skills already installed, exercise a read-only upgrade preview and safe refusal when protection can’t be verified. Confirm the installation, registrations and projects remain unchanged. Rehearse the no-overlap switch, interruption and rollback with local artifacts in isolation. A release for fresh installs does not require a live switch on Pi or any other host.

**Pre-rename Skills CLI gate (R08).** Before the source repository is renamed, simulate an existing Skills CLI installation using the old Sassy source after the source has the proposed Starcrew name. Require the legacy installation and every dependent project to be discovered and left unchanged, or the CLI must block with a clear recovery path; a successful exit or empty match is not evidence. In a disposable fixture, cached Skills CLI 1.9.0 ran `--source <repo>` check and update `-y` with exit 0 and no matches. With only upstream files changed from Sassy v0.19.16 to the candidate, global check/update warned that all 24 skills were deleted, skipped deletion, and kept the installation and registration. This is not proof for all CLI versions or a real repository redirect. Until a supported transition is independently verified, tell existing users not to rerun the old installer or updater and not to accept deletion.

**Live upgrades (R07).** Pi (tested with Pi 1.12.0 and dispatcher v0.4.10) and unverified hosts are preview-only. No host and layout combination has a verified live transition yet. The single-writer rehearsal does not prove installer support, npm registration, safe concurrent reads or native dispatch. Before supporting a particular host and layout, prove the following safeguards for both switch and recovery. Require documented whole-unit transitions without replacement, private staging and recovery outside discovery, and separately approved reversible registrations. Withdraw Sassy completely before exposing Starcrew; reverse that order on rollback. A gap is acceptable, overlap is not. Resolve each dependent project’s exact diff and prove old and proposed bindings before withdrawal; revalidate protected evidence, unchanged inputs and effective new resolution through each separately confirmed write.

Require a guard for affected writers, executions, stale or crossing readers and dispatch through interruption and recovery, not exclusive use of the host. Independent fresh reads and unrelated sessions can continue. Verify live native selection and enforced source binding for every route, including children, **without live dispatch**. Exercise dispatch separately with approval in a disposable environment under the same policy. Recheck discovery, commands and enforcement in both directions. Do not edit roles or settings to pass. If the required capabilities are unavailable, stop before writes.

**P4-Q1 evidence and acceptance.** The user accepted the consolidated review for fresh installs, guarded preview and refusal, the legacy Skills CLI simulation, and isolated switch and restore. This does not establish a supported live upgrade or show that the full phase or a real repository redirect was tested or that a new human run took place. Confirm actual harness resolution, custom extensions and historical plan, goal and revision handling; structural tests alone cannot establish these. The acceptance does not authorize merge, release or cutover. The user confirmed both permission reviews (P4-Q2) succeeded. The final comparison file was unavailable for independent verification. This result grants no authorization. Neither old grants nor upgrade approval authorize configured actions.

## Supervised cutover

**First release complete.** Starcrew v1.0.0 was published under supervision outside the hook. The annotated tag `d6ce5f19f8ec1b6f86b3dc2d10f0df6b59860353` peels to commit `ccf7f426617703a387feff562bd2de8c9352fbfc`. Independent verification covered the registry tarball against the tagged build, both Sigstore attestations and fresh delivery through both channels. This does not authorize a live upgrade.

The following one-time migration gates are retained for context, **not for replay**. For subsequent releases follow [repository maintenance](#repository-maintenance) and [publication controls](#publication-controls).

1. **Rehearse before going public.** Complete the P4-Q1 release checks above, human guide review and the remaining manual QA. Verify package contents, rendered README links, fresh installation and recovery in isolation. Compare existing automation with the released Sassy baseline: preserve Starcrew CLI commands, exit codes, machine-readable keys and script contracts. Stop for a separate decision on any incompatibility. Confirm the first Overview answer remains read-only without setup.
2. **Agree the window and recovery plan.** Verify GitHub and npm permissions, backups and who will check each result. Recheck live tags against retained history. Choose a strictly higher version with the user: 1.0.0 only if migration, upgrade and rollback evidence justifies it; otherwise agree on a suitable higher pre-1.0 version. Review the final PR, intended release changes and exact order of external actions, including downstream effects. Obtain explicit authorization for each before its trigger.
3. **Use one short supervised window.** Rename the existing repository to `sassywares/starcrew`, preserving history and tags. Verify the destination, refs, links and [publication controls](#publication-controls) before proceeding. If the package is absent, stop for a separate, reviewed bootstrap decision. A registry “not found” response is not permission to create it. Never improvise an `npm publish`.
4. **Release once, outside the after-merge hook.** Only after those gates, perform the authorized merge. Source users can see `main` immediately. The hook’s first-release hold is expected; do not bypass it or retry it to release. In a separate clean checkout of the reviewed `main` tip, supervise the approved release changes and read-only self-check. Confirm the exact version, stamps, commit and tag against the controls below. Approve the protected job only for that verified release. Verify the published package, public links and fresh delivery from both channels in disposable homes before declaring success.

**Partial or uncertain result:** GitHub and npm are not atomic. Stop at the first failure, mismatch, missing proof or unknown outcome. Record the last verified step, observed repository and refs, workflow status, package version and evidence, and which users may see which version. Preserve backups and the working installation. Reconcile actual state read-only and present recovery options to the user. Do not retry, undo a rename, move a tag, republish or claim completion on assumption. Resume only after a new explicit decision and revalidation.

**Separate decisions after verification:** Preview the maintainer’s local checkout and installation transition read-only, preserving personal data. Keep Sassy Skills unchanged unless the host and layout meet all live upgrade and recovery requirements above. Apply only separately approved changes. Separately propose deprecating the old npm package with a link to Starcrew; that registry change requires fresh explicit approval at the time. Never automatically deprecate or unpublish it. Publication and deprecation do not update existing installations.

## Repository maintenance

**Automatic close-out is active.** After verification of the first publication, activation was separately authorized. The dispatcher’s `readonly FIRST_STARCREW_RELEASE` pins the [v1.0.0 commit](#supervised-cutover), not the tag object. Never roll it forward. No tag, environment variable, command option or hook retry can replace it. An empty or invalid pin stops live runs before base detection or fetch. A dry run only previews routing. Activation alone creates no tag and does not establish readiness for a future publication.

Before merging a PR that can trigger a release or resuming a hook that can produce one, verify the [publication controls](#publication-controls) for the exact expected next tag. An authorized merge to `main` invokes `sassy-skills-closeout` from the PR head subject to the hook’s separate trust and workflow gates. The hook leaves that checkout alone. A dirty base holder stops it. Before creating or advancing a checkout, it checks the committed Starcrew package identity and version on the run head, fetched base and any local base branch, even one with no checkout. A local base still identifying Sassy blocks close-out; resolve that transition separately, never by resetting the holder.

The pin must identify `@sassywares/starcrew` and equal the commit of the **origin** tag `v<package.json version>` at that commit, peeling annotated tags. The fetched base must contain it and the run head must strictly descend from it. The highest release tag on **origin** must identify a matching Starcrew version on the fetched base’s history. The highest release tag strictly ancestral to the run head must also match Starcrew and be on the base’s history. A local tag, a tag on the run head itself or a dry run cannot satisfy this gate. This is Git history evidence only, not proof of npm publication.

The hook reuses a clean base checkout or creates a temporary one. It fast-forwards only and requires equality with the fetched tip; divergence or a local branch ahead stops it. It then runs:

1. **Release.** On `main`, `bin/release` bumps the patch when shipped files changed and no higher version was set, stamps first-party skill provenance and tags the release. Assets and vendored dependencies stay byte-identical. The activation itself changes only ignored maintenance paths, so it needs no bump or tag. A tag requests the protected workflow; it neither approves the job nor establishes registry acceptance.
2. **Self-check.** Validate this repository’s configuration against the released tree without changing it. Missing overrides remain omitted. Drift, an incomplete check or an outstanding `template` action stops close-out; the release is not rolled back. Other actions, such as the absent routing block here, are nonblocking.

The former template auto-fill is retired: `--sync` preserves existing YAML. If even a legacy detector requests template repair, review the detector and any required local declarations in a separate approved PR, then revalidate the publication controls before any release-producing retry. Never copy inherited defaults into the file. Only the maintenance check of the active linked base at the pushed Git tip exempts that holder; an ordinary check still reports it.

The hook removes only a checkout it created, including on failure. It never checks or updates other projects. See [AGENTS.md](../AGENTS.md) for the maintainer guide.

## Publication controls

- **Verify live controls before a release-triggering merge or resumed release-producing hook.** Confirm GitHub’s protected `starcrew-publish` environment has one required human reviewer, **Prevent self-review** off, and no admin bypass. Confirm the only deployment rule is the tag glob `v*.*.*` (no branch rule) and that it admits the exact expected tag. The glob neither validates SemVer nor restricts the workflow; GitHub’s self-review setting applies to the whole environment, not just release runs.
- **Require explicit human approval for every deployment.** The standing policy lets the sole reviewer approve a release they triggered; it neither confirms the live settings nor approves any deployment. Approve only in GitHub’s protected review UI, after rechecking the live controls and verifying the exact pending run is for the intended release, from `.github/workflows/publish.yml`, with the exact expected tag. Chat and automation do not satisfy this policy. Stop on drift or if either service’s controls are unverified. Never bypass them; further policy changes need separate explicit authorization and revalidation. No other workflow, environment, publisher or manual upload is authorized.
- **Verify npm [trusted publishing](https://docs.npmjs.com/trusted-publishers/) for `@sassywares/starcrew`.** Never assume old package grants transfer. Confirm npm’s trusted publisher binds direct publish permission to the exact repository `sassywares/starcrew`, workflow file `publish.yml` and that environment. A new binding needs its first successful publish within two days. Immediately before approving the job, the human reviewer must reverify that the package exists and the publisher binding still matches: the first attempt treats a package-level 404 like an absent version. Do not approve if either check fails. If the package is absent, stop for a separate reviewed bootstrap decision. [Staged publishing](https://docs.npmjs.com/staged-publishing/) for an absent package creates a public `0.0.0-stage` placeholder. Never stage the target version: it conflicts with direct publication.
- **Hold other updates to `main` through registry verification.** From the release-triggering merge or resumed release-producing hook through independent registry verification, let only that release update `main`. If the result is uncertain, stop for read-only reconciliation and a new explicit recovery decision before lifting the hold.
- **Check Git provenance.** The workflow enforces the exact ref `refs/tags/v<package.json version>` and requires the tag’s commit, event SHA, checked-out HEAD and fetched `origin/main` tip to be identical. Require full, non-shallow history with retained tags, including `v0.19.16` at `2e0dcb22ee7f92947fdfef02a15abd5b21356e6c`. Every other `v*` tag must be valid SemVer after the prefix, point into the release history and rank strictly below the candidate. Build metadata does not increase precedence.
- **Check the registry.** Only the first workflow attempt can publish, once, after a definitive absence. A present version must match the package name, version and exact tag commit in `gitHead`. After publishing, only reads may retry. Reruns are read-only reconciliation: a missing release fails. Stop on uncertainty or mismatch and follow [recovery](#supervised-cutover); never move a tag or repeat a write on assumption.
- **Verify delivery independently.** Confirm the actual registry entry and check the downloaded tarball against registry integrity. Compare its full unpacked file list and bytes with a clean pack from the exact tagged commit, including stamps and unchanged vendor files. Verify trusted publication provenance binding that artifact to the expected repository, workflow and commit. Neither `gitHead`, a green job nor a local pack alone proves this. Record the evidence; missing or inconsistent proof blocks sign-off.

`node --test tests/publish-guards.mjs` checks workflow guards offline, not live reviewer settings, npm trust or the published artifact.
