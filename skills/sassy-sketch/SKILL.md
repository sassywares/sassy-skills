---
suite: sassy-skills
artifact: skill
name: sassy-sketch
description: >-
  Draws an optional, temporary, self-contained low-fidelity HTML sketch board
  for a UI question — a small component decision, a page with its states, or a
  whole flow — so you can review layout, exact copy, states, and transitions
  before app code exists. Keeps a reviewed standalone board only on explicit
  request, and revises a locked board as a separate temporary candidate. Use
  when asked to sketch, wireframe, or preview a UI idea or auth flow, keep a
  sketch board, or revise a kept board.
argument-hint: "[brief] [mode:preview|keep|revise] [preview:<path> | board:<path>] [name:<file.html>]"
---

# Sassy Sketch

**Outcome:** one temporary, offline HTML sketch board in the suite's scratch area that tells the user what to judge, shows the screens/components, alternatives, exact proposed copy, and consequential states and transitions, and invites feedback in chat. On an explicit keep request, one identified, reviewed standalone preview is copied to the project's sketches folder; a revision always starts as a fresh temporary candidate and never changes its locked source.

**Optional.** No plan, work, or build run has to use this skill. It never builds product UI or records approved requirements.

**Harness.** Read the `sassy-setup` skill's `references/harness.md` once per run, before creating the temp file, opening it, or handing the user a command.

**Config.** Only `mode:keep` reads the project: resolve `.sassywares/config.yaml` (nearest, walking up) per the `sassy-setup` skill's `references/config.md`, with the standalone destination `artifacts.sketches` (default `docs/sketches`). Preview and revise write no project files. A missing destination folder is not created until a board is actually kept.

## Arguments

- `brief` (preview) or `feedback` (revise) — what UI question to show or what to change. The brief decides whether the board contains a small component decision, one page with states, or an entire flow; there is no scope flag and no arbitrary page cap. Plain language works.
- `mode:preview` — default path. Generates one temporary board and presents it for chat feedback.
- `mode:keep` — saves one identified, reviewed preview to the project through `scripts/keep`. Requires the preview path (`preview:<path>` or a plain path) and the user's explicit permission to save it; the current destination is `artifacts.sketches` (default `docs/sketches`).
- `mode:revise` — takes an identified locked board (`board:<path>` or a plain path) plus feedback and makes a separate temporary candidate. It never updates the original or any plan link.
- `name:<file.html>` — optional destination name for `mode:keep`; without it the preview's own filename is used.

Omitted mode is preview. Plain language ("keep this one", "revise that board with …") selects the same paths; if the preview or locked board is not identified, ask instead of guessing. A board associated with a plan is not handled here yet; this slice keeps standalone boards only.

## Dispatch

Read only the one reference for the chosen path. Every path also follows the shared rules below.

| Path | Load | It ends with |
|---|---|---|
| `mode:keep` | `references/keep.md` | one new immutable file in the project's sketches folder, or a refusal |
| `mode:revise` | `references/revise.md` | one fresh temporary candidate, original untouched, nothing retained |
| `mode:preview` (default) | `references/preview.md` | one current temporary board in scratch, presented for feedback |

## Hard rules

| Rule | Requirement |
|------|-------------|
| Temporary by default | Write board HTML only under `/tmp/sassywares/scratch/` per `references/harness.md`, except the one file a `mode:keep` request explicitly saves. Preview and revise never create or edit project files, app code, config, plans, or sketch folders. |
| Explicit keep only | Save only on `mode:keep` (or the same plain-language request) for an identified, reviewed preview with permission. Never keep automatically, never retain revisions automatically, and never save more than the one chosen version. |
| Locked boards are immutable | A saved board is never updated, overwritten, renamed, or removed. A revision is a separate candidate; keeping it writes a new file with a new name and leaves the original byte-for-byte. |
| First-party and offline | One self-contained HTML file with inline CSS and static markup. No external fonts, images, stylesheets, scripts, network requests, packages, build step, or server. |
| Low-fidelity review aid | Grayscale boxes, labels, and exact proposed copy. Not a product prototype, a design spec, or a record of approved requirements. |
| One format everywhere | A component set, a page with states, and a whole flow all use the same HTML board format from `assets/board-starter.html`. |
| Display, not product | Sample fields and buttons are display-only. Never make working authentication forms or product controls. |
| Literal and private | Escape every interpolated brief or user-supplied string for its HTML text or attribute context so arbitrary copy renders as literal data, never markup or script. Keep secrets and personal data out of boards. |
| Feedback stays in chat | Present the board, ask what to judge, and take feedback in chat. Record no decision in the board or project. |

## Temporary board safety

Follow the temp rules in the `sassy-setup` skill's `references/harness.md`: the folder is `/tmp/sassywares/scratch/`, shared by every harness. Refuse a symlinked or unowned `/tmp/sassywares`, and refuse a symlinked or unowned `scratch` folder as well. Create any missing folder with `umask 077`.

Name the file for this run so it cannot collide with another: UTC timestamp, short slug from the brief, and a short random suffix, ending in `.html` — for example `20261027T101500Z-auth-flow-4f2a.html`. Reserve a new regular target safely with an exclusive create (`set -C` / O_EXCL) under `umask 077`; refuse to write through a symlink, and never overwrite an existing file or a symlinked, non-regular, or unowned target leaf. Only replace a scratch leaf when it is demonstrably the current regular, owned board this run created; otherwise create a fresh candidate with a newly reserved target.

## Board content and format

Start from `assets/board-starter.html`; keep its structure and classes so every board looks the same. The two worked samples are `assets/sample-components.html` (a small component decision with alternatives) and `assets/sample-auth-flow.html` (sign-in, sign-up, and reset screens with states and transitions).

The brief chooses the content — a component set, a page with states, or an entire flow — with no separate scope flag and no page cap. Include only what answers the brief; leave unrelated screens, decorative detail, branding, final colors, and typography out.

Every board must show:

- **Review question and limits** — what to judge, what to ignore, and what is out of scope, in the header.
- **Status** — marked as a temporary preview, visual notes only, not approved requirements.
- **Labels** — every screen and every alternative has a name; mark a recommendation when offering choices.
- **Exact proposed copy** — put the copy where it appears on the relevant screen, not in a separate list. Escape every interpolated brief or user-supplied string for its HTML text or attribute context so arbitrary copy renders as literal text or attribute data, never as tags, attributes, or script. Use clearly fictional example copy (for example `alex@example.com` and `Example Co`), and keep secrets, credentials, tokens, and personal data out of previews.
- **Consequential states and transitions** — show the states that change what the user sees or does (empty, validation error, loading, success, disabled, and so on as relevant) and label how one screen or step leads to the next.
- **Boundary markers** — mark what is proposed and what is out of scope.

Keep it low-fidelity: grayscale boxes, labels, simple borders, system fonts. Inputs, buttons, and form samples are display-only — disabled controls or static boxes — never working product controls or authentication. No external resources, inline CSS only, no third-party dependency, no server.
