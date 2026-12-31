# Strategy: decide what the product is for

## When to use it

Use **Strategy** (`starcrew-strategy`) to agree on who the product serves, what makes it different, what it refuses and how you'll know it's working. Use it to check a proposal against those decisions, too. For sequencing features and agreeing on acceptance checks, [write a plan](../workflows/plan-and-deliver.md) instead.

## What you get

A short strategy document covering purpose, positioning, users, boundaries, metrics and tracks. A fit check instead gives a verdict with the exact strategy line it tested and what in the work fits or conflicts.

## Try it

> Use starcrew-strategy to help us agree who our team-account product is for and which requests we would turn down. Use the repo as evidence and label your guesses.

For a read-only check: “Use starcrew-strategy to check whether this proposal fits our current strategy. Don't edit either document.”

## What happens

The writing run reads project docs, plans and recent local history, shows a first take you can correct, then interviews you. It tests whether each metric can be measured and used for a decision. With a strategy already on file, a revision opens one named section, not the whole document.

A fit check reads the strategy and the work you named. If they conflict, it offers three choices: change the work, revise the strategy to admit the direction, or explicitly override the boundary and record why in the plan. It does not choose for you or veto the work.

## What changes and when it asks

The writing run saves settled sections in a draft at the configured strategy path. A new strategy becomes active only after you confirm the read-back. If there is no root README, a completed new strategy can offer to seed one; that takes a separate yes and never replaces an existing file. A fit check updates neither the strategy nor the work it reads. Neither mode commits, pushes or needs to contact an external service.

## If it goes wrong

A missing strategy is reported as missing; a draft is reported as unsettled, not enforced. Return to the writing run to settle what's open. If a section name is not recognized, use one of the six headings from the strategy, not an alias.

## Related workflows and skills

- [Plan and deliver a feature](../workflows/plan-and-deliver.md)
- [Coordinate a larger initiative](../workflows/coordinate-an-initiative.md)
