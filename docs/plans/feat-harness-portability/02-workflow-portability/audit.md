# Workflow portability audit record

Slice S2, Phase P1 disposition of the suite-wide workflow inventory. This is an offline prose and fixture inventory, not live harness proof. It does not change approved plan or goal text; P3 and P4 remain pending in the slice plan.

## Inventory and disposition

| Surface | Coverage | Classification | Disposition |
|---|---|---|---|
| Shared harness rules | `skills/sassy-setup/references/harness.md` | Live instruction | P1: centralized invocation, reload, discovery, and blocking-question rules; replaced the hard-coded harness matrix. |
| Workflow callers | `skills/sassy-{plan,work,goal,ship,skill,handoff,setup,docs}/` | Live instruction | P1: callers point at the owning `sassy-setup` harness reference; next-step commands render for the reader instead of assuming one harness's slash syntax. |
| Routing template and generated guide | `skills/sassy-setup/assets/agents-md.md`, `skills/sassy-setup/assets/sassywares-readme.md`, `.sassywares/README.md` | Live template and generated project guide | P1: routing block moved to v6 and made harness-neutral; discovery and scope precedence defer to the running harness's documentation and the shared harness reference. |
| Public guide and glossary | `README.md`, `docs/concepts.md` | Consumer-facing live docs | P1: installation facts kept, fixed harness discovery and precedence claims removed, routing marker synced to v6. |
| Role assets | `skills/sassy-setup/assets/roles/*` and `NOTICE` | Canonical live role instructions | P1: inventoried, unchanged. P3: capability and delegation audit pending. |
| Scripts and fixtures | `skills/sassy-setup/scripts/`, `tests/*.sh` | Live tooling and test contracts | P1: routing and documentation assertions synced to v6. P2: project-extension discovery boundary pending. P3: D9 offline regression guards pending. |
| Historical records | Prior plans and slices under `docs/plans/`, `docs/solutions/` | Historical record | Exempt from live-instruction rewriting; history stays intact. |
| Labelled examples | Harness names, paths, and commands in guides only where explicitly presented as examples | Labelled example | Exempt when the example label stays truthful and is not a live requirement. |
| Installer-owned storage | `.agents/skills/`, `~/.agents/skills/`, `.claude/skills/`, `~/.claude/skills/`, `skills-lock.json`, `.agents/.skill-lock.json` | Installer storage contract | Exempt from harness-discovery claims; remains a factual description of what the installer writes. |

## Exemptions and limits

- Historical plans, goals, carry-forward entries, solutions, and sealed revision logs are records, not active instructions.
- Labelled examples and explicit installer storage paths may name a harness or path without asserting that every harness discovers it that way.
- This inventory checks prose, templates, and existing offline fixtures against the shared harness contract. It is not live proof of dispatch, native registration, trust, scope precedence, or reload behavior in any harness; P4 owns the two-harness proof.

## Pending disposition

- **P2** — bound project-extension discovery in the shared resolver, checks, config validation, and execution instructions, with disposable fixtures.
- **P3** — finish the inventory across all five role assets and dispatch sites, apply capability-based delegation rules, add the D9 offline regression guards, and record fixture coverage and limits here or in its follow-up.
- **P4** — prove the representative workflow and unavailable-capability behavior in both harnesses; offline evidence above is not that proof.
