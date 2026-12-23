#!/usr/bin/env bash
# Gets a library folder's videos and big pictures back from the release library-media (library/_shared/media.md).
#   bash library/_tools/media.sh list               the zips on the release
#   bash library/_tools/media.sh get <folder>       unzips that folder's files into library/<folder>/
# <folder> is relative to library/, for example coordinator/references/puppy-spa-2026-11-24. Needs gh (signed in) or
# curl, and unzip. Release downloads work from cloud threads.
set -euo pipefail
ROOT=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
REPO=derekburnz/Clean-a-Cat
TAG=library-media
case "${1:-}" in
list)
	gh api "repos/$REPO/releases/tags/$TAG" --jq '.assets[] | "\(.name)  \(.size / 1048576 | floor) MB"'
	;;
get)
	folder=${2:?usage: media.sh get <folder under library/>}
	folder=${folder#library/}
	folder=${folder%/}
	case "$folder" in *..*) echo "media.sh: no .. in the folder" >&2; exit 1 ;; esac
	zip="${folder//\//__}.zip"
	tmp=$(mktemp -d)
	trap 'rm -rf "$tmp"' EXIT
	curl -fsSL -o "$tmp/$zip" "https://github.com/$REPO/releases/download/$TAG/$zip" ||
		{ echo "media.sh: no $zip on the release $TAG (see library/_shared/media.md)" >&2; exit 1; }
	mkdir -p "$ROOT/library/$folder"
	unzip -o -q "$tmp/$zip" -d "$ROOT/library/$folder"
	echo "Unzipped $zip into library/$folder/ (these files are ignored by git: never commit them)."
	;;
*)
	sed -n '2,5p' "$0"
	exit 1
	;;
esac
