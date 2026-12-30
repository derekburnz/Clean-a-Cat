--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BuildSideRules = require(Shared:WaitForChild("BuildSideRules"))
	local CatRules = require(Shared:WaitForChild("CatRules"))
	local DirtRules = require(Shared:WaitForChild("DirtRules"))
	local HeartRules = require(Shared:WaitForChild("HeartRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local Rules = require(Shared:WaitForChild("SpaRarerRules"))

	local LEVELS: { { [string]: boolean } } =
		{ {}, { SpaTier2 = true }, { SpaTier2 = true, SpaTier3 = true } }
	local RARER = { "Rare", "Epic", "Legendary" }

	local function on(_flag: string): boolean
		return true
	end
	local function without(off: string): (string) -> boolean
		return function(flag: string): boolean
			return flag ~= off
		end
	end

	describe("SpaRarerRules (spaRarer)", function()
		it("is off by default, and then no level changes a chance", function()
			expect(LiveFlags.OFF_BY_DEFAULT[Rules.FLAG]).to.equal(true)
			for _, stars in { 0, 45, 120 } do
				for _, built in LEVELS do
					expect(Rules.tier(stars, built, without(Rules.FLAG))).to.equal(
						CatRules.tierFor(stars, on)
					)
				end
			end
		end)

		it("brings every rarer cat more often at each level, at every star step", function()
			for _, stars in { 0, 45, 120 } do
				for level = 2, #LEVELS do
					local before = CatRules.chancesAt(Rules.tier(stars, LEVELS[level - 1], on))
					local now = CatRules.chancesAt(Rules.tier(stars, LEVELS[level], on))
					for _, rarity in RARER do
						expect(now[rarity] > before[rarity]).to.equal(true)
					end
					expect(now.Common < before.Common).to.equal(true)
				end
			end
		end)

		it(
			"never lowers a rarer chance with more stars, sums to 100 and leaves Lucky Day room",
			function()
				for _, tiers in { CatRules.LEVEL2_TIERS, CatRules.LEVEL3_TIERS } do
					expect(#tiers).to.equal(#CatRules.TIERS)
					for step, entry in tiers do
						local total = 0
						for _, rarity in CatRules.RARITIES do
							total += entry.chances[rarity]
						end
						expect(math.abs(total - 100) < 1e-6).to.equal(true)
						expect(entry.stars).to.equal(CatRules.TIERS[step].stars)
						local share = 0
						for _, rarity in RARER do
							share += entry.chances[rarity]
							if step > 1 then
								expect(entry.chances[rarity] >= tiers[step - 1].chances[rarity]).to.equal(
									true
								)
							end
						end
						expect(share < CatRules.RUSH_CAP).to.equal(true)
					end
				end
			end
		)

		it("lets the promised Legendary wait as long as a special visitor", function()
			for _, fast in { false, true } do
				local mine = Rules.lasts(fast)
				expect(mine).to.equal(if fast then 185 else 240)
				expect(mine > HeartRules.lasts(Rules.KIND, 40000, true, fast)).to.equal(true)
			end
		end)

		it("rolls what it shows", function()
			for _, built in LEVELS do
				local tier = Rules.tier(0, built, on)
				local chances = CatRules.chancesAt(tier)
				local found: { [string]: number } = {}
				for index = 0, 999 do
					local first = true
					local kind = CatRules.roll(function(): number
						local out = if first then (index + 0.5) / 1000 else 0
						first = false
						return out
					end, false, tier)
					local rarity = CatRules.rarityOf(kind) :: string
					found[rarity] = (found[rarity] or 0) + 1
				end
				for _, rarity in CatRules.RARITIES do
					expect(found[rarity]).to.equal(chances[rarity] * 10)
				end
			end
		end)

		it("pays the average cat at most a fifth more at the last level", function()
			local function average(tier: number): number
				local sum = 0
				for rarity, percent in CatRules.chancesAt(tier) do
					local pay = CatRules.BALANCED_PAY[rarity]
					sum += percent / 100 * (pay.coins + pay.tip)
				end
				return sum
			end
			for _, stars in { 0, 45, 120 } do
				local one = average(Rules.tier(stars, LEVELS[1], on))
				local three = average(Rules.tier(stars, LEVELS[3], on))
				expect(three > one).to.equal(true)
				expect(three < one * 1.2).to.equal(true)
			end
		end)

		it("shows the next level's true chances", function()
			local now = Rules.tier(0, {}, on)
			local faces = Rules.brings(2, now, 0, nil, on) :: { Rules.Face }
			local real = CatRules.chancesAt(Rules.tier(0, LEVELS[2], on))
			expect(#faces).to.equal(3)
			for _, face in faces do
				expect(face.percent).to.equal(Rules.percent(real[face.rarity]))
				expect(CatRules.rarityOf(face.cat)).to.equal(face.rarity)
			end
			expect(Rules.percent(24.5)).to.equal("25%")
			expect(Rules.percent(3.5)).to.equal("3.5%")
			expect(Rules.brings(2, now, 0, nil, without(Rules.FLAG))).never.to.be.ok()
			expect(Rules.brings(nil, now, 0, nil, on)).never.to.be.ok()
			expect(Rules.brings(2, Rules.tier(0, LEVELS[2], on), 0, nil, on)).never.to.be.ok()
			expect(Rules.brings(2, 1, 0, nil, on)).never.to.be.ok() -- payBalance off: no level changes a chance
		end)

		it("owes the Legendary after Level 2, and to a spa there that never washed one", function()
			expect(Rules.owed(1, 2, false)).to.equal(true)
			expect(Rules.owed(1, 2, true)).to.equal(true)
			expect(Rules.owed(nil, 2, false)).to.equal(true)
			expect(Rules.owed(nil, 2, true)).to.equal(false)
			expect(Rules.owed(2, 3, true)).to.equal(false)
			expect(Rules.owed(nil, 1, false)).to.equal(false)
			expect(Rules.hasLegend({})).to.equal(false)
			expect(Rules.hasLegend({ Muffin = { washed = true } })).to.equal(false)
			expect(Rules.hasLegend({ Starcoat = { washed = false } })).to.equal(false)
			expect(Rules.hasLegend({ Starcoat = { washed = true } })).to.equal(true)
		end)

		it("names a Legendary in the game, at a level a Legendary is rolled at", function()
			for _, variants in { false, true } do
				local kind =
					Rules.kind(CatRules.rosterFor(true, true, variants).Legendary) :: string
				expect(CatRules.rarityOf(kind)).to.equal("Legendary")
				expect(kind == Rules.KIND).to.equal(variants)
			end
			expect(Rules.inLine({ "Muffin", "Comet" })).to.equal("Comet")
			expect(Rules.inLine({ "Muffin", "Galaxy" })).never.to.be.ok()
			expect(DirtRules.BIG_CHANCES.Legendary[Rules.DIRT] > 0).to.equal(true)
			expect(Rules.isCat(true, "Rainbow", "Rainbow")).to.equal(true)
			expect(Rules.isCat(false, "Rainbow", "Rainbow")).to.equal(false)
			expect(Rules.isCat(true, nil, nil)).to.equal(false)
		end)

		it("keeps the checklist's room before the cats", function()
			expect((BuildSideRules.rarer(300, 1, true, 100, 50))).to.equal("full")
			expect((BuildSideRules.rarer(100, 1, true, 100, 50))).to.equal("faces")
			expect((BuildSideRules.rarer(90, 1, true, 100, 50))).to.equal("none")
			expect((BuildSideRules.rarer(100, 1, false, 100, 50))).to.equal("full")
		end)
	end)
end
