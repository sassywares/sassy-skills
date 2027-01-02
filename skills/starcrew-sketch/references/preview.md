---
generated_by: starcrew-sketch@1.0.0
suite: sassy-skills
artifact: reference
---

# Preview — a temporary board

Read this for the default preview path and for tweaks to a current temporary board. The shared temporary-file safety and board content rules are in `SKILL.md`; the project stays untouched.

## 1. Create the temp board

Reserve a new target under `/tmp/sassywares/scratch/` as `SKILL.md` describes, then build the HTML from `assets/board-starter.html` using the board content rules in `SKILL.md`. Ground the app UI first in any existing consented design, sanitized screenshot, or app components and reuse the existing design when it answers the question; otherwise make it consciously illustrative, state provenance and limits on the board, and claim no pixel match. Align compared options at the same stage, surface, frame scale, sample data, and copy unless copy is the decision, using the shared side-by-side/tabbed comparison format and progressive board-navigation script only. The brief chooses the content with no scope flag and no page cap.

## 2. Open and hand off

Open the file with the platform opener (`open` on macOS, `xdg-open` on Linux), or give the user the absolute path when you cannot open it. Then present, in chat:

- the absolute path;
- the review question — what to judge and what to ignore;
- the limits — what it does not show;
- a request for feedback on the displayed alternatives/states/copy.

## 3. Tweaks

Keep one current board per run. A tweak may update that scratch HTML file safely only when it is demonstrably the same regular, owned file this run created (re-check it before replacing), or create a fresh candidate scratch file with a newly reserved target; report the current absolute path again. Never write through a symlink, never overwrite any other file, and never write into the project, app, config, plans, or a durable sketch folder. The board remains visual notes; approved copy and behavior belong in the plan or chat decisions, not the HTML.

A preview run never writes a durable copy. Saving is a separate explicit keep request for one identified preview.
