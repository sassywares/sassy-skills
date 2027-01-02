---
generated_by: starcrew-sketch@1.0.0
suite: sassy-skills
artifact: skill
name: starcrew-sketch
description: >-
  Draws an optional, temporary, self-contained low-fidelity HTML sketch board
  for a UI question — a small component decision, a page with its states, or a
  whole flow — so you can review layout, exact copy, states, and transitions
  before app code exists. Keeps a reviewed standalone or plan-linked board only
  on explicit request, and revises a locked board as a separate temporary
  candidate. Use when asked to sketch, wireframe, or preview a UI idea or auth
  flow, keep a sketch board, or revise a kept board.
argument-hint: "[brief] [mode:preview|keep|revise] [plan:<path>] [preview:<path> | board:<path>] [name:<file.html>]"
---

# Starcrew Sketch

**Outcome:** one temporary, offline HTML sketch board in the suite's scratch area that tells the user what to judge, shows the screens/components, alternatives, exact proposed copy, and consequential states and transitions, and invites feedback in chat. On an explicit keep request, one identified, reviewed preview is copied either to the standalone project sketches folder, or beside its associated plan under `<plan-directory>/sketches/` with the relative link handed to `starcrew-plan`; a revision always starts as a fresh temporary candidate and never changes its locked source.

**Optional.** No plan, work, or build run has to use this skill. It never builds product UI or records approved requirements.

**Harness.** Read the `starcrew-setup` skill's `references/harness.md` once per run, before asking for a decision, creating the temp file, opening it, or handing the user a command.

**Config.** Only standalone `mode:keep` reads the project destination: use `--context sketch` with the connected `--run-id` when supplied, per the `starcrew-setup` skill’s `references/config.md` workflow contract, with the standalone destination `artifacts.sketches` (default `docs/sketches`). A plan-linked keep resolves the actual staged or landed plan read-only per the `starcrew-setup` skill's `references/plan-resolution.md` and writes only under that plan's `sketches/`; `artifacts.sketches` does not apply. Preview and revise write no project files. A missing destination folder is not created until a board is actually kept.

## Arguments

- `brief` (preview) or `feedback` (revise) — what UI question to show or what to change. The brief decides whether the board contains a small component decision, one page with states, or an entire flow; there is no scope flag and no arbitrary page cap. Plain language works.
- `mode:preview` — default path. Generates one temporary board and presents it for chat feedback.
- `mode:keep` — saves one identified, reviewed preview through `scripts/keep`, either standalone at `artifacts.sketches` (default `docs/sketches`) or plan-linked under the actual plan's `sketches/`. Requires the preview path (`preview:<path>` or a plain path) and the user's explicit permission to save it.
- `mode:revise` — takes an identified locked board (`board:<path>` or a plain path) plus feedback and makes a separate temporary candidate. It never updates the original or any plan link.
- `plan:<path>` — optional explicit association with an existing staged or landed plan, or a goal slice's plan. A planner may supply the plan instead of this token. A preview or revise may use it for read-only context; a keep uses it as the destination. Without a supplied or calling plan the request is standalone. If an explicit or calling plan does not resolve, stop — never fall back to standalone.
- `name:<file.html>` — optional destination name for `mode:keep`; without it the preview's own filename is used. Plan-linked keeps require a safe portable filename for a literal Markdown link target: letters, digits, `-` or `_`, ending in `.html` (use `name:` when the preview name does not fit).

Omitted mode is preview. Plain language ("keep this one", "revise that board with …") selects the same paths; if the preview or locked board is not identified, ask instead of guessing.

## Dispatch

Read only the one reference for the chosen path. Every path also follows the shared rules below.

| Path | Load | It ends with |
|---|---|---|
| `mode:keep` (no plan association) | `references/keep.md` | one new immutable file in the project's standalone sketches folder, or a refusal |
| `mode:keep` with `plan:<path>` or a calling plan | `references/plan-keep.md` | one new immutable file in the actual plan's `sketches/`, its relative link handed to `starcrew-plan`, or a refusal |
| `mode:revise` | `references/revise.md` | one fresh temporary candidate, original untouched, nothing retained |
| `mode:preview` (default) | `references/preview.md` | one current temporary board in scratch, presented for feedback |

## Hard rules

| Rule | Requirement |
|------|-------------|
| Temporary by default | Write board HTML only under `/tmp/sassywares/scratch/` per `references/harness.md`, except the one file a `mode:keep` request explicitly saves. Preview and revise never create or edit project files, app code, config, plans, or sketch folders. |
| Explicit keep only | Save only on `mode:keep` (or the same plain-language request) for an identified, reviewed preview with permission. Never keep automatically, never retain revisions automatically, and never save more than the one chosen version. |
| Plan-linked keep stays beside its plan | A plan-associated board resolves directory, explicit file, or bare inputs per `plan-resolution.md`, requires a resolved v2 `plan.md` (the script refuses non-`plan.md` input), uses a safe portable filename, and saves only under the actual staged or landed plan's `sketches/`, never at the standalone destination; a non-resolving or cross-project explicit or calling plan is a stop, never a standalone fallback. `starcrew-sketch` never edits `plan.md` or revisions — `starcrew-plan` owns every plan write and records the relative link through `mode:attach-sketch` (first reference-only attachment) or `mode:revise` (later references and real feedback). |
| Locked boards are immutable | A saved board is never updated, overwritten, renamed, or removed. A revision is a separate candidate; keeping it writes a new file with a new name and leaves the original byte-for-byte. |
| First-party and offline | One self-contained HTML file with inline CSS, static markup, and optional first-party inline JavaScript for board tab navigation only. No external fonts, images, stylesheets, scripts, network requests, APIs, persistence, packages, build step, or server. Board tabs are progressive enhancement: every screen, alternative, state, copy, and note stays readable without JavaScript. |
| Low-fidelity review aid | Recognizable product UI grounded in an existing consented design, sanitized screenshot, or app components when they answer the question; otherwise consciously illustrative plausible product UI labelled with its provenance and limits, never claiming a pixel match. Shown on a vivid Sassy-branded review canvas separate from the app UI: raspberry on blush, sunny yellow sticky review notes, tomato/peach attention and error labels, and restrained hand-drawn chrome. Not a product prototype, a design spec, or a record of approved requirements. |
| One format everywhere | A component set, a page with states, and a whole flow all use the same HTML board format from `assets/board-starter.html`: the same shared first inline CSS and board-navigation script, with optional example-only CSS scoped to its sample. |
| Display, not product | Sample fields and buttons are display-only and never fake product functioning. Only board navigation runs, with no product handlers; never make working authentication forms or product controls, and change no app behavior, plan, or code, adding no framework or dependency. |
| Literal and private | Escape every interpolated brief or user-supplied string for its HTML text or attribute context so arbitrary copy renders as literal data, never markup or script. Keep secrets and personal data out of boards. |
| Feedback stays in chat | Present the board, ask what to judge, and take feedback in chat. Record no decision in the board itself; approved text lives in the plan through `starcrew-plan`, never inferred from the board. |

## Temporary board safety

Follow the temp rules in the `starcrew-setup` skill's `references/harness.md`: the folder is `/tmp/sassywares/scratch/`, shared by every harness. Refuse a symlinked or unowned `/tmp/sassywares`, and refuse a symlinked or unowned `scratch` folder as well. Create any missing folder with `umask 077`.

Name the file for this run so it cannot collide with another: UTC timestamp, short slug from the brief, and a short random suffix, ending in `.html` — for example `20261027T101500Z-auth-flow-4f2a.html`. Reserve a new regular target safely with an exclusive create (`set -C` / O_EXCL) under `umask 077`; refuse to write through a symlink, and never overwrite an existing file or a symlinked, non-regular, or unowned target leaf. Only replace a scratch leaf when it is demonstrably the current regular, owned board this run created; otherwise create a fresh candidate with a newly reserved target.

## Board content and format

Start from `assets/board-starter.html`; keep its structure, common classes (`.board`, `.board-head`, `.review`, `.limits`, `.screen-grid`, `.comparison`, `.wireframe`), shared first `<style>` block, and shared board-navigation `<script>` byte-identical across boards. An optional example-only second `<style>` stays scoped to its sample. The worked samples map to review use cases:

- `assets/sample-components.html` — a component decision with alternatives and a recommendation.
- `assets/sample-auth-flow.html` — a sequential multi-screen flow (sign-in, sign-up, reset) with states and transitions; sequential, so it carries no board-navigation script.
- `assets/sample-onboarding-layout.html` — a layout comparison (sidebar, header, footer, and no separate progress navigation) holding one step and frame scale constant; any example-only layout CSS stays in a separate `<style>` block scoped to that sample, never in the shared board CSS.
- `assets/sample-empty-state.html` — a today-vs-proposed page-state decision distinguishing empty, loading, and load-error states.
- `assets/sample-notice-placement.html` — a fictional multi-surface decision comparing where a product notice sits across surfaces, using board tabs for the explicit surface groups.

**Grounding and provenance.** Ground new and revised app UI before drawing: use an existing consented design, sanitized screenshot, or the project's real app components when they answer the question; reuse the existing design when it already answers it. Otherwise make the UI consciously illustrative and plausible for the product, state its provenance and limits on the board, and never claim a pixel match. Keep the product's priority shell, controls, visual hierarchy, functional states, and representative fictional sample data recognizable in the mockups. Never include sensitive data, real customer content, credentials, or external resources.

**Board chrome and comparison layout.** The board chrome — header, review and limit notes, panel frames, markers, state labels, and tab navigation — carries the vivid Sassy palette and a restrained hand-drawn feel, separate from the recognizable app UI inside each `.wireframe`. Keep prose such as review notes, labels, and annotations at a readable constrained measure; visual mockups may run full width. `.screen-grid` stages the flow or set chronologically; within a stage, `.comparison` is a width-aware comparison grid. Align compared options at the same stage, surface, frame scale, sample data, and copy unless copy itself is the decision. Default to side-by-side comparison when legible; use keyboard-accessible tabs when narrow, when comparing multiple explicit surfaces, or when the option count makes side-by-side illegible. `data-narrow` marks a responsive group that is side-by-side at wide widths and tabs at narrow widths; explicit surface groups are always tabbed. Vertical staging is also fine when surfaces are sequential or cannot be read side by side. Each tab group uses `[data-board-tabs]`, with a `[data-tablist]` holding `role="tablist"` hidden initially and buttons with `role="tab"` and `aria-controls` pointing at unique panel ids; arrow, Home, and End keys move focus. Every panel stays readable without JavaScript. The only script is the shared first-party inline board-navigation script: no network, API, or persistence, and no product handlers. Write error/attention labels in text as well as using tomato/peach styling so meaning never depends on color.

The brief chooses the content — a component set, a page with states, or an entire flow — with no separate scope flag and no page cap. For a comparison, 2–3 genuinely different options is the usual default, not a cap: add more when the user asks for specific additional options. Include only what answers the brief; leave unrelated screens, decorative detail, branding, final colors, and typography out unless they are the decision.

Every board must show:

- **Review question and limits** — what to judge, what to ignore, and what is out of scope, in the header.
- **Status** — marked as a temporary preview, visual notes only, not approved requirements.
- **Labels** — every screen and every alternative has a name; mark a recommendation when offering choices.
- **Exact proposed copy** — put the copy where it appears on the relevant screen, not in a separate list. Escape every interpolated brief or user-supplied string for its HTML text or attribute context so arbitrary copy renders as literal text or attribute data, never as tags, attributes, or script. Use clearly fictional example copy (for example `alex@example.com` and `Example Co`), and keep secrets, credentials, tokens, personal data, and sensitive data out of previews.
- **Consequential states and transitions** — show the states that change what the user sees or does (empty, validation error, loading, success, disabled, and so on as relevant) and label how one screen or step leads to the next.
- **Boundary markers** — mark what is proposed and what is out of scope.

Keep app mockups display-only and recognizable — grounded in the existing design or clearly labelled as illustrative — with the real shell, controls, visual hierarchy, functional states, and representative fictional sample data, not generic boxes. Inputs, buttons, and form samples are display-only — disabled controls or static mockups — never working product controls or authentication. The board chrome may use the Sassy palette and subtle irregular radii or doodles, but keep dark text contrast high, never rely on color alone for an error or attention label, and keep prose readable at mobile widths. No external resources, inline CSS only, optional first-party inline board-navigation JavaScript only, no framework, third-party dependency, server, app change, or behavior change.
