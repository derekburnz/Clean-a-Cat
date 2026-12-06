#!/usr/bin/env bash
# Tests the rule that .github/workflows/check.yml's required job `tests` adds its parts up with.
#
# That job runs after `plan`, `quick`, `motion` and `ui` whatever happened to them, and must be green in exactly two
# cases:
#   - every part ran and passed (plan success with a hash, not "already passed", quick, motion and ui success);
#   - `plan` found these exact files passed before, so quick, motion and ui were skipped.
# Anything else (a part failed, was cancelled, was skipped for another reason, plan gave no answer) must be red: a
# green there would let auto-merge through with a test not run. This script takes the rule's own lines out of
# check.yml (between "parts-begin" and "parts-end") and runs them with every mix of results: 4 x 4 x 4 x 4 results,
# three answers from plan, with and without a hash. Run by the `quick` job and by prepush.sh.
set -euo pipefail
ROOT=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
RULE=$(mktemp)
OUT=$(mktemp)
trap 'rm -f "$RULE" "$OUT"' EXIT
sed -n '/# parts-begin/,/# parts-end/p' "$ROOT/.github/workflows/check.yml" | sed 's/^          //' >"$RULE"
if [ "$(wc -l <"$RULE")" -lt 10 ]; then
	echo "check-parts-test: the rule was not found in check.yml (parts-begin to parts-end)" >&2
	exit 1
fi

tried=0 green=0 wrong=0
for plan in success failure cancelled skipped; do
	for skip in true false ""; do
		for hash in abc123 ""; do
			for quick in success failure cancelled skipped; do
				for motion in success failure cancelled skipped; do
				for ui in success failure cancelled skipped; do
					tried=$((tried + 1))
					want=1
					if [ "$plan" = success ] && [ "$skip" = true ] && [ "$quick$motion$ui" = skippedskippedskipped ]; then
						want=0 # already passed, nothing ran
					elif [ "$plan$skip$quick$motion$ui" = successfalsesuccesssuccesssuccess ] && [ -n "$hash" ]; then
						want=0 # everything ran and passed
					fi
					got=0
					: >"$OUT"
					PLAN=$plan SKIP=$skip HASH=$hash QUICK=$quick MOTION=$motion UI=$ui GITHUB_OUTPUT=$OUT bash "$RULE" >/dev/null 2>&1 || got=$?
					[ "$got" = 0 ] && green=$((green + 1))
					# "ran=true" (the marker is kept, the pictures uploaded) only when everything ran and passed
					ran=no
					grep -q '^ran=true$' "$OUT" && ran=yes
					wantran=no
					[ "$want" = 0 ] && [ "$skip" != true ] && wantran=yes
					if [ "$got" != "$want" ] || [ "$ran" != "$wantran" ]; then
						wrong=$((wrong + 1))
						echo "WRONG: plan=$plan already-passed=${skip:-none} hash=${hash:-none} quick=$quick motion=$motion ui=$ui gave exit $got ran=$ran, wanted exit $want ran=$wantran" >&2
					fi
				done
				done
			done
		done
	done
done
if [ "$wrong" != 0 ]; then
	echo "check-parts-test: $wrong of $tried mixes of results came out wrong" >&2
	exit 1
fi
echo "The adding-up rule passed: $tried mixes of results, $green of them green (all parts passed, or these files passed before), every other one red."
