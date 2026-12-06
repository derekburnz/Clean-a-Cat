#!/usr/bin/env bash
# Tests that .github/workflows/check.yml gives every gated UI size to exactly one machine of its `ui` job.
#
# The UI gate's sizes are spread over machines by name (uigate.mjs --sizes). A size added to the gate and to no
# machine would never be checked on a pull request, and nothing else would notice. This script reads the sizes
# between "sizes-begin" and "sizes-end" in check.yml and compares them with the gate's own list
# (`node uigate.mjs --gated --list`): the same names, each once. Run by the `quick` job and by prepush.sh.
set -euo pipefail
ROOT=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
YML="$ROOT/.github/workflows/check.yml"
in_yml=$(sed -n '/# sizes-begin/,/# sizes-end/p' "$YML" | grep -o "sizes: '[^']*'" | sed "s/sizes: '//; s/'//" | tr ',' '\n' | sed '/^$/d' | sort)
gated=$(cd "$ROOT/games/clean-a-cat/tools/cloudcheck" && node uigate.mjs --gated --list | sort)
if [ -z "$in_yml" ] || [ -z "$gated" ]; then
	echo "check-sizes-test: no sizes read (check.yml between sizes-begin and sizes-end, or uigate.mjs --gated --list)" >&2
	exit 1
fi
twice=$(echo "$in_yml" | uniq -d)
if [ -n "$twice" ]; then
	echo "check-sizes-test: on more than one machine in check.yml: $(echo $twice)" >&2
	exit 1
fi
if [ "$in_yml" != "$gated" ]; then
	echo "check-sizes-test: check.yml's machines and the gated sizes differ." >&2
	echo "  gated, on no machine: $(comm -13 <(echo "$in_yml") <(echo "$gated") | tr '\n' ' ')" >&2
	echo "  on a machine, not gated: $(comm -23 <(echo "$in_yml") <(echo "$gated") | tr '\n' ' ')" >&2
	exit 1
fi
echo "Every gated UI size has a machine: $(echo "$gated" | wc -l | tr -d ' ') sizes, each once."
