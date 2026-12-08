#!/usr/bin/env bash
# switch-list.sh: every live switch as "<key> off" or "<key> on", one per line, in LiveFlags.KEYS order (issue 2246).
# That is the closed lists in src/shared/LiveFlags.luau first (KEYS, with "off" for a key in OFF_BY_DEFAULT), then
# one switch per file in src/shared/LiveFlagSwitches/ in name order, with the default its file returns. The same
# rule LiveFlags.luau follows at run time, so flags.sh, deadcode.sh and the publish run all read one list.
#   bash switch-list.sh [path/to/LiveFlags.luau]     (default: the one in this repo)
# Exit 1 when the file is missing, no switch is read, or a switch file does not return { default = "off" | "on" }.
set -euo pipefail

LIVEFLAGS=${1:-${LIVEFLAGS:-$(dirname "$0")/../../src/shared/LiveFlags.luau}}
[ -f "$LIVEFLAGS" ] || { echo "LiveFlags.luau not found at $LIVEFLAGS" >&2; exit 1; }
FOLDER=$(dirname "$LIVEFLAGS")/LiveFlagSwitches

off=" $(awk '/^LiveFlags.OFF_BY_DEFAULT = \{/{on=1;next} on&&/^\}/{exit} on' "$LIVEFLAGS" \
	| grep -o '^[[:space:]]*[A-Za-z0-9]* = true' | awk '{print $1}' | tr '\n' ' ')"
count=0
while IFS= read -r key; do
	case "$off" in *" $key "*) echo "$key off" ;; *) echo "$key on" ;; esac
	count=$((count + 1))
done < <(awk '/^LiveFlags.KEYS = \{/{on=1;next} on&&/^\}/{exit} on' "$LIVEFLAGS" \
	| grep -o '^[[:space:]]*"[A-Za-z0-9]*"' | tr -d ' \t"')

if [ -d "$FOLDER" ]; then
	while IFS= read -r file; do
		key=$(basename "$file" .luau)
		default=$(grep -oE '^return \{ default = "(off|on)" \}' "$file" | grep -oE '"(off|on)"' | tr -d '"' || true)
		if [ -z "$default" ]; then
			echo "switch-list: $file does not end with return { default = \"off\" } or { default = \"on\" }" >&2
			exit 1
		fi
		echo "$key $default"
		count=$((count + 1))
	done < <(find "$FOLDER" -maxdepth 1 -name '*.luau' | LC_ALL=C sort)
fi
[ "$count" -gt 0 ] || { echo "no switches read from $LIVEFLAGS" >&2; exit 1; }
