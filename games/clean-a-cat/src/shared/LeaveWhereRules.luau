--!strict
-- LeaveWhereRules (switch leaveWhere, issue 4763; Derek, 2026-12-27: "track how many players actually leave when outside
-- of spa (that way we can see if it was actually needed)", on taking the Teleport Spa button away): the custom event
-- leave_where, one as each player leaves. LeaveWhereService sends it. No name or id, every field a fixed short word:
--
--   value    the seconds the player had been far from their spa in one go as they left (0 when not far)
--   field 1  where they stood (PLACES)
--   field 2  home (not far), far_under_1m or far_over_1m. Far is where the Teleport Spa button showed: past
--            TownMapRules.FAR studs from the own plot, until back inside NEAR
--   field 3  first_ or later_ session and its minutes band, as session_end's (LeaveRules.band)
--
-- session_end already uses its three fields, so this is its own event.
-- Pure, so tests/specs/LeaveWhereRules.spec.luau covers it.
local LeaveRules = require(script.Parent:WaitForChild("LeaveRules"))
local TownMapRules = require(script.Parent:WaitForChild("TownMapRules"))

local LeaveWhereRules = {}

LeaveWhereRules.FLAG = "leaveWhere"
LeaveWhereRules.EVENT = "leave_where"
LeaveWhereRules.LONG = 60 -- seconds far from home that count as far_over_1m
LeaveWhereRules.BOX_SECONDS = 30 -- a plot's box is measured again this often (builds grow it)

LeaveWhereRules.PLACES = table.freeze({
	"own_spa", -- inside the player's own plot
	"hotel", -- in their own Cat Hotel, at the back of that plot
	"by_own_spa", -- just outside it, too near for the Teleport Spa button
	"other_spa", -- on another player's plot, or an empty one
	"town", -- anywhere else
	"no_spa", -- the server gave them no plot
	"unknown", -- left before their character was seen
	"server_close", -- the server shut down (a publish or restart), not the player's choice
}) :: { string }
LeaveWhereRules.HOW_FAR = table.freeze({ "home", "far_under_1m", "far_over_1m" }) :: { string }

-- What the server saw of a player at one look.
export type Look = {
	gap: number?, -- studs outside their own plot's box (TownMapRules.homeGap), nil with no plot
	hotel: boolean, -- inside their own Cat Hotel's box
	other: boolean, -- inside another plot's box
}
-- One visit, as last seen.
export type Stay = {
	place: string,
	farSince: number?, -- the clock as they got far from home, nil when not far
}

function LeaveWhereRules.new(): Stay
	return { place = "unknown", farSince = nil }
end

-- Takes in a look at clock `now`.
function LeaveWhereRules.see(stay: Stay, look: Look, now: number)
	local gap = look.gap
	if gap == nil then
		stay.place = "no_spa"
		stay.farSince = nil
		return
	end
	local far = TownMapRules.farFromHome(gap, stay.farSince ~= nil)
	if not far then
		stay.farSince = nil
	elseif stay.farSince == nil then
		stay.farSince = now
	end
	if look.hotel then
		stay.place = "hotel"
	elseif gap <= TownMapRules.HOME_MARGIN then
		stay.place = "own_spa"
	elseif look.other then
		stay.place = "other_spa"
	else
		stay.place = if far then "town" else "by_own_spa"
	end
end

-- The event's value and fields for a player who leaves at clock `now`, `seconds` into the session (`first`: the save's
-- first one). `closing`: the server is shutting down.
function LeaveWhereRules.event(
	stay: Stay,
	closing: boolean,
	now: number,
	seconds: number,
	first: boolean
): (number, { string })
	local since = stay.farSince
	local away = if since then math.max(0, math.floor(now - since)) else 0
	local howFar = if since == nil
		then "home"
		elseif away < LeaveWhereRules.LONG then "far_under_1m"
		else "far_over_1m"
	return away,
		{
			if closing then "server_close" else stay.place,
			howFar,
			LeaveRules.band(seconds, first),
		}
end

return table.freeze(LeaveWhereRules)
