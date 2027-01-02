#!/usr/bin/env bash
# Offline reference checks; --scaffold prepares a disposable repo for harness QA.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd -P) || exit 1
source "$ROOT/tests/runtime-user-fixture.sh" --fixture-only plan-staging || exit 1

# The scaffold's config is written from one place so the assertion below proves
# the exact shape the QA fixture ships, not a copy that can drift from it.
write_fixture_config() {
  local project=$1 root=$2
  printf 'artifacts:\n  plans: docs/plans\ngit:\n  repo: origin\n  base_map:\n    "*": main\ncommit:\n  branch: new\nworktrees:\n  enabled: true\n  dir: %s/worktrees\n' "$root" > "$project/.sassywares/config.yaml"
}

if [[ ${1:-} == --scaffold ]]; then
  [[ $# == 2 && ! -e $2 ]] || { echo 'usage: tests/plan-staging.sh --scaffold <new dir>' >&2; exit 2; }
  mkdir -p "$2"
  FIXTURE=$(cd "$2" && pwd -P)
  git init -q --bare --initial-branch=main "$FIXTURE/origin.git"
  git init -q --initial-branch=main "$FIXTURE/project"
  mkdir -p "$FIXTURE/home" "$FIXTURE/project/.sassywares"
  cd "$FIXTURE/project"
  git config user.name Fixture
  git config user.email fixture@example.invalid
  git remote add origin "$FIXTURE/origin.git"
  cp -R "$ROOT/skills/starcrew-setup/assets/worktree" .sassywares/worktree
  write_fixture_config "$FIXTURE/project" "$FIXTURE"
  printf '# Fixture\n' > README.md
  git add README.md .sassywares
  git commit -qm 'chore: initialize fixture'
  git push -qu origin main
  git remote set-head origin main
  mkdir -p docs/plans/feat-old-plan
  printf '# Existing uncommitted plan\n' > docs/plans/feat-old-plan/plan.md
  cp docs/plans/feat-old-plan/plan.md "$FIXTURE/old-plan.md"
  printf 'Fixture checkout: %s/project\nUse an isolated HOME: %s/home\n' "$FIXTURE" "$FIXTURE"
  printf '%s\n' 'Harness cases (use the working-copy skills, no tracker or real remote):' \
    '1. Start a simple plan in the project checkout. Check it opens under HOME/.sassywares/plans/project/, changes draft -> active there, and no new repo file appears.' \
    '2. Run the plan phase on a new worktree. Check the linked checkout resolves the same named project store. Pause before implementation: the plan and any revisions landed only in the worktree, the private copy is gone, and the old plan in main is byte-identical.' \
    '3. Repeat with a second plan using branch:current on main. Check no new ref was cut and only the second plan lands under main.' \
    '4. Stage a two-slice goal and use mode:next. Check no goal or slice appears in main until starcrew-work lands both with their relative links on the first slice branch. Complete and merge the first slice into the local bare origin.' \
    '5. From the fresh base, plan slice two: the repo goal remains byte-identical. Start that slice and check only its directory and the Planned goal update land; the earlier slice and revisions stay intact. Repeat with a changed goal or conflicting destination and verify there is no overwrite or loss of staging.'
  exit
fi
[[ $# == 0 ]] || { echo 'unknown argument' >&2; exit 2; }

# The scaffold's config must pass the real check. Build its exact shape in a
# throwaway repo with a bare origin, then assert detect.sh --check exits clean:
# no drift, and the verdict says the config matches the tree. This is what fails
# if a bare `topology:` key or a missing git.base_map creeps back in.
FIXTURE=$fixture_root
git init -q --bare --initial-branch=main "$FIXTURE/origin.git"
git init -q --initial-branch=main "$FIXTURE/project"
mkdir -p "$FIXTURE/project/.sassywares" "$FIXTURE/worktrees"
cp -R "$ROOT/skills/starcrew-setup/assets/worktree" "$FIXTURE/project/.sassywares/worktree"
write_fixture_config "$FIXTURE/project" "$FIXTURE"
git -C "$FIXTURE/project" remote add origin "$FIXTURE/origin.git"
check_rc=0
check_out=$(bash "$ROOT/skills/starcrew-setup/scripts/detect.sh" --root "$FIXTURE/project" --check 2>&1) || check_rc=$?
if [[ $check_rc != 0 ]] ||
   printf '%s\n' "$check_out" | grep -q 'drift:' ||
   ! printf '%s\n' "$check_out" | grep -q 'config matches the tree'; then
  printf 'scaffold config is not clean (exit %s):\n%s\n' "$check_rc" "$check_out" >&2
  exit 1
fi

# Dispatch and lifecycle assertions guard against reintroducing the old write path.
must_contain() {
  grep -Fq -- "$2" "$ROOT/$1" || { printf '%s missing %s\n' "$1" "$2" >&2; exit 1; }
}
must_contain skills/starcrew-plan/SKILL.md 'create its staged directory with `plan.md`'
must_contain skills/starcrew-goal/references/write.md 'create staged `<type>-<slug>/goal.md`'
must_contain skills/starcrew-goal/references/next.md 'Mark it `Planned` in the staged goal only.'
must_contain skills/starcrew-setup/references/plan-resolution.md 'in both the project store and `artifacts.plans`'
# The primary checkout's directory name comes from the verified logical root,
# never from the name or editable metadata of a linked checkout.
must_contain skills/starcrew-setup/references/plan-staging.md 'Use the basename of the runtime’s verified `logicalRoot` from `--context plan` or `--context goal`'
must_contain skills/starcrew-setup/references/plan-staging.md 'Linked and managed checkouts therefore use the same folder; never infer a primary from editable metadata'
must_contain skills/starcrew-setup/references/plan-staging.md 'the canonical absolute Git common directory for a repo, or the physical project root for other projects'
must_contain skills/starcrew-setup/references/plan-staging.md 'require that marker to be a plain, owned file and to match exactly'
must_contain skills/starcrew-setup/references/plan-staging.md 'exactly match `.goal-base`'
must_contain skills/starcrew-setup/references/plan-staging.md 'Existing repo plans and goals are not swept, relocated, or deleted'
must_contain skills/starcrew-setup/references/plan-staging.md 'This includes `commit-here`'
must_contain skills/starcrew-setup/references/plan-staging.md 'new absolute plan path'
must_contain docs/reference.md '1. Done for now — ~/.sassywares/plans/<project>/<type>-<slug>/plan.md'
must_contain docs/reference.md 'E["~/.sassywares/plans/<project>/<type>-<slug>/plan.md"]'
must_contain docs/concepts.md '## Project store'
must_contain skills/starcrew-goal/references/goal-format.md '<project store or artifacts.plans>/<type>-<slug>/'
must_contain skills/starcrew-work/SKILL.md 'open a one-phase plan through `starcrew-plan` in the project store'
must_contain skills/starcrew-setup/references/plan-staging.md 'A deliberate write to a flat v1 plan still follows the existing shape migration'
must_contain skills/starcrew-setup/assets/agents-md.md '<!-- sassywares:skills v7 -->'
must_contain skills/starcrew-setup/assets/agents-md.md 'staged privately under'
must_contain skills/starcrew-setup/assets/agents-md.md '`~/.sassywares/plans/<project>/` as `<type>-<slug>/plan.md`'
must_contain skills/starcrew-setup/assets/agents-md.md 'lands under `{{artifacts.plans}}` when work'
must_contain skills/starcrew-setup/assets/sassywares-readme.md "keyed by the goal folder's full name — \`<type>-<slug>\`, staged or landed —"
# The repository's short setup note now points to the canonical hook contract.
must_contain .sassywares/README.md 'config.md'
must_contain skills/starcrew-setup/references/config.md "keyed by the goal folder's full name, \`<type>-<slug>\`, staged or landed (see Goal hooks)"
must_contain skills/starcrew-setup/references/config.md "keyed by the goal folder's full name, \`<type>-<slug>\`, staged or"
must_contain skills/starcrew-setup/references/config.md 'exact folder name, the longest matching family'
# The minimal proposal no longer templates hooks. Check the actual output,
# not the retired inline example in the shell bridge.
proposal=$(bash "$ROOT/skills/starcrew-setup/scripts/detect.sh" --root "$FIXTURE/project")
if [[ -z $proposal ]] || grep -Eiq 'hooks\.goal|(^|[[:space:]{])goal[[:space:]]*:' <<< "$proposal"; then
  printf 'expected a minimal proposal without generated goal hooks:\n%s\n' "$proposal" >&2
  exit 1
fi
must_contain docs/configuration.md "keyed by the goal folder's name (staged or landed), not a branch"
must_contain skills/starcrew-setup/references/init.md "keyed by the goal folder's full name, \`<type>-<slug>\`, staged or landed"
must_contain skills/starcrew-plan/references/plan-format.md 'an existing delivered v2 or v1 plan, with a v1 plan following the explicit migration'
must_contain skills/starcrew-goal/references/check.md 'only a landed goal has a shipped slice to check'
must_contain skills/starcrew-goal/references/close.md 'only a landed goal can be closed'
must_contain skills/starcrew-goal/SKILL.md 'hooks.goal.<goal-folder>'
must_contain skills/starcrew-goal/references/next.md 'hooks.goal.<goal-folder>.before_slice'
must_contain skills/starcrew-goal/references/close.md 'hooks.goal.<goal-folder>.after_close'
must_contain skills/starcrew-setup/references/config.md 'it takes the goal folder'\''s full name,'
if grep -Fq 'hooks.goal.<slug>' "$ROOT/.sassywares/README.md" ||
   grep -Fq 'hooks.goal.<slug>' "$ROOT/skills/starcrew-goal/SKILL.md" ||
   grep -Fq 'hooks.goal.<slug>' "$ROOT/skills/starcrew-goal/references/next.md" ||
   grep -Fq 'hooks.goal.<slug>' "$ROOT/skills/starcrew-goal/references/close.md"; then
  printf '%s\n' 'goal hooks are documented by bare slug, not the full folder name' >&2
  exit 1
fi
if grep -Fq 'open `artifacts.plans/<type>-<slug>/plan.md`' "$ROOT/skills/starcrew-work/SKILL.md" ||
   grep -Fq '1. Done for now — docs/plans/' "$ROOT/README.md" ||
   grep -Fq '1. Done for now — docs/plans/' "$ROOT/docs/reference.md" ||
   grep -Fq 'A plan under `docs/plans/`' "$ROOT/docs/concepts.md"; then
  printf '%s\n' 'stale repo-first planning path found' >&2
  exit 1
fi
awk '/^2\. \*\*Re-read the ticket, then resolve the branch/ { branch = NR }
     /\*\*Land or rebind the plan once, before the cycle\./ { land = NR }
     /^3\. \*\*(Schedule already-open revisions, then run the phase cycle|Run the cycle)\./ && !cycle { cycle = NR }
     END {
       if (!(branch && land && cycle && branch < land && land < cycle)) {
         printf "plan-staging: starcrew-work order failed: branch=%s land=%s scheduling/cycle=%s (need branch < land < scheduling/cycle)\n", (branch ? branch : "missing"), (land ? land : "missing"), (cycle ? cycle : "missing") > "/dev/stderr"
         exit 1
       }
     }' "$ROOT/skills/starcrew-work/SKILL.md"
printf '%s\n' 'plan-staging: reference checks passed'
