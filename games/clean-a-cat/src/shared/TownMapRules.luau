--!strict
-- TownMapRules: one tap travel round the town ring (issue 2047, Design-Agent's town-map spec, Derek 2026-12-08: "some
-- sort of better map where people don't necessarily have to leave their spa and walk around"). Behind the switch
-- townMap, off by default, and only while the ring is the placed layout (SpaLayout.ring, switch townRing).
-- The client sends TownTravel(spot), spot one of SPOTS: a station on the square, "Home" (the player's own spa) or
-- "Spa1" to "Spa6" (another spa's front step). The server checks it, refuses it while the player carries a cat or
-- within COOLDOWN seconds of their last trip, and moves the character itself; the client never sends a position.
-- Pure, so tests/specs/TownMapRules.spec.luau covers it.
local TownMapRules = {}

TownMapRules.FLAG = "townMap"
TownMapRules.REMOTE = "TownTravel"
TownMapRules.COOLDOWN = 2 -- seconds between trips
TownMapRules.HOME = "Home"
TownMapRules.SPA_PREFIX = "Spa"
-- The square's stations, in the map's order, each at the town's Attachment Spot_<name> (Model-Agent's
-- CleanACat_Area_TownRing), whose -Z faces the fountain.
TownMapRules.STATIONS =
	table.freeze({ "Leaderboards", "Stall", "EventBooth", "Codes", "Board", "Gift" }) :: { string }
TownMapRules.SPOT_PREFIX = "Spot_"
-- A trip to a station puts the player this many studs from its spot toward the fountain, facing the station.
TownMapRules.STATION_GAP = 6
-- A trip to a spa puts the player this many studs out from the plot's pivot on its street side (-Z), facing it:
-- just past the walk-in plot's front edge (about 35 studs from the pivot), on its forecourt.
TownMapRules.FRONT_STEP = 39

-- The trip `raw` names, or nil when it is not one: a station name, HOME, or SPA_PREFIX with a slot 1 to `plots`.
function TownMapRules.spot(raw: unknown, plots: number): string?
	if type(raw) ~= "string" or #raw > 16 then
		return nil
	end
	if raw == TownMapRules.HOME or table.find(TownMapRules.STATIONS, raw) then
		return raw
	end
	local digit: string? = string.match(raw, `^{TownMapRules.SPA_PREFIX}(%d)$`)
	local slot = if digit then tonumber(digit) else nil
	if slot and slot >= 1 and slot <= plots then
		return raw
	end
	return nil
end

-- The spa slot a trip goes to: the player's own for HOME, the named one for SpaN, nil for a station.
function TownMapRules.slotOf(spot: string, own: number?): number?
	if spot == TownMapRules.HOME then
		return own
	end
	local digit: string? = string.match(spot, `^{TownMapRules.SPA_PREFIX}(%d)$`)
	return if digit then tonumber(digit) else nil
end

-- Whether a trip may start now: the switch and the ring on, no cat carried, and the cooldown passed since `last`.
function TownMapRules.allowed(
	on: boolean,
	ring: boolean,
	carrying: boolean,
	last: number?,
	now: number
): boolean
	if not on or not ring or carrying then
		return false
	end
	return last == nil or now - last >= TownMapRules.COOLDOWN
end

return table.freeze(TownMapRules)
