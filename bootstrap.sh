#!/usr/bin/env bash
# Clone (or update) every homelab component next to this repo.
set -euo pipefail

OWNER=${OWNER:-missingarm}
REPOS=(tailnet-edge-gateway pi5-selfhosted-stack luks-btrfs-nas)
DEST=$(cd "$(dirname "$0")/.." && pwd)

for r in "${REPOS[@]}"; do
  if [[ -d "$DEST/$r/.git" ]]; then
    echo "↻ updating $r"
    git -C "$DEST/$r" pull --ff-only
  else
    echo "⇣ cloning $r"
    git clone "https://github.com/$OWNER/$r.git" "$DEST/$r"
  fi
done

echo
echo "Components are in $DEST. Next: docs/build-order.md"
