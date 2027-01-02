---
suite: sassy-skills
artifact: reference
generated_by: starcrew-strategy@1.0.0
---

# Mode: write — author or revise the strategy

Read the shared sections in `SKILL.md` first, and `references/strategy-format.md`
before the first line is written. This file is the write path only.

Two ways in, and they share one rule: **the document is direction, so every
sentence in it must survive the question "would this still be true if we shipped
nothing this quarter?"**

| Entry | When | Runs |
|---|---|---|
| A — new | Nothing at `artifacts.strategy` | Ground, show a model, open as `draft`, interview, stress-test, one edit pass, read-back, offer a README seed |
| B — revise | A file, no section | Summarize in three to five lines, check it against the repo since `updated`, then ask which section to open |
| B — section | A file and a section argument | The section-argument contract, below |

## A — a new strategy

### 1. Ground in the repo first

Read before asking anything, bounded to the smallest set that answers the
questions: `README.md`, the package manifest, the top-level tree, the configured
`artifacts.plans` and `artifacts.solutions` folders (resolve with `--get artifacts.plans,artifacts.solutions` in the run’s scope),
and the last thirty commits' subjects. On a large repo, load `starcrew-scout` for
this instead of reading wide.

What this buys: the users it already speaks to, the vocabulary it already uses,
what has actually changed lately, and what has been explicitly refused before.
Write down what the repo does **not** answer — those are the interview's real
questions, and asking them is the point of the run.

### 2. Show a model to correct

Before the interview, put a filled-in draft of the six sections in chat, marked
at the top as *my guess from the repo — correct me*. Not a blank template: a
model is something to push against, and a user who sees a plausible wrong
Positioning will fix it in one sentence where a blank prompt gets a paragraph of
hedging.

Say plainly which lines are the repo's and which are the guess.

### 3. Open the file as `draft`

Write `artifacts.strategy` (creating the directory if needed) with the
frontmatter and nothing else — no empty headings, no placeholders. It is opened
at its final path on purpose: the draft is what survives a compaction, and a
half-written file with six empty sections reads as finished to the next agent.

Then append each section **as it settles**, in the locked order, never batched to
the end. Refresh `updated` with each append.

### 4. Interview

One question at a time, in the user's words, and never a list. Ask about what the
repo could not answer, and ask until the answer is specific enough to write a
line the user would defend.

Push back — that is the job, not a courtesy:

- **A user that is everyone is not a user.** "Developers", "teams", "anyone who…"
  gets one question: who has this problem badly enough to change what they do,
  and what do they do today instead? A group with no workaround is suspect.
- **A boundary that permits everything is not a boundary.** Ask for the change
  they would refuse — ideally one somebody has already asked for. If they cannot
  name one, the section stays unsettled and says so.
- **Positioning is a difference, not an adjective.** "Fast", "simple", "modern"
  are claims every competitor makes. Ask: compared to what, and what does the
  alternative force the user to do that this does not?
- **A metric with no home is a wish.** Ask where it is read before accepting it.
- **Purpose is present tense.** If the answer describes a future state, that is a
  roadmap line: take it out of the strategy and note it for a plan.
- **An unverifiable claim is the user's assertion.** Market size, competitor
  behavior, a claim about users nobody has spoken to — write it only as the
  user's stated belief, or leave it out and say why.
- **A restatement is not a section.** If Users repeats Positioning, say so and ask
  for the line that distinguishes them.
- **"TBD" is not settled.** Record the section as open, keep the file `draft`,
  and say in the report what is open — never fill it with a plausible invention.

Never answer your own question. A section the user has not settled is reported
as unsettled, and the run stops short of writing it.

### 5. The metric stress test

Propose **three to five** metrics yourself, derived from what the repo can
measure, then push back on the user's:

- **Vanity** — a number that only goes up (signups, downloads, total commits),
  or that no decision would change. Ask what they would do differently if it
  halved. If the answer is "nothing", it is not a metric.
- **Unmeasurable here** — no table, dashboard, report, or query produces it
  today. Either name where it will be read, or drop it.
- **Proxy dressed as outcome** — a metric that measures activity rather than the
  thing the user cares about. Say what it is a proxy for and ask whether the real
  thing is readable.
- **Too many** — more than five means no one is watching any of them. Cut to the
  ones a decision depends on.

Every surviving entry carries a one-line definition and where it is measured.
Fewer than three is allowed only while the section is unsettled, and the report
names it.

### 6. One edit pass

When all six sections are on file, read the document back in chat and give the
user exactly **one** pass of edits. Collect every correction, apply them in one
go, and refresh `updated`. Further changes after that are a **section revision**
(the contract below), not another full pass: revision is usually one rotten
section, and full-pass friction is how a strategy document stops being revised at
all.

### 7. Read-back, then `active`

Read the whole document back — the actual file's words, not a summary — and ask
for confirmation. Only the confirmed read-back flips `status` to `active`, in the
same edit that refreshes `updated`. A read-back that produces corrections returns
to step 6.

### 8. Report, and offer a README seed

Report: the path, the sections written, `status`, what is unsettled, and the one
command that revises a section (`starcrew-strategy <doc> <section>`, in the harness's
syntax per the `starcrew-setup` skill's `references/harness.md`).

Then the seed offer, **only when the project root has no `README.md`**:

> There is no README. Want me to seed one from the strategy? **1** Seed it · **2** Skip.

On yes, write a minimal `README.md`: the project's title, one paragraph of
what-this-is drawn from Purpose and Positioning (their words, not new claims), and
`## Install` and `## Run` headings whose bodies are a literal `TODO:` line — never
a guessed command, never a script name from the manifest, never a copied line
from another project. A TODO is the correct outcome; a wrong command is worse
than an empty section, because it is believed.

Never rewrite an existing `README.md`, and never offer this outside a `write` run
that just finished. The README is the project's, and its install steps are not
inferable from a strategy.

## B — revise

Revision is **section-scoped** by design. The full pass exists once, in entry A;
afterwards every change reopens one section and leaves every other byte alone.

### Bare invocation on an existing file

1. **Summarize what is on file** in three to five lines — the six sections in one
   clause each, and `status` with `updated`.
2. **Check it against the repo since `updated`**: what the commits, the tree, and
   the plans say changed. Name any line the repo now contradicts, any Track with
   no commits behind it, and a `draft` status — these are prompts for the user,
   never corrections you make on your own.
3. **Ask which section to open**, listing the six canonical names.
4. On an answer, run the section contract for that section. On no answer, stop —
   a bare revision never edits on a guess.

### The section-argument contract

`starcrew-strategy <doc> <section>` (or `<section>` alone, when the config resolves
the file):

- **Matching is case-insensitive against the six canonical headings, and nothing
  else.** `Users`, `users`, and `USERS` are the same section. There is no fuzzy
  match, no partial word, no alias table, and no "did you mean" — nothing predates
  this format, so every near miss is a typo and treating it as a guess is how a
  tool writes into the wrong section.
- **An unrecognized word is a usage error.** Print the six canonical names, one
  per line, and stop. Do not open the file, do not summarize, do not guess.
- **Reopen exactly one section.** Quote its current text, ask the questions that
  section needs (the pushback rules above apply unchanged), and rewrite only
  those lines. Every other byte in the file — other sections, their order, the
  frontmatter's `created` — stays identical. `git diff` on a section revision
  shows exactly two hunks — the section, and the frontmatter's `updated` line —
  and nothing else.
- **No new sections, no renames, no reordering**, even when the new content would
  read better elsewhere. Say the better home; the format is locked.
- Refresh `updated`, keep `status` as it was, and report the section, the change,
  and `status` in one short block.
- A revision that reveals the strategy itself is wrong — not stale — is the
  user's call: offer, in one line, to revise the neighbouring section or return
  the whole document to the full pass. Do not do either unasked.
