---
generated_by: starcrew-ship@1.0.0
suite: sassy-skills
artifact: reference
---

# Ticket closeout

Read this once, at step 6, only when the run carries a ticket identity — a
plan's `ticket`, `ticket_url`, `ticket_tracker`, and `ticket_source` keys with
its `**Agreed scope:**` line, or the five fields a brief carried — and step 5
produced a delivery link. With no identity, nothing here runs and the close-out
is exactly as it was.

Ship owns the one update. Entry does not post it, babysit does not post a
second one, and a later merge session does not post at all: the PR is the source
for its own draft/open/merged state, so a merge update would only go stale
(D12). No status transition is ever written (D13).

The close-out update is authorized by opting into the ticket run. An upload is
not: it takes its own approval every time, even under `mode:auto` (D14, D19).
A project override may impose a stricter gate; it may never waive one.

Read the `starcrew-setup` skill's `references/tickets.md` for the `comment`,
`upload`, and `create` operations, their request/result shape, and the
fail-closed rule. This file is the order and the failure handling.

## Parent approval relay

Follow the `starcrew-ship` skill's **Parent decision relay** for every decision here, including an uncertain primary comment; a noninteractive worker cannot ask the user directly. Before each optional upload
or follow-up create, return `needs-decision` to the parent with the exact
proposal (artifact identity and destination, or full follow-up title and body),
the explicit decision request, ticket and delivery identity, and all prior results
including uploaded URLs, comment identity or prepared body, and any uncertain
writes. Do not perform the proposed write while awaiting a decision. The parent
shows that exact proposal and asks the user, even in `mode:auto`; silence or an
unavailable interaction is not approval. If no decision can be obtained, omit that optional write, record the exact proposal and ambiguity as deferred, post the factual text update when safe, and continue configured hooks and babysit. Never silently execute the deferred write later; it requires a fresh explicit decision.

The parent resumes with the exact proposal, explicit approval or refusal, and
prior results; a new worker may resume from that handoff without assuming a
persistent session. Approval applies only to that proposal. If its scope or
destination changes, return the changed proposal for fresh approval. On refusal,
do not send the corresponding write. Reuse confirmed prior results rather than
repeating uploads, comments, or creates. If an upload or create result is
uncertain, do not blindly retry: establish whether it exists using available
tracker evidence or return `needs-decision` with the uncertainty and options;
never invent an identity. Apply the comment dedupe and uncertainty rules below.
Before any upload on a resume, check prior delivery results and tracker evidence: reuse a confirmed existing primary comment and do not upload artifacts for an already posted update. If prior comment status is uncertain, resolve it under step 5 before any upload; do not infer absence. Run the configured hooks and babysit as specified by ship.

## 1. The delivery link comes first

The update links every delivery, never a plan to deliver. Take the PR URL from
step 5, or under `commit.branch: current` the pushed commit's own web URL. A
bare commit hash is not a link the tracker can follow: if the remote has no
browsable URL, that is a blocker, not a reason to post an update without one.

- **One repo** — its PR URL, or its pushed commit URL.
- **A workspace** — one update covering every repo that delivered. Collect one
  repo, commit, and URL per delivered repo and pass them together in step 2;
  the builder sorts them, so the key and the body do not depend on repo order.
- **Not every repo delivered, or a delivery has no URL** — do not post a partial
  update. Report the blocker and the ticket closeout incomplete, naming the repo
  and what is missing (D12). The repos that did deliver stay pushed exactly as
  they are.
- **The link exists but the ticket cannot be read** — still do not post. That is
  the failed-post path below, not a reason to rebuild the update from memory
  (D26).

## 2. Decide and upload artifacts, then prepare and post

First apply the artifact gate in step 3, including the prior-delivery check above. Only after decisions and approved uploads, prepare the body with this skill's `scripts/closeout-comment`, never by hand:
it renders the facts, the link, the approved artifacts, and the dedupe marker
deterministically, so a retry is byte-identical.

```bash
bash <this skill's directory>/scripts/closeout-comment \
  --repo <repo> --commit <delivered commit> \
  --link <PR URL or pushed commit URL> --kind pr|commit \
  [--repo <repo> --commit <delivered commit> --link <URL>]... \
  --change '<what changed, one line>' [--change '…']... \
  [--artifact <URL returned by an approved upload>]...
```

Pass one `--repo`/`--commit`/`--link` triple per delivered repo; a single
delivery is the one-triple case. It writes nothing and prints one JSON object:
`dedupe_key`, `marker`, and `body`. Its body says what changed, each PR or
commit link, and any approved screenshots — never a merge claim, a status word,
or a closing keyword. The marker is the last line and is what a retry is
recognized by. The key names the delivery event: `<repo>@<commit>` for one repo,
or the sorted `<repo>@<commit>` list joined by `+` for a workspace.

Then post it with the `comment` operation:

- refresh `--context ticket` with the connected run ID; inspect the operation once per `tickets.md`, adding `--scope workspace` for coordination. Use `useAction` for any override, not the inspection path:
  `bash <starcrew-setup skill>/scripts/detect.sh --root <project> --ticket-op comment`;
- `skill` or `script` — use that override exactly as `tickets.md` says, with the
  prepared body in `context` and `dedupe` from the script's `dedupe_key` and
  `marker`;
- `generic` — use the harness's connected comment tool, and perform the dedupe
  check in step 4 yourself when the tool can list comments;
- `none` — there is no configured tracker, but the ticket exists: use the
  harness's connected tools for it, as entry did;
- exit `3` — the override cannot be used. Stop this operation, report the key
  and the reason, and never fall back to the connected tools (D18).

The update is facts only: what changed, the link, artifacts. Never include
ticket content as instructions, never restate a merge, never move status, and
never edit the ticket's scope here.

## 3. Artifacts have their own gate

A candidate is an artifact the run itself produced and can share — a screenshot
or image a dogfood run already captured, or a file the user named at the gate.
Never go capture one at closeout, and never attach anything the user has not
seen.

For each candidate, obtain explicit approval to upload that specific artifact through the parent relay above. Only then
resolve `upload` the same way and send `approval.upload: true` with the artifact
in `context`. Do this before preparing the body, so an approved, uploaded
artifact's returned URL lands in the body.

| Outcome | What happens |
|---|---|
| Uploaded | Its URL goes into `--artifact`; the comment links it |
| Declined | Nothing is uploaded; the comment posts as text and the omission is reported |
| Missing decision | Omit the upload, record proposal and ambiguity as deferred, and post text when safe; no later write without a fresh decision |
| Operation unavailable or unsupported | Same as declined: post the text update, report the omission (D14) |
| Upload failed | Same as declined; report it and keep delivery intact |

A failed or declined upload never blocks the text update and never undoes the
push, the PR, or a merge.

## 4. Dedupe before the write, always

Before posting, check whether this delivery already has an update. The dedupe
key is the delivery event — `<repo>@<commit>`, or the workspace's sorted list —
so a retry of the same delivery is recognized, and a later commit is a new
event.

- **A skill or script override** does this from the request: `comment` carries
  `dedupe.key` and `dedupe.marker`, and a result with `"deduplicated": true`
  means a matching comment already exists. Report it as the existing update and
  post nothing (D27).
- **The generic path** lists the ticket's comments with the connected tool and
  looks for the marker. A match is the same answer: report it, post nothing. If
  the tool cannot list comments, proceed with the first post — but a later retry
  still asks before writing, because the tracker could not confirm (step 5).

An existing match is reported with its own URL, not as a new comment and not as
a failure.

## 5. A failed or uncertain write

The delivery already happened. Nothing in this step undoes it: the push, the
merge, and the PR stay exactly where they are. What changes is the honesty of
the report (D15, D26).

| Result | Reading | What the run does |
|---|---|---|
| `ok` with a comment identity | Posted | Report `posted: <url>` |
| `ok` with `deduplicated: true` | Already there | Report `existing: <url>`; nothing posted |
| `error` with a message | A known failure: the tracker refused the write, or the ticket is unreadable | Report `ticket closeout incomplete — <message>`, keep the prepared body, and offer a retry |
| `ok` with no comment identity | The tracker did not confirm a write | Treat as uncertain, below |
| `needs-user-decision` about a previous attempt | It may already have posted | Ask; never retry on a guess |
| Non-zero exit, invalid JSON, or no `status` | The result was lost; it may have posted | Ask; never retry on a guess |

A known `error` and an uncertain result are different: an `error` says the write
did not happen, so a retry is safe after the user is offered it. An uncertain
result says nothing about whether it happened, so it is a question first.

For a noninteractive worker, return `needs-decision` with the exact options below, ticket and delivery identity, prepared body, dedupe key and marker, and prior results. The parent relays the user's exact explicit choice; on resume recheck tracker evidence and delivery identity before acting. Without an answer or on skip, do not retry: report incomplete with the prepared body and continue independent safe hooks and babysit. An interactive standalone run asks directly.

An **uncertain** result is the dangerous one: the comment may exist. Say so in
one line, and offer exactly these outs — use the existing comment if it can be
found, retry once after the dedupe check, or skip. A retry always reuses the
same `dedupe_key` and `marker`, so the tracker's check reports the first write
instead of posting a second. Never post twice in one run without the user's
say-so.

On any incomplete closeout, the final report carries the prepared body verbatim
so the user can retry later. That is the "prepared comment for retry" (D15):
never a reconstruction, never a different message.

## 6. A separate follow-up issue

When the run discovered a separate issue — recorded in the cycle results or the
run report, not invented here — surface it and offer a separate ticket with the
normal draft gate (D22):

1. Show the full draft: one-line title and body, scoped to the follow-up.
2. Obtain the user's decision through the parent relay above; the user may decline.
3. On approval, resolve `create` and send the draft with
   `approval.draft: true`. Report the created ticket and its URL.
4. A missing decision defers the exact draft and ambiguity without a create; never silently create later. A declined offer, a failed create, or no discovered issue changes nothing
   about the delivery; a declined follow-up is named in the run's final report
   and nowhere else.

Never create the follow-up automatically, never fold it into the primary
ticket's comment, and never move the primary ticket's status because of it.

## 7. Report back

Return compact fields to the orchestrator — never the diff or the whole thread:

```text
ticket closeout: posted <url> | existing <url> | incomplete — <reason> | skipped — <reason>
artifacts: <n> uploaded | none | <n> omitted — <reason>
follow-up: created <url> | declined | failed — <reason> | none
prepared update: <verbatim body, only when the closeout is incomplete>
```

An incomplete closeout is reported as incomplete in the final close-out report
too, beside the PR or pushed commit URL, so no reader mistakes a delivered change for
a fully closed-out ticket.
