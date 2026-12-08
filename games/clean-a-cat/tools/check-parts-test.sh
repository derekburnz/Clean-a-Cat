#!/usr/bin/env bash
# Tests the rule that .github/workflows/check.yml's required job `tests` adds its parts up with.
#
# That job runs after `plan`, `quick`, `motion` and `ui` whatever happened to them, and must be green in exactly three
# cases (issue 2095 added the quick set):
#   - a full run: every part ran and passed (plan success with a hash, full set, quick, motion and ui success);
#   - a quick run: plan success with a hash, quick set, quick success, motion and ui skipped;
#   - `plan` found these exact files passed this set before, so quick, motion and ui were skipped.
# It says full=true (a live publish may use this commit) only for a full run or a full set found passed before.
# Anything else (a part failed, was cancelled, was skipped for another reason, plan gave no answer) must be red: a
# green there would let auto-merge through with a test not run. This script takes the rule's own lines out of
# check.yml (between "parts-begin" and "parts-end") and runs them with every mix of results: 4 x 4 x 4 x 4 results,
# three answers from plan, three answers for the set, with and without a hash. Run by the `quick` job and by prepush.sh.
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
		for full in true false ""; do
		for hash in abc123 ""; do
			for quick in success failure cancelled skipped; do
				for motion in success failure cancelled skipped; do
				for ui in success failure cancelled skipped; do
					tried=$((tried + 1))
					want=1
					wantfull=no
					if [ "$plan" = success ] && [ "$skip" = true ] && [ "$quick$motion$ui" = skippedskippedskipped ]; then
						want=0 # already passed, nothing ran
						[ "$full" = true ] && wantfull=yes
					elif [ "$plan$skip$full$quick$motion$ui" = successfalsetruesuccesssuccesssuccess ] && [ -n "$hash" ]; then
						want=0 # the full set ran and passed
						wantfull=yes
					elif [ "$plan$skip$full$quick$motion$ui" = successfalsefalsesuccessskippedskipped ] && [ -n "$hash" ]; then
						want=0 # the quick set ran and passed
					fi
					got=0
					: >"$OUT"
					PLAN=$plan SKIP=$skip FULL=$full HASH=$hash QUICK=$quick MOTION=$motion UI=$ui GITHUB_OUTPUT=$OUT bash "$RULE" >/dev/null 2>&1 || got=$?
					[ "$got" = 0 ] && green=$((green + 1))
					# "ran=true" (the marker is kept, the pictures uploaded) only when everything ran and passed
					ran=no
					grep -q '^ran=true$' "$OUT" && ran=yes
					wantran=no
					[ "$want" = 0 ] && [ "$skip" != true ] && wantran=yes
					gotfull=no
					grep -q '^full=true$' "$OUT" && gotfull=yes
					if [ "$got" != "$want" ] || [ "$ran" != "$wantran" ] || [ "$gotfull" != "$wantfull" ]; then
						wrong=$((wrong + 1))
						echo "WRONG: plan=$plan already-passed=${skip:-none} full=${full:-none} hash=${hash:-none} quick=$quick motion=$motion ui=$ui gave exit $got ran=$ran full=$gotfull, wanted exit $want ran=$wantran full=$wantfull" >&2
					fi
				done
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
echo "The adding-up rule passed: $tried mixes of results, $green of them green (the full or quick set passed, or these files passed it before), every other one red."
