--!strict
-- GoGoneRules: when Go's floor arrow to a place goes (switch goGone, issue 4144; Derek 2026-12-23: "the arrow to find
-- your gift stays pointing for a couple seconds even after already claimed"). Before, the arrow Go puts on a place
-- (the "Find your gift" goal's gift, a town stand, a helper's tub) stayed for GuideViewRules.GO_SECONDS whatever the
-- player did, so it still pointed at the empty spot after the gift was picked up. Now it goes the moment its goal is
-- done (the guide moves on, or the step waits for Claim) and, for the gift, the moment the gift is no longer where
-- the arrow points (the server cleared or moved the Player attribute GoalVarietyRules.GIFT_ATTRIBUTE). Pure, so
-- tests/specs/GoGoneRules.spec.luau covers it; GuideController draws it.
local GoGoneRules = {}

GoGoneRules.FLAG = "goGone"

-- What Go's arrow was shown for: the place it points at, whether that place is the player's own gift, and the guide's
-- place (GuideRules.AT_ATTRIBUTE) when Go was pressed.
export type Shown = { spot: Vector3, gift: boolean, at: unknown }

-- Whether the arrow shown for `shown` goes now. `at` and `ready` are the guide's place and ready attributes now,
-- `giftAt` the gift attribute now.
function GoGoneRules.gone(
	on: boolean,
	shown: Shown,
	at: unknown,
	ready: unknown,
	giftAt: unknown
): boolean
	if not on then
		return false
	end
	if at ~= shown.at or ready == true then
		return true -- the goal is done
	end
	-- the gift was picked up (no place any more), or stands somewhere else now
	local here: Vector3? = if typeof(giftAt) == "Vector3" then giftAt :: Vector3 else nil
	return shown.gift and (here == nil or here ~= shown.spot)
end

return table.freeze(GoGoneRules)
