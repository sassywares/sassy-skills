# generated_by: sassy-setup@0.19.0
# lib/proposal.sh — the proposed config, printed by the default mode and merged
# onto by --check and --sync.
# Sourced by detect.sh. Never sets shell options; reads the paths it set.

# --- Emit a proposal -------------------------------------------------------
# One function, two callers: the default mode prints it, and --sync/--check
# merge onto it. Everything it reads (PLANS, REPO_NAME, TOPOLOGY, DEFAULT_BRANCH,
# MIRROR_*) is computed above, before either caller runs.

emit_proposal() {
# Every key carries its meaning and its allowed values. The file is the
# documentation a teammate reads, so the comments are part of the output, not
# decoration to be stripped.

# kv KEY VALUE WIDTH COMMENT [INDENT] — prints "key: value" padded so comments
# align. WIDTH 0 means no padding.
kv() {
  local indent="${5:-  }" line
  line="$indent$1: $2"
  if [[ -n "${4:-}" && "${3:-0}" != "0" ]]; then
    printf '%-*s%s\n' "$3" "$line" "$4"
  elif [[ -n "${4:-}" ]]; then
    printf '%s  %s\n' "$line" "$4"
  else
    printf '%s\n' "$line"
  fi
}

cat <<EOF
# Sassy Skills project config — written by sassy-setup.
# Every key is optional: delete a line to fall back to the documented default.
# Guide: https://github.com/sassywares/sassy-skills/blob/main/skills/sassy-setup/references/config.md

# --- Artifacts ------------------------------------------------------------
# Where sassy writes its documents. Paths are relative to this file's folder.
artifacts:
EOF
kv plans "$PLANS" 34 '# plans and goals land here at execution'
kv sketches "$SKETCHES" 34 '# standalone kept boards only; plan boards live beside their plan'
kv solutions "$SOLUTIONS" 34 '# sassy-compound writes learnings here'
kv handbooks "$HANDBOOKS" 34 '# sassy-docs writes handbooks here'
kv concepts "$CONCEPTS" 34 '# the glossary sassy-compound maintains (a file)'
kv strategy "$STRATEGY" 34 '# the direction sassy-strategy writes (a file)'
cat <<EOF

# --- Knowledge ------------------------------------------------------------
# read: folders and files searched for prior learnings before planning or
#       debugging. Any paths; one that does not exist is skipped, not fatal.
# write: true | false — false means this project takes no learnings.
knowledge:
EOF
kv read "[$SOLUTIONS, $CONCEPTS]" 0
kv write true 34 '# true | false'

case "$TOPOLOGY" in
  repo)
    cat <<EOF

# --- Git ------------------------------------------------------------------
# repo: a remote name (this folder is the repo) | workspace (repos live below,
#       this folder is not a repo) | none (no git anywhere here).
# base_map: the base for a HEAD branch, so a PR targets the right rung.
#   "*" is ordinary work; add a rung for a branch that releases elsewhere.
git:
EOF
    kv repo "$REPO_NAME" 0
    printf '  base_map:\n'
    if [[ -n "$DEFAULT_BRANCH" ]]; then
      printf '    "*": %s   # probed — confirm this is where ordinary work branches from\n' "$DEFAULT_BRANCH"
    else
      printf '    "*": %s   # base for ordinary work; never guessed\n' "<confirm by hand>"
    fi
    printf '    # staging: main    # uncomment when a branch releases somewhere else\n'
    printf '    # release/*: main  # a family of heads, longest prefix wins\n'
    cat <<'EOF'
  # remote: owner/backup   # workspace only: the snapshot mirror
  # mirror_branch: main    # workspace only: the mirror's branch

# workspace only: each nested repo folder -> the base its PRs target
# repos:
#   fe: dev
EOF
    ;;
  workspace)
    cat <<EOF

# --- Git ------------------------------------------------------------------
# repo: workspace means repos live below and this folder is not a repo.
# remote: the snapshot mirror (GitHub owner/name or URL), required here.
# mirror_branch: the branch the mirror pushes to. Not a PR base — nested repos
#   carry their own, and a workspace has no branches of its own.
git:
EOF
    kv repo workspace 0
    kv remote "${MIRROR_REMOTE:-<set the snapshot mirror, owner/name or URL>}" 0
    kv mirror_branch "$MIRROR_BRANCH" 0
    cat <<'EOF'

# --- Repos ----------------------------------------------------------------
# Every nested repo -> the base its PRs target. A touched repo missing here is
# a question, never a default.
repos:
EOF
    any=0
    while IFS= read -r name; do
      [[ -n "$name" ]] || continue
      base="$(detect_base "$ROOT/$name")"
      if [[ -n "$base" ]]; then
        kv "$name" "$base" 34 '# probed — confirm the PR base'
      else
        kv "$name" "<confirm>" 34 '# base unknown; confirm by hand'
      fi
      any=1
    done < <(nested_repos)
    (( any )) || printf '  # no nested repos found\n'
    ;;
  *)
    cat <<EOF

# --- Git ------------------------------------------------------------------
# repo: none means this folder is deliberately outside git: commit, PR, and
#       babysit refuse here, and work still leaves its changes on disk.
git:
EOF
    kv repo none 0
    ;;
esac

cat <<'EOF'

# --- Commit ---------------------------------------------------------------
# current: commit on the checked-out branch, even on a base branch, then push
#          it to its upstream. No PR: pr.* and hooks.pr are ignored; hooks.push runs.
# new: never commit on a base branch — sassy-work and sassy-debug
#      cut a branch at the start of the run and stay on it.
commit:
EOF
kv branch new 34 '# current | new'
cat <<'EOF'

# --- Pull requests --------------------------------------------------------
pr:
EOF
kv babysit true 24 '# true | false — babysit the PR this run opened'
kv merge false 24 '# true = merge every babysat PR here'
kv delete_branch false 24 '# true | false — delete the head branch once merged'
cat <<'EOF'

# --- Hooks ----------------------------------------------------------------
# Project steps injected before work, into the PR pipeline, after a push under
# commit.branch: current, or around a goal. Keyed by
# the branch — the branch the PR comes from, never the one it targets — or by the
# goal folder's full name (staged or landed) for hooks.goal. `"*"` is the default; a name overrides per point, and
# `release/*` matches a family. Each entry is `<skill> <args…>`, resolved at
# .agents/skills/<name>/SKILL.md; args are passed to the skill verbatim. Declared
# order, one worker each, missing skill fails closed.
hooks:
  pr:
    "*":
EOF
kv before_create '[]' 30 '# after the commit, before the PR opens' '      '
kv after_create '[]' 30 '# the PR was just created' '      '
kv before_merge '[]' 30 '# this run is about to merge' '      '
kv after_merge '[]' 30 '# this run observed the merge' '      '
cat <<'EOF'
    # staging:            # per-point override for one head branch
    #   before_create: []
    # release/*:          # a family of heads
    #   after_merge: [notify mode:auto]
  work:                 # keyed by the resolved branch
    "*":
EOF
kv before_start '[]' 30 '# sassy-work: after branch resolution, before the first cycle' '      '
cat <<'EOF'
  goal:                 # keyed by the goal folder's name (staged or landed)
    "*":
EOF
kv before_slice '[]' 30 '# sassy-goal mode:next: after the previous slice merges' '      '
kv after_close '[]' 30 '# sassy-goal mode:close: after the status is persisted' '      '
cat <<'EOF'
    # migration-v2:       # one goal folder, by full name
    #   before_slice: [db-migrate mode:auto]
  # push:                 # commit.branch: current only; keyed by the pushed branch
  #   "*":
  #     after_push: []
EOF
cat <<'EOF'

# --- Worktrees ------------------------------------------------------------
# Parallel or multi-repo work without switching the primary checkouts.
# enabled: true lets a run offer a checkout instead of working here — it asks,
# and stays here unless the answer is yes. It needs commit.branch: new, because
# `current` never cuts a branch. In a repo the built-in scripts in
# .sassywares/worktree/ own one checkout per branch. In a workspace the built-in
# scripts in .sassywares/workspace/worktree/ create one selective workspace for
# a shared feature branch: working repos branch from each repo's resolved base,
# supporting repos are detached at theirs, and unrelated repos are omitted.
# create: and remove: name this project's own lifecycle scripts.
#
# Workspace-only extras (ignored in a repo or none topology):
#   groups: reusable dependency groups, each an inline list of repos in repos:
#   copy: approved nonsecret root files/dirs to copy into each workspace with a
#         baseline; repositories, secrets, runtime state, and generated files
#         are never copied. Paths are relative to the primary workspace.
worktrees:
EOF
kv enabled false 34 '# true = a run may offer its own checkout'
kv prune false 34 "# true = remove this run's checkout after a merged PR and its after_merge hooks"
kv dir '~/.sassywares/worktrees' 34 '# parent of the per-repo folder; ~ is allowed'
if [[ "$TOPOLOGY" == "workspace" ]]; then
  cat <<'EOF'
  # create: scripts/workspace-worktrees/create   # this workspace's lifecycle wrapper
  # remove: scripts/workspace-worktrees/remove   # this workspace's teardown seam
  # start: scripts/workspace-worktrees/start     # project-owned runtime start (separate from create)
  # stop: scripts/workspace-worktrees/stop       # project-owned runtime stop (separate from remove)
  # groups:
  #   core: [api, web]            # confirmed reusable dependency group
  # copy: [AGENTS.md, docs/plans] # approved root files; never secrets/repos/runtime
EOF
else
  cat <<'EOF'
  # create: scripts/worktrees/create   # this project's own; runs before and after git
  # remove: scripts/worktrees/remove   # this project's own; stop, then dispose
EOF
fi
cat <<'EOF'

# --- Dogfood --------------------------------------------------------------
# Agent QA: a stored procedure that proves a change works in the running
# product. This block only points at it — commands live in the recipe, because
# a copy here would duplicate the manifest and could not express step order.
# The recipe ends each section in a `Prove it:` step whose exit code is the
# verdict. enabled: true lets a plan write Mode: Auto QA rows, but only for a
# section that actually has one.
dogfood:
EOF
kv enabled false 42 '# true = plan writes Auto QA rows; false = all Manual'
if [[ "$TOPOLOGY" == "workspace" ]]; then
  # A workspace declares one recipe per repo, keyed by `repos:` — the single
  # `recipe:` key is a repo-topology form and is drift here. The map is shown as
  # a commented example rather than a guessed entry: a path nobody wrote would
  # be a note today and drift the moment dogfood is turned on.
  printf '  # recipes:                          # workspace only: one recipe per repo; false = deliberately not dogfooded\n'
  # Propose the keys `--check` validates: `repos:` when the config has one, and
  # the disk only when it does not (a fresh setup). A key from a folder the
  # config never lists would be drift the moment it is uncommented.
  dg_any=0
  if [[ -n "$CONFIG" && -f "$CONFIG" ]] && [[ -n "$(repo_names)" ]]; then
    while IFS= read -r name; do
      [[ -n "$name" ]] || continue
      printf '  #   %s: docs/dogfood/%s.md\n' "$name" "$name"
      dg_any=1
    done < <(repo_names)
  else
    while IFS= read -r name; do
      [[ -n "$name" ]] || continue
      printf '  #   %s: docs/dogfood/%s.md\n' "$name" "$name"
      dg_any=1
    done < <(nested_repos)
  fi
  (( dg_any )) || printf '  #   <repo>: docs/dogfood/<repo>.md\n'
else
  kv recipe docs/dogfood.md 42 '# the procedure; sassy-dogfood writes it'
fi
kv reports .sassywares/dogfood/reports 42 '# run output; must stay gitignored'
kv timeout 900 42 '# seconds for the whole procedure'
kv keep 10 42 '# runs kept per repo; a green run prunes the oldest'
cat <<'EOF'

# --- Tickets --------------------------------------------------------------
# Optional: this project's tracker and per-operation overrides. A tracker name
# lets a run offer existing/create/skip when no ticket is supplied; without one,
# only a ticket the user brings starts ticket work. Operations are read, search,
# create, comment, and upload.
#
# An operation override is one of two first-class forms, chosen per operation:
#   skill:<project-skill> [args…]   a skill in the project's .agents/skills/
#   script:<relative-path>          one executable file inside the project
#
# A configured override is authoritative: a missing or unusable one stops that
# operation instead of falling back to generic tools. Never put a credential
# here. To set this block up for the tracker you already use, run the
# sassy-ticket skill with mode:config — it shows the change before writing.
# See references/tickets.md for the operation contract.
# tickets:
#   tracker: <the tracker this project uses>
#   operations:
#     read: skill:<project-ticket-skill> read       # project skill: name + args
#     search: script:<path/to/tickets> search       # or one executable file
#     create: skill:<project-ticket-skill> create   # either form, per operation

EOF
}
