--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local EquipBestRules = require(Shared:WaitForChild("EquipBestRules"))

local function kindOf(rarity: string): string
	return (CrateRules.PETS[rarity] :: { string })[1]
end

return function()
	describe("EquipBestRules.plan", function()
		it("puts the best pet with the player first, then the helpers in order", function()
			local pets: { CrateRules.Pet } = {
				{ id = 1, kind = kindOf("Common"), star = 1 },
				{ id = 2, kind = kindOf("Legendary"), star = 1 },
				{ id = 3, kind = kindOf("Rare"), star = 1 },
			}
			local moves = EquipBestRules.plan(pets, { "player", "jo1" })
			expect(#moves).to.equal(2)
			expect(moves[1].id).to.equal(2)
			expect(moves[1].slot).to.equal("player")
			expect(moves[2].id).to.equal(3)
			expect(moves[2].slot).to.equal("jo1")
		end)

		it("does nothing when the best are already on", function()
			local pets: { CrateRules.Pet } = {
				{ id = 1, kind = kindOf("Common"), star = 1 },
				{ id = 2, kind = kindOf("Legendary"), star = 1, slot = "player" },
				{ id = 3, kind = kindOf("Rare"), star = 1, slot = "jo1" },
			}
			expect(#EquipBestRules.plan(pets, { "player", "jo1" })).to.equal(0)
			expect(EquipBestRules.done(pets, { "player", "jo1" })).to.equal(true)
		end)

		it("moves a better pet from a helper to the player", function()
			local pets: { CrateRules.Pet } = {
				{ id = 1, kind = kindOf("Common"), star = 1, slot = "player" },
				{ id = 2, kind = kindOf("Legendary"), star = 1, slot = "jo1" },
			}
			local moves = EquipBestRules.plan(pets, { "player", "jo1" })
			expect(moves[1].id).to.equal(2)
			expect(moves[1].slot).to.equal("player")
			expect(moves[2].id).to.equal(1)
			expect(moves[2].slot).to.equal("jo1")
		end)

		it("never moves a pet for a tie", function()
			local kind = kindOf("Rare")
			local pets: { CrateRules.Pet } = {
				{ id = 1, kind = kind, star = 1 },
				{ id = 2, kind = kind, star = 1, slot = "player" },
			}
			expect(#EquipBestRules.plan(pets, { "player" })).to.equal(0)
		end)

		it("counts stars", function()
			local kind = kindOf("Common")
			expect(EquipBestRules.score(kind, 2) > EquipBestRules.score(kind, 1)).to.equal(true)
		end)

		it("stops when there are more slots than pets", function()
			local pets: { CrateRules.Pet } = { { id = 1, kind = kindOf("Rare"), star = 1 } }
			local moves = EquipBestRules.plan(pets, { "player", "jo1", "sam1" })
			expect(#moves).to.equal(1)
		end)
	end)
end
