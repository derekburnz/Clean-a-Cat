--!strict
-- ExpeditionDeskRules: the Expedition check-in in the Cat Hotel lobby (issue 3573, switch expeditionDesk, which needs
-- hotelExpeditions). Pure, so tests/specs/ExpeditionDeskRules.spec.luau covers it.
--
--   ExpeditionDeskRules.on(isOn)                    both switches on
--   ExpeditionDeskRules.markShown(view, pets, now)  the red "!" over the desk: the expeditions are open and a crew is
--                                                   back (its time is up), or a crew slot is free and at least one
--                                                   pet can go (Easy needs no rarity, so any spare pet can start it).
--                                                   Marks tell the truth: no "!" for what the player cannot do now.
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

function ExpeditionDeskRules.on(isOn: (flag: string) -> boolean): boolean
	return isOn(ExpeditionDeskRules.FLAG) and ExpeditionRules.on(isOn)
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
