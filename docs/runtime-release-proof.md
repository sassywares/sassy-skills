# Runtime release rehearsal — P8

The user chose **Starcrew** (`starcrew`) for the CLI only in R01.1. The previous name was not approved. Approval of the 18 Manual QA rows was separate; those rows were not repeated for this correction. No release, merge, publication, consumer action or personal installation was attempted.

## Final candidate — permission review

- **`eef57fd`:** Archive trust and caller tests passed 27/27, including pseudo-terminal (PTY) cases. Delivery, tooling and choice-shortcut checks passed. Reviews read grants back before reporting them in a human-readable receipt. Blocking `reviewAction` returns a hint to recheck the request, not approval, execution or a guarantee of return from a detached window.
- **Terminal input:** Single-key choices tolerate line endings. An invalid key retries without losing pending choices; saving still requires an explicit final **1**. Bracketed paste stops review, but a delayed, unmarked byte is indistinguishable from a keypress.
- **Final heading fix:** The offline Pi rehearsal caught a second `STARCREW` literal. The heading now uses the canonical `commandName` in uppercase, retaining the same title under alternate registrations. Pi 1.12.0 passed with both the isolated skill copy and local npm install. Delivery, tooling and all 27 trust/caller tests passed again. Twelve targeted PTY comparisons using the shipped driver matched, including **Q**. That driver did not reproduce two earlier timeouts in a separate cancellation probe.

The original missing review remains unexplained. This was not a live single-key or GUI test, a native model run or a publication check.

## Targeted verification after the CLI naming decision

- **R02–R03 (`49fbe63`):** Both CLI registrations from the archive were installed and checked in turn. The default and alternate names passed, as did the tooling checks and offline Pi 1.12.0 rehearsal.
- **R04:** Structural checks covered numbered choices in 24 skill bodies and 60 references. Ten targeted scripts passed. This did not exercise a host-native picker.
- **R05:** The trust and caller tests passed 20/20, including pseudo-terminal checks for contextual permission prompts and inline explanations of blocked actions. Tooling and delivery also passed.
- **R06:** Delivery and tooling passed again with assertions for theme-native ANSI colors and plain output under `NO_COLOR`, on dumb terminals and with redirected streams. No live Ghostty session was tested.

These were targeted runs, not another full suite or Manual QA pass. Broader branding and renames remain deferred.

## F1 — final-name verification

Targeted R01.1 checks on the working tree based on `126f750`, not a repeat of the historical suite:

- `tests/runtime-delivery.sh` passed for a physical skill copy and the offline npm archive. Default registration refused an occupied file and a competing PATH executable without changing either. It survived an in-place update, printed `Usage: starcrew` and unregistered cleanly. Project init, check and sync used the registered path. Switching to `fixture-alt` changed help and the reported CLI path but left generated routing and YAML byte-identical.
- `tests/runtime-pi-rehearsal.sh` passed with Pi 1.12.0 for a physical suite copy and a local npm install. Each resolved exactly one `starcrew`, ran help, config explanation and worktree listing, recovered from a damaged entry, exercised the paused plan → work → ship flow, then verified alternate registration and removal. Only `runtime/install.mjs` named the executable in shipped skills, not routing or lifecycle templates. No model, live approval or remote service was used.
- `tests/installation-scope.sh` passed its structural checks. Both delivery and Pi runs isolated their PATH from a simulated host `starcrew` beside Node and timeout; the host stub remained byte-identical. Runs used disposable homes, file-only Git and network denial. Fixture roots were removed and worktree inventories were unchanged. This verifies the candidate, not a hosted installation or a previous-release upgrade.

## Historical rehearsal — `5d66965` on `feat/sassy-runtime`, 2026-12-30

macOS arm64, Bash 3.2, Git 2.45.2, Node 24.22.1, npm 12.0.2. Initial suite: **36 of 38 entry points passed**, including all 52 Node subtests. With the two corrected reruns, all 38 have passing evidence across runs, not a second full-suite pass. The separate Pi rehearsal passed in both delivery forms before and after strengthening its checks. All 24 skill frontmatters had names and descriptions.

- Ran the top-level `tests/*.sh` via `bash` and `tests/*.mjs` via `node --test`, excluding the sourced `runtime-user-fixture.sh`, helper `hash-lock.mjs` and external-input Pi portability case below. Each had a separate empty HOME and TMPDIR, scrubbed environment, offline npm, `GIT_ALLOW_PROTOCOL=file`, system Git config disabled, network denied by `sandbox-exec`, and `timeout -k 5 360` (seconds). Four at a time. The initial write allowlist blocked macOS shell temporary files (`cannot create temp file for here document: Operation not permitted`). Only the 28 affected entries were retried once, still network-denied and blocking writes to `/Users` and `/private/tmp/sassywares`, with a fixture-local Git default branch of `main`.
- **Staging:** `timeout -k 5 360 bash tests/plan-staging.sh` initially exited 1 on the missing phrase “the **main checkout's directory name**”. Updating that assertion exposed two more retired text checks: a repeated hook explanation in the project note and an example in the old proposal emitter. The corrected **entire script** passed. It checks the basename of verified `logicalRoot`, shared staging across checkouts, identity markers, the project note’s reference to the full-folder goal hook contract, and actual minimal proposal output without generated goal hooks. The ordering and collision checks still run. This is not a live plan transfer.
- **Guided models:** `timeout -k 5 360 bash tests/guided-role-models.sh` initially exited 1 (42 passed / 3 failed). Before correction the same test passed 45/45 with neutral HOME and TMPDIR and reproduced 42/45 under a `guided-role-models` parent. The case-insensitive `role-model` match came from the path, not an invitation. Captured matches below use `<scratch>` for the private root; `check1.out` and `check2.out` used `fixture-check-repeat`, `boundaries.out` used `fixture-boundaries` in its place:

  ```text
  root: <scratch>/guided-role-models/tmp/sassy-guided.OYUklI/fixture-check-repeat
  config: <scratch>/guided-role-models/tmp/sassy-guided.OYUklI/fixture-check-repeat/.sassywares/config.yaml
    user CLI: <scratch>/guided-role-models/tmp/sassy-guided.OYUklI/home/.local/bin/fixture-tool
  ```

  The corrected script passed 45/45 with each path layout. To reproduce, use the isolated environment above with fresh `HOME=$scratch/<label>/home` and `TMPDIR=$scratch/<label>/tmp` directories, first with `<label>=n`, then `guided-role-models`; run the whole script each time. Only the exact temporary fixture prefix (including its physical spelling) is normalized for route detection. The literal invitation check still sees raw output. In separate controls a path alone passed; each of the four route phrases and the exact invitation appended to that same line failed as required.
- **Unavailable:** no cached Skills CLI in the isolated home for `role-assets.sh`'s optional CLI check; no supplied unpacked Pi extensions package for `portability-pi-offline.sh` (child dispatch). Neither a directory copy nor the Pi session-start test proves those flows. No provider, interactive model conversation, real host adapter, hosted registry or live GitHub service was tested.
- Setup notes: an exploratory, unshipped API probe first assumed a literal `/tmp/sassywares` and then encountered an extra ancestor config in its own scratch parent (`4 !== 3` parses). Those results are excluded. The retained host fixture starts under a fresh private root, refuses ancestor configs and verifies exactly three applicable layers.

| Phase | Passing evidence, under `tests/` unless noted |
|---|---|
| P1 | `runtime-schema.mjs`, `runtime-delivery.sh`: classification mutation, malformed input, missing prerequisites, packaged parser and archive parity. |
| P2 | `runtime-resolution.mjs`: boundaries, cutoffs, ownership conflict, local paths, invalid inputs; `runtime-callers.mjs` compares scopes. |
| P3 | `runtime-trust.mjs`: terminal review, deny/once, scope, replay, replacements, corrupt state, competing writers and snapshots; no sibling authority. |
| P4 | `runtime-context.mjs`: new/changed/removed layers, interrupted requests, lease/expiry and cleanup, linked and managed moves, primary-only teardown, refreshed permissions. |
| P5 | `runtime-tooling.sh`, `runtime-delivery.sh`, worktree and workspace tests: repo/workspace/non-Git targeting, scoped setup, collisions, updates, pins, explicit scripts, broken tools and teardown refusals. |
| P6 | `runtime-callers.mjs`, `project-skill.sh`, ticket, sketch, dogfood, overview and check suites: direct and coordinated decisions, adapter re-reads, setup/check/sync, bounded extensions. Staging and guided-model checks passed on targeted reruns above. |
| P7 | `installation-scope.sh`, `closeout.sh`: legacy guidance, disposable bare-origin release → read-only check, failure handling, base checkout disposal, no consumer step. |
| P8 | `runtime-pi-rehearsal.sh` + `fixtures/runtime-pi-rehearsal.mjs`: isolated Pi 1.12.0, both install forms, gate pause, permission and route change, rollback and removal. |

## Reproduce the host proof

On macOS with GNU `timeout`, Node, npm and Git, supply an existing Pi **CLI JS file**, not an agent directory. No sign-in or extensions package is required.

```sh
timeout -k 5 130 bash tests/runtime-pi-rehearsal.sh /absolute/path/to/pi/dist/cli.js
```

The test uses a physical user skill copy and an offline local npm tarball installed under a second disposable user prefix. Before the context calls it redirects only each delivered run store's `/tmp` prefix into the fixture. Pi discovers setup/plan/work/ship and runs a deterministic session-start extension with tools, MCP and network off. This exercises the detector and host action API, **not** a model's ability to follow the prose. No consent is synthesized. Plan and work asserted `<repo>/plans`; ship asserted `check-direct-push`. The first strengthened run expected `direct-push` and failed: the actual route names a permission check, not authorization. With that expectation corrected, the fake push returned `needs-review`; after a pause and one parent edit, the old selection was refused, work asserted `<repo>/drafts`, ship asserted `prepare-pr`, and the fake invocation count and bare origin refs stayed at zero. A sibling couldn't reuse the run ID. The shell now checks `git for-each-ref` and `ls -A` success before accepting empty output. Separate empty-output failure controls for each command were refused.

Measured `--stats` on stderr; bytes are UTF-8 `JSON.stringify` of the decision only, compared with normal stdout parsed without diagnostics. Three layers: personal tracker, defaults-only organization, repo. Counts agreed across forms. Absolute paths affect size.

| Operation | Parsed / hits | Merge reused | Bytes copy / npm |
|---|---:|:---:|---:|
| plan, cold | 3 / 0 | no | 508 / 520 |
| work, independent | 3 / 0 | no | 580 / 592 |
| work, connected | 0 / 3 | yes | 580 / 592 |
| ship, independent | 3 / 0 | no | 641 / 650 |
| ship, connected | 0 / 3 | yes | 641 / 650 |
| work after parent edit | 1 / 2 | no | 577 / 589 |
| ship after refreshed work | 0 / 3 | yes | 514 / 523 |

Only `runId` was forwarded on the same project/scope, not cached decisions or approvals. Equal cold and warm results aside from ID; reuse avoided parsing, **not** payload bytes. Plan returned one setting, work four, ship two then three. Normal output excluded the unrelated tracker, config source history, trust records, session state, diagnostics and instruction text. Permission IDs are hints; hosts select again and call `useAction` only after workflow gates. No token, cost or latency inference.

**Historical rollback check.** This run used the temporary default, not Starcrew. Both installations recovered from an entry damaged to return exit 42 by restoring the saved working file. They then removed the registration and re-registered as `fixture-alt` without touching project config or `.zshrc`. This is not a previous-version migration.

**Cleanup.** Both host runs completed their contexts, asserted empty stores, removed registrations and suites, then deleted the fixture root. Verified the private suite/scratch tree and host root absent, including isolated npm caches, bare repos, checkouts and fake state. For the fix pass, also confirmed the failed and successful Pi fixture roots and the separate test scratch root were absent. Real `git worktree list` and the user worktree pool listing matched the pre-run inventory. The existing in-progress plan edit was left untouched.

## Manual QA card — approved separately by the user

Use only a disposable offline home and workspace, file-only Git, a local bare origin and fake actions. Follow [README Installation](../README.md#installation) for the user flow; use the local candidate, never fetch updates. Use `D` for the delivered setup detector and `CLI` for the returned executable. Keep run IDs and approval prompts inside the fixture. For context/expiry checks use the redirected store and controlled clock from `runtime-context.mjs`, **never age real state**. Record each actual result or blocker separately; clean up even on failure.

| ID | Action → expected observation |
|---|---|
| P1-Q1 | Give a fresh project `worktrees: {enabled: false}`. Run `bash "$D" --root "$repo" --get worktrees.enabled` → false offline, no project dependencies. |
| P1-Q2 | Duplicate the key; restore it, then remove Node from the fixture PATH only. Repeat the query each time → distinct actionable errors and unchanged project bytes. |
| P2-Q1 | From `repo/src/deep`, override one parent artifact path and clear `knowledge.read` with `[]`. Compare `--get` and `--explain artifacts.plans` at both depths → siblings retained, empty list, paths rooted at repo. |
| P2-Q2 | Put `inherit: false` and one local convention on an intermediate defaults layer. Query a descendant and `--scope workspace` in a mapped member → higher defaults gone, intermediate value retained, workspace identified separately. |
| P3-Q1 | Use a log-only fixture hook and real approval UI. Allow once, request again, deny → second prompt, one log entry. |
| P3-Q2 | Approve that source for project A only, then try sibling B. Review for inheritors, edit target bytes, retry unattended → B initially uncovered, changed target withheld. |
| P4-Q1 | Start `--context plan --stats`, pause, pass `--run-id ID` to work and ship. Edit a parent and repeat → same ID, unchanged reuse then updated decision. |
| P4-Q2 | Move to a linked checkout under an unrelated defaults folder. Repeat work with that ID → original ancestry, new checkout paths and branch, physical parent ignored. |
| P4-Q3 | Complete one run, hold another lease, age an abandoned run over 24 h and trigger normal use. Inspect directories and resume expired ID → only live lease retained, fresh resolution, plans/trust unchanged. |
| P5-Q1 | Preview then approve project and workspace setup in separate fresh roots from one install. Inspect diffs → only required local declarations and selected project material, no toolbox or suite. |
| P5-Q2 | Save checksums of an explicit config, hook and unrelated lock. Decline repeat setup → all three identical. |
| P5-Q3 | Follow README in an empty fixture home. From outside projects compare `type -ap` and help with the returned CLI and startup-file checksums → one entry, no extra package or shell edits. |
| P6-Q1 | In a mapped member compare project/workspace `--context branch`, `ticket`, `plan` and legacy branch and ticket probes → shared branch policy vs local decisions, expected adapter and artifact roots. |
| P6-Q2 | Change inherited delivery policy after work, before ship. Observe the next decision and fake send counter → refreshed route, no manual config merge or approval bypass. |
| P7-Q1 | Inspect the fixture dry-run trace from `closeout.sh` on a topic head → only release then self-check scheduled, no consumer access or push. |
| P7-Q2 | Follow the transition section on a legacy copy with custom scripts, unrelated skill and pinned local values. Compare before/after → only explicitly approved suite changes. |
| P8-Q1 | Rehearse plan → work → ship with a pause in the isolated host above. Inspect both receipts, changed selection and empty bare origin; separately confirm the human approval boundary. |
| P8-Q2 | Review delivery, repo, workspace, non-Git, linked and failure evidence above. Compare pre/post worktree inventories and check every fixture root is absent; record unresolved cases, not a blanket pass. |
