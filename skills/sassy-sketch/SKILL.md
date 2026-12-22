---
suite: sassy-skills
artifact: skill
name: sassy-sketch
description: >-
  Draws an optional, temporary, self-contained low-fidelity HTML sketch board
  for a UI question — a small component decision, a page with its states, or a
  whole flow — so you can review layout, exact copy, states, and transitions
  before app code exists. Writes only a temporary board outside the project and
  never changes project or app files. Use when asked to sketch, wireframe, or
  preview a UI idea or auth flow.
argument-hint: "[brief] [mode:preview]"
---

# Sassy Sketch

**Outcome:** one temporary, offline HTML sketch board in the suite's scratch area that tells the user what to judge, shows the screens/components, alternatives, exact proposed copy, and consequential states and transitions, and invites feedback in chat. No project file is created or changed.

**Optional.** No plan, work, or build run has to use this skill. It never builds product UI or records approved requirements.

**Harness.** Read the `sassy-setup` skill's `references/harness.md` once per run, before creating the temp file, opening it, or handing the user a command.

## Arguments

- `brief` — what UI question to show. The brief decides whether the board contains a small component decision, one page with states, or an entire flow; there is no scope flag and no arbitrary page cap. Plain language works.
- `mode:preview` — default and current path. Generates the temporary board and presents it for chat feedback.

## Hard rules

| Rule | Requirement |
|------|-------------|
| Temporary only | Write only temporary board HTML under `/tmp/sassywares/scratch/` per `references/harness.md`; keep one current board per run. Never create or edit project files, app code, config, plans, or durable sketch folders on preview. |
| First-party and offline | One self-contained HTML file with inline CSS and static markup. No external fonts, images, stylesheets, scripts, network requests, packages, build step, or server. |
| Low-fidelity review aid | Grayscale boxes, labels, and exact proposed copy. Not a product prototype, a design spec, or a record of approved requirements. |
| One format everywhere | A component set, a page with states, and a whole flow all use the same HTML board format from `assets/board-starter.html`. |
| Display, not product | Sample fields and buttons are display-only. Never make working authentication forms or product controls. |
| Literal and private | Escape every interpolated brief or user-supplied string for its HTML text or attribute context so arbitrary copy renders as literal data, never markup or script. Keep secrets and personal data out of previews. |
| Feedback stays in chat | Present the board, ask what to judge, and take feedback in chat. Record no decision in the board or project. |

## Preview path

Read `references/preview.md` before generating or changing a board. Read only that reference. Build from `assets/board-starter.html`, and use `assets/sample-components.html` and `assets/sample-auth-flow.html` as worked examples of the same format at both sample sizes.

## Feedback and tweaks

Keep one current board per run. When the user gives feedback, a tweak may update that board safely in the scratch area when it is demonstrably the regular, owned file this run created, or create a fresh candidate in scratch; report the current absolute path again. The project stays unchanged. A preview run never writes a durable copy; saving a board is a separate explicit request.
