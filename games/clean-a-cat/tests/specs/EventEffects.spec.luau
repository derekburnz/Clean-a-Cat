--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local EventRules = require(Shared:WaitForChild("EventRules"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local SpecialRules = require(Shared:WaitForChild("SpecialRules"))

return function()
	local function total(chances: { [string]: number }): number
		local sum = 0
		for _, rarity in CatRules.RARITIES do
			sum += chances[rarity] or 0
		end
		return math.round(sum * 10) / 10
	end

	describe("live event effects (issue 1399 part 2)", function()
		it("names the rush attribute as EventService writes it", function()
			expect(CatRules.RUSH_ATTRIBUTE).to.equal(EventRules.ATTRIBUTE_PREFIX .. "rareRush")
			for _, cap in EventRules.EFFECTS do
				expect(EventRules.APPLIED[cap.name]).to.equal(true)
			end
		end)

		it("makes Rare and rarer come `rush` times as often, from Common, total 100", function()
			for tier = 1, #CatRules.TIERS do
				local base = CatRules.chancesAt(tier)
				for _, rush in { 1.5, 2 } do
					local now = CatRules.chancesAt(tier, nil, rush)
					expect(total(now)).to.equal(100)
					for _, rarity in { "Rare", "Epic", "Legendary" } do
						expect(math.abs(now[rarity] - base[rarity] * rush) < 0.051).to.equal(true)
					end
					expect(now.Common < base.Common).to.equal(true)
					for _, rarity in CatRules.RARITIES do
						expect(now[rarity] >= 0).to.equal(true)
					end
				end
			end
		end)

		it("changes nothing without a rush, or with a bad one, and never past 2x", function()
			local base = CatRules.chancesAt(1)
			expect(CatRules.chancesAt(1, nil, nil)).to.equal(base)
			expect(CatRules.chancesAt(1, nil, 1)).to.equal(base)
			expect(CatRules.chancesAt(1, nil, 0 / 0)).to.equal(base)
			expect(CatRules.cleanRush(5)).to.equal(2)
			expect(CatRules.cleanRush("2")).to.equal(1)
		end)

		it("stacks with the Spa Sign and keeps the board on the rolled numbers", function()
			local chances = CatRules.chancesAt(2, 0.1, 2)
			expect(total(chances)).to.equal(100)
			for _, line in CatRules.boardLines(2, 0.1, 2) do
				expect(line.percent).to.equal(chances[line.rarity])
			end
		end)

		it(
			"brings special visitors `often` times as often, never the scripted first one",
			function()
				local function half(): number
					return 0.5
				end
				local plain = SpecialRules.dueAt(1000, 0, true, half) - 1000
				expect(SpecialRules.dueAt(1000, 0, true, half, nil, 2) - 1000).to.equal(plain / 2)
				expect(SpecialRules.dueAt(1000, 0, true, half, nil, 9) - 1000).to.equal(plain / 3)
				expect(SpecialRules.dueAt(1000, 0, true, half, nil, 0.5) - 1000).to.equal(plain)
				expect(SpecialRules.dueAt(10, 0, false, half, nil, 3)).to.equal(
					SpecialRules.FIRST_AT
				)
			end
		)

		it("gives the free bow on the third hand wash of an event, once", function()
			local washes: { [string]: number } = {}
			expect(EventRules.countWash(washes, "weekend")).to.equal(false)
			expect(EventRules.countWash(washes, "weekend")).to.equal(false)
			expect(EventRules.countWash(washes, "weekend")).to.equal(true)
			expect(EventRules.countWash(washes, "weekend")).to.equal(false)
			expect(washes.weekend).to.equal(EventRules.FREE_BOW_WASHES)
			-- another event counts afresh
			expect(EventRules.countWash(washes, "next")).to.equal(false)
		end)

		it("keeps at most WASHES_KEPT events in the save", function()
			local washes: { [string]: number } = {}
			for index = 1, EventRules.WASHES_KEPT + 5 do
				EventRules.countWash(washes, `e{index}`)
			end
			local kept = 0
			for _ in washes do
				kept += 1
			end
			expect(kept <= EventRules.WASHES_KEPT).to.equal(true)
			expect(washes[`e{EventRules.WASHES_KEPT + 5}`]).to.equal(1)
		end)

		it("has the event washes in a new save", function()
			expect(next(SaveSchema.template(0).eventWashes)).to.equal(nil)
		end)
	end)
end
