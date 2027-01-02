---
suite: sassy-skills
artifact: reference
generated_by: starcrew-ticket@1.0.0
---

# The configured-tracker offer

No ticket was supplied, and `tickets.tracker` is configured. The project has a
tracker; that is permission to offer, never permission to search or write.

Read the `starcrew-setup` skill's `references/tickets.md` for the `search` and
`create` operations, their payloads, and their approval rules. This file is the
order.

## The offer

Present exactly these three choices, in these words, and wait:

```text
This project uses <tracker> but no ticket was supplied. Pick one:
1. Find an existing ticket
2. Create one from this brief
3. Proceed without a ticket
```

Say the tracker's own name only when the config or the project documentation
names it. Never suggest a different tracker product, and never offer to set one
up: a project with no tracker gets no offer at all (D5, D30). The offer is made
once per run; a skip is not re-asked. Configuration is not an entry offer:
the user asks for ticket setup themselves, and setup's check names the route as
a note. Do not print a mode token to them.

## 1. Find an existing ticket

Resolve `search` with the resolver. Then run it with the brief as `context`.

- `skill` or `script` — use the override. A failure or a missing override stops
  this operation and is reported; no silent generic retry (D18).
- `generic` — use the harness's connected tracker tools.
- Nothing connected — stop before searching, explain how to connect that tracker
  through the current harness, and offer retry or option 3. Do not write, and do
  not invent a board (D28).

Show the likely matches — id, title, and the state the tool returns — and let the
user choose. Never auto-attach the first match or the best-looking one (D23). If
none fits, offer option 2 or option 3; do not stretch a bad match into a run.

The chosen ticket is read with the `read` operation before its scope is agreed,
exactly as `supplied.md` step 4 does. Then return the five fields with
`source: found`.

## 2. Create one from this brief

Build the full draft before writing anything:

- a title in the tracker's own shape;
- a body that states the problem, the requested outcome, and the acceptance
  criteria the brief settled;
- the fields the tracker exposes and the project needs — labels, team, project,
  priority — with a proposed value for each.

Show the whole draft. State plainly that creating it writes to the tracker.
Ask for approval, edit, or cancel. Create only on the explicit approval, and
create only this one ticket (D19).

Then resolve `create` and run it with the approved draft in `context` and
`approval.draft: true`.

- `ok` — take the returned ticket id and URL as the new identity, and read it
  once before agreeing scope.
- `error` — report what failed, with the tracker's message, and offer retry or
  option 3. Never create a second ticket on the assumption the first failed
  silently; a write whose result is unknown is reported as unknown and the user
  decides whether to retry.
- `needs-user-decision` — put the question to the user and stop this operation
  until they answer.

Return the five fields with `source: created`.

## 3. Proceed without a ticket

Record `ticket: none`, `source: none`, and the tracker name. Do not search, do
not create, and do not offer again in this run. The ordinary workflow continues
unchanged, and no later handoff re-reads or adds ticket behavior to it (D2, D4).

## Related context

A ticket found or created here is the only primary. An issue the user mentions
in passing is related context, not a second ticket to update. Creating a ticket
for a separate issue discovered during the run belongs to closeout, with its own
draft approval (D22).
