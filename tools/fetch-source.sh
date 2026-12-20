#!/usr/bin/env bash
# Checks out the pinned upstream commit of a tweak and applies its patches.
# Usage: tools/fetch-source.sh <tweak-id> <dest-dir>
set -euo pipefail
ID="${1:?tweak id}"; DEST="${2:?dest dir}"
[[ "$ID" =~ ^[a-z0-9-]+$ ]] || { echo "bad tweak id"; exit 1; }
DIR="tweaks/$ID"
UPSTREAM="$(jq -r .upstream "$DIR/source.json")"
COMMIT="$(jq -r .commit "$DIR/source.json")"
[[ "$UPSTREAM" =~ ^https://github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || { echo "upstream must be a github.com repo"; exit 1; }
[[ "$COMMIT" =~ ^[0-9a-f]{40}$ ]] || { echo "commit must be a full SHA"; exit 1; }
test -f "$DIR/AUDIT.md" || { echo "no AUDIT.md: review the source first"; exit 1; }
git init -q "$DEST"
git -C "$DEST" fetch -q --depth 1 "$UPSTREAM" "$COMMIT"
git -C "$DEST" checkout -q FETCH_HEAD
test "$(git -C "$DEST" rev-parse HEAD)" = "$COMMIT"
git -C "$DEST" submodule update -q --init --recursive --depth 1 || true
if compgen -G "$DIR/patches/*.patch" >/dev/null; then
  for p in "$DIR"/patches/*.patch; do
    echo "applying $p"
    git -C "$DEST" apply --whitespace=nowarn "$PWD/$p"
  done
fi
echo "source ready: $UPSTREAM @ $COMMIT"
