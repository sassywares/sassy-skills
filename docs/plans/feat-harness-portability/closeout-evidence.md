# Portability close-out evidence — 2026-12-25

No new sign-ins or native QA sessions were run, at the operator's direction. Skipped checks are not passes. This record does not amend the [goal](goal.md), change QA rows in the [S5 plan](05-guided-model-setup/plan.md), or authorize legacy retirement.

## S5 — read-only release

PRs [#19](https://github.com/sassywares/sassy-skills/pull/19) and [#21](https://github.com/sassywares/sassy-skills/pull/21) shipped the read-only model flow and routing fix. Latest replay target here: `@sassywares/skills@0.19.7`, tag commit `dc854d2bdf5c110cb8a59e96a29f7277fb7c3635`.

| Retained evidence | What it does not establish |
|---|---|
| Pi 1.11.0 on `0.19.7` gave exactly one spontaneous invitation after a clean fresh setup and verified four-file local commit `4f61b0a706e15bf5eaeeb1a4855ec25151cc6a97`. Five unpinned project roles resolved; origin unchanged. | The skill files were explicitly named in that run. It does not prove ordinary discovery, a separate routine check, or the model a child used. |
| Claude Code 2.1.358 on candidate `d6fadc5` gave exactly one invitation after verified setup and gave none in a separate clean native check. Pi also had a separate silent native routine check on that candidate. | These are candidate observations, not a release-equivalent routine-check run on each harness. |
| Ordinary discovery and write refusal were seen on `0.19.5`: Pi refused a follow-session change; Claude refused a clear. Fixture project, role and local Git bytes stayed unchanged. | These two requests were not a full write-refusal matrix. The harnesses had read-only tools; credential stores were not inspected. |
| [Prior P4 runs](05-guided-model-setup/p4-evidence.md) include honest unknowns in Pi and a Claude recommendation for an unpinned role after the operator supplied options from its same-session picker. The fixture reviewer pin stayed intact. | Neither establishes complete effective role precedence and pin evidence in both harnesses, a positive verified recommendation in Pi, or every before/after and decline case. R02's two PR-only deferrals are still unrun. |

**Disposition:** S5 remains partial. The approved read-only split belongs in the parent goal once the in-flight S5 status is reconciled through the goal workflow. Do not mark S5/P1/P4 accepted on these receipts alone. Do not repeat the passed fresh-setup invitation case merely to collect the remaining evidence.

## Guarded writes — transaction proved offline, rollout not enabled

The maintainer fixture `tests/fixtures/guarded-role-models/preferences.mjs` implements preview, one-shot exact approval, scope/role/availability revalidation, and an atomic compare-and-set for pin, clear, and model-free follow choices. Multiple selected roles use one versioned record so a request cannot silently shrink; a clear keeps a revision tombstone. Conflicts do not overwrite a newer choice. A lost write response is unverified rather than retried. A store receipt is not proof of a loaded model.

`node --test tests/guarded-role-model-writes.mjs` passed 11 checks on Node 24 using built-in SQLite with disposable state and competing connections. The existing `tests/guided-role-models.sh` still passed 145 checks, and an npm dry run confirmed the fixture and evidence are excluded from the package. The fixture is not included in the Skills package or invoked by setup. The host in these tests supplies synthetic scope, source and availability evidence, and the store comparison guards only that store. It cannot make a native file edit atomic, prove effective role identity or availability, or create a human-only approval surface. In particular, do not use a shell prompt or model-facing tool as a substitute for operator consent. No personal setting, native definition, trust setting or permissions were changed.

Earlier isolated experiments provide a narrower native bridge: Claude Code 2.1.358 stored a choice and ran a synthetic child on the selected model, observed clear returning to the native pin (one custom receipt was missing; the matched native stream showed the child), and used one model-free follow record under two distinct parent models. Pi 1.11.0 ran pin, clear and follow through an instrumented dispatch path with a deterministic offline provider, not a live one. Neither proved real canonical-role identity, private coexistence and native precedence for a supported production adapter. [P3's version-pinned investigation](05-guided-model-setup/p3-evidence.md#4-follow-up-verification--version-pinned-write-paths) establishes why ordinary native definition edits are not a guarded write path.

**Disposition:** Keep write support separate from read-only S5. To promote the fixture, the selected adapter must establish a private scope, trusted human approval, current role and option identity, native precedence and post-approval dispatch evidence. Unsupported or ambiguous targets remain read-only. No production adapter or fallback writer is enabled by this change.

## Cutover — released package delivery verified; retirement blocked

Fetched public npm archives for `0.19.5` and `0.19.7`, verified SHA-512 against registry metadata and matched each complete `skills/` tree to its Git tag. Cached Skills CLI 1.9.0 installed the full `0.19.7` tree from that archive into a fresh disposable checkout, then upgraded another disposable checkout from the `0.19.5` tree to `0.19.7`. Both delivered the exact published skills, including all five role assets. The fresh checkout gained no native role definitions; the existing checkout's synthetic, pinned Pi and Claude reviewer definitions were unchanged. Each fixture's index, HEAD and separate bare origin refs were unchanged, and both fixtures were removed. This proves delivery and preservation, not native registration or an end-to-end migration.

An independent reviewer, in a separate context with instruction-only read-only access and no live QA, traced the shipped references and reported these blockers (line numbers at the noted revisions):

| Finding | Active references | Resolution before retirement |
|---|---|---|
| Competing roster install and source of truth | `sassy-pi-extensions` `46c560a`: `README.md:7,60–65,127,256,273,296–298`, `AGENTS.md:13,91`, `CONCEPTS.md:53,57,65`; `sassy-agents` `4d04ac9`: `README.md:35–62,153–157` | Point extension users to the verified bundled roster without overwriting their existing role files. Retain legacy instructions as historical until the replacement is proved. |
| Incompatible grounding path | `sassy-pi-extensions` `README.md:145`, `CONCEPTS.md:69`; `sassy-agents` `README.md:127`, `GROUNDING.md:7–12` | Verify a complete scout-to-reviewer run using the shipped `/tmp/sassywares/grounding/` contract; do not assume a mixed roster works. |
| Different expectations for native tools and model profiles | `sassy-pi-extensions` `README.md:32,129,141,182,195,204,296–298`; `sassy-agents` `README.md:28–29,87–123,161` | Prove whether existing pinned/profiled and fresh unpinned definitions resolve and dispatch as documented. Document any instruction-only role access instead of claiming enforcement from prompt text. |

**Disposition:** This independent reference review is not the final end-to-end cutover audit. Leave `sassy-agents` and its distribution untouched until the runtime path and upgrade are demonstrated, active reference conflicts are resolved, and the independent end-to-end audit is accepted. No redirect, archive or push to either sibling repository was performed.
