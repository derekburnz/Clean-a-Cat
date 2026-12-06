--!strict
-- LaterStepRules: the later wash steps a cat takes after the fluff and before the bows (#267): the Bubble Bath for a
-- smell and the Pawdicure for long claws. Pure functions for ScrubController and the specs. The numbers are drafts
-- in WashDraft. These steps are only a look on the player's device: the server pays from the save, as for the dryer.
local CatRules = require(script.Parent:WaitForChild("CatRules"))
local WashDraft = require(script.Parent:WaitForChild("WashDraft"))

local LaterStepRules = {}

-- The later needs this cat's wash goes through, in the wash's order: each one it needs whose station is built (not
-- in `locked`) and that is on (CatRules.needOn: its switch, or the dirt levels').
function LaterStepRules.steps(
	needs: { CatRules.Need },
	locked: { CatRules.Need },
	isOn: (flag: string) -> boolean
): { CatRules.Need }
	local out: { CatRules.Need } = {}
	for _, need in CatRules.LATER_NEEDS do
		if
			table.find(needs, need) ~= nil
			and table.find(locked, need) == nil
			and CatRules.needOn(need, isOn)
		then
			table.insert(out, need)
		end
	end
	return out
end

-- (switch stepOrder, issue 1721 part A) Derek on 2026-12-04: "the minigames seem a little off in order of things":
-- clean off the dirt, soap, rinse, then "a brush fur to be pretty", then a bow and picture. With the switch the bath
-- and the claws come before the brush: scrub, soap, rinse, claws, brush, bow, picture. The same steps and the same
-- count; only the order. Nothing changes on the server: it checks the scrub, the brush strokes, the bow and the
-- photo in the order it always has, and the bath and the claws are a look on the player's device either way.
LaterStepRules.ORDER_FLAG = "stepOrder"
-- In a wash's plan (ScrubController.plan) while that order is in use, so the step bar draws the same order.
LaterStepRules.BRUSH_LAST = "brushLast"

-- The stage a cat is at (SpaRules.Stage) while its later steps run: fluffed, or clean when they come before the brush.
function LaterStepRules.at(brushLast: boolean): string
	return if brushLast then "clean" else "fluffed"
end

-- Whether a drag on the cat brushes it: the cat is clean, no later step is under way and, when the later steps come
-- first, none of them is still to come (`left` of them are).
function LaterStepRules.canBrush(
	stage: string,
	step: string?,
	left: number,
	brushLast: boolean
): boolean
	return stage == "clean" and step == nil and (not brushLast or left <= 0)
end

-- The step bar's order: the places of `stages` (the HUD's names, in today's order) as they are drawn. With
-- `brushLast` the brush ("clean") moves to just after the last later step ("bath", "claws"); else nothing moves.
function LaterStepRules.barOrder(stages: { string }, brushLast: boolean): { number }
	local out: { number } = {}
	for index in stages do
		table.insert(out, index)
	end
	if not brushLast then
		return out
	end
	local brush = table.find(stages, "clean")
	local last = 0
	for index, stage in stages do
		if stage == "bath" or stage == "claws" then
			last = index
		end
	end
	if brush == nil or brush > last then
		return out -- no brush, no later step (last is 0), or the brush is after them already
	end
	table.remove(out, brush)
	table.insert(out, last, brush) -- `last` moved down one place when the brush left, so this is just after it
	return out
end

-- How many of `count` suds puffs a swirl of `travel` studs has cleared: all of them at `full` studs
-- (WashDraft.SWIRL_TRAVEL when nil; WashPace's with the switch washPace).
function LaterStepRules.sudsGone(travel: number, count: number, full: number?): number
	if count <= 0 then
		return 0
	end
	return math.clamp(math.floor(travel / (full or WashDraft.SWIRL_TRAVEL) * count), 0, count)
end

-- True once a press held from `since` has lasted `hold` seconds (WashDraft.CLAW_HOLD when nil) at `now`.
function LaterStepRules.held(since: number, now: number, hold: number?): boolean
	return now - since >= (hold or WashDraft.CLAW_HOLD)
end

return table.freeze(LaterStepRules)
