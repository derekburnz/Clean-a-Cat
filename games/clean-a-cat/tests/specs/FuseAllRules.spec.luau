--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local FuseAllRules = require(Shared:WaitForChild("FuseAllRules"))

local function kindOf(rarity: string, at: number?): string
	return (CrateRules.PETS[rarity] :: { string })[at or 1]
end

local function many(kind: string, star: number, from: number, count: number): { CrateRules.Pet }
	local out: { CrateRules.Pet } = {}
	for index = 0, count - 1 do
		table.insert(out, { id = from + index, kind = kind, star = star })
	end
	return out
end

-- Runs a plan's steps on a save as the server does; false when any fuse is refused.
local function run(pets: { CrateRules.Pet }, plan: FuseAllRules.Plan): boolean
	local save = { pets = pets } :: any
	for _, step in plan.steps do
		if CrateRules.fuse(save, step) == nil then
			return false
		end
	end
	return true
end

return function()
	describe("FuseAllRules.plan", function()
		it("plans nothing when no three match", function()
			local pets = many(kindOf("Common"), 1, 1, 2)
			local plan = FuseAllRules.plan(pets, nil)
			expect(plan.fuses).to.equal(0)
			expect(plan.sig).to.equal("")
			expect(#plan.rows).to.equal(0)
		end)

		it("fuses up star by star: nine one star pets end as one three star pet", function()
			local kind = kindOf("Common")
			local pets = many(kind, 1, 1, 9)
			local plan = FuseAllRules.plan(pets, nil)
			expect(plan.fuses).to.equal(4)
			expect(#plan.rows).to.equal(2)
			expect(plan.rows[1].star).to.equal(1)
			expect(plan.rows[1].times).to.equal(3)
			expect(plan.rows[2].star).to.equal(2)
			expect(plan.rows[2].times).to.equal(1)
			expect(run(pets, plan)).to.equal(true)
			expect(#pets).to.equal(1)
			expect(pets[1].star).to.equal(CrateRules.MAX_STAR)
			local used, made = FuseAllRules.counts(FuseAllRules.plan(many(kind, 1, 1, 9), nil))
			expect(used).to.equal(9)
			expect(made).to.equal(1)
		end)

		it("leaves pets at the top star and the odd ones out alone", function()
			local kind = kindOf("Rare")
			local pets = many(kind, CrateRules.MAX_STAR, 1, 3)
			for _, pet in many(kind, 1, 10, 4) do
				table.insert(pets, pet)
			end
			local plan = FuseAllRules.plan(pets, nil)
			expect(plan.fuses).to.equal(1)
			expect(run(pets, plan)).to.equal(true)
			expect(#pets).to.equal(5)
		end)

		it("never fuses a pet that is away, and keeps the slotted pet", function()
			local kind = kindOf("Epic")
			local pets = many(kind, 1, 1, 4)
			pets[4].slot = "player"
			local plan = FuseAllRules.plan(pets, { [2] = true })
			expect(plan.fuses).to.equal(1)
			expect(plan.steps[1][1]).to.equal(4)
			expect(table.find(plan.steps[1], 2)).to.equal(nil)
			expect(run(pets, plan)).to.equal(true)
			local kept = nil
			for _, pet in pets do
				if pet.id == 4 then
					kept = pet
				end
			end
			expect(kept ~= nil).to.equal(true)
			expect((kept :: any).star).to.equal(2)
			expect((kept :: any).slot).to.equal("player")
		end)

		it("keeps two slotted pets of one kind when it can", function()
			local kind = kindOf("Uncommon")
			local pets = many(kind, 1, 1, 6)
			pets[1].slot = "player"
			pets[6].slot = "jo1"
			local plan = FuseAllRules.plan(pets, nil)
			expect(plan.fuses).to.equal(2)
			expect(plan.steps[1][1]).to.equal(1)
			expect(plan.steps[2][1]).to.equal(6)
			expect(run(pets, plan)).to.equal(true)
		end)

		it("gives the same plan and sig whatever order the list is in", function()
			local a = many(kindOf("Common"), 1, 1, 3)
			for _, pet in many(kindOf("Legendary"), 1, 20, 3) do
				table.insert(a, pet)
			end
			local b = table.clone(a)
			table.sort(b, function(x: CrateRules.Pet, y: CrateRules.Pet): boolean
				return x.id > y.id
			end)
			local planA, planB = FuseAllRules.plan(a, nil), FuseAllRules.plan(b, nil)
			expect(planA.sig).to.equal(planB.sig)
			expect(planA.rows[1].rarity).to.equal("Legendary")
		end)

		it("stops at MAX_FUSES with a sig the server can read", function()
			local pets = many(kindOf("Common"), 1, 999_000_000, 3 * (FuseAllRules.MAX_FUSES + 20))
			local plan = FuseAllRules.plan(pets, nil)
			expect(plan.fuses).to.equal(FuseAllRules.MAX_FUSES)
			expect(#plan.sig <= FuseAllRules.MAX_SIG).to.equal(true)
			expect(run(pets, plan)).to.equal(true)
		end)
	end)

	describe("FuseAllRules.fuseFirst", function()
		it("puts every tile of a kind that can fuse first, in order", function()
			local items = {
				{ key = "a", can = false },
				{ key = "b", can = false },
				{ key = "b", can = true },
				{ key = "c", can = false },
			}
			local out = FuseAllRules.fuseFirst(items, function(item)
				return item.key
			end, function(item)
				return item.can
			end)
			expect(out[1].key).to.equal("b")
			expect(out[2].key).to.equal("b")
			expect(out[3].key).to.equal("a")
			expect(out[4].key).to.equal("c")
		end)
	end)
end
