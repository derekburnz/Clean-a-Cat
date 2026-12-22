--!strict
-- FuseSlotRules: fusing never leaves a pet slot empty while a spare pet is there (switch fuseSlots, issue 3919, Derek
-- 2026-12-22: "sometimes when fusing it bugs out slots"). Pure.
--
--   FuseSlotRules.pick(ids, pets, away)       the three ids a tile's Fuse sends: the tile's own pet or a slotted twin
--                                             first (the one kept), then spare twins, a slotted one only when no
--                                             spare is left. Nil when fewer than three are home.
--   FuseSlotRules.held(pets)                  the slots with a pet in them, read before a fuse
--   FuseSlotRules.refill(save, before, second, away)   after a fuse: each slot of `before` now empty gets the best pet
--                                             in the pen (EquipBestRules), the player's slots first. A slot that was
--                                             empty before stays empty. Returns how many pets moved.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local EquipBestRules = require(Shared:WaitForChild("EquipBestRules"))

local FuseSlotRules = {}

FuseSlotRules.FLAG = "fuseSlots"

type Away = { [number]: boolean }

function FuseSlotRules.pick(
	ids: { number },
	pets: { CrateRules.Pet },
	away: Away?
): { number }?
	local slotted: { [number]: boolean } = {}
	for _, pet in pets do
		if pet.slot ~= nil then
			slotted[pet.id] = true
		end
	end
	local inSlot: { number } = {}
	local spare: { number } = {}
	for _, id in ids do
		if not (away and away[id]) then
			table.insert(if slotted[id] then inSlot else spare, id)
		end
	end
	local out: { number } = {}
	-- the pet kept: a slotted one, so it stays in its slot a star higher
	local kept = table.remove(inSlot, 1)
	if kept ~= nil then
		table.insert(out, kept)
	end
	for _, list in { spare, inSlot } do
		for _, id in list do
			if #out < CrateRules.FUSE_COUNT then
				table.insert(out, id)
			end
		end
	end
	return if #out == CrateRules.FUSE_COUNT then out else nil
end

function FuseSlotRules.held(pets: { CrateRules.Pet }): { [string]: boolean }
	local out: { [string]: boolean } = {}
	for _, pet in pets do
		local slot: string? = pet.slot
		if slot ~= nil then
			out[slot] = true
		end
	end
	return out
end

local function isPlayers(slot: string): boolean
	return string.sub(slot, 1, #CrateRules.PLAYER_SLOT) == CrateRules.PLAYER_SLOT
end

function FuseSlotRules.refill(
	save: any,
	before: { [string]: boolean },
	second: boolean?,
	away: Away?
): number
	local now = FuseSlotRules.held(save.pets)
	local empty: { string } = {}
	for _, slot in CrateRules.slots(save, second) do
		if before[slot] and not now[slot] then
			table.insert(empty, slot)
		end
	end
	if #empty == 0 then
		return 0
	end
	table.sort(empty, function(a: string, b: string): boolean
		if isPlayers(a) ~= isPlayers(b) then
			return isPlayers(a)
		end
		return a < b
	end)
	local pen: { CrateRules.Pet } = {}
	for _, pet in save.pets do
		if pet.slot == nil and not (away and away[pet.id]) then
			table.insert(pen, pet)
		end
	end
	local moved = 0
	for _, move in EquipBestRules.plan(pen, empty) do
		if CrateRules.place(save, move.id, move.slot, second, away) then
			moved += 1
		end
	end
	return moved
end

return table.freeze(FuseSlotRules)
