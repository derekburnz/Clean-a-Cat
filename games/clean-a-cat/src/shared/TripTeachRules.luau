--!strict
-- TripTeachRules: the first expedition, taught in place (issue 4202; Derek 2026-12-23: "add a context tutorial after
-- cat hotel unlocked showing expiditions"). A player who has never brought a crew home gets one pointer at a time on
-- the real controls. Nothing opens by itself, nothing is dimmed or blocked, and it is gone for good after the first
-- Collect (the save's mark MARK, kept like BubbleRules' "moreTray"). Pure, so tests/specs/TripTeachRules.spec.luau
-- covers it; TripTeachController reads the facts and draws.
--
-- Switch tripOnce (issue 4719; Derek 2026-12-27: "this arrow line should never be in the game not even when its first
-- unlocked instead only once on unlock have the yellow arrow pointing to the stand at the end (not the line)"). The
-- first build (switch tripTeach, gone) led a floor line to the check-in on every join. Outside the window there is now
-- one yellow arrow over the check-in, once, in the session that opens the hotel, and never a line.
--
--   TripTeachRules.on(isOn)            the switch with the board, the check-in and the expeditions it points at
--   TripTeachRules.step(facts)         the one pointer due now:
--       "stand"    the yellow arrow over the Expedition check-in, window shut and the player free (standDue)
--       "easy"     the guide arrow beside the first expedition's card on the board
--       "fill"     beside Auto fill on the crew page, while no crew that can go is picked
--       "send"     beside Send, once the picked crew can go
--       "collect"  beside Collect on a back crew's card
--       "none"     nothing: not due, a crew is out, or another page shows
--   TripTeachRules.taught(view, seen)  true once the lesson is over for this save
--   TripTeachRules.unlock(was, open, on)   whether the hotel opened in this session, from each state the server sends
--   TripTeachRules.standDue(...)           whether the arrow over the check-in may show
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local ExpeditionBoardRules = require(script.Parent:WaitForChild("ExpeditionBoardRules"))
local ExpeditionDeskRules = require(script.Parent:WaitForChild("ExpeditionDeskRules"))
local ExpeditionRules = require(script.Parent:WaitForChild("ExpeditionRules"))
local ExpeditionViewRules = require(script.Parent:WaitForChild("ExpeditionViewRules"))

local TripTeachRules = {}

TripTeachRules.FLAG = "tripOnce"
TripTeachRules.MARK = "firstTrip" -- BubbleRules.MARKS: the first crew was collected
TripTeachRules.FIRST = ExpeditionRules.LIST[1].key -- the expedition every save starts with
TripTeachRules.STAND_MARK = "tripStand" -- BubbleRules.MARKS: the arrow over the check-in showed
TripTeachRules.STAND_SECONDS = 30 -- how long that arrow shows in all; opening the window ends it sooner
TripTeachRules.HOME_GAP = 8 -- studs out from the own plot's box where it still shows (the forecourt)

export type Step = "none" | "stand" | "easy" | "fill" | "send" | "collect"
-- "unknown": no state yet, or the expeditions' switches are not read; "shut": the hotel is not open; "now": it opened
-- in this session; "old": it was open when the player came
export type Unlock = "unknown" | "shut" | "now" | "old"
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
	stand: boolean, -- TripTeachRules.standDue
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
		return "none" -- the check-in's own "!" says that a crew is back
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
	return if facts.free and facts.stand then "stand" else "none"
end

-- `was` with one more state from the server: `open` is the state's, `on` whether this client sees the expeditions'
-- switches on. A new server says "not open" to everyone until it has read its switches, so only a "not open" heard
-- with the switches on counts as a hotel that is not there yet.
function TripTeachRules.unlock(was: Unlock, open: boolean, on: boolean): Unlock
	if was == "now" or was == "old" then
		return was
	end
	if open then
		return if was == "shut" then "now" else "old"
	end
	return if on then "shut" else was
end

-- Only in the session that opened the hotel, and once per save: `started` is an arrow that began in this session (its
-- mark is in the save by then), `ended` one the player answered by opening the window, `shown` its seconds so far.
function TripTeachRules.standDue(
	unlock: Unlock,
	seen: { [string]: boolean }?,
	started: boolean,
	ended: boolean,
	shown: number
): boolean
	if unlock ~= "now" or seen == nil or ended or shown >= TripTeachRules.STAND_SECONDS then
		return false
	end
	return started or not seen[TripTeachRules.STAND_MARK]
end

return table.freeze(TripTeachRules)
