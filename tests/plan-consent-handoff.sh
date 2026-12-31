#!/usr/bin/env bash
# Offline structural regression checks; no harness execution.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
PLAN="$ROOT/skills/starcrew-plan/SKILL.md"
HANDOFF="$ROOT/skills/starcrew-handoff/references/write.md"
require() { grep -Fq -- "$2" "$1" || { printf 'missing in %s: %s\n' "$1" "$2" >&2; exit 1; }; }
reject() { if grep -Fq -- "$2" "$1"; then printf 'unexpected in %s: %s\n' "$1" "$2" >&2; exit 1; fi; }
require "$PLAN" 'If there is no explicit pick, including unattended execution'
require "$PLAN" 'preserve the confirmed plan and pending options; do not start work or commit'
reject "$PLAN" 'take option 2 and say so'
require "$PLAN" 'every branch you resolved without the user is recorded as an assumption, never as a decision'
# Check the continuation instruction itself, not a particular introductory phrase.
# Also exercise the guard against missing ship preservation and selector-only variants.
python3 - "$HANDOFF" <<'PY'
import re
import sys
from pathlib import Path

text = Path(sys.argv[1]).read_text()

def valid(text):
    bullets = re.findall(r'^\s*- .*$', text, re.M)
    continuations = [b for b in bullets if 'starcrew-work' in b and 'phase:<n>' in b]
    if len(continuations) != 1:
        return False
    line = continuations[0]
    if not re.search(r'starcrew-work\s+<plan>\s+mode:phase\s+phase:<n>', line):
        return False
    if not re.search(r'Preserve an explicitly requested ship\s*\(`mode:ship`\)', line):
        return False
    # Every inline starcrew-work invocation with a phase selector must specify
    # the stopping mode, regardless of the prose introducing it.
    for command in re.findall(r'`([^`]*starcrew-work\b[^`]*)`', text):
        if re.search(r'\bphase:<n>', command) and not re.search(r'\bmode:phase\b', command):
            return False
    return True

if not valid(text):
    sys.exit('invalid one-phase or explicit-ship continuation contract')
mutations = {
    'missing ship mode': text.replace('`mode:ship`', '`ship`'),
    'selector-only continuation': text.replace('mode:phase phase:<n>', 'phase:<n>'),
    'differently worded selector-only instruction': text + '\nUse `starcrew-work <plan> phase:<n>` to continue.\n',
}
for name, mutated in mutations.items():
    if mutated == text or valid(mutated):
        sys.exit(f'mutation escaped: {name}')
    print(f'mutation rejected: {name}')
PY
require "$HANDOFF" 'check availability in the running harness'
require "$HANDOFF" 'never execute the continuation automatically'
printf '%s\n' 'plan-consent-handoff: structural checks passed'
