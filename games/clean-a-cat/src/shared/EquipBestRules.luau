--!strict
-- Switch equipBest (issue 1585, Derek 2026-12-03: "for pets have an equip best buttons"): one tap puts the best pets
-- in every open slot, the player's first, then each hired helper's in hire order. Pure rules, so the client's button
-- and any later server remote work it out the same way.
--
--   EquipBestRules.FLAG                the switch
--   EquipBestRules.score(kind, star)   how good a pet is: its tips share plus its other perks (PerkRules); with
--                                      petTrim also a Snow pet's bells, which stand in for its tips in a winter event
--   EquipBestRules.plan(pets, slots)   the moves { { id, slot } } that leave the best pets in `slots`, in that order;
--                                      empty when the best are already on
--   EquipBestRules.done(pets, slots)   true when nothing would change

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local PerkRules = require(Shared:WaitForChild("PerkRules"))

local EquipBestRules = {}

EquipBestRules.FLAG = "equipBest"

export type Move = { id: number, slot: string }

function EquipBestRules.score(kind: string, star: number): number
	local perks = PerkRules.ofPet(kind, star) :: any
	local total = perks.tips :: number
	for _, key in PerkRules.EXTRA do
		total += (perks[key] or 0) :: number
	end
	if PerkRules.trimOn() then
		total += PerkRules.bellsOf(kind, star)
	end
	return total
end

-- The pets best first: higher score, then more stars, then the older pet (lower id), so the order never flickers.
local function ranked(pets: { CrateRules.Pet }): { CrateRules.Pet }
	local out = table.clone(pets)
	table.sort(out, function(a: CrateRules.Pet, b: CrateRules.Pet): boolean
		local sa, sb = EquipBestRules.score(a.kind, a.star), EquipBestRules.score(b.kind, b.star)
		if math.abs(sa - sb) > 1e-9 then
			return sa > sb
		end
		if a.star ~= b.star then
			return a.star > b.star
		end
		return a.id < b.id
	end)
	return out
end

function EquipBestRules.plan(pets: { CrateRules.Pet }, slots: { string }): { Move }
	local left = ranked(pets)
	local moves: { Move } = {}
	for _, slot in slots do
		local first = left[1]
		if first == nil then
			break
		end
		-- the slot's own pet stays when it is as good as the best one left, so a tie never moves pets around
		local pick = 1
		local bar = EquipBestRules.score(first.kind, first.star)
		for index, pet in left do
			if pet.slot == slot and EquipBestRules.score(pet.kind, pet.star) >= bar - 1e-9 then
				pick = index
				break
			end
		end
		local pet = table.remove(left, pick) :: CrateRules.Pet
		if pet.slot ~= slot then
			table.insert(moves, { id = pet.id, slot = slot })
		end
	end
	return moves
end

function EquipBestRules.done(pets: { CrateRules.Pet }, slots: { string }): boolean
	return #EquipBestRules.plan(pets, slots) == 0
end

return table.freeze(EquipBestRules)
