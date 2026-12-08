#!/usr/bin/env bash
# deadcode.sh: lists code that nothing seems to use, for a person to check before deleting (tool pick 14, issue
# 1803, a one-week trial from 2026-12-08). It only reads and prints; it changes nothing and is not part of the gate.
#   1. ModuleScripts under src/ whose name no other file under src/ or tests/ mentions. Services and Controllers are
#      left out: their loaders require every file in those folders.
#   2. Live switches in LiveFlags.KEYS that no file under src/ but LiveFlags.luau names in quotes. A switch read
#      through a constant (DayRules.FLAG = "dayEvents") still counts, since the constant holds the name in quotes.
# A name can be found through a string built at run time (Icons, assets), so every line is a lead, never proof.
# Run from anywhere: bash games/clean-a-cat/tools/deadcode.sh
set -euo pipefail
cd "$(dirname "$0")/.."

echo "== Modules no other file names (Services and Controllers left out)"
modules=0
while IFS= read -r file; do
	base=$(basename "$file" .luau)
	[ "$base" = init ] && base=$(basename "$(dirname "$file")")
	if ! grep -rqw --include='*.luau' --include='*.json' "$base" src tests --exclude="$(basename "$file")" 2>/dev/null; then
		echo "  $file"
		modules=$((modules + 1))
	fi
done < <(find src -name '*.luau' ! -name '*.server.luau' ! -name '*.client.luau' \
	! -path 'src/server/Services/*' ! -path 'src/client/Controllers/*' ! -path 'src/server/Vendor/*' | sort)
echo "  ($modules found)"

echo "== Live switches no file but LiveFlags.luau names"
switches=0
keys=$(awk '/^LiveFlags.KEYS = \{/,/^\}/' src/shared/LiveFlags.luau | grep -o '^[[:space:]]*"[A-Za-z0-9]*"' | tr -d ' \t"')
for key in $keys; do
	if ! grep -rqF --include='*.luau' "\"$key\"" src --exclude=LiveFlags.luau; then
		echo "  $key"
		switches=$((switches + 1))
	fi
done
echo "  ($switches found)"
