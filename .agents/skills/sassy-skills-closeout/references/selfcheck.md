# selfcheck

The second close-out step. This repo is the suite's source of truth, so its own
`.sassywares/config.yaml` must show every block, comment, and example the suite
documents. The step runs `detect.sh --check` and, on the `template` action only,
merges the template and commits just that.

## Hard rules

- **Never rewrite a value the check accepts.** The sync only adds what the file
  lacks; a value — and its same-line trailing comment — that `--check` accepts
  stays byte for byte. `commit.branch: new`, `pr.merge: true`, and any
  `"*": main  # confirmed: …` line are the project's decisions, not drift.
- **`drift:` is never merged over.** A `drift:` line is a key or value the check
  cannot accept — the project's decision, or a schema the suite changed. Report
  it verbatim and stop. `--sync --write` must not run over it, with or without a
  `template` action in the same output.
- **`--no-agents` is load-bearing.** This repo's `AGENTS.md` deliberately
  carries no routing block, so `--check` reports one `action: agents-md` on
  every run. That action is a nonblocking observation, not a failure — only a
  `drift:` line or a surviving `template` action stops the step — and an
  unscoped sync would append a block this repo does not want.
- **Commit only what the sync changed.** `git commit -- <paths>`, never
  `git add -A`. Anything else dirty is reported and left alone.
- **Never force.** A non-fast-forward push is a stop-and-report.

## By hand

From the base checkout the close-out resolved:

```bash
bash skills/sassy-setup/scripts/detect.sh --root . --check
# only with no drift: line, and only on a template: action:
bash skills/sassy-setup/scripts/detect.sh --root . --sync --write --no-agents
bash skills/sassy-setup/scripts/detect.sh --root . --check      # the action must be gone
git commit -m 'chore: sync config template' -- <the paths the sync changed>
git push origin <base>
```

Then confirm what the release will see: `.sassywares/` is in `bin/release-ignore`,
so a config-only commit bumps nothing. If the diff touched anything outside
`.sassywares/`, say so loudly.

## When it stops

| How it stops | What to do |
|---|---|
| `drift:` lines | relay them verbatim; that is the whole report. Real drift is not this step's to fix |
| `action: agents-md` | expected here: this repo keeps no routing block. It is not a failure and never stops the step |
| the `template` action survived the merge | report both check outputs and stop without committing |
| the merge introduced a `drift:` line | report both outputs; a suite schema change is the cause, not the project |
| unexpected changes in the base checkout | report the paths, commit or stash nothing, stop |
| a rejected push | report verbatim; never force |
