---
suite: sassy-skills
artifact: reference
---

# Revise — a fresh temporary candidate

Read this only for `mode:revise` (or a plain-language request to revise an identified locked board). The outcome is one fresh temporary candidate under `/tmp/sassywares/scratch/`, in the same HTML format; the locked board and the project stay byte-for-byte untouched.

## 1. Identify the locked board and the feedback

Require both an identified saved board (`board:<path>` or a plain path) and the user's feedback on what to change. If either is missing, stop and ask. A locked board is the durable file kept earlier — never treat a temporary preview as locked or silently re-point to a newer candidate.

Read the locked board to carry forward its content, but never edit, overwrite, rename, or remove it, and never change any plan link pointing at it.

## 2. Make a separate temporary candidate

Reserve a new target under `/tmp/sassywares/scratch/` using the shared temporary-file safety in `SKILL.md`; do not reuse or overwrite the locked board's path or the previous preview's file unless it is this run's current scratch candidate. Build the candidate from `assets/board-starter.html` in the same format and with the same shared board content rules in `SKILL.md`, applying the feedback while keeping it low-fidelity and offline. Mark it as a temporary candidate — visual notes only, not approved requirements.

Do not write any project file, config, plan, or durable sketch folder. Do not keep the candidate automatically: no file lands in `artifacts.sketches`, `docs/sketches`, or anywhere else in the project.

## 3. Present without retaining

Open the candidate with the platform opener (`open` on macOS, `xdg-open` on Linux), or give the absolute path when you cannot open it. Present in chat:

- the candidate's absolute path and the locked board's unchanged path;
- what feedback it applies and what still needs judgment;
- its limits and a request for feedback;
- that the candidate stays temporary and nothing is retained automatically; the user can ask to keep it later as a new file, which must never overwrite the locked original.
