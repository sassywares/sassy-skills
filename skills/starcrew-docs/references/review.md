---
suite: sassy-skills
artifact: reference
generated_by: starcrew-docs@1.0.0
---

# Mode: review — keep the documents true

Read this before auditing anything. It runs on a scope the caller named — a branch or diff range, a plan, a PR, a topic, or a file list — and it reports and fixes documents. It never changes behavior.

## 1. Take the scope

The documents to check are the project's declared ones plus everything the change invalidated:

- `artifacts.plans`, `artifacts.solutions`, `artifacts.handbooks`, `artifacts.concepts`, from the config, plus `artifacts.strategy` — reported on, never edited (see the strategy row below).
- `README.md` and `AGENTS.md` at the repo root, when they describe behavior rather than intent.
- The plan, goal, or handbook that drove the work, when the caller named one or a scope points at it.
- The project's reader guides and workflow pages, following its own documentation rules. Trace each changed skill to its guide and each changed handoff to the affected workflows, including changes in helpers. Check the README for first-run, navigation and promise changes, not as a substitute for those guides.

A scope of changed paths is not enough on its own: the diff names what moved, and the documents that *describe* those paths are usually unchanged by it. Take the changed paths for the concrete cases, then follow each one to the document that makes a claim about it.

## 2. Read the change before judging a document

Dispatch a worker — or use the summary the caller already gave — to state what the change does in a user's terms: commands added or removed, config keys and defaults, flags, environment variables, outputs, file layout, requirements, install and update steps. Never audit a document against your guess at the change: the guess and the document disagree for the wrong reason.

## 3. Audit each document against that summary

One question per claim: **is this still true, and does it still describe everything that changed?** Work the rows that go stale fastest:

| Surface | What to read for |
|---|---|
| Install, update, removal | Steps that no longer work, or a new step nobody wrote down |
| Commands, keys, flags, defaults | A renamed or removed token, an unmentioned new one |
| Environment and requirements | A new dependency, a changed minimum, a removed variable |
| Outputs and paths | A moved file, a renamed script, a different report shape |
| Examples | A worked example that would now fail if a reader ran it |
| Skill and capability tables | A skill added, renamed, or removed and a table that still lists the old set |
| Workflow narrative | Prose describing the old order of steps, or a diagram that contradicts the body |
| Strategy anchor | A `draft` strategy, one whose `updated` is far behind the work, or a Track with no commits behind it — report-only |

Check that the relevant guide explains what a person gets, what can change and when approval is needed. A missing behavior is as stale as a wrong claim. Verify example requests are supported; don't suggest direct invocation for an internal step.

Where project rules require same-commit guide or workflow updates, inspect the changing commits, not just the aggregate diff. Check each internal-only explanation against that skill's actual behavior. Flag blanket or unsupported exceptions and missing evidence for human review. Structural checks cannot judge meaning. If history is unavailable, report that limit.

**The strategy row is report-only.** `artifacts.strategy` is authored and revised only by `starcrew-strategy`, so this mode never edits it and never raises a finding from its content. Report by name, with `starcrew-strategy` as the fix: a `draft` (unsettled, not enforced), an `updated` far behind the work the scope covers, or a Track with no commits behind it. A missing file is not a finding — a project without a strategy has not broken anything. The rules are the `starcrew-setup` skill's `references/anchors.md`.

## 4. Fix or name

- **Fix in place** only within the caller's scope and approvals, with the smallest edit that makes the claim true. Report anything outside those limits. A later fix cannot establish same-commit compliance; name the gap rather than rewriting history. Never rewrite a document to make it easier to review: provenance in a decision, a learning, or a carry-forward entry is the reason the file exists.
- **A document owned elsewhere** — another repo, a vendored copy, a generated file — is named, not edited.
- **A source file** is never touched. Report the mismatch: the document says X, the code does Y.
- **A claim you cannot verify** stays in the report as unverified. Never quietly soften a sentence you did not check.

## 5. Verdict

Return a table and one line, and nothing else:

```text
| Document | Claim | Stale | Outcome |
|---|---|---|---|
| README.md:141 | a config key described against its old owner | yes | fixed |
| docs/concepts.md | Goal statuses omit `draft` | yes | fixed |
| docs/handbooks/sync-handbook.md:22 | cites a removed helper | yes | reported — owned by another repo |
```

`docs in sync` when nothing is outstanding, otherwise `N documents need a human` with each one named in the table. The caller decides what to do about a reported item; this mode never blocks on one.
