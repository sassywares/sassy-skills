#!/bin/bash
# Disposable simulations of README migration and recovery; not native dispatch.
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
TMP=$(mktemp -d "${TMPDIR:-/tmp}/agent-migration.XXXXXXXX")
trap 'rm -rf "$TMP"' EXIT
TMP=$(cd "$TMP" && pwd -P)

for shape in checkout package; do
  base="$TMP/$shape"
  target="$base/home/agents"
  backup="$base/private-backup"
  case "$shape" in
    checkout) old="$base/legacy-checkout/pi" ;;
    package) old="$base/node_modules/@sassywares/agents/pi" ;;
  esac
  mkdir -p "$target" "$backup" "$old"
  for role in scout worker reviewer simplifier validator; do
    printf 'legacy %s\n' "$role" > "$old/$role.md"
  done
  # Include both absolute and parent-relative installer link shapes.
  ln -s "$old/scout.md" "$target/scout.md"
  relative=$(python3 -c 'import os,sys; print(os.path.relpath(sys.argv[1], sys.argv[2]))' "$old/worker.md" "$target")
  ln -s "$relative" "$target/worker.md"
  printf 'custom reviewer\n' > "$target/reviewer.md"
  printf 'model: user-choice\n' > "$base/choice"
  cp "$target/reviewer.md" "$base/custom.before"
  cp "$base/choice" "$base/choice.before"

  # Identify and record the actual link text before moving only verified links.
  for role in scout worker; do
    link="$target/$role.md"
    [ -L "$link" ]
    text=$(readlink "$link")
    resolved=$(cd "$(dirname "$link")" && cd "$(dirname "$text")" && pwd -P)/$(basename "$text")
    [ "$resolved" = "$old/$role.md" ]
    printf '%s\n%s\n' "$link" "$text" > "$backup/$role.record"
    [ ! -e "$backup/$role.md" ] && [ ! -L "$backup/$role.md" ]
    mv "$link" "$backup/$role.md"
  done
  # Simulate an approved missing-only native creation, not Setup itself.
  for role in scout worker reviewer simplifier validator; do
    destination="$target/$role.md"
    if [ ! -e "$destination" ] && [ ! -L "$destination" ]; then
      (set -C; cp "$ROOT/skills/starcrew-setup/assets/roles/$role.md" "$destination")
    fi
  done
  mv "$old" "$old.offline"
  for role in scout worker simplifier validator; do
    [ -f "$target/$role.md" ] && [ ! -L "$target/$role.md" ]
    cmp "$ROOT/skills/starcrew-setup/assets/roles/$role.md" "$target/$role.md"
  done
  cmp "$base/custom.before" "$target/reviewer.md"
  cmp "$base/choice.before" "$base/choice"
  [ -L "$backup/scout.md" ] && [ -L "$backup/worker.md" ]
  echo "$shape: legacy links set aside; missing roles created; custom role and choice preserved; old source offline"

  # Simulate an interrupted partial trial, with a replacement occupying one slot.
  # Only the verified trial-created worker is approved for being set aside.
  mv "$old.offline" "$old"
  printf 'unrelated bytes\n' > "$target/unrelated"
  cp "$target/unrelated" "$base/unrelated.before"
  mv "$target/scout.md" "$base/trial-scout"
  printf 'replacement to preserve\n' > "$target/scout.md"
  cp "$target/scout.md" "$base/replacement.before"
  cmp "$ROOT/skills/starcrew-setup/assets/roles/worker.md" "$target/worker.md"
  mv "$target/worker.md" "$base/trial-worker"

  # ln -s is exclusive: an occupied slot must fail without altering either side.
  scout_text=$(readlink "$backup/scout.md")
  if ln -s "$scout_text" "$target/scout.md" 2> "$base/refusal"; then
    echo "$shape: occupied destination unexpectedly accepted restore" >&2
    exit 1
  fi
  [ -s "$base/refusal" ]
  cmp "$base/replacement.before" "$target/scout.md"
  [ -L "$backup/scout.md" ] && [ "$(readlink "$backup/scout.md")" = "$scout_text" ]

  # Resolve the conflict without deleting the replacement; restore both links
  # exclusively at their recorded original parents and verify readable targets.
  mv "$target/scout.md" "$base/replacement.saved"
  for role in scout worker; do
    link=$(head -n 1 "$backup/$role.record")
    text=$(tail -n 1 "$backup/$role.record")
    [ "$link" = "$target/$role.md" ]
    [ "$(readlink "$backup/$role.md")" = "$text" ]
    ln -s "$text" "$link"
    [ "$(readlink "$link")" = "$text" ]
    [ -r "$link" ]
    cmp "$old/$role.md" "$link"
  done
  cmp "$base/replacement.before" "$base/replacement.saved"
  cmp "$base/custom.before" "$target/reviewer.md"
  cmp "$base/choice.before" "$base/choice"
  cmp "$base/unrelated.before" "$target/unrelated"
  echo "$shape: interrupted recovery refused occupied slot; preserved replacement; restored readable original links and unrelated bytes"
done
