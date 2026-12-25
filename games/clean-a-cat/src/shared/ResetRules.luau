--!strict
-- ResetRules: "Reset my game" in Settings (issue 1037, Derek's playtest of 2026-11-27: "add a reset account in
-- settings so I can wipe and reset from tutorial easy"). Behind the switch resetSave, off by default.
--
-- Who: only on the dev game, in Studio, or for the owner of the game's Roblox group (rank OWNER_RANK) on any game,
-- until Derek says players get it. The server sets the Player attribute CanResetSave (ATTRIBUTE) to true for a player
-- who may, so Settings shows the row only then; it checks again on the request.
-- What: the save goes back to a new one (SaveSchema.template), so the next join starts at the opening. KEPT stays:
-- the purchase receipts (so a Robux purchase Roblox sends again is never granted twice) and the game passes the save
-- knows about (Roblox owns those; Lou comes back from his pass on the next join). (issue 2964) What Robux bought stays
-- too: the looks packs and the Top Supporters total (KEPT), the CatPass's paid track (PASS_KEPT: bought, credit,
-- claimed paid levels, things owned and worn) and the Winter Bells items whose source is Robux (ChristmasRules.PAID).
-- (issue 4356) Also the Thank You record and the saved Finish now credits (KEPT; a bought credit and an earned one look
-- the same in the save, so all stay), the pets the CatPass's paid track gave (paidPets: their level stays claimed, so
-- the pass never gives them again), and what Robux snow globe rolls gave: a pet, and the paid part of the shards.
-- (issue 4369) The unopened crates bought with Robux stay as well (CrateRules.boughtHeld); earned ones go.
-- `keep` runs again on the last save as the server lets go of it, so a receipt granted after the request still lands.
-- How: the server stores the new save as it lets go of the old one and kicks with KICK_TEXT; the rejoin loads it.
-- Everyone (switch resetAnyone, issue 3783, Derek 2026-12-21: "add a reset save button in settings to bottom right and
-- make players confirm it"): while it is on any player may reset, on any game, with or without resetSave; Settings shows
-- the Reset save row at the bottom right and its confirm (UI/ResetConfirm). What is kept is the same.
-- Pure, so tests/specs/ResetRules.spec.luau covers it.
local CatPassRules = require(script.Parent:WaitForChild("CatPassRules"))
local ChristmasRules = require(script.Parent:WaitForChild("ChristmasRules"))
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local EventGachaRules = require(script.Parent:WaitForChild("EventGachaRules"))
local SaveSchema = require(script.Parent:WaitForChild("SaveSchema"))

local ResetRules = {}

ResetRules.FLAG = "resetSave"
ResetRules.ANYONE_FLAG = "resetAnyone"
ResetRules.REMOTE = "RequestResetSave"
ResetRules.ATTRIBUTE = "CanResetSave"
ResetRules.OWNER_RANK = 255 -- a Roblox group's owner rank
ResetRules.KICK_TEXT = "Your game was reset. Rejoin to start again from the beginning."
ResetRules.KEPT = table.freeze({
	"receipts",
	"passes",
	"packs",
	"supporter",
	"thanks",
	"finishCredits",
}) :: { string }
-- The CatPass fields kept: what the paid track bought. Points, the free track and today's counts start again.
ResetRules.PASS_KEPT =
	table.freeze({ "season", "owned", "credit", "paid", "items", "wear" }) :: { string }

-- Whether a player may reset: the dev game or Studio for anyone, elsewhere only the group's owner.
function ResetRules.allowed(
	gameId: number,
	devGameId: number,
	isStudio: boolean,
	rank: number
): boolean
	return isStudio or gameId == devGameId or rank >= ResetRules.OWNER_RANK
end

-- Whether a player may reset now: anyone while resetAnyone is on (anyoneOn), else one `allowed` says may while
-- resetSave is on (saveOn).
function ResetRules.may(allowed: boolean, saveOn: boolean, anyoneOn: boolean): boolean
	return anyoneOn or (allowed and saveOn)
end

local function copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for key, inner in value do
		out[key] = copy(inner)
	end
	return out
end

-- The pets Robux gave, which no kept record gives again: each season's paid track pet, known by the gold frame that
-- comes with it (Pass.items, kept between seasons), and the Winter Bells pets in `items` (their source is Robux).
local function paidPets(pass: unknown, items: { string }): { SaveSchema.Pet }
	local out: { SaveSchema.Pet } = {}
	local owned = CatPassRules.clean(pass).items
	for _, season in CatPassRules.SEASONS do
		for _, reward in CatPassRules.rewards(season, CatPassRules.PAID, nil, false) do
			local frame = reward.also
			if
				reward.kind == "pet"
				and reward.item ~= nil
				and frame ~= nil
				and owned[CatPassRules.itemKey(frame)]
			then
				table.insert(
					out,
					{ id = #out + 1, kind = reward.item, star = reward.star or 1, slot = nil }
				)
			end
		end
	end
	for _, id in items do
		local entry = ChristmasRules.itemOf(id)
		if entry ~= nil and entry.kind == "pet" then
			table.insert(out, { id = #out + 1, kind = id, star = 1, slot = nil })
		end
	end
	return out
end

-- Copies `save`'s paid records (KEPT, PASS_KEPT, the Robux Winter Bells items and the paid pets) onto `fresh`, so the
-- old save can't change them later. Fields `save` lacks stay as `fresh` has them. The pets are written from the start
-- each time, so a second run gives none twice.
function ResetRules.keep(save: SaveSchema.Save, fresh: SaveSchema.Save)
	local old = save :: any
	local out = fresh :: any
	for _, key in ResetRules.KEPT do
		if old[key] ~= nil then
			out[key] = copy(old[key])
		end
	end
	if type(old.catPass) == "table" then
		local pass = {}
		for _, key in ResetRules.PASS_KEPT do
			pass[key] = copy(old.catPass[key])
		end
		out.catPass = pass
	end
	local sources = ChristmasRules.cleanSources(old.bellsSource)
	local items: { string } = {}
	local paid: { [string]: string } = {}
	for _, id in ChristmasRules.cleanOwned(old.bellsItems) do
		if sources[id] == ChristmasRules.PAID then
			table.insert(items, id)
			paid[id] = ChristmasRules.PAID
		end
	end
	if #items > 0 then
		out.bellsItems = items
		out.bellsSource = paid
	end
	local shards = EventGachaRules.clean(old.bellsGacha).paid
	if shards > 0 then
		out.bellsGacha = { shards = shards, paid = shards }
	end
	-- set each time, none too: a bought crate opened after the request is gone at release
	local crates = CrateRules.boughtHeld(old)
	out.crates = if crates > 0 then { [CrateRules.SHOP_KIND] = crates } else {}
	out.boughtCrates = if crates > 0 then crates else nil
	local pets = paidPets(old.catPass, items)
	out.pets = pets
	out.nextPetId = #pets + 1
end

-- A new save at `now` that keeps `save`'s paid records (keep).
function ResetRules.fresh(save: SaveSchema.Save, now: number): SaveSchema.Save
	local fresh = SaveSchema.template(now)
	ResetRules.keep(save, fresh)
	return fresh
end

return ResetRules
