#!/usr/bin/env bash
# The game's 10 badges (issue 2088) on Roblox: makes the ones an experience does not have yet, each with its
# picture, and prints every badge id for src/shared/Badges.luau. Run by .github/workflows/badges.yml; also works from
# Git Bash. Needs curl and jq. Run it from games/clean-a-cat.
#
# A badge is a Roblox profile award. Roblox lets an experience make 5 badges free each UTC day; more cost 100 Robux
# each. This script only ever uses free slots: it asks Roblox for an expected cost of 0, and Roblox refuses (and
# charges nothing) once the day's free badges are used up. So 10 badges take two days per experience; a run on a
# later day picks up where the last one stopped. Badges are made strictly in list order (Roblox lists them by when
# they were made): the first badge that is not ready (picture not approved yet) or that fails stops the run. It never makes a second badge with a name the experience already has.
#
#   ROBLOX_BADGE_KEY   Open Cloud key with legacy-universe.badge:manage-and-spend-robux (to make a badge), with the
#                      experience added to the key. From Git Bash, set this one.
#   BADGE_KEY_GROUP, BADGE_KEY_OWNER
#                      what the workflow passes instead: the group key (ROBLOX_GROUP_KEY) and the owner key
#                      (OWNER_KEY). Each is tried in that order; a key Roblox refuses for scope ("Scope not
#                      authorized", which makes nothing) hands the same badge to the next key (issue 2146).
#   UNIVERSE_ID        the experience id (not secret); the live one only with OWNER_GO_AHEAD for create
#   OWNER_GO_AHEAD     live create only: Derek's own words that say so
#   SCHEDULED          1 on the daily run: no key, or a key Roblox refuses, ends green with a notice (a red run emails
#                      the owner each day); with all made a create only reads the list and needs no key
#
# Usage:  badges.sh list      the ids of the badges that exist (no key needed), as Luau lines for Badges.luau
#         badges.sh keys      say which key holds the badge scope for this experience. Makes nothing: it sends each
#                             key a create Roblox must reject (no name, no picture, cost -1), so a scope refusal
#                             (HTTP 401 or 403) means the key lacks the scope and any other answer means it has it.
#         badges.sh describe  update the description of each existing badge that differs from badges.tsv (issue 2203;
#                             after a reorder). Never makes, renames or re-pictures a badge. Needs the badge key;
#                             legacy-universe.badge:write is enough. Live needs OWNER_GO_AHEAD.
#         badges.sh create    make the missing ones with today's free slots, then list
# Pictures: assets/clean-a-cat/ui/icons/badges/CleanACat_UI_Badge_<key>.png, each on .github/upload-allow.txt and
# not on .github/upload-blocked.txt (checked before anything is made). The list: tools/opencloud/badges.tsv.
set -euo pipefail

: "${UNIVERSE_ID:?set UNIVERSE_ID to the experience id}"
LIVE_UNIVERSE_ID=${LIVE_UNIVERSE_ID:-10778773655}
ROOT=$(git rev-parse --show-toplevel)
TSV=$ROOT/games/clean-a-cat/tools/opencloud/badges.tsv
PICTURES=assets/clean-a-cat/ui/icons/badges
LUAU=$ROOT/games/clean-a-cat/src/shared/Badges.luau
action=${1:-list}

reply=$(mktemp)
trap 'rm -f "$reply"' EXIT

# The keys to try, as name=value pairs; names are printed, values never.
key_names=()
key_values=()
add_key() {
	[ -n "$2" ] || return 0
	local v
	for v in ${key_values[@]+"${key_values[@]}"}; do
		[ "$v" = "$2" ] && return 0
	done
	key_names+=("$1")
	key_values+=("$2")
}
add_key "ROBLOX_BADGE_KEY" "${ROBLOX_BADGE_KEY:-}"
add_key "group key" "${BADGE_KEY_GROUP:-}"
add_key "owner key" "${BADGE_KEY_OWNER:-}"
key_list() { local IFS=,; echo "${key_names[*]:-none}"; }

# A refusal for the key itself (scope, experience not added, IP list): the gateway answers before anything is made.
key_refused() {
	case "$1" in
	401) return 0 ;;
	403) grep -qiE 'scope|not authorized|api key|ip address|allowed ip|moderated' "$reply" && ! jq -e '[.errors[]?.code] | any(. == 12 or . == 17 or . == 18 or . == 28)' >/dev/null 2>&1 <"$reply" ;;
	*) return 1 ;;
	esac
}

# get url -> $status and $body; 5xx, 429 and lost connections get three more tries (a read, so safe to repeat).
get() {
	local url=$1 wait
	for wait in 5 10 20 0; do
		status=$(curl -sS -o "$reply" -w '%{http_code}' "$url") || status=000
		case "$status" in 5?? | 429 | 000) ;; *) break ;; esac
		[ "$wait" = 0 ] && break
		sleep "$wait"
	done
	body=$(cat "$reply")
}

# The badges the experience has now, as name<TAB>id lines (Roblox's public list, no key).
existing() {
	local cursor="" out=""
	while :; do
		get "https://badges.roblox.com/v1/universes/$UNIVERSE_ID/badges?limit=100&sortOrder=Asc&cursor=$cursor"
		if [ "$status" != 200 ]; then
			echo "Roblox's badge list answered HTTP $status: $body" >&2
			return 1
		fi
		out+=$(jq -r '.data[] | "\(.name)\t\(.id)"' <<<"$body")$'\n'
		cursor=$(jq -r '.nextPageCursor // ""' <<<"$body")
		[ -n "$cursor" ] || break
	done
	printf '%s' "$out" | sed '/^$/d'
}

mapfile -t rows < <(grep -v '^#' "$TSV" | sed '/^$/d')
total=${#rows[@]}
if [ -f "$LUAU" ] && [ "$total" != "$(grep -c '^		key = "' "$LUAU")" ]; then
	echo "badges.tsv holds $total badges but src/shared/Badges.luau lists $(grep -c '^		key = "' "$LUAU")" >&2
	exit 1
fi

# Badges.luau's names must be the ones made here (once that module is on this branch).
if [ -f "$LUAU" ]; then
	for row in "${rows[@]}"; do
		IFS=$'\t' read -r key name _ <<<"$row"
		if ! grep -A1 -F "key = \"$key\"," "$LUAU" | grep -qF "name = \"$name\","; then
			echo "$key is named '$name' in badges.tsv but not in src/shared/Badges.luau; make them match first" >&2
			exit 1
		fi
	done
fi

list() {
	local have
	have=$(existing)
	echo "Badge ids in experience $UNIVERSE_ID (paste into Badges.IDS_BY_GAME in src/shared/Badges.luau):"
	local missing=0 row key name id
	for row in "${rows[@]}"; do
		IFS=$'\t' read -r key name _ <<<"$row"
		id=$(awk -F'\t' -v n="$name" '$1 == n { print $2; exit }' <<<"$have")
		if [ -n "$id" ]; then
			echo "		$key = $id,"
		else
			echo "		$key = 0, -- not made yet"
			missing=$((missing + 1))
		fi
	done
	echo "$((total - missing)) of $total made; $missing still to make."
}

# Roblox's own description of each existing badge, as name<TAB>id<TAB>description lines (no key).
existing_full() {
	local cursor="" out=""
	while :; do
		get "https://badges.roblox.com/v1/universes/$UNIVERSE_ID/badges?limit=100&sortOrder=Asc&cursor=$cursor"
		if [ "$status" != 200 ]; then
			echo "Roblox's badge list answered HTTP $status: $body" >&2
			return 1
		fi
		out+=$(jq -r '.data[] | "\(.name)\t\(.id)\t\(.description // "" | gsub("[\t\n]"; " "))"' <<<"$body")$'\n'
		cursor=$(jq -r '.nextPageCursor // ""' <<<"$body")
		[ -n "$cursor" ] || break
	done
	printf '%s' "$out" | sed '/^$/d'
}

# Change only the description of badges that exist, to what badges.tsv says. One try each (a PATCH of the same text is
# safe to repeat on the next run). A refusal stops the run.
describe() {
	if [ "${#key_values[@]}" = 0 ]; then
		echo "set ROBLOX_BADGE_KEY (an Open Cloud key with legacy-universe.badge:write)" >&2
		exit 1
	fi
	if [ "$UNIVERSE_ID" = "$LIVE_UNIVERSE_ID" ] && [ -z "$(printf '%s' "${OWNER_GO_AHEAD:-}" | tr -d '[:space:]')" ]; then
		echo "Changing live badge descriptions needs OWNER_GO_AHEAD: Derek's own words that say so. Nothing was changed." >&2
		exit 1
	fi
	local have row name want id cur changed=0 same=0 skipped=0
	have=$(existing_full)
	for row in "${rows[@]}"; do
		IFS=$'\t' read -r _ name want <<<"$row"
		IFS=$'\t' read -r id cur < <(awk -F'\t' -v n="$name" '$1 == n { print $2 "\t" $3; exit }' <<<"$have") || true
		if [ -z "${id:-}" ]; then
			skipped=$((skipped + 1))
			continue
		fi
		if [ "$cur" = "$want" ]; then
			same=$((same + 1))
			continue
		fi
		local k
		for k in "${!key_values[@]}"; do
			status=$(curl -sS -o "$reply" -w '%{http_code}' -X PATCH \
				"https://apis.roblox.com/legacy-badges/v1/badges/$id" \
				-H "x-api-key: ${key_values[$k]}" -H "Content-Type: application/json" \
				--data "$(jq -cn --arg d "$want" '{description: $d}')") || status=000
			key_refused "$status" || break
			echo "The ${key_names[$k]} was refused for badge scope (HTTP $status); trying the next key."
		done
		if [ "$status" != 200 ]; then
			echo "Roblox did not update '$name' (HTTP $status): $(cat "$reply")" >&2
			exit 1
		fi
		echo "Updated '$name' (badge $id): $want"
		changed=$((changed + 1))
	done
	echo "$changed description(s) updated, $same already right, $skipped badge(s) not made yet."
}

# Which key holds the create scope for this experience. Every request here is invalid on purpose (no name, no
# picture, expected cost -1, payment source 0), so Roblox can only reject it: the gateway answers 401 or 403 when the
# key lacks the scope, and the badge service answers 400 (or another error) when the key got through.
keys() {
	if [ "${#key_values[@]}" = 0 ]; then
		echo "No badge key is set (ROBLOX_GROUP_KEY or OWNER_KEY)."
		return 0
	fi
	local k ok=0
	for k in "${!key_values[@]}"; do
		status=$(curl -sS -o "$reply" -w '%{http_code}' -X POST \
			"https://apis.roblox.com/legacy-badges/v1/universes/$UNIVERSE_ID/badges" \
			-H "x-api-key: ${key_values[$k]}" \
			--form-string "paymentSourceType=0" \
			--form-string "expectedCost=-1") || status=000
		if [ "$status" = 200 ]; then
			echo "::warning::Roblox accepted the invalid test create with the ${key_names[$k]}: $(cat "$reply")"
			ok=1
		elif key_refused "$status"; then
			echo "The ${key_names[$k]}: NO badge scope for experience $UNIVERSE_ID (HTTP $status: $(head -c 200 "$reply"))"
		else
			echo "The ${key_names[$k]}: got past the scope check for experience $UNIVERSE_ID (test create rejected by the badge service as expected, HTTP $status: $(head -c 200 "$reply"))"
			ok=1
		fi
	done
	[ "$ok" = 1 ] || echo "No key holds legacy-universe.badge:manage-and-spend-robux for experience $UNIVERSE_ID."
}

case "$action" in
list)
	list
	exit 0
	;;
keys)
	keys
	exit 0
	;;
describe)
	describe
	list
	exit 0
	;;
create) ;;
*)
	echo "usage: badges.sh list | keys | create | describe" >&2
	exit 64
	;;
esac

# Nothing to make: just list (no key, no picture check).
have=$(existing)
missing=0
for row in "${rows[@]}"; do
	IFS=$'\t' read -r _ name _ <<<"$row"
	awk -F'\t' -v n="$name" '$1 == n { found = 1 } END { exit !found }' <<<"$have" || missing=$((missing + 1))
done
if [ "$missing" = 0 ]; then
	echo "All $total badges exist; nothing to make."
	list
	exit 0
fi

if [ "${#key_values[@]}" = 0 ]; then
	if [ "${SCHEDULED:-}" = 1 ]; then
		echo "::notice::No badge key (ROBLOX_GROUP_KEY or OWNER_KEY, an Open Cloud key with legacy-universe.badge:manage-and-spend-robux); nothing was made."
		exit 0
	fi
	echo "set ROBLOX_BADGE_KEY (an Open Cloud key with legacy-universe.badge:manage-and-spend-robux)" >&2
	exit 1
fi
if [ "$UNIVERSE_ID" = "$LIVE_UNIVERSE_ID" ] && [ -z "$(printf '%s' "${OWNER_GO_AHEAD:-}" | tr -d '[:space:]')" ]; then
	echo "Making badges in the live game needs OWNER_GO_AHEAD: Derek's own words that say so. Nothing was made." >&2
	exit 1
fi

# A picture must be approved and not blocked. A blocked one stops everything; the first badge whose picture is not
# approved yet is where this run stops, so the ones after it wait and the list stays in order.
allow=$ROOT/.github/upload-allow.txt
blocked=$ROOT/.github/upload-blocked.txt
ready=0
for row in "${rows[@]}"; do
	IFS=$'\t' read -r key _ _ <<<"$row"
	path=$PICTURES/CleanACat_UI_Badge_$key.png
	sum=""
	[ -f "$ROOT/$path" ] && sum=$(sha256sum "$ROOT/$path" | cut -d' ' -f1)
	if [ -n "$sum" ] && [ -f "$blocked" ] && grep -v '^#' "$blocked" | grep -q "^$sum"; then
		echo "$path is BLOCKED (.github/upload-blocked.txt). Nothing was made." >&2
		exit 1
	fi
	if [ -z "$sum" ] || ! grep -v '^#' "$allow" | grep -qx "$sum  $path"; then
		echo "::notice::$path is missing or not on .github/upload-allow.txt yet; badges from $key on wait for it."
		break
	fi
	ready=$((ready + 1))
done

# Today's free slots, when Roblox says (a public read). Unknown: try, and stop at the first refusal.
free=5
get "https://badges.roblox.com/v1/universes/$UNIVERSE_ID/free-badges-quota"
if [ "$status" = 200 ] && [[ $body =~ ^[0-9]+$ ]]; then
	free=$body
	echo "Free badge slots left today (UTC): $free"
else
	echo "Could not read today's free slots (HTTP $status); trying up to 5, stopping at the first refusal."
fi

made=0
failed=0
n=0
ki=0
source=2
echo "Badge keys to try, in order: $(key_list)"
for row in "${rows[@]}"; do
	IFS=$'\t' read -r key name description <<<"$row"
	n=$((n + 1))
	if awk -F'\t' -v n="$name" '$1 == n { found = 1 } END { exit !found }' <<<"$have"; then
		continue
	fi
	if [ "$n" -gt "$ready" ]; then
		echo "'$name' waits for its picture; it and the ones after it are made on a later run."
		break
	fi
	if [ "$made" -ge "$free" ]; then
		echo "No free slot left today for '$name'; the next run (after 00:00 UTC) makes it and the rest."
		break
	fi
	# Never retried after a timeout: a create that timed out may have gone through, and the next run skips it by
	# name. It is tried again only after a refusal that makes nothing: the key's scope (next key) or group funds
	# (code 28: pay from the key owner's own funds instead, still cost 0).
	while :; do
		status=$(curl -sS -o "$reply" -w '%{http_code}' -X POST \
			"https://apis.roblox.com/legacy-badges/v1/universes/$UNIVERSE_ID/badges" \
			-H "x-api-key: ${key_values[$ki]}" \
			--form-string "name=$name" \
			--form-string "description=$description" \
			--form-string "paymentSourceType=$source" \
			--form-string "expectedCost=0" \
			--form-string "isActive=true" \
			-F "files=@\"$ROOT/$PICTURES/CleanACat_UI_Badge_$key.png\";type=image/png") || status=000
		if key_refused "$status" && [ $((ki + 1)) -lt "${#key_values[@]}" ]; then
			echo "The ${key_names[$ki]} was refused for badge scope (HTTP $status: $(head -c 200 "$reply")); trying the ${key_names[$((ki + 1))]}."
			ki=$((ki + 1))
			source=2
			continue
		fi
		if [ "$status" = 403 ] && [ "$source" = 2 ] && jq -e '[.errors[]?.code] | any(. == 28)' >/dev/null 2>&1 <"$reply"; then
			echo "The ${key_names[$ki]} may not spend group funds (code 28); trying with the key owner's own funds (cost 0)."
			source=1
			continue
		fi
		break
	done
	body=$(cat "$reply")
	if [ "$status" = 200 ]; then
		echo "Made '$name': badge $(jq -r '.id' <<<"$body")"
		made=$((made + 1))
		continue
	fi
	echo "Roblox did not make '$name' (HTTP $status): $body" >&2
	case "$status" in
	401 | 403)
		echo "The key needs legacy-universe.badge:manage-and-spend-robux with experience $UNIVERSE_ID added." >&2
		if [ "${SCHEDULED:-}" = 1 ]; then
			echo "::notice::Roblox refused the badge key (HTTP $status); nothing was made. It needs legacy-universe.badge:manage-and-spend-robux."
		else
			failed=$((failed + 1))
		fi
		break
		;;
	esac
	# Cost 0 refused (error 18): the free slots are used up. Nothing was charged; stop for today.
	if jq -e '[.errors[]?.code] | any(. == 18)' >/dev/null 2>&1 <<<"$body"; then
		echo "Today's free badges are used up; nothing was charged. The next run makes the rest."
		break
	fi
	# Any other refusal stops the run too, so no later badge is made ahead of this one.
	failed=$((failed + 1))
	break
done

list
[ "$failed" = 0 ] || exit 1
