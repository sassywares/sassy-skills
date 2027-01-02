# Dogfood: check the running product

## When to use it

Use **Dogfood** (`starcrew-dogfood`) to exercise a real user flow on a local or staging system. For a subjective decision, like whether a screen is easy to understand, keep a human check. A passing build alone doesn't prove the flow works.

## What you get

A run returns a verdict for each section of the project's test procedure (the **recipe**), a run ID and a local report with logs and available captures. A workspace gets separate reports per repository and a combined count.

## Try it

> Use starcrew-dogfood mode:check to inspect the recipe and show me the last result without running the product.

Once you've checked the target environment and setup steps:

> Run the project's dogfood recipe and tell me which step failed, if any.

## What happens

The default run requires reporting to be enabled. The agent reads the recipe, checks prerequisites, performs its setup and follows the steps in order. In a workspace it runs every repository with a mapped recipe unless you narrow the request. A section passes only if earlier expectations held and its final **Prove it** command exits successfully. Screenshots are evidence, not verdicts.

## What changes and when it asks

- **Check** reads setup and the latest summary without writing anything.
- **Run** can start services, install declared dependencies and use the network. No production targets or writes to third-party services. Test writes belong in a project-owned test environment. Reports stay local; a passing run can prune older reports.
- **Discover** asks how to cover gaps. Until you answer, it stops before drafting or changing the recipe and trying the steps. A different agent or fresh session must follow the recipe from a clean checkout using only the recipe and config. Without that independent run, the recipe is **unverified**, not a QA pass.

Dogfood doesn't commit or push. It won't install an extra runner to fill a gap.

## If it goes wrong

For `env`, restore the missing dependency or service. For `recipe`, review the proposed correction; a run won't rewrite its own check. For `code`, investigate the failing step. Use the report's **Next** instruction to resume there.

## Related workflows and skills

- [Diagnose a failure](debug.md)
- [How Cycle handles failed checks](cycle.md)
