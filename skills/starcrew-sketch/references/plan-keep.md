---
generated_by: starcrew-sketch@1.0.0
suite: sassy-skills
artifact: reference
---

# Plan keep — save a board beside its plan

Read this only for `mode:keep` when the request names `plan:<path>` or a calling `starcrew-plan` supplied the plan. The outcome is one new immutable HTML file at the actual plan's `sketches/<file>.html`, plus the relative link for `starcrew-plan` to record; this path never edits `plan.md`.

## 1. Confirm the preview, permission, and plan

- **Identified preview, explicit permission, one version.** Same gates as standalone keep: require the path of the reviewed preview, the user's explicit permission to save that version, and save only that one. Never infer keep from feedback or a preview.
- **Resolve the plan read-only** per the `starcrew-setup` skill's `references/plan-resolution.md`. Resolve directory, explicit file, and bare `<type>-<slug>` inputs there: a directory yields `<dir>/plan.md`; an explicit `plan.md` yields its plan directory; a bare name searches the project store and `artifacts.plans` (asking if both match); a flat v1 `<type>-<slug>.md` has no plan directory. Reading a plan never migrates it, edits it, or opens a revision.
- **A non-resolving or cross-project explicit plan is a stop.** If `plan:<path>` or the calling plan does not resolve, is a v1 flat plan with no plan directory, or is an explicit staged path for another project, stop and report why. Never fall back to the standalone destination, never create a plan, and never save the board somewhere else. Only a request with no supplied or calling plan takes the standalone `references/keep.md` path.

## 2. Save beside the actual plan safely

The destination is the resolved plan's own directory, wherever that plan currently lives:

- a staged plan stays in the private project store and gets `<staged-plan-directory>/sketches/`; landing later transfers the whole plan directory, so no separate sketch transfer exists;
- a landed repo plan gets `<repo-plan-directory>/sketches/`;
- a goal slice plan gets `<slice-plan-directory>/sketches/` beside that slice's `plan.md`, not the goal folder root.

Run the skill's `scripts/keep` with `--plan` and the already-resolved `<plan-dir>/plan.md` file (and `--name <file.html>` when the user supplied a name):

```bash
bash <this-skill>/scripts/keep --plan <resolved-plan.md> [--name <safe-slug>.html] <preview.html>
```

The script accepts only that resolved v2 `plan.md` file — prose resolution above owns directory, file, and bare inputs — and clearly refuses any non-`plan.md` argument with no standalone fallback. It does not inspect or migrate shapes, accepts only the plan's own `sketches/` destination, rejects a symlink or non-directory component, a symlinked or non-regular plan file, a bad preview, and any collision, and never overwrites an existing board. In plan mode the file name is a safe portable Markdown target: letters, digits, `-` or `_`, ending in `.html` (use the preview's own name when it fits, or pass a safe `--name`); anything else is refused. It prints the absolute saved path. Do not copy the board by hand or bypass the script. `artifacts.sketches` is the standalone destination only and plays no part in a plan-linked keep.

**Refuse on any unsafe result.** If the script refuses (exit 3), stop and report why. Never fall back to the standalone folder, silently rename, overwrite, or strip a path to make it fit.

## 3. Hand the relative link to the plan writer

Compute the relative link from `plan.md` to the saved file: `sketches/<filename>` — never an absolute path and never `artifacts.sketches`. Report the saved absolute path, the relative link, and that the board is locked and immutable.

**`starcrew-sketch` never edits `plan.md` or its revisions.** Only `starcrew-plan` records the link:

- called by `starcrew-plan`, return the saved path and relative link to the caller so the plan writer records it;
- invoked directly with `plan:<path>`, load `starcrew-plan` with the resolved `plan.md` and the saved relative link through that plan's own state:
  - `draft` → resume drafting, where the normal draft ledger append records the link;
  - `active` with no sketch reference and a reference-only attachment → the exact entry `starcrew-plan <resolved plan.md> mode:attach-sketch sketch:<relative-link>`, which validates the confirmed safe relative link and plan state, appends only the optional `## Sketches` heading/link and `updated`, and changes no revision, phase, status, or code;
  - `done`, an active plan that already has a sketch reference, or real feedback → `starcrew-plan <resolved plan.md> mode:revise` with the user's words/proposal; advancing the link or changing approved requirements is a normal plan revision quoting the old link and old requirements (a link-only revision is plan-only, no implementation or QA).

Never use the first-attachment entry for a later link or real feedback. The original board file remains byte-for-byte at its original path. Exact approved copy and behavior live in the plan text; the board is an optional visual aid, never a requirement source or build input. Saving and handing off the link never commits, runs QA, or changes app code.
