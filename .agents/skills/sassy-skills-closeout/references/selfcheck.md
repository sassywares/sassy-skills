# Configuration self-check

The released checkout's `skills/starcrew-setup/scripts/detect.sh --root . --check`
must finish successfully with a verdict. This checks the source tree we just
released, not another installation.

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
  Resolve the reported problem separately through review. Once corrected,
  re-run the dispatcher; release is idempotent.
