# Ticket: keep work tied to the right issue

## When to use it

Use **Ticket** (`starcrew-ticket`) directly to configure a tracker the project already uses. For ticket-backed work, give the ticket reference to the planning, debugging or work request. Those workflows call Ticket for you. If you give no ticket and the project has no tracker configured, ordinary work continues without a tracker prompt.

## What you get

In a workflow, you get one primary ticket and a short agreed scope that travels with the work. During setup, you see which tracker the project will use and how it will handle actions like reading or updating a ticket. You get the settings change you approve or an explanation of why setup stopped. Setup doesn't start ticket work.

## Try it

> Use starcrew-ticket to configure ticket tracking for this project. Confirm the tracker we already use, show me the supported connection, and preview the config change before writing it.

## What happens

For setup, the agent reads project evidence and separately checks which tracker tools are connected in this agent. It confirms the tracker with you and shows only connections it has evidence for. It may consult public docs; it never installs or configures a tracker connection in your agent for you.

For work, it reads the supplied ticket and asks which is primary if you gave several. With a configured tracker but no supplied ticket, it asks whether to find, create or skip one. Search runs only if you pick it; you choose the match. At execution and shipping handoffs it re-reads the same ticket, not a new search.

## What changes and when it asks

- **Setup:** It asks before one read-only connection probe. Where a local ignored store is available, it records only a short result, not ticket contents. It writes the proposed lines in `.sassywares/config.yaml` only after you approve the preview. A new project adapter needs separate consent; a project skill adapter follows the local commit step in Skill. Setup does not push or publish.
- **Ticket work:** Reads may contact the tracker through available tools or a trusted project integration. Creating a ticket requires your approval of the full draft; changing a ticket requires approval of the exact edit and a supported operation. Entry and re-reads don't edit the plan or push code. They don't move ticket status or post a delivery update.
- **Delivery:** Opting into ticket-backed work authorizes [Ship](ship.md) to post one deduplicated comment after delivery, linking the PR or pushed commit. No status change or second comment at merge. Each upload and each follow-up ticket needs separate explicit approval; silence doesn't authorize a write.

Check your delivery branch: with `commit.branch: current` in the config, Ship can push the checked-out branch directly, even if it's the base branch. A per-run `branch:current` token only chooses where to commit; it doesn't turn on direct push or skip the PR.

## If it goes wrong

If a configured integration fails, fix that entry; the skill won't fall back silently. If the ticket can't be read, retry after connecting, choose another ticket or explicitly proceed without it. If the identity or scope has changed, resolve the disagreement before continuing. If a create result is uncertain, don't retry on the assumption that nothing was written.

## Related workflows and skills

- [Plan and deliver a feature](../workflows/plan-and-deliver.md)
- [Investigate a bug](../workflows/investigate-a-bug.md)
- [Run an agreed plan or brief](work.md)
