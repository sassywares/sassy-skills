---
suite: sassy-skills
artifact: reference
generated_by: starcrew-strategy@1.0.0
---

# Strategy format

The format is settled: six sections, one locked order, one frontmatter. A run
never invents a seventh section, renames a heading, or reorders the file. What
changes is the words inside a section, one revision at a time.

## Frontmatter

```yaml
---
status: draft
created: YYYY-MM-DD
updated: YYYY-MM-DD
---
```

- `status` — `draft` while the document is being written or revised into shape,
  `active` once it is settled. A missing or unknown value reads as `draft`: an
  unsettled strategy is the safe assumption, never the reverse.
- `created` — the day the file was first opened. It never changes.
- `updated` — the day the content last changed. Every write, revision, or status
  flip refreshes it in that same edit. A reader uses it to decide whether the
  document is behind the repo; that is the only date the file is allowed to hold.

No `type`, no `owner`, no `version`, and no dates in prose. A sentence that
describes when something will happen is a roadmap line in disguise and does not
belong in the file.

## The six sections, in this order

| # | Heading | What it answers | Shape |
|---|---|---|---|
| 1 | `## Purpose` | Why this product exists, and for whom, in the present tense | One paragraph |
| 2 | `## Positioning` | What it is, and the one thing it does that the alternatives do not | One paragraph, ideally one distinguishing sentence the reader could repeat |
| 3 | `## Users` | Who has the problem, and what they do today without this | Two to four named groups, one line each — never "everyone" |
| 4 | `## Boundaries` | What the product will not become, including a `_Resist a change when:_` line | A short list of refusals, each concrete enough to recognise in a request |
| 5 | `## Key metrics` | How we would know it is working, and where that is read | Three to five entries, one line each: definition, then where it is measured |
| 6 | `## Tracks` | The directions deliberately being pursued | Two to five named directions, one line each, no features under them |

The headings are exactly these words: no numbering, no punctuation, no
synonyms ("Goals", "Non-goals", "Metrics", "Roadmap"). Section matching is
literal, so a second heading — a track, a boundary group, a metrics table — would
break the one contract this file has. A track is a line under Tracks, never a
heading of its own.

### Boundaries leads with the resist line

Boundaries carries the one line a reader will quote back at a request:

```md
_Resist a change when:_ it would make the product a general-purpose tool.
```

Then the refusals themselves, each a sentence the reader can check a request
against. A boundary that permits everything ("we stay flexible") is not a
boundary and is not written.

### Key metrics is a measuring list

Three to five entries. Each is a one-line definition plus where it is read — a
dashboard, a table, a query, a report someone actually opens. A metric with no
place it is measured is a wish; it is either given a source or left out, and the
section may carry fewer than three only while it is unsettled.

## Draft and active

- The file is opened as `status: draft` at its final path before the interview's
  second settled section, and each section is appended as it settles. The file,
  not the conversation, is the ledger — a run that compacts must not lose what
  the user already confirmed.
- Only the confirmed read-back at the end of `write.md` flips it to `active`, in
  the same edit that refreshes `updated`. Nothing else may.
- A section revision on an `active` file leaves it `active`; it refreshes
  `updated`. A revision that pulls a section apart far enough that the document
  no longer reads as settled is reported as such, and leaving it `active` or
  returning it to `draft` is the user's call, not the run's.
- Readers treat `draft` as context only, per the `starcrew-setup` skill's
  `references/anchors.md`.

## Length

The whole document reads in under five minutes — a page, not a chapter. When a
section needs more than its shape allows, the extra is an argument for a plan or
a decision record, not a paragraph here. Cut it and say where it went.
