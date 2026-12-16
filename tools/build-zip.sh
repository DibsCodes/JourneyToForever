#!/usr/bin/env bash
# Builds dist/JourneyToForever-<tag>.zip from a tag (default: the newest one), the same files a release
# ships: everything in the repo except what .gitattributes marks export-ignore.
set -euo pipefail
cd "$(dirname "$0")/.."
tag="${1:-$(git -c versionsort.suffix=-beta tag --sort=-v:refname | head -1)}"
[ -n "$tag" ] || { echo "No tags yet." >&2; exit 1; }
mkdir -p dist
git archive --format=zip --prefix=JourneyToForever/ -o "dist/JourneyToForever-$tag.zip" "$tag"
echo "dist/JourneyToForever-$tag.zip"
