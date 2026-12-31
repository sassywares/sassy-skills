# Configuration inventory — runtime callers

This is the migration checklist, not an alternative resolution algorithm. Paths below are relative to `skills/` unless noted. The user installation supplies the runtime. Inspection does not authorize effects. Existing project and personal files stay in place.

## Reader contract

`starcrew-setup/scripts/runtime/` contains native Node.js modules. `config.mjs` exports `readConfig(absoluteFile)` and `parseConfig(yamlText)`. Both return `{ declarations, issues }` for a structurally readable layer. Maps have null prototypes; retain path segments (branch patterns can contain dots). An issue is `{ path: string[], reason }`. Do not use an invalid value or fall back past it. Structural failures throw; callers must not silently skip a broken file. The CLI fails the whole validation on any issue. `schema.mjs` exports `schema`, `validateLayer` and `assertSchema`; every rule needs shape, fallback, owner, inheritance and trust. `null` as metadata means no static default. A probe is descriptive, not a Git or filesystem call. The schema records coordinated ownership, not an instruction to treat independent repos as workspaces.

`local` fences a subtree (membership, topology and source directives); `merge` is a map and `replace` is an entire value, including an empty list. `scope` and `inherit` are local source directives used by the effective reader. The direct-push class applies to `commit.branch: current`, not ordinary branch selection. Hook, lifecycle and ticket classes name extension declarations; target resolution and approval are separate. `check.accept` remains readable but inert. No part of a declaration is evidence of permission.

## Effective reader

`discovery.mjs` separates the operation root from the project and workspace.
`resolve.mjs` exports `resolveConfig({ start, scope, home, session, request })`.
All options are optional; defaults are cwd, project, user home and no
overrides. `session` and `request` are nested mappings, not authority or a
way to change identity. The result has `identity`, `layers.active`,
`layers.project`, `issues`, `get(['pr.merge', ...])` and `explain(key)`.
The latter accepts a dotted string or an array of literal segments and
returns the resolved value and leaf records with raw source/value, history,
owner, trust classification, active path root and cutoff. A workspace
member base may have a source path different from its effective path.
Source-less suite defaults and transient overrides are not config files.
Check the full issues list for setup; a dependent read throws, as does
unsafe discovery. Resolve again for fresh state. For workflow handoffs use `context.mjs` with the explicit run ID, not a saved
effective map. `checkout.mjs` binds linked and managed checkouts. For approved
actions use `actions.mjs` or the registered lifecycle command, not a query.

## Detector and mutation boundaries

All modes below are in `starcrew-setup/scripts/detect.sh`; module names refer to `scripts/lib/`. Preserve stdout protocols, stderr diagnostics, flags and exit statuses when routing each mode. `tests/runtime-delivery.sh` smokes these paths; the named suites below cover additional existing contracts.

| Entry / module | Current read or write | Migration check |
|---|---|---|
| `--root DIR` / bootstrap, `common.sh`, `yaml.sh` | Runtime discovery and scoped setup projection only; no shell YAML parser. | `runtime-callers.mjs` compares nested project and workspace operations. Raw source is for edits or declared-key checks only. |
| No mode / `proposal.sh` | `setup.mjs` previews minimal local YAML; `--init --scope … --write` creates a new approved source exclusively | Do not turn inherited preferences into local declarations. Exercise repo, workspace, no-Git proposals. |
| `--check [--head H] [--goal F]` / `check.sh` | Reports drift, actions, notes and verdict, selected base and hooks, user tools and legacy-copy notes; nonzero on drift | `check-findings.sh`, `sassy-setup-roster.sh`, `agents-md.sh`, `dogfood.sh`, `worktree-check.sh`. Check is not a writer. |
| `--branch [--head H] [--policy infer or current or new] [--name N]` / `branch.sh` | Prints policy, branch state/action, start point and base; never cuts a branch | Keep explicit policy distinct from configured close-out; check shared policy vs member base. |
| `--worktree-script create` or `remove` / `worktree.sh` | `entry.mjs` reports user runner only; invalid configured targets stop without fallback | `worktree-create.sh`, `workspace-worktree.sh`, `worktree-cleanup.sh`; distinguish root hooks from standalone wrappers. |
| `--project-skill NAME` / `project.sh` | Absolute in-bound project extension file, exit 3 on unsafe/unusable resolution | `project-skill.sh`; keep context and upper boundary explicit, never dispatch by name alone. |
| `--ticket-op OP` / `ticket.sh` | `none`, `generic`, project skill + args or script path; 3 for unusable override, no fallback or execution | `ticket.sh`, `ticket-delivery.sh`, `ticket-closeout.sh`; resolution is not tracker freshness. |
| `--sync [--write] [--agents or --no-agents]` / `sync.sh`, `agents-md.sh` | Preview by default; `--write` updates approved routing only; preserves the entire YAML source. | Separate approved target-file edits from effective decisions. Preserve unrelated declarations, retired keys, user text and routing-block guards. |
| `--get KEYS` or `--explain KEY` / `runtime.sh` → `runtime/cli.mjs` | Read-only projected values or per-leaf provenance in project or workspace scope. | `runtime-resolution.mjs`, `runtime-delivery.sh`; 1 resolution, 2 usage/prerequisites. No permission decisions. |
| `--validate-config[=KEY]` / `runtime.sh` → `runtime/cli.mjs` | Exact file under root, JSON success or one selected declaration. No ancestor probe, fallback, or writes. | `runtime-schema.mjs`, `runtime-delivery.sh`; 1 input, 2 usage/prerequisites. Not an effective query. |

## Workflow and standalone routes

`runtime-callers.mjs` exercises direct and coordinated selection, check/sync, ticket edits, sketch keep, overview presence, work → ship, changed inheritance, gated remote actions, snapshot hooks and fresh adapter execution. `runtime-context.mjs` covers cache invalidation, scope and checkout continuity; `runtime-trust.mjs` covers source review and changed targets. Skill instructions consume these routes via the workflow contract in `starcrew-setup/references/config.md`; these fixtures exercise the API, not live harness dispatch.

- `context.mjs`: plan, goal, strategy, docs, compound, scout, work, debug, ship, commit, pr, babysit, ticket, dogfood, sketch, worktree and cleanup projections. For additional keys use `--get` with the same scope and explicit inputs. Templates and examples are guidance, not independent resolvers.
- `callers.mjs`: branch, bounded skill and ticket queries, ticket writer target and proposal validation, sketch destination and overview wiring. `branch.mjs` and `actions.mjs` share pattern and point selection with check. `actions.mjs` rechecks selection inside `withPermission`; consume entry bytes and the file snapshot or refuse.
- `tools.mjs`, `lifecycle.mjs` and registered command: workspace inventory/snapshot, Git mechanics, paired lifecycle and guarded primary cleanup. See `runtime-tooling.sh`, `workspace-worktree.sh`, `worktree-create.sh` and `worktree-cleanup.sh`. Project lifecycle templates receive runtime paths; they never select a configuration layer.

Each skill name includes its `SKILL.md`; abbreviated reference names denote that skill’s `references/*.md`. Check declared-source writers separately from effective-value readers.

| Keys / purpose | Readers and mutation sites |
|---|---|
| Entire file, topology, approvals | `starcrew-setup` init/check and config references; init authors approved project config from proposal, check can hand off approved fixes to sync. `assets/agents-md.md`, `assets/sassywares-readme.md` and generated routing text describe lookup; they do not grant permissions. |
| `artifacts.plans`, `.sketches`, `.strategy` | `starcrew-setup` anchors, plan-resolution, plan-staging; `starcrew-plan` plan-format, revision-format, sketches; `starcrew-work` revision-outcomes; `starcrew-goal` write, next, check, close, goal-format; `starcrew-strategy` write/check; `starcrew-sketch` keep, plan-keep, revise and **`scripts/keep`** (runtime destination, independent preview and collision checks). Distinguish staged vs landed and standalone vs plan-linked locations. |
| `artifacts.solutions`, `.concepts`, `.handbooks`, `knowledge.read/write` | `starcrew-compound` concepts; `starcrew-docs` review; `starcrew-scout` and `starcrew-setup/assets/roles/scout.md`; `starcrew-plan`, `starcrew-debug`, `starcrew-ship` brief/plan/slice. Pass locations and write policy, not raw hierarchy, to roles. |
| `git.repo`, `.base_map`, `.remote`, `.mirror_branch`, `repos`, `commit.branch` | `starcrew-setup` branching/workspace; `starcrew-work`, `starcrew-debug`, `starcrew-commit`, `starcrew-commit-push-pr`, `starcrew-ship`, `starcrew-goal`, `starcrew-babysit`. Also **`starcrew-setup/assets/snapshot`**, **`assets/workspace/_lib.sh`**, **`assets/workspace/branches`** and toolbox callers. Preserve snapshot environment overrides, mirror state and no-Git stops. |
| `pr.babysit/merge/delete_branch`, `hooks.pr` before/after create/merge, `hooks.push` after_push, `hooks.work` before_start, `hooks.goal` before_slice/after_close | `starcrew-commit-push-pr`, `starcrew-ship`, `starcrew-babysit`, `starcrew-work`, `starcrew-goal` next/close. Match head vs goal key, clear lists explicitly, resolve targets before action, keep all approval gates. |
| `worktrees.enabled/prune/dir/create/remove/repos/groups`, member create/remove | `starcrew-setup` branching/worktree/workspace, `starcrew-worktree` create/remove/workspace, `starcrew-work`, `starcrew-debug`, **`starcrew-babysit/scripts/cleanup-worktree`**. Includes **`starcrew-setup/assets/{worktree,workspace-worktree}/_lib.sh`**, create/list/resume/expand/reconcile/deliver/remove callers as applicable, installed copies and `assets/templates/` lifecycle scaffolds. Preserve primary authority and pinned active groups; user scripts are not suite copies. |
| `dogfood.enabled/recipe/recipes/reports/timeout/keep` | `starcrew-setup` dogfood, `assets/dogfood-recipe.md`; `starcrew-plan`, `starcrew-work`, `starcrew-dogfood` check/run/discover. Distinguish editing a recipe or proposing a config change from reading effective paths. |
| `tickets.tracker`, `tickets.operations` read/search/create/comment/upload | `starcrew-setup` tickets; `starcrew-ticket` configure/offer/reread/supplied, **`scripts/ticket-config`** previews and writes approved source-local entries. `starcrew-plan`, `starcrew-work`, `starcrew-ship` ticket-closeout and PR delivery still need fresh reads and bounded project targets. `ticket-observe` writes separate session data, not settings. |
| Presence, examples, operational glue | `starcrew-overview` identify and **`scripts/lib.sh`** report wiring; `starcrew-skill` and `starcrew-setup` harness describe conventions. Distinguish presence from resolution. Repository-only `.agents/skills/sassy-skills-closeout` `scripts/closeout` uses detector results for the base and read-only self-check. |

## Pinned YAML source and update check

`skills/starcrew-setup/scripts/runtime/vendor/yaml.mjs` is a tree-shaken ESM bundle from the **`yaml` 2.9.1** browser ESM distribution (ISC, as declared in the archive’s `package/package.json`; the complete [upstream notice](https://unpkg.com/yaml@2.9.1/LICENSE) is copied verbatim from `package/LICENSE` to `vendor/LICENSE`). No consumer dependencies, code generation at run time, package resolution from the project, or network access. The source tarball was taken from the local npm cache and its SHA-512 verified against [npm registry metadata](https://registry.npmjs.org/yaml/2.9.1) for [this exact archive](https://registry.npmjs.org/yaml/-/yaml-2.9.1.tgz):

```
sha512-3NxN8+78OdzbT7C/WjGsyfPAtJaN3FNDsWxv7Y7mcDsT/oOmgW8BpyQQFFBnvZE3j9Y2Sdz1ULFLezL7Eb2yFw==
```

For an intentional update, review [upstream releases](https://github.com/eemeli/yaml/releases), security advisories and license changes. Verify the chosen tarball against its registry `dist.integrity` before extraction (`openssl dgst -sha512 -binary yaml.tgz | openssl base64 -A`, compare without `sha512-`). In a clean temporary directory with a verified **esbuild 0.28.1** maintainer binary, no package scripts or dependency install:

```sh
tar -xzf yaml.tgz package/browser package/LICENSE package/package.json
node -p 'require("./package/package.json").license'
printf 'export { parseDocument, isAlias, isMap, isSeq, isScalar, LineCounter } from "./package/browser/dist/index.js";\n' |
  esbuild --bundle --format=esm --platform=node --target=node18 --outfile=yaml.mjs
shasum -a 256 yaml.mjs package/LICENSE
```

Release stamping skips `vendor/`. The two SHA-256 values must remain `80182b3126237c3f426c088a0a3783c6d3b44e573a4bdde59016547d0aff8bfc` and `5bba27375d93e9119f76c1015f7672cf9ad5f70952296e0842fb2243d6376869` respectively. Compare the diff, copy both outputs to `vendor/`, refresh these pins and run `node --test tests/runtime-schema.mjs` and `timeout 80 bash tests/runtime-delivery.sh` offline. Verify both delivery forms include the exact parser and license. Do not edit release stamps manually.
