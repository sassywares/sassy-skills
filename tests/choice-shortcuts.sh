#!/usr/bin/env bash
# Structural checks only; conversation and direct human permission UI need separate QA.
set -euo pipefail
cd "$(dirname "$0")/.."
node tests/choice-shortcuts.mjs
