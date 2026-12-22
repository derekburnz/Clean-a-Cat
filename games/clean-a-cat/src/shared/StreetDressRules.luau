--!strict
-- StreetDressRules: the street's dressing from Catch a Cat Cafe's town (issue 1768, Model-Agent's picks 1 and 3, PR
-- 2036) and the code stall (issue 1769, Design-Agent's store-tabs spec). Each piece has its own switch, off by
-- default, and each client places its own copies in one Workspace folder of its own; nothing is saved or sent.
--   streetArch  the welcome arch with its sign board at each street end (the street's StreetEnd1 and StreetEnd2 Attachments)
--   closedSpa   a dressed empty spa (curtains drawn, a mat, a sleeping cat on the step) over every plot nobody has,
--               at the plot's pivot, beside the waiting sign; it goes the moment a player takes the plot
--   emptyDoors  (issue 3317, Derek 2026-12-16: "no need to show this same thing on everystore just maybe have the
--               doors closed with a empty sign") every plot nobody has gets the spa's glass doors, shut and still,
--               with a small Empty sign hung on them; the closed spa keeps its drawn curtains but leaves out its
--               entrance pieces (the half shutter, the mat and the cat: its child Model ending in _Step), and the
--               waiting signpost is not placed (WaitingSignRules.YIELDS_TO)
--   emptyWalls  (issue 3727, Derek 2026-12-21: "empty spa's still have the 2 old entrance format at back of spa" and
--               "only 1 goes to hotel so fill that gap properly") every plot nobody has gets the hotel's doorway
--               at SpotGardenDoor shut with a plain door. The old VIP doorway beside it is wall in the plot models
--               themselves since issue 3962, so the back wall has one door with or without this switch
--   codeStall   (with codes and storeTabs) a small booth at the street's CodeStallSpot whose hand prompt opens the
--               store on its Codes tab; walking up opens nothing
-- A piece whose model or spot is missing is not placed. Pure, so tests/specs/StreetDressRules.spec.luau covers it.
local StreetDressRules = {}

StreetDressRules.FOLDER = "CleanACat_StreetDress" -- in Workspace, on this client only
StreetDressRules.ARCH_FLAG = "streetArch"
StreetDressRules.CLOSED_FLAG = "closedSpa"
StreetDressRules.STALL_FLAG = "codeStall"
StreetDressRules.EMPTY_FLAG = "emptyDoors"
StreetDressRules.EMPTY_DOORS_ASSET = "CleanACat_Prop_GlassDoors" -- Effects/GlassDoors slides the same model on a plot a player has
StreetDressRules.EMPTY_SIGN_ASSET = "CleanACat_Prop_EmptySign"
StreetDressRules.EMPTY_SCREEN = "Screen" -- the sign's face, front toward the street
StreetDressRules.EMPTY_TEXT = "Empty"
StreetDressRules.WALLS_FLAG = "emptyWalls"
-- The pieces in a free plot's back doorway, each at the plot's spot of that name (SpaLayout.slotSpot), in the order
-- their copies are numbered (EmptyWall_<slot>_<n>). One doorway, the hotel's: the old VIP doorway is wall in the
-- plot models (issue 3962) and its separate wall piece is gone.
StreetDressRules.WALL_FILLS = table.freeze({
	table.freeze({ spot = "SpotGardenDoor", asset = "CleanACat_Area_BackDoorShut" }), -- ExpansionRules.SPOT
}) :: { { spot: string, asset: string } }
StreetDressRules.CLOSED_STEP = "_Step" -- the end of the name of the closed spa's child Model with its entrance pieces
StreetDressRules.STALL_NEEDS = table.freeze({ "codes", "storeTabs" })
StreetDressRules.ARCH_ASSET = "CleanACat_Prop_StreetArch"
StreetDressRules.ARCH_SPOTS = table.freeze({ "StreetEnd1", "StreetEnd2" })
StreetDressRules.STALL_ASSET = "CleanACat_Prop_CodeStall"
StreetDressRules.STALL_SPOT = "CodeStallSpot"
StreetDressRules.STALL_PROMPT = "Prompt" -- the Attachment in the stall the hand prompt sits on
StreetDressRules.STALL_REACH = 8

-- The closed spa model for the plots placed now: the walk-in one, the big one or the first one.
function StreetDressRules.closedAsset(big: boolean, inside: boolean): string
	if inside then
		return "CleanACat_Prop_ClosedSpaInside"
	end
	return if big then "CleanACat_Prop_ClosedSpaBig" else "CleanACat_Prop_ClosedSpa"
end

-- Does the closed spa keep its entrance pieces? Not with the shut doors: the half shutter would hang in them.
function StreetDressRules.closedStep(isOn: (string) -> boolean): boolean
	return not isOn(StreetDressRules.EMPTY_FLAG)
end

-- The stall shows with its switch and every switch it needs.
function StreetDressRules.stallOn(isOn: (string) -> boolean): boolean
	if not isOn(StreetDressRules.STALL_FLAG) then
		return false
	end
	for _, flag in StreetDressRules.STALL_NEEDS do
		if not isOn(flag) then
			return false
		end
	end
	return true
end

-- What should stand now, by the name its copy has in the folder: the arches, a closed spa per free slot, shut doors
-- and an Empty sign per free slot, the back doorways' wall pieces per free slot and the stall. `free` lists the slots nobody has.
function StreetDressRules.wanted(isOn: (string) -> boolean, free: { number }): { string }
	local out: { string } = {}
	if isOn(StreetDressRules.ARCH_FLAG) then
		for _, spot in StreetDressRules.ARCH_SPOTS do
			table.insert(out, `Arch_{spot}`)
		end
	end
	if isOn(StreetDressRules.CLOSED_FLAG) then
		for _, slot in free do
			table.insert(out, `Closed_{slot}`)
		end
	end
	if isOn(StreetDressRules.EMPTY_FLAG) then
		for _, slot in free do
			table.insert(out, `EmptyDoors_{slot}`)
			table.insert(out, `EmptySign_{slot}`)
		end
	end
	if isOn(StreetDressRules.WALLS_FLAG) then
		for _, slot in free do
			for n in StreetDressRules.WALL_FILLS do
				table.insert(out, `EmptyWall_{slot}_{n}`)
			end
		end
	end
	if StreetDressRules.stallOn(isOn) then
		table.insert(out, "Stall")
	end
	return out
end

return table.freeze(StreetDressRules)
