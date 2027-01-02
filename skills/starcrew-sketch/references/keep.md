---
generated_by: starcrew-sketch@1.0.0
suite: sassy-skills
artifact: reference
---

# Keep — save one reviewed standalone board

Read this only for `mode:keep` (or a plain-language request to keep an identified preview) when no `plan:<path>` and no calling plan is associated. A plan-associated keep belongs to `references/plan-keep.md` and never saves at this standalone destination. The outcome is one new immutable HTML file in the project's standalone sketches folder, or a refusal that leaves everything unchanged.

## 1. Confirm what is being kept

- **Identified preview.** Require the path of the specific temporary preview the user reviewed — from the current run or supplied in the request. If no path is identified, stop and ask which preview. Never keep the wrong iteration or a board nobody saw.
- **Explicit permission.** The user's keep request or `mode:keep` with that preview is permission to save it. Do not infer keep from feedback, a preview run, or a revision. If permission is not explicit, ask first.
- **One version only.** Keep only the chosen preview; do not also save older or revised candidates.

## 2. Resolve and save safely

Resolve the intended project from the working directory/session before writing, using `--context sketch`; pass the same start and scope to `keep`. If the intended project is ambiguous, ask which project root instead of guessing. The standalone destination is `artifacts.sketches` from that config, default `docs/sketches`; setup, check, preview, and revise never create that folder — only this keep write may create it when missing.

Run the skill's `scripts/keep` with the identified preview path and, when the user gave a `name:<file.html>` token, that name; pass `--root <project-root>` only when the resolved project root needs to be stated explicitly:

```bash
bash <this-skill>/scripts/keep [--root <project-root>] [--scope project|workspace] [--name <file.html>] <preview.html>
```

The script enforces the write boundary: it resolves the project root and config, accepts only a relative in-project destination, rejects absolute, `~`, escaping, dot, symlinked, or non-directory destination paths and symlinked or unreadable previews, never overwrites an existing file, and prints the absolute saved path on success. Do not copy the board by hand or bypass the script.

**Refuse on any unsafe result.** If the script refuses (exit 3: unsafe path, symlink, collision, bad preview, or failed write), stop and report why. Never fall back to another folder, silently rename, overwrite, or strip a path to make it fit. On a collision, ask for a different `name:` if the user wants a separate copy; do not replace the existing file.

## 3. Report and lock

Report the saved absolute path and that the board is now locked and immutable. It is a visual aid only, not approved requirements, and saving it does not update any plan link. A later revision starts from this locked board but is only a temporary candidate until separately kept in a new file. If the user then wants this standalone board associated with a plan, that is a separate plan-linked keep beside the plan and a `starcrew-plan` write — never a silent move or link edit.
