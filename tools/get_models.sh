#!/bin/bash
# Fetch the game's 3D models into this checkout.
#
# The models (assets/chars/*.glb and assets/props/*.glb, about 1.5 GB) are not on the branch `main`: they live on
# the branch `models` of the same repository. Run this once after cloning, BEFORE opening the project in Godot,
# and again whenever that branch has moved.
#
#   tools/get_models.sh [remote, default origin]
#
# Needs git and tar, and about 3 GB of free disk: the models are 1.5 GB, and git keeps its own copy of what it
# fetched (a plain `git clone` has downloaded that copy already; see the last lines this script prints).
# Afterwards let Godot import them once:  godot --headless --path . --import   (several minutes)
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$HERE/.."
REMOTE="${1:-origin}"
git fetch --depth 1 "$REMOTE" models
git archive FETCH_HEAD assets | tar -xf -
WANT=$(git ls-tree -r --name-only FETCH_HEAD assets | grep -c '\.glb$' || true)
HAVE=0
for f in $(git ls-tree -r --name-only FETCH_HEAD assets | grep '\.glb$'); do
  [ -f "$f" ] && HAVE=$((HAVE + 1))
done
VERDICT=FAILED
[ "$WANT" -gt 0 ] && [ "$HAVE" = "$WANT" ] && VERDICT=ok
echo "MODELS TEST fetched: $HAVE of the branch's $WANT models are in assets/ -> $VERDICT"
echo "git keeps its own copy of what it fetched, inside .git (about 1.5 GB)."
echo "In a clone made with --single-branch that copy can go: delete the file .git/FETCH_HEAD, then run  git gc --prune=now"
[ "$VERDICT" = ok ]
