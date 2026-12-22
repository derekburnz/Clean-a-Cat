--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))
local EquipBestRules = require(Shared:WaitForChild("EquipBestRules"))
local FuseAllRules = require(Shared:WaitForChild("FuseAllRules"))
local FuseSlotRules = require(Shared:WaitForChild("FuseSlotRules"))

local function kindOf(rarity: string): string
	return (CrateRules.PETS[rarity] :: { string })[1]
end

local EPIC, RARE, COMMON = kindOf("Epic"), kindOf("Rare"), kindOf("Common")

local function saveOf(pets: { CrateRules.Pet }): any
	return { pets = pets, workers = { Lou = {} }, crates = {}, nextPetId = 100 }
end

local function slotOf(save: any, slot: string): CrateRules.Pet?
	for _, pet in save.pets do
		if pet.slot == slot then
			return pet
		end
	end
	return nil
end

return function()
	describe("FuseSlotRules.pick", function()
		it("uses up spare twins and leaves the other slotted ones alone", function()
			local pets: { CrateRules.Pet } = {
				{ id = 1, kind = EPIC, star = 1, slot = "Lou1" },
				{ id = 2, kind = EPIC, star = 1, slot = "Lou2" },
				{ id = 3, kind = EPIC, star = 1 },
				{ id = 4, kind = EPIC, star = 1 },
			}
			local tile = CrateViewRules.tiles(pets, true)[1]
			-- the bug: the tile's own three hold both slotted pets
			local old = CrateViewRules.fuseIds(tile) :: { number }
			expect(table.find(old, 1) ~= nil and table.find(old, 2) ~= nil).to.equal(true)
			local save = saveOf(pets)
			local ids = FuseSlotRules.pick(tile.ids, pets, nil) :: { number }
			expect(CrateRules.fuse(save, ids)).to.be.ok()
			expect(slotOf(save, "Lou1")).to.be.ok()
			expect(slotOf(save, "Lou2")).to.be.ok()
		end)

		it("takes slotted twins when no spare is left, never one that is away", function()
			local pets: { CrateRules.Pet } = {
				{ id = 1, kind = EPIC, star = 1, slot = "Lou1" },
				{ id = 2, kind = EPIC, star = 1, slot = "Lou2" },
				{ id = 3, kind = EPIC, star = 1 },
				{ id = 4, kind = EPIC, star = 1 },
			}
			local ids = FuseSlotRules.pick({ 1, 2, 3, 4 }, pets, { [3] = true }) :: { number }
			expect(table.concat(ids, ",")).to.equal("1,4,2")
			expect(FuseSlotRules.pick({ 1, 2, 3, 4 }, pets, { [3] = true, [4] = true })).to.equal(
				nil
			)
		end)
	end)

	describe("FuseSlotRules.refill", function()
		it("puts the best pets left in the slots a fuse emptied, the player's first", function()
			local save = saveOf({
				{ id = 1, kind = EPIC, star = 1, slot = "Lou2" },
				{ id = 2, kind = EPIC, star = 1, slot = "Lou1" },
				{ id = 3, kind = EPIC, star = 1, slot = "player" },
				{ id = 4, kind = COMMON, star = 1 },
				{ id = 5, kind = RARE, star = 1 },
			})
			local held = FuseSlotRules.held(save.pets)
			expect(CrateRules.fuse(save, { 1, 2, 3 })).to.be.ok()
			expect(slotOf(save, "Lou1")).to.equal(nil)
			expect(FuseSlotRules.refill(save, held, true, {})).to.equal(2)
			expect((slotOf(save, "player") :: CrateRules.Pet).id).to.equal(5)
			expect((slotOf(save, "Lou1") :: CrateRules.Pet).id).to.equal(4)
			expect((slotOf(save, "Lou2") :: CrateRules.Pet).star).to.equal(2)
		end)

		it("leaves a slot that was empty before, and pets that are away, alone", function()
			local save = saveOf({
				{ id = 1, kind = EPIC, star = 1, slot = "Lou2" },
				{ id = 2, kind = EPIC, star = 1, slot = "Lou1" },
				{ id = 3, kind = EPIC, star = 1 },
				{ id = 4, kind = RARE, star = 1 },
				{ id = 5, kind = COMMON, star = 1 },
				{ id = 6, kind = COMMON, star = 1 },
			})
			local held = FuseSlotRules.held(save.pets)
			CrateRules.fuse(save, { 1, 2, 3 })
			expect(FuseSlotRules.refill(save, held, true, { [4] = true })).to.equal(1)
			expect((slotOf(save, "Lou1") :: CrateRules.Pet).id).to.equal(5)
			expect(slotOf(save, "player")).to.equal(nil)
			expect(slotOf(save, "player2")).to.equal(nil)
		end)

		it("keeps slots filled through a whole Fuse all", function()
			local pets: { CrateRules.Pet } = {}
			local slots = { "player", "player2", "Lou1", "Lou2" }
			for id = 1, 9 do
				table.insert(pets, { id = id, kind = EPIC, star = 1, slot = slots[id] })
			end
			for id = 10, 13 do
				table.insert(pets, { id = id, kind = if id == 10 then RARE else COMMON, star = 1 })
			end
			local save = saveOf(pets)
			local held = FuseSlotRules.held(save.pets)
			for _, ids in FuseAllRules.plan(save.pets, nil).steps do
				expect(CrateRules.fuse(save, ids)).to.be.ok()
			end
			FuseSlotRules.refill(save, held, true, {})
			local filled = 0
			for _, slot in slots do
				filled += if slotOf(save, slot) then 1 else 0
			end
			expect(filled).to.equal(math.min(#slots, #save.pets))
		end)
	end)

	describe("a slot an older fuse left empty", function()
		it("still takes a tapped pet, and Equip Best fills it", function()
			local pets: { CrateRules.Pet } = {
				{ id = 1, kind = RARE, star = 1, slot = "Lou2" },
				{ id = 2, kind = EPIC, star = 1 },
			}
			local tiles = CrateViewRules.tiles(pets, true)
			local id, slot = CrateViewRules.placeFor(tiles[1], "Lou1", pets)
			local save = saveOf(pets)
			expect(CrateRules.place(save, id :: number, slot, true)).to.equal(true)
			expect((slotOf(save, "Lou1") :: CrateRules.Pet).id).to.equal(2)
			CrateRules.place(save, 2, nil, true)
			local moves = EquipBestRules.plan(save.pets, { "Lou1", "Lou2" })
			for _, move in moves do
				CrateRules.place(save, move.id, move.slot, true)
			end
			expect(slotOf(save, "Lou1")).to.be.ok()
			expect(slotOf(save, "Lou2")).to.be.ok()
		end)
	end)
end
