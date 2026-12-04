---
title: Split a large shell CLI mode-per-file behind a golden baseline, and keep the entry point the only option-setter
category: shell
tags: [bash, refactor, module-split, golden-baseline, source-order, detect]
created: 2026-12-04
---

## Context

`skills/sassy-setup/scripts/detect.sh` had reached 2161 lines — the next-largest
shipped script was 335 — and it had already rotted: two planning documents cited
`detect.sh:511` and `detect.sh:582` and both were wrong, because the file had
grown underneath them. The split moved each mode into
`scripts/lib/<mode>.sh` (plus the shared `common`, `yaml`, `agents-md`,
`proposal`), leaving a 228-line entry point owning the help header, argument
parsing, guards, bootstrap, load list, and dispatch.

## Guidance

The module boundary was already drawn by the docs: the suite ships one
`references/<mode>.md` per mode, so "one file per mode" needed no new decision.
Take the boundary that a reader already uses; inventing one costs a review.

**Capture a golden baseline first, of every mode and every guard.** Before
touching anything, record stdout, stderr, and exit code *separately* — one file
per invocation, 22 of them — then extract one seam at a time and diff after each.
Capturing the streams separately is the load-bearing part: a refactor that moves
a message from stdout to stderr, or turns a graceful exit 1 into a crash, passes
any baseline that only compares merged output.

That baseline caught the one bug the split introduced: a mode block's
`${BASH_SOURCE[0]}` began resolving to `lib/check.sh` once moved. The fix was to
resolve the script path once in the entry point and pass `SELF` down, which is
also why no lib mentions `BASH_SOURCE` today.

Three hazards belong in the plan, not in the diff review:

- **Source order becomes load-bearing.** A function used before its file is
  sourced fails only on the path that reaches it, so libs must only *define* at
  source time and must not call each other during the load.
- **A stray `set +e` in one sourced file silently changes semantics for
  everything after it** (and `set -e` does not survive a `source` context the way
  an author expects). Make the entry point the only file that sets shell options;
  a lib that needs different semantics wraps its own command.
- **Partial installation becomes possible.** Before the split, a missing file was
  an error at `exec`; after it, it is a readable path with missing functions. That
  is a new failure mode and needs its own guard — see
  `guard-a-runtime-assembled-file-by-identity-not-readability.md`.

## Applicability

Applies to a shell script large enough that line references in docs have already
gone stale, and to any file assembled at runtime from parts. It does not apply to
a 300-line script: the baseline is 22 invocations of ceremony, and one seam per
diff is slow. For a language with a module system and a test runner, the
equivalent baseline is the test suite, and the source-order hazard does not exist.
