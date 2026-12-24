--!strict
-- GoalVarietyRules: goals that are not "wash more" or "buy more" (switch goalVariety, issue 3365; Derek, 2026-12-16:
-- "add things like go find a gift to goals and point them to nearest around the map have it be a player based one that
-- only they can see the gift and exclamation mark ... also add goals to checkout certain stands ... can throw in goals
-- of like opening crates also to keep it interesting"). GuideRules.VARIETY is PATH with these steps added after the
-- check in gift (about 3 minutes in) and a little later; the steps themselves are in GuideRules.
--   * A personal gift: GoalVarietyService picks a spot on the town ring (the one nearest the player's feet when the
--     goal starts), puts it in the Player attribute GIFT_ATTRIBUTE, and only that player's client draws a gift box and
--     its red ! there (GoalVarietyController). It stays until the player walks to it (the server checks the distance).
--   * A stand visit: the player's feet within STAND_REACH studs of the stand's solid body, checked on the server.
--   * Crates: GuideRules counts the crates a player opens (the "crate" fact).
-- What a player did is saved in save.goalMore ({ gift = true, stands = { Stall = true } }); nothing here costs Robux.
--   * (switch marketFree, issue 4172) The Market goal is done by taking the Market's free first item, not by arriving:
--     save.goalMore.free, set by TownStallService. MARKET_STEP is that goal's id.
-- Pure, so tests/specs/GoalVarietyRules.spec.luau covers it.
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))
local TownStallRules = require(script.Parent:WaitForChild("TownStallRules"))

local GoalVarietyRules = {}

GoalVarietyRules.FLAG = "goalVariety"
GoalVarietyRules.OPEN_FLAG = "goalGiftOpen" -- (issue 3810) the found gift opens a real gift (TownGiftService.openFor)
GoalVarietyRules.GIFT_ATTRIBUTE = "GoalGiftAt" -- Player attribute: where this player's own gift stands (Vector3), or nil
GoalVarietyRules.GIFT_FOLDER = "GoalGift" -- Workspace folder of the local gift model (client only)
GoalVarietyRules.GIFT_REACH = 6 -- studs, flat: walking this near the gift picks it up
GoalVarietyRules.STAND_REACH = 9 -- studs from the stand's body box
GoalVarietyRules.CHECK_SECONDS = 0.5
GoalVarietyRules.SPOT_TRIES = 24 -- ring points tried before giving up for this check

-- The stands a goal can ask for: the goal's id, the station (TownPropRules), its words and picture.
export type Stand = { id: string, station: string, text: string, picture: string, flags: { string } }
GoalVarietyRules.STANDS = table.freeze({
	table.freeze({
		id = "visitStall",
		station = "Stall",
		text = "Visit the Market",
		picture = "TownPinStall",
		flags = table.freeze({ "townRing", "townStall" }),
	}),
	table.freeze({
		id = "visitBoards",
		station = "Leaderboards",
		text = "Visit the Top Players board",
		picture = "TownPinLeaderboards",
		flags = table.freeze({ "townRing", "townBoards" }),
	}),
	table.freeze({
		id = "visitBoard",
		station = "Board",
		text = "Visit the What's new board",
		picture = "TownPinBoard",
		flags = table.freeze({ "townRing", "streetBoard" }),
	}),
}) :: { Stand }

-- The stand a goal id asks for, or nil.
function GoalVarietyRules.standOf(id: string?): Stand?
	for _, stand in GoalVarietyRules.STANDS do
		if stand.id == id then
			return stand
		end
	end
	return nil
end

export type More = { gift: boolean?, stands: { [string]: boolean }?, free: boolean? }

GoalVarietyRules.MARKET_STEP = "visitStall"

-- A save's goalMore made safe: only the known keys, only true values.
function GoalVarietyRules.clean(raw: unknown): More
	local out: More = {}
	if type(raw) ~= "table" then
		return out
	end
	local data = raw :: { [string]: unknown }
	if data.gift == true then
		out.gift = true
	end
	if data.free == true then
		out.free = true -- (marketFree) the Market's free first item is taken
	end
	local stands = data.stands
	if type(stands) == "table" then
		local kept: { [string]: boolean } = {}
		for _, stand in GoalVarietyRules.STANDS do
			if (stands :: { [string]: unknown })[stand.station] == true then
				kept[stand.station] = true
			end
		end
		out.stands = kept
	end
	return out
end

-- Whether a save's goalMore says the Market's free first item is taken.
function GoalVarietyRules.freeTaken(raw: unknown): boolean
	return GoalVarietyRules.clean(raw).free == true
end

-- Which goal ids hold for a save's goalMore (the state steps of GuideRules.state). `isOn` reads the switches (left
-- out, LiveFlags does): with marketFree in the game the Market goal holds once the free item is taken.
function GoalVarietyRules.state(raw: unknown, isOn: ((string) -> boolean)?): { [string]: boolean }
	local more = GoalVarietyRules.clean(raw)
	local out: { [string]: boolean } = { findGift = more.gift == true }
	for _, stand in GoalVarietyRules.STANDS do
		out[stand.id] = more.stands ~= nil and more.stands[stand.station] == true
	end
	if TownStallRules.freeOn(isOn or LiveFlags.isOn) then
		out[GoalVarietyRules.MARKET_STEP] = more.free == true
	end
	return out
end

-- Flat distance in studs from `local_` (a point in the box's own frame, from CFrame:PointToObjectSpace) to the box of
-- `size` centred on that frame's origin (0 inside it).
function GoalVarietyRules.boxDistance(local_: Vector3, size: Vector3): number
	local dx = math.max(math.abs(local_.X) - size.X / 2, 0)
	local dz = math.max(math.abs(local_.Z) - size.Z / 2, 0)
	return math.sqrt(dx * dx + dz * dz)
end

-- Whether `feet` is within `reach` studs (flat) of `at`.
function GoalVarietyRules.within(feet: Vector3, at: Vector3, reach: number): boolean
	local dx, dz = feet.X - at.X, feet.Z - at.Z
	return dx * dx + dz * dz <= reach * reach
end

-- Of `spots`, the one nearest `from` (flat); nil for none.
function GoalVarietyRules.nearest(from: Vector3, spots: { Vector3 }): Vector3?
	local best: Vector3? = nil
	local bestDistance = math.huge
	for _, spot in spots do
		local d = (spot - from) * Vector3.new(1, 0, 1)
		if d.Magnitude < bestDistance then
			best, bestDistance = spot, d.Magnitude
		end
	end
	return best
end

return table.freeze(GoalVarietyRules)
