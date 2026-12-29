--!strict
return function()
	local CatRules = require(game:GetService("ReplicatedStorage").Shared.CatRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	-- A fake random that returns the given values in order.
	local function sequence(values: { number }): () -> number
		local i = 0
		return function()
			i += 1
			return values[i] or 0
		end
	end

	describe("CatRules tables", function()
		it("has chances that sum to 100 and a cat and a pay for every rarity", function()
			local sum = 0
			for _, rarity in CatRules.RARITIES do
				sum += CatRules.CHANCES[rarity]
				expect(#CatRules.ROSTER[rarity] > 0).to.equal(true)
				expect(CatRules.PAY[rarity]).to.be.ok()
			end
			expect(sum).to.be.near(100, 1e-9)
		end)

		it("has ten different cats", function()
			local seen = {}
			local count = 0
			for _, rarity in CatRules.RARITIES do
				for _, name in CatRules.ROSTER[rarity] do
					expect(seen[name]).to.equal(nil)
					seen[name] = true
					count += 1
					expect(CatRules.rarityOf(name)).to.equal(rarity)
				end
			end
			expect(count).to.equal(10)
		end)
	end)

	describe("CatRules more cats (moreCats)", function()
		it("adds 20 cats for 30 in all, 9 / 7 / 6 / 5 / 3 by rarity", function()
			local full = CatRules.rosterFor(true)
			local want: { [string]: number } =
				{ Common = 9, Uncommon = 7, Rare = 6, Epic = 5, Legendary = 3 }
			local total = 0
			for rarity, count in want do
				expect(#full[rarity]).to.equal(count)
				total += count
			end
			expect(total).to.equal(30)
			expect(CatRules.rosterFor(false)).to.equal(CatRules.ROSTER)
		end)

		it("keeps every name unique, one word and 11 letters or fewer", function()
			local seen: { [string]: boolean } = {}
			for _, names in CatRules.rosterFor(true) do
				for _, name in names do
					expect(seen[name]).to.equal(nil)
					seen[name] = true
					expect(#name <= 11).to.equal(true)
					expect(string.find(name, "%s")).to.equal(nil)
				end
			end
		end)

		it("gives a new cat its rarity with the switch off", function()
			expect(CatRules.rarityOf("Biscuit")).to.equal("Common")
			expect(CatRules.rarityOf("Cosmo")).to.equal("Legendary")
		end)

		it("leaves the line on the old roster until the models are in", function()
			expect(CatRules.roster()).to.equal(CatRules.ROSTER)
		end)
	end)

	describe("CatRules cat variants (catVariants, issue 1887)", function()
		it(
			"is off by default and brings the line to 24, 24, 24, 12 and 12 with the other two switches",
			function()
				expect(LiveFlags.OFF_BY_DEFAULT[CatRules.VARIANT_FLAG]).to.equal(true)
				local all = CatRules.rosterFor(true, true, true)
				local want: { [string]: number } =
					{ Common = 24, Uncommon = 24, Rare = 24, Epic = 12, Legendary = 12 }
				for rarity, count in want do
					expect(#all[rarity]).to.equal(count)
				end
				expect(#CatRules.specialsFor(true)).to.equal(12)
				-- alone it adds its own cats to the first ten
				local alone = CatRules.rosterFor(false, false, true)
				expect(#alone.Common).to.equal(#CatRules.ROSTER.Common + 15)
				expect(#alone.Legendary).to.equal(#CatRules.ROSTER.Legendary + 6)
			end
		)

		it("changes nothing with the switch off: the same tables as before", function()
			expect(CatRules.rosterFor(false, false, false)).to.equal(CatRules.ROSTER)
			expect(CatRules.rosterFor(true, true, false)).to.equal(CatRules.rosterFor(true, true))
			expect(CatRules.rosterFor(true, true, nil)).to.equal(CatRules.rosterFor(true, true))
			expect(CatRules.rosterFor(true, true, true)).to.equal(
				CatRules.rosterFor(true, true, true)
			)
			expect(CatRules.specialsFor(false)).to.equal(CatRules.SPECIAL_CATS)
			expect(CatRules.specialsFor(nil)).to.equal(CatRules.SPECIAL_CATS)
			expect(CatRules.specialCats()).to.equal(CatRules.SPECIAL_CATS) -- the switch is off in tests
			-- the first ten special cats keep their places, so each keeps its visitor's look
			for at, name in CatRules.SPECIAL_CATS do
				expect(CatRules.specialsFor(true)[at]).to.equal(name)
			end
		end)

		it("keeps every name unique and one word, with its rarity", function()
			local seen: { [string]: boolean } = {}
			for rarity, names in CatRules.rosterFor(true, true, true) do
				for _, name in names do
					expect(seen[name]).to.equal(nil)
					seen[name] = true
					-- Butterscotch is the one name of 12 letters (Design-Agent's list on issue 1887)
					expect(#name <= 12).to.equal(true)
					expect(string.find(name, "%s")).to.equal(nil)
					expect(CatRules.rarityOf(name)).to.equal(rarity)
					expect(CatRules.isSpecial(name)).to.equal(false)
				end
			end
			for _, name in CatRules.specialsFor(true) do
				expect(seen[name]).to.equal(nil)
				seen[name] = true
				expect(CatRules.rarityOf(name)).to.equal(CatRules.SPECIAL) -- also with the switch off
				expect(CatRules.isSpecial(name)).to.equal(true)
			end
			expect(CatRules.rarityOf("Glacier")).to.equal("Legendary")
			expect(CatRules.isSpecial("Clockwork")).to.equal(true)
		end)
	end)

	describe("CatRules new coats (newCoats)", function()
		it("is off by default and adds five Epic and three Legendary coats", function()
			expect(LiveFlags.OFF_BY_DEFAULT[CatRules.NEW_FLAG]).to.equal(true)
			expect(CatRules.NEW_FLAG).to.equal("newCoats")
			local all = CatRules.rosterFor(true, true)
			local want: { [string]: number } =
				{ Common = 9, Uncommon = 7, Rare = 6, Epic = 10, Legendary = 6 }
			for rarity, count in want do
				expect(#all[rarity]).to.equal(count)
			end
			local newOnly = CatRules.rosterFor(false, true)
			expect(#newOnly.Epic).to.equal(#CatRules.ROSTER.Epic + 5)
			expect(#newOnly.Legendary).to.equal(#CatRules.ROSTER.Legendary + 3)
			expect(#newOnly.Common).to.equal(#CatRules.ROSTER.Common)
		end)

		it("changes nothing with the switch off: the same tables as before", function()
			expect(CatRules.rosterFor(false, false)).to.equal(CatRules.ROSTER)
			expect(CatRules.rosterFor(true, false)).to.equal(CatRules.rosterFor(true))
			expect(CatRules.rosterFor(false, nil)).to.equal(CatRules.ROSTER)
		end)

		it("keeps every name unique, one word and 11 letters or fewer, with its rarity", function()
			local seen: { [string]: boolean } = {}
			for rarity, names in CatRules.rosterFor(true, true) do
				for _, name in names do
					expect(seen[name]).to.equal(nil)
					seen[name] = true
					expect(#name <= 11).to.equal(true)
					expect(string.find(name, "%s")).to.equal(nil)
					expect(CatRules.rarityOf(name)).to.equal(rarity)
					expect(CatRules.isSpecial(name)).to.equal(false)
				end
			end
			expect(CatRules.rarityOf("Wisp")).to.equal("Legendary") -- also with the switch off
			expect(CatRules.displayName("HarvestMoon")).to.equal("Harvest Moon")
		end)

		it("leaves the chances per rarity alone", function()
			-- the roll picks the rarity from the tier's table, then one of that rarity's cats: more Epic coats share
			-- the Epic chance, they do not raise it
			local tier = CatRules.chancesAt(1)
			local sum = 0
			for _, rarity in CatRules.RARITIES do
				sum += tier[rarity]
			end
			expect(sum).to.be.near(100, 1e-9)
		end)
	end)

	describe("CatRules.roll", function()
		it("gives the first customer a common cat whatever the roll", function()
			for _, r in { 0, 0.5, 0.999 } do
				local name = CatRules.roll(sequence({ 0.999, r }), true)
				expect(CatRules.rarityOf(name)).to.equal("Common")
			end
		end)

		it("follows the chance table at its edges", function()
			expect(CatRules.rarityOf(CatRules.roll(sequence({ 0, 0 }), false))).to.equal("Common")
			expect(CatRules.rarityOf(CatRules.roll(sequence({ 0.599, 0 }), false))).to.equal(
				"Common"
			)
			expect(CatRules.rarityOf(CatRules.roll(sequence({ 0.6, 0 }), false))).to.equal(
				"Uncommon"
			)
			expect(CatRules.rarityOf(CatRules.roll(sequence({ 0.85, 0 }), false))).to.equal("Rare")
			expect(CatRules.rarityOf(CatRules.roll(sequence({ 0.96, 0 }), false))).to.equal("Epic")
			expect(CatRules.rarityOf(CatRules.roll(sequence({ 0.9951, 0.99 }), false))).to.equal(
				"Legendary"
			)
		end)

		it("matches the shown chances over many rolls", function()
			local rng = Random.new(7)
			local counts: { [string]: number } = {}
			local n = 20000
			for _ = 1, n do
				local rarity = CatRules.rarityOf(CatRules.roll(function()
					return rng:NextNumber()
				end, false)) :: string
				counts[rarity] = (counts[rarity] or 0) + 1
			end
			for _, rarity in CatRules.RARITIES do
				local share = 100 * (counts[rarity] or 0) / n
				expect(math.abs(share - CatRules.CHANCES[rarity]) < 1.5).to.equal(true)
			end
		end)
	end)

	describe("CatRules.boardLines", function()
		it("shows exactly the chances and cats the roll uses, summing to 100", function()
			local sum = 0
			local lines = CatRules.boardLines()
			expect(#lines).to.equal(#CatRules.RARITIES)
			for i, line in lines do
				expect(line.rarity).to.equal(CatRules.RARITIES[i])
				expect(line.percent).to.equal(CatRules.CHANCES[line.rarity])
				expect(#line.cats).to.equal(#CatRules.ROSTER[line.rarity])
				sum += line.percent
			end
			expect(sum).to.be.near(100, 1e-9)
			expect(CatRules.percentText(60)).to.equal("60%")
			expect(CatRules.percentText(3.5)).to.equal("3.5%")
			expect(CatRules.percentText(0.5)).to.equal("0.5%")
		end)
	end)

	describe("CatRules star tiers", function()
		it("starts each tier at its stars", function()
			expect(CatRules.tierFor(0)).to.equal(1)
			expect(CatRules.tierFor(CatRules.TIERS[2].stars - 1)).to.equal(1)
			expect(CatRules.tierFor(CatRules.TIERS[2].stars)).to.equal(2)
			expect(CatRules.tierFor(10 ^ 6)).to.equal(#CatRules.TIERS)
			expect(CatRules.tierFor(0 / 0)).to.equal(1)
			expect(CatRules.nextTierStars(1)).to.equal(CatRules.TIERS[2].stars)
			expect(CatRules.nextTierStars(#CatRules.TIERS)).to.equal(nil)
			-- gradeStars (issue 868): the tiers start three times higher
			local function graded(flag: string): boolean
				return flag == CatRules.GRADE_STARS_FLAG
			end
			expect(CatRules.tierFor(CatRules.TIERS[2].stars, graded)).to.equal(1)
			expect(CatRules.tierFor(CatRules.TIERS[2].stars * 3, graded)).to.equal(2)
			expect(CatRules.nextTierStars(1, graded)).to.equal(CatRules.TIERS[2].stars * 3)
		end)

		it("gives the wash's grade in stars, plus a rarer cat's extra", function()
			expect(CatRules.gradeStars(1, 3)).to.equal(3)
			expect(CatRules.gradeStars(1, 1)).to.equal(1)
			expect(CatRules.gradeStars(2, 3)).to.equal(4)
			expect(CatRules.gradeStars(5, 2)).to.equal(6)
			expect(CatRules.gradeStars(2, nil)).to.equal(2)
			expect(CatRules.gradeStars(1, 0)).to.equal(1)
			expect(CatRules.gradeStars(1, 0 / 0)).to.equal(1)
		end)

		it("sums to 100 at every tier and never lowers a rarer chance", function()
			for index, tier in CatRules.TIERS do
				local sum = 0
				for _, rarity in CatRules.RARITIES do
					sum += tier.chances[rarity]
				end
				expect(sum).to.be.near(100, 1e-9)
				local before = CatRules.TIERS[index - 1]
				if before then
					expect(tier.stars > before.stars).to.equal(true)
					for _, rarity in CatRules.RARITIES do
						if rarity ~= "Common" then
							expect(tier.chances[rarity] >= before.chances[rarity]).to.equal(true)
						end
					end
				end
			end
		end)

		it(
			"(rareMore) has its own tiers: Design's first tier, the same stars, and no rarer chance lowered",
			function()
				expect(LiveFlags.OFF_BY_DEFAULT[CatRules.RARE_MORE_FLAG]).to.equal(true)
				expect(#CatRules.MORE_TIERS).to.equal(#CatRules.TIERS)
				local first = CatRules.MORE_TIERS[1].chances
				expect(first.Common).to.equal(48.5)
				expect(first.Uncommon).to.equal(28)
				expect(first.Rare).to.equal(15)
				expect(first.Epic).to.equal(5.5)
				expect(first.Legendary).to.equal(3) -- Derek's answer, 2026-12-06: a Legendary visits 3 in 100
				expect(CatRules.MORE_TIERS[2].chances.Legendary).to.equal(3.5)
				expect(CatRules.MORE_TIERS[3].chances.Legendary).to.equal(4.5)
				for index, tier in CatRules.MORE_TIERS do
					local sum = 0
					for _, rarity in CatRules.RARITIES do
						sum += tier.chances[rarity]
						if rarity ~= "Common" then
							-- more of every rarer cat than the same step today, and never less than the step before
							expect(tier.chances[rarity] > CatRules.TIERS[index].chances[rarity]).to.equal(
								true
							)
							local before = CatRules.MORE_TIERS[index - 1]
							if before then
								expect(tier.chances[rarity] >= before.chances[rarity]).to.equal(
									true
								)
							end
						end
					end
					expect(sum).to.be.near(100, 1e-9)
					expect(tier.stars).to.equal(CatRules.TIERS[index].stars)
				end
			end
		)

		it("(rareMore) follows its own switch and never moreCats'", function()
			-- two switches once shared one constant's name, and the later assignment won: the rarer table followed
			-- moreCats. Each name is checked by its words, and each switch alone by what it does.
			expect(CatRules.RARE_MORE_FLAG).to.equal("rareMore")
			expect(CatRules.MORE_FLAG).to.equal("moreCats")
			local function only(key: string): (string) -> boolean
				return function(flag: string): boolean
					return flag == key
				end
			end
			expect(CatRules.tierFor(0, only("moreCats"))).to.equal(1)
			expect(CatRules.tierFor(0, only("rareMore"))).to.equal(#CatRules.TIERS + 1)
			expect(CatRules.chancesAt(CatRules.tierFor(0, only("moreCats"))).Legendary).to.equal(
				CatRules.TIERS[1].chances.Legendary
			)
		end)

		it(
			"(rareMore) one tier number carries the table, so the board and the roll cannot differ",
			function()
				local function more(flag: string): boolean
					return flag == "rareMore"
				end
				local steps = #CatRules.TIERS
				expect(CatRules.tierFor(0, more)).to.equal(steps + 1)
				expect(CatRules.tierFor(CatRules.TIERS[2].stars, more)).to.equal(steps + 2)
				expect(CatRules.tierFor(10 ^ 6, more)).to.equal(steps * 2)
				expect(CatRules.tierFor(0, function()
					return false
				end)).to.equal(1)
				expect(CatRules.cleanTier(steps * 2)).to.equal(steps * 2)
				expect(CatRules.cleanTier(steps * 3)).to.equal(steps * 3) -- payBalance's MIX_TIERS
				expect(CatRules.cleanTier(steps * 4)).to.equal(steps * 4) -- legendLess's LESS_TIERS
				expect(CatRules.cleanTier(steps * 6)).to.equal(steps * 6) -- spaRarer's LEVEL3_TIERS
				expect(CatRules.cleanTier(steps * 6 + 1)).to.equal(1)
				for step = 1, steps do
					expect(CatRules.tierStep(step)).to.equal(step)
					expect(CatRules.tierStep(steps + step)).to.equal(step)
					expect(CatRules.chancesAt(step)).to.equal(CatRules.TIERS[step].chances)
					expect(CatRules.chancesAt(steps + step)).to.equal(
						CatRules.MORE_TIERS[step].chances
					)
					expect(CatRules.nextTierStars(steps + step)).to.equal(
						CatRules.nextTierStars(step)
					)
					-- the board's lines and a roll just inside each line agree at the new tiers too
					local edge = 0
					for i, line in CatRules.boardLines(steps + step) do
						expect(line.percent).to.equal(
							CatRules.MORE_TIERS[step].chances[CatRules.RARITIES[i]]
						)
						local pick = (edge + line.percent / 2) / 100
						local name = CatRules.roll(sequence({ pick, 0 }), false, steps + step)
						expect(CatRules.rarityOf(name)).to.equal(line.rarity)
						edge += line.percent
					end
				end
			end
		)

		it("shows on the board exactly the table the roll uses, at every tier", function()
			for tier in CatRules.TIERS do
				local lines = CatRules.boardLines(tier)
				local edge = 0
				for i, line in lines do
					expect(line.rarity).to.equal(CatRules.RARITIES[i])
					expect(line.percent).to.equal(CatRules.chancesAt(tier)[line.rarity])
					-- A roll just inside this line's share lands on this rarity.
					local pick = (edge + line.percent / 2) / 100
					local name = CatRules.roll(sequence({ pick, 0 }), false, tier)
					expect(CatRules.rarityOf(name)).to.equal(line.rarity)
					edge += line.percent
				end
			end
		end)

		it("reads a tier from an attribute safely", function()
			expect(CatRules.cleanTier(2)).to.equal(2)
			expect(CatRules.cleanTier(1.5)).to.equal(1)
			expect(CatRules.cleanTier(99)).to.equal(1)
			expect(CatRules.cleanTier("2")).to.equal(1)
			expect(CatRules.cleanTier(nil)).to.equal(1)
		end)
	end)

	describe("CatRules needs and pay", function()
		it("gives rarer cats more needs and locks the dryer until it is built", function()
			expect(#CatRules.needs("Smudge")).to.equal(2)
			local needs = CatRules.needs("Starcoat")
			expect(#needs).to.equal(3)
			local locked = CatRules.lockedNeeds(needs, {})
			expect(#locked).to.equal(1)
			expect(locked[1]).to.equal("wet")
			expect(#CatRules.lockedNeeds(needs, { Dryer = true })).to.equal(0)
		end)

		it("pays more for rarer cats and like a common for an unknown name", function()
			expect(CatRules.pay("Starcoat").coins > CatRules.pay("Smudge").coins).to.equal(true)
			expect(CatRules.pay("Nobody").coins).to.equal(CatRules.PAY.Common.coins)
		end)

		it("(payBalance) pays a special visitor's cat about 5x a Common, not about 10x", function()
			expect(LiveFlags.OFF_BY_DEFAULT[CatRules.BALANCE_FLAG]).to.equal(true)
			local function on(flag: string): boolean
				return flag == CatRules.BALANCE_FLAG
			end
			local function off(_flag: string): boolean
				return false
			end
			local special = CatRules.SPECIAL_CATS[1]
			expect(CatRules.payFor(special, off).coins).to.equal(120)
			expect(CatRules.payFor(special, on).coins).to.equal(55)
			expect(CatRules.payFor(special, on).tip).to.equal(11)
			expect(CatRules.payFor("Smudge", on)).to.equal(CatRules.BALANCED_PAY.Common)
			expect(CatRules.payFor("Nobody", on)).to.equal(CatRules.BALANCED_PAY.Common)
			-- rarer always pays at least as much, stars never change, and a special stays the best paid
			local before = 0
			for _, rarity in CatRules.ALL_RARITIES do
				local row = CatRules.BALANCED_PAY[rarity]
				expect(row.coins >= before).to.equal(true)
				expect(row.stars).to.equal(CatRules.PAY[rarity].stars)
				expect(row.coins <= CatRules.PAY[rarity].coins).to.equal(true)
				before = row.coins
			end
			-- a special is always dirt level 4 (x2): its wash line and tip against an average Common's (about 1.18)
			local common = CatRules.BALANCED_PAY.Common
			local ratio = (55 * 2 + 11) / (common.coins * 1.18 + common.tip)
			expect(ratio > 7 and ratio < 10).to.equal(true) -- was about 19 before the flat parts every card has
		end)

		it("(payBalance) has its own tiers, wins over rareMore, and shows what it rolls", function()
			local steps = #CatRules.TIERS
			expect(#CatRules.MIX_TIERS).to.equal(steps)
			local function both(flag: string): boolean
				return flag == CatRules.BALANCE_FLAG or flag == CatRules.RARE_MORE_FLAG
			end
			expect(CatRules.tierFor(0, both)).to.equal(steps * 2 + 1)
			expect(CatRules.tierFor(10 ^ 6, both)).to.equal(steps * 3)
			local first = CatRules.MIX_TIERS[1].chances
			expect(first.Common + first.Uncommon).to.equal(66)
			expect(first.Legendary).to.equal(5)
			for index, tier in CatRules.MIX_TIERS do
				local sum, rare, moreRare = 0, 0, 0
				for at, rarity in CatRules.RARITIES do
					sum += tier.chances[rarity]
					if at >= 3 then
						rare += tier.chances[rarity]
						moreRare += CatRules.MORE_TIERS[index].chances[rarity]
					end
					local before = CatRules.MIX_TIERS[index - 1]
					if before and rarity ~= "Common" then
						expect(tier.chances[rarity] >= before.chances[rarity]).to.equal(true)
					end
				end
				expect(sum).to.be.near(100, 1e-9)
				expect(rare > moreRare).to.equal(true)
				expect(tier.stars).to.equal(CatRules.TIERS[index].stars)
				expect(CatRules.chancesAt(steps * 2 + index)).to.equal(tier.chances)
				expect(CatRules.tierStep(steps * 2 + index)).to.equal(index)
				expect(CatRules.nextTierStars(steps * 2 + index)).to.equal(
					CatRules.nextTierStars(index)
				)
				-- the board's lines and a roll just inside each line agree
				local edge = 0
				for _, line in CatRules.boardLines(steps * 2 + index) do
					local pick = (edge + line.percent / 2) / 100
					local kind = CatRules.roll(sequence({ pick, 0 }), false, steps * 2 + index)
					edge += line.percent
					expect(CatRules.rarityOf(kind)).to.equal(line.rarity)
				end
			end
		end)
	end)

	describe("CatRules legendLess (issue 3400)", function()
		it(
			"needs payBalance, has its own tiers and sends about 30 percent fewer Legendary",
			function()
				local steps = #CatRules.TIERS
				expect(LiveFlags.OFF_BY_DEFAULT[CatRules.LEGEND_LESS_FLAG]).to.equal(true)
				expect(#CatRules.LESS_TIERS).to.equal(steps)
				local function onlyLess(flag: string): boolean
					return flag == CatRules.LEGEND_LESS_FLAG
				end
				local function both(flag: string): boolean
					return flag == CatRules.LEGEND_LESS_FLAG or flag == CatRules.BALANCE_FLAG
				end
				expect(CatRules.tierFor(0, onlyLess)).to.equal(1)
				expect(CatRules.tierFor(0, both)).to.equal(steps * 3 + 1)
				expect(CatRules.tierFor(10 ^ 6, both)).to.equal(steps * 4)
				for index, tier in CatRules.LESS_TIERS do
					local mix = CatRules.MIX_TIERS[index].chances
					local sum = 0
					for _, rarity in CatRules.RARITIES do
						sum += tier.chances[rarity]
					end
					expect(sum).to.be.near(100, 1e-9)
					expect(tier.chances.Legendary < mix.Legendary * 0.75).to.equal(true)
					expect(tier.chances.Legendary > mix.Legendary * 0.6).to.equal(true)
					expect(tier.chances.Epic).to.equal(mix.Epic)
					expect(tier.chances.Common).to.equal(mix.Common)
					expect(tier.stars).to.equal(CatRules.TIERS[index].stars)
					expect(CatRules.chancesAt(steps * 3 + index)).to.equal(tier.chances)
					expect(CatRules.tierStep(steps * 3 + index)).to.equal(index)
					local before = CatRules.LESS_TIERS[index - 1]
					if before then
						for _, rarity in CatRules.RARITIES do
							if rarity ~= "Common" then
								expect(tier.chances[rarity] >= before.chances[rarity]).to.equal(
									true
								)
							end
						end
					end
				end
			end
		)
	end)

	describe("CatRules.rollNeeds (#267)", function()
		local function on(_flag: string): boolean
			return true
		end
		local function off(_flag: string): boolean
			return false
		end

		it("is the rarity's needs while the later switches are off", function()
			for _, name in { "Smudge", "Tux", "Marble", "LilacCloud", "Starcoat" } do
				expect(table.concat(CatRules.rollNeeds(name, sequence({ 0, 0 }), off), ",")).to.equal(
					table.concat(CatRules.needs(name), ",")
				)
			end
		end)

		it("liveNeeds drops a later need once its switch is off", function()
			local rolled = { "mud", "tangles", "wet", "smell", "claws" }
			expect(table.concat(CatRules.liveNeeds(rolled, on), ",")).to.equal(
				"mud,tangles,wet,smell,claws"
			)
			expect(table.concat(CatRules.liveNeeds(rolled, off), ",")).to.equal("mud,tangles,wet")
			local function bathOnly(flag: string): boolean
				return flag == "bubbleBath"
			end
			expect(table.concat(CatRules.liveNeeds(rolled, bathOnly), ",")).to.equal(
				"mud,tangles,wet,smell"
			)
		end)

		it("never gives a common cat a smell or claws", function()
			expect(table.concat(CatRules.rollNeeds("Smudge", sequence({ 0, 0 }), on), ",")).to.equal(
				"mud,tangles"
			)
		end)

		it("rolls the smell for half the uncommon cats and never claws", function()
			expect(table.concat(CatRules.rollNeeds("Tux", sequence({ 0.49, 0 }), on), ",")).to.equal(
				"mud,tangles,wet,smell"
			)
			expect(table.concat(CatRules.rollNeeds("Tux", sequence({ 0.5, 0 }), on), ",")).to.equal(
				"mud,tangles,wet"
			)
		end)

		it("always gives a rare cat the smell and half of them claws", function()
			expect(table.concat(CatRules.rollNeeds("Marble", sequence({ 0.99, 0.49 }), on), ",")).to.equal(
				"mud,tangles,wet,smell,claws"
			)
			expect(table.concat(CatRules.rollNeeds("Marble", sequence({ 0.99, 0.5 }), on), ",")).to.equal(
				"mud,tangles,wet,smell"
			)
		end)

		it("gives epic and legendary cats both, and each need only with its own switch", function()
			local function only(flag: string): (string) -> boolean
				return function(asked: string): boolean
					return asked == flag
				end
			end
			expect(table.concat(CatRules.rollNeeds("Starcoat", sequence({ 0.99, 0.99 }), on), ",")).to.equal(
				"mud,tangles,wet,smell,claws"
			)
			expect(
				table.concat(
					CatRules.rollNeeds("LilacCloud", sequence({ 0, 0 }), only("pawdicure")),
					","
				)
			).to.equal("mud,tangles,wet,claws")
		end)

		it("has a station for every later need", function()
			for _, need in CatRules.LATER_NEEDS do
				expect(CatRules.NEED_STATION[need]).to.be.ok()
			end
			expect(
				table.concat(CatRules.lockedNeeds({ "smell", "claws" }, { BubbleBath = true }), ",")
			).to.equal("claws")
		end)
	end)

	describe("CatRules.displayName", function()
		it("spaces the roster's one-word ids and keeps names on a card short", function()
			expect(CatRules.displayName("LilacCloud")).to.equal("Lilac Cloud")
			expect(CatRules.displayName("Smudge")).to.equal("Smudge")
			for _, rarity in CatRules.RARITIES do
				for _, name in CatRules.ROSTER[rarity] do
					expect(#CatRules.displayName(name) <= 11).to.equal(true)
				end
			end
			for _, name in CatRules.SPECIAL_CATS do
				expect(#CatRules.displayName(name) <= 11).to.equal(true)
			end
		end)

		describe("CatRules.SPECIAL_CATS", function()
			it("holds the ten special visitors' cats once each, none on the roster", function()
				expect(#CatRules.SPECIAL_CATS).to.equal(10)
				local seen: { [string]: boolean } = {}
				for _, name in CatRules.SPECIAL_CATS do
					expect(seen[name]).to.equal(nil)
					seen[name] = true
					expect(CatRules.isSpecial(name)).to.equal(true)
					expect(CatRules.rarityOf(name)).to.equal(CatRules.SPECIAL)
				end
				expect(CatRules.displayName("WhiteTiger")).to.equal("White Tiger")
			end)
		end)
	end)
end
