# Sketch: review a UI idea before building it

## When to use it

Use **Sketch** (`starcrew-sketch`) when a component, page or flow is easier to judge visually. For agreed requirements or a delivery plan, [plan the feature](../workflows/plan-and-deliver.md). The board is neither a working prototype nor a record of approval.

## What you get

One self-contained HTML board with a review question, named screens or alternatives, proposed copy in place, and the states and transitions that matter. It uses available project UI or a design or sanitized screenshot you've agreed to share; otherwise it labels the mockups as illustrative.

## Try it

> Use starcrew-sketch to compare two empty states for the invites page. Show the proposed copy, the loading state and a load error. Make a temporary preview only.

## What happens

The agent creates a temporary board and opens it locally if it can; otherwise it gives you the file path. Give feedback in chat. To revise a saved board, identify it and say what to change. You get a fresh temporary candidate; the saved original and its links stay intact.

## What changes and when it asks

Preview and revise write temporary HTML only, not project files. The board is offline: no remote assets, working forms or product code. To save a board, explicitly choose one reviewed preview. It becomes a new file in the project's sketches folder (normally `docs/sketches`), or in `sketches/` beside the associated plan. It never replaces a saved board.

A plan-linked save passes the relative link to `starcrew-plan`, which alone can record it. Replacing an existing plan link or changing agreed requirements follows the plan's revision process. Saving the HTML does not by itself approve the link or the requirements. Sketch does not run QA, commit or push.

## If it goes wrong

If the preview or plan is ambiguous, supply its exact path. If a plan does not resolve or is an old flat plan, a plan-linked save stops instead of saving to another folder. If a filename is taken, choose a new one; an unsafe path is refused, not worked around.

## Related workflows and skills

- [Plan and deliver a feature](../workflows/plan-and-deliver.md)
