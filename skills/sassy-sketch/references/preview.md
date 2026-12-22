---
suite: sassy-skills
artifact: reference
---

# Preview — a temporary board

Read this before writing a board. The outcome is one current temporary HTML file under `/tmp/sassywares/scratch/`, presented in chat for feedback; the project stays untouched.

## 1. Make the temp file safely

Follow the temp rules in the `sassy-setup` skill's `references/harness.md`: the folder is `/tmp/sassywares/scratch/`, shared by every harness. Refuse a symlinked or unowned `/tmp/sassywares`, and refuse a symlinked or unowned `scratch` folder as well. Create any missing folder with `umask 077`.

Name the file for this run so it cannot collide with another: UTC timestamp, short slug from the brief, and a short random suffix, ending in `.html` — for example `20261027T101500Z-auth-flow-4f2a.html`. Reserve a new regular target safely with an exclusive create (`set -C` / O_EXCL) under `umask 077`; refuse to write through a symlink, and never overwrite an existing file or a symlinked, non-regular, or unowned target leaf. Only replace a scratch leaf when it is demonstrably the current regular, owned board this run created; otherwise create a fresh candidate with a newly reserved target.

## 2. Fill the board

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

## 3. Open and hand off

Open the file with the platform opener (`open` on macOS, `xdg-open` on Linux), or give the user the absolute path when you cannot open it. Then present, in chat:

- the absolute path;
- the review question — what to judge and what to ignore;
- the limits — what it does not show;
- a request for feedback on the displayed alternatives/states/copy.

## 4. Tweaks

Keep one current board per run. A tweak may update that scratch HTML file safely only when it is demonstrably the same regular, owned file this run created (re-check it before replacing), or create a fresh candidate scratch file with a newly reserved target; report the current absolute path again. Never write through a symlink, never overwrite any other file, and never write into the project, app, config, plans, or a durable sketch folder. The board remains visual notes; approved copy and behavior belong in the plan or chat decisions, not the HTML.
