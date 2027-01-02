#!/usr/bin/env bash
# Offline structural regression; never execute commands extracted from prose.
# Optional argument supplies an alternate init.md (e.g. a snapshot from HEAD).
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
INIT=${1:-"$ROOT/skills/starcrew-setup/references/init.md"}
python3 - "$ROOT" "$INIT" < "$ROOT/tests/installation-scope.py"
