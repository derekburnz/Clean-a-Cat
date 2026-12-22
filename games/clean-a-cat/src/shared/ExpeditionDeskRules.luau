--!strict
-- ExpeditionDeskRules: the Expedition check-in in the Cat Hotel lobby (issue 3573, switch expeditionDesk, which needs
-- hotelExpeditions). Pure, so tests/specs/ExpeditionDeskRules.spec.luau covers it.
--
--   ExpeditionDeskRules.on(isOn)                    both switches on
--   ExpeditionDeskRules.markShown(view, pets, now)  the red "!" over the desk: the expeditions are open and a crew is
--                                                   back (its time is up), or a crew slot is free and at least one
--                                                   pet can go (Easy needs no rarity, so any spare pet can start it).
--                                                   Marks tell the truth: no "!" for what the player cannot do now.
--   ExpeditionDeskRules.ringOn(isOn)                (expeditionRing, issue 3720) the desk's half ring opens the
--                                                   Expeditions window on walk-up, as every town stand's ring does:
--                                                   its own switch with expeditionDesk. WalkUpController measures it
--                                                   from the desk's PromptSpot, out to RING_RADIUS studs.
--   ExpeditionDeskRules.guideOn(isOn)               (expeditionGuide, issue 3909) the check-in's cat is the adventurer
--                                                   (GUIDE_ASSET) in place of the plain Marble cat: its own switch
--                                                   with expeditionDesk, since it is sized for the check-in's counter.
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local ExpeditionRules = require(script.Parent:WaitForChild("ExpeditionRules"))
local ExpeditionViewRules = require(script.Parent:WaitForChild("ExpeditionViewRules"))

local ExpeditionDeskRules = {}

ExpeditionDeskRules.FLAG = "expeditionDesk"
ExpeditionDeskRules.SPOT = "SpotExpeditionDesk" -- the hotel's lobby spot (hotel.py EXPEDITION_AT)
ExpeditionDeskRules.ASSET = "CleanACat_Prop_ExpeditionDeskCheckIn"
ExpeditionDeskRules.MODEL_NAME = "ExpeditionDesk" -- the hotel's child that holds the desk and its guide
ExpeditionDeskRules.SIGN_ENDING = "_SignFace" -- the sign board's face part, where the word goes
ExpeditionDeskRules.SIGN_WORD = "Expeditions"
ExpeditionDeskRules.PROMPT_SPOT = "PromptSpot"
ExpeditionDeskRules.PROMPT_NAME = "CleanACat_ExpeditionPrompt" -- ExpeditionController's hand prompt on the spot
ExpeditionDeskRules.GUIDE_FLAG = "expeditionGuide"
ExpeditionDeskRules.GUIDE_ASSET = "CleanACat_Prop_ExpeditionGuide" -- pivot between its feet: it stands on GuideSpot
ExpeditionDeskRules.RING_FLAG = "expeditionRing"
-- Studs from the PromptSpot (the middle of the mint half ring, 1.7 in front of the counter) that count as on the ring:
-- the mat's half disc reaches about 3.2 from the counter's front, so this covers the mat and a step past its rim.
ExpeditionDeskRules.RING_RADIUS = 2.6

function ExpeditionDeskRules.on(isOn: (flag: string) -> boolean): boolean
	return isOn(ExpeditionDeskRules.FLAG) and ExpeditionRules.on(isOn)
end

function ExpeditionDeskRules.ringOn(isOn: (flag: string) -> boolean): boolean
	return isOn(ExpeditionDeskRules.RING_FLAG) and ExpeditionDeskRules.on(isOn)
end

function ExpeditionDeskRules.guideOn(isOn: (flag: string) -> boolean): boolean
	return isOn(ExpeditionDeskRules.GUIDE_FLAG) and ExpeditionDeskRules.on(isOn)
end

function ExpeditionDeskRules.markShown(
	view: ExpeditionViewRules.View,
	pets: { CrateRules.Pet },
	now: number
): boolean
	if not view.open then
		return false
	end
	local state: ExpeditionRules.State = { wins = view.wins, crews = view.crews }
	for _, crew in state.crews do
		if crew.endsAt <= now then
			return true
		end
	end
	return ExpeditionRules.freeSlot(state) ~= nil and #ExpeditionRules.spare(pets, state) > 0
end

return table.freeze(ExpeditionDeskRules)
