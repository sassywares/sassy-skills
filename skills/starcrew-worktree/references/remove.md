---
suite: sassy-skills
artifact: reference
generated_by: starcrew-worktree@1.0.0
---

# Mode: remove — delete a checkout, keep its work reachable

Read the shared sections in `SKILL.md` first. This file is the remove path only.

1. **Name one checkout.** A slug or a branch is enough; `remove` accepts both. For a request like "remove the merged ones", run `list` first, confirm once, then run `remove` for each checkout in turn — see the last section.
2. **Run the registered user CLI for the selected topology.** Keep the outer command’s review suppression and nonterminal stdin on every invocation, including each sequential removal.

   Standalone:

   ```bash
   STARCREW_NO_TERMINAL_REVIEW=1 <CLI> --root <project> worktree remove <slug|branch> </dev/null
   ```

   The project script owns the order in one run, and `references/worktree.md` owns
   the steps and the slots. The skill runs that one command and does not sequence
   the steps itself.

   Workspace: run without `--apply` first for a read-only preflight, show blockers and obtain confirmation, then repeat with `--apply`:

   ```bash
   STARCREW_NO_TERMINAL_REVIEW=1 <CLI> --root <primary-workspace> workspace remove <slug|branch> [--apply] </dev/null
   ```

   For automatic group prune only, `starcrew-babysit` runs the guarded `cleanup-worktree` recipe with the same protections on the outer script. It supplies the observed delivery evidence to `--apply --auto` only when the primary config has `worktrees.enabled: true` and `worktrees.prune: true`.
   Never pass `--auto` on the user's behalf when prune is off, and never call the
   toolbox directly to bypass a refusal. The workspace remove refuses unless every
   working repo has proven delivery (observed PR URL/head SHA with `--from after_merge` and live PR proof, or clean unchanged at base), supporting repos are clean at base,
   approved copies are reconciled, no unapproved root files exist, project
   configured member and root `remove` hooks resolve and succeed, and no member is dirty or unpublished.
   A late partial failure reports the remaining member/path for retry and leaves
   branch refs intact; never force it.
3. **Give a refusal verbatim and stop.** The toolbox refuses before touching anything, and the project script passes that through:
   - `not clean — <n> path(s) modified. Commit, discard, or --force.`
   - `<n> commit(s) on '<branch>' are on no remote — push, or --force`
   - `that is the main checkout — it cannot be removed`

   Each is a real reason. `--force` is the user's call, never yours: it skips the dirty-tree and unpushed-commit checks **only**, never the main checkout. If a refusal leaves a checkout behind, that is the answer; never clear the objection yourself.

   **A non-zero exit names the stage that failed.** The stop step failing means nothing is deleted. A toolbox refusal means nothing is deleted and the tree is intact. A dispose step failing **after** the tree is gone means the checkout is gone and the resources may survive: report what is left and what to run, and never recreate the tree.
4. **Say what survives.** The checkout is gone; the **branch stays**, so the work is still reachable. Naming that stops someone assuming the deletion took their commits with it. Say which path went.

## Removing several checkouts

There is no bulk flag. The plain-language path is the only path:

1. Run `list` and show the table, states included.
2. Confirm the set once, naming the `merged` rows the user picked.
3. Run `remove <slug>` for each checkout, **sequentially**, one project-script run each.
4. Report each result and the count at the end; `references/worktree.md` owns how the walk treats a refusal.

| Rule | Requirement |
|------|-------------|
| The branch outlives the checkout | Say that the branch survived. A removal the user reads as a data loss is a removal that gets skipped next time. |
| Workspace removal is group-wide proof | One merged PR or one clean child never permits removing a workspace; report blockers verbatim, keep the group, and require full delivery/hook/reconcile/teardown proof with no force. |
| A refusal is information | Give dirty, unpushed, or main-checkout verbatim. Never clear the objection yourself and never invent a flag to get past it. |
| One script run per checkout | Never loop inside the project's script or add a bulk mode. The sequential walk is the design. |
