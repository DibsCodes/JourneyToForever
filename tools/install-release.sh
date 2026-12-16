#!/usr/bin/env bash
# Puts the newest release (the highest vX.Y.Z tag) into the WoW Forever AddOns folder, as a real folder,
# replacing what's there. Unreleased work in the repo is not copied: the game always runs a release.
set -euo pipefail
cd "$(dirname "$0")/.."
ADDONS="${ADDONS:-$HOME/Games/Battlenet_Games/World of Warcraft/_forever_/Interface/AddOns}"
tag="${1:-$(git -c versionsort.suffix=-beta tag --sort=-v:refname | head -1)}"
[ -n "$tag" ] || { echo "No tags yet." >&2; exit 1; }
[ -d "$ADDONS" ] || { echo "AddOns folder not found: $ADDONS" >&2; exit 1; }
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
git archive --format=tar --prefix=JourneyToForever/ "$tag" | tar -x -C "$tmp"
rm -rf "$ADDONS/JourneyToForever"
mv "$tmp/JourneyToForever" "$ADDONS/JourneyToForever"
echo "$tag" > "$ADDONS/JourneyToForever/RELEASE"
echo "Installed $tag into $ADDONS/JourneyToForever"
