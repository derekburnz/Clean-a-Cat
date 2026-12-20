#!/usr/bin/env bash
# Hands a file from Derek's PC to the project's shared folder (Library) through the release pc-inbox (issue 3670).
# The PC cannot write to the shared folder and the app chat takes 30 MB at most; a release takes up to 2 GB a file.
#   PC:    bash library/_tools/pc-inbox.sh send <file>...       uploads (replaces a same-named file), drops files
#                                                                older than 7 days, prints the line for the cloud thread
#   both:  bash library/_tools/pc-inbox.sh list                 the files waiting, with size and age
#   cloud: bash library/_tools/pc-inbox.sh get <name> work/<issue>-<name>/[sub/]
#                                                                downloads, checks the size, copies into the shared folder
# The repo is public, so the release is too: only files fit for a public page (no names, ids, prices, private notes).
# Private files go the other way: the cloud thread reads them from the PC with its device folder tools.
# Needs gh signed in as derekburnz on the PC (send), gh or curl in the cloud (list, get).
set -euo pipefail
REPO=derekburnz/Clean-a-Cat
TAG=${PC_INBOX_TAG:-pc-inbox}
SHARED=${PC_INBOX_SHARED:-/mnt/project-files}
KEEP_DAYS=7
MAX=$((1900 * 1048576))

assets() { gh api "repos/$REPO/releases/tags/$TAG" --jq '.assets[] | "\(.id)\t\(.name)\t\(.size)\t\(.created_at)"'; }

case "${1:-}" in
send)
	shift
	[ $# -gt 0 ] || { echo "pc-inbox: send <file>..." >&2; exit 1; }
	for f in "$@"; do
		[ -f "$f" ] || { echo "pc-inbox: no file $f" >&2; exit 1; }
		size=$(wc -c <"$f" | tr -d ' ')
		[ "$size" -le "$MAX" ] || { echo "pc-inbox: $f is over 1.9 GB; cut a smaller copy" >&2; exit 1; }
	done
	gh release view "$TAG" -R "$REPO" >/dev/null 2>&1 ||
		gh release create "$TAG" -R "$REPO" --prerelease --title "PC inbox" \
			--notes "Files on their way from Derek's PC to the project's shared folder (library/_tools/pc-inbox.sh). Temporary: each file is dropped after 7 days." >/dev/null
	cutoff=$(($(date +%s) - KEEP_DAYS * 86400))
	assets | while IFS=$'\t' read -r id name _ created; do
		t=$(date -d "$created" +%s 2>/dev/null || echo "$cutoff")
		if [ "$t" -lt "$cutoff" ]; then
			gh api -X DELETE "repos/$REPO/releases/assets/$id" >/dev/null && echo "Dropped old $name"
		fi
	done
	gh release upload "$TAG" -R "$REPO" --clobber "$@"
	for f in "$@"; do
		echo "Sent. Cloud thread: bash library/_tools/pc-inbox.sh get $(basename "$f") work/<issue>-<name>/"
	done
	;;
list)
	now=$(date +%s)
	assets | while IFS=$'\t' read -r _ name size created; do
		t=$(date -d "$created" +%s 2>/dev/null || echo "$now")
		printf '%s  %s MB  %s h old\n' "$name" $((size / 1048576)) $(((now - t) / 3600))
	done
	;;
get)
	name=${2:?usage: pc-inbox.sh get <name> work/<issue>-<name>/}
	dest=${3:?usage: pc-inbox.sh get <name> work/<issue>-<name>/}
	dest=${dest#/}
	dest=${dest#mnt/project-files/}
	case "$dest" in
	work/[0-9]*-*/* | work/[0-9]*-*) ;;
	*) echo "pc-inbox: the shared folder takes files only under work/<issue>-<name>/ (library/coordinator/shared-folder-CLAUDE.md)" >&2; exit 1 ;;
	esac
	case "$name$dest" in *..* | */*/../*) echo "pc-inbox: no .. in the name or folder" >&2; exit 1 ;; esac
	case "$name" in */*) echo "pc-inbox: a file name, not a path" >&2; exit 1 ;; esac
	want=$(gh api "repos/$REPO/releases/tags/$TAG" --jq ".assets[] | select(.name == \"$name\") | .size")
	[ -n "$want" ] || { echo "pc-inbox: no $name on the release $TAG (pc-inbox.sh list)" >&2; exit 1; }
	tmp=$(mktemp -d)
	trap 'rm -rf "$tmp"' EXIT
	curl -fsSL --retry 4 -o "$tmp/$name" "https://github.com/$REPO/releases/download/$TAG/$name"
	got=$(wc -c <"$tmp/$name" | tr -d ' ')
	[ "$got" = "$want" ] || { echo "pc-inbox: got $got bytes, the release has $want; try again" >&2; exit 1; }
	mkdir -p "$SHARED/${dest%/}"
	cp "$tmp/$name" "$SHARED/${dest%/}/$name"
	echo "Copied $name ($((got / 1048576)) MB) to $SHARED/${dest%/}/$name"
	echo "The mount may rewrite an mp4's container on copy: a few KB off is the same video. It leaves the release after 7 days."
	;;
*)
	sed -n '2,11p' "$0"
	exit 1
	;;
esac
