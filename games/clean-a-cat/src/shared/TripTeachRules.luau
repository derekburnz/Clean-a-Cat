--!strict
-- TripTeachRules: the first expedition, taught in place (issue 4202, switch tripTeach; Derek 2026-12-23: "add a
-- context tutorial after cat hotel unlocked showing expiditions"). Once the Cat Hotel is open, a player who has never
-- brought a crew home is led, one pointer at a time on the real controls, to send a first crew and to collect what
-- comes back. Nothing opens by itself, nothing is dimmed or blocked, and it is gone for good after the first Collect
-- (the save's mark MARK, kept like BubbleRules' "moreTray"). Pure, so tests/specs/TripTeachRules.spec.luau covers it;
-- TripTeachController reads the facts and draws.
--
--   TripTeachRules.on(isOn)            the switch with the board, the check-in and the expeditions it points at
--   TripTeachRules.step(facts)         the one pointer due now:
--       "walk"     the floor trail to the Expedition check-in (through the back door), window shut and the player free
--       "easy"     the guide arrow beside the first expedition's card on the board
--       "fill"     beside Auto fill on the crew page, while no crew that can go is picked
--       "send"     beside Send, once the picked crew can go
--       "collect"  beside Collect on a back crew's card
--       "none"     nothing: not due, a crew is out, or another page shows
--   TripTeachRules.taught(view, seen)  true once the lesson is over for this save
--   TripTeachRules.trailDue(shows, restedAt, now)   whether the trail may start again (it rests between shows)
--   TripTeachRules.goal(playerZ, deskZ)             "door" or "desk": where the trail leads, from how far the player
--                                                   and the desk stand through the back door (studs along the door's
--                                                   own facing; the same sign is the same side of the back wall)
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local ExpeditionBoardRules = require(script.Parent:WaitForChild("ExpeditionBoardRules"))
local ExpeditionDeskRules = require(script.Parent:WaitForChild("ExpeditionDeskRules"))
local ExpeditionRules = require(script.Parent:WaitForChild("ExpeditionRules"))
local ExpeditionViewRules = require(script.Parent:WaitForChild("ExpeditionViewRules"))

local TripTeachRules = {}

TripTeachRules.FLAG = "tripTeach"
TripTeachRules.MARK = "firstTrip" -- BubbleRules.MARKS: the first crew was collected
TripTeachRules.FIRST = ExpeditionRules.LIST[1].key -- the expedition every save starts with
TripTeachRules.TRAIL_SECONDS = 20 -- one show of the trail
TripTeachRules.TRAIL_REST = 60 -- seconds between two shows
TripTeachRules.TRAIL_SHOWS = 3 -- shows per session and part (send, collect): a pointer, never a nag
TripTeachRules.ARRIVE = 6 -- studs from the check-in where the trail is done
TripTeachRules.HOME_GAP = 8 -- studs out from the own plot's box where the trail still starts (the forecourt)
TripTeachRules.PASS = 1 -- studs past the back wall that count as through the door

export type Step = "none" | "walk" | "easy" | "fill" | "send" | "collect"
export type Facts = {
	on: boolean, -- TripTeachRules.on
	hints: boolean, -- the player's Hints setting
	seen: { [string]: boolean }?, -- the save's marks; nil until the save loads
	view: ExpeditionViewRules.View,
	pets: { CrateRules.Pet },
	now: number, -- server time
	window: boolean, -- the Expeditions window shows
	page: string?, -- the board's page while it shows: "board", "crew" or "result"
	canStart: boolean, -- the crew page's picked crew can go
	free: boolean, -- nothing else holds the player: no wash, no cat in the arms, no window, no other trail
}

function TripTeachRules.on(isOn: (flag: string) -> boolean): boolean
	return isOn(TripTeachRules.FLAG)
		and isOn(ExpeditionBoardRules.FLAG)
		and ExpeditionDeskRules.on(isOn)
end

function TripTeachRules.taught(view: ExpeditionViewRules.View, seen: { [string]: boolean }): boolean
	if seen[TripTeachRules.MARK] then
		return true
	end
	-- a save that won an expedition before the switch came needs no lesson
	for _, count in view.wins do
		if count > 0 then
			return true
		end
	end
	return false
end

function TripTeachRules.step(facts: Facts): Step
	local seen = facts.seen
	local view = facts.view
	if not facts.on or not facts.hints or seen == nil or not view.open then
		return "none"
	end
	if TripTeachRules.taught(view, seen) then
		return "none"
	end
	local state: ExpeditionRules.State = { wins = view.wins, crews = view.crews }
	local out, back = false, false
	for _, crew in state.crews do
		out = true
		if crew.endsAt <= facts.now then
			back = true
		end
	end
	if back then
		if facts.window then
			return if facts.page == "board" then "collect" else "none"
		end
		return if facts.free then "walk" else "none"
	end
	-- the crew is on its way: nothing to do until it is back
	if out or #ExpeditionRules.spare(facts.pets, state) == 0 then
		return "none"
	end
	if facts.window then
		if facts.page == "board" then
			return "easy"
		elseif facts.page == "crew" then
			return if facts.canStart then "send" else "fill"
		end
		return "none"
	end
	return if facts.free then "walk" else "none"
end

function TripTeachRules.trailDue(shows: number, restedAt: number?, now: number): boolean
	if shows >= TripTeachRules.TRAIL_SHOWS then
		return false
	end
	return restedAt == nil or now - restedAt >= TripTeachRules.TRAIL_REST
end

function TripTeachRules.goal(playerZ: number, deskZ: number): "door" | "desk"
	if playerZ * deskZ > 0 and math.abs(playerZ) > TripTeachRules.PASS then
		return "desk"
	end
	return "door"
end

return table.freeze(TripTeachRules)
