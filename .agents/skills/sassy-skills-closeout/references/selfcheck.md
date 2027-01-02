# Configuration self-check

The base checkout's `skills/starcrew-setup/scripts/detect.sh --root . --check`
must finish successfully with a verdict, even when there was nothing to
release. This checks the source tree, not an installation or npm publication.

- Report drift verbatim. A missing module, nonzero exit or missing verdict
  is also a failure, even without a drift line.
- A `template` action, including from a legacy detector, stops close-out.
  The former auto-fill no longer applies: current sync preserves existing
  YAML and old sync could pin inherited defaults. Review the finding in a
  separate approved PR: correct an obsolete detector or add only genuinely
  required local settings. Recheck before retrying.
- Other actions are nonblocking. This repository intentionally keeps no
  routing block in `AGENTS.md`. Omitted settings inherit.
- Never run a sync, edit the checkout, commit, push, or undo a tag here.
  Resolve the reported problem separately through review. Confirm the
  release outcome and obtain recovery approval before retrying close-out;
  a failed check does not mean a tag push failed. Revalidate the
  [publication preflight](release.md#publication-preflight) before resuming
  a release-producing hook.
