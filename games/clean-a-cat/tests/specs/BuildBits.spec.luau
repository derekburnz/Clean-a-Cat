--!strict
-- buildBits (issue 1864): a Build row's "what it does" line as pictures with digits.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BowRules = require(Shared:WaitForChild("BowRules"))
	local BuildRules = require(Shared:WaitForChild("BuildRules"))
	local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
	local CatalogueRules = require(Shared:WaitForChild("CatalogueRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

	local ARROW = BuildViewRules.ARROW

	local function flags(on: { string }): (string) -> boolean
		return function(name: string): boolean
			return table.find(on, name) ~= nil
		end
	end
	local BASE = {
		"builds",
		"toolsBoard",
		"bowTiers",
		"tubBuilds",
		"dirtLevels",
		"buildCatalogue",
		"tierSlots",
		"bigSteps",
		"buildLines",
	}
	local function with(more: { string }): (string) -> boolean
		local all = table.clone(BASE)
		for _, name in more do
			table.insert(all, name)
		end
		return flags(all)
	end

	local function find(rows: { BuildViewRules.Row }, id: string): BuildViewRules.Row
		for _, row in rows do
			if row.id == id then
				return row
			end
		end
		error("no row " .. id)
	end

	local function none(_id: string): boolean
		return false
	end

	local function say(bits: { BuildViewRules.Bit }?): string
		local out: { string } = {}
		for _, bit in bits or {} do
			table.insert(out, `{bit.icon} {bit.text}`)
		end
		return table.concat(out, ", ")
	end

	describe("buildBits", function()
		it("is a switch, off by default", function()
			expect(table.find(LiveFlags.KEYS, BuildViewRules.BITS_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[BuildViewRules.BITS_FLAG]).to.equal(true)
		end)

		it("gives no bits with the switch off", function()
			local rows = BuildViewRules.builds({}, {}, 0, with({}))
			for _, row in rows do
				expect(row.bits).to.equal(nil)
			end
			for _, row in BuildViewRules.upgrades(with({}), none, "Ribbon") do
				expect(row.bits).to.equal(nil)
			end
		end)

		it("shows a tub's count before and after, and its coins a cat", function()
			expect(say(BuildViewRules.bitsOf("SecondTub", nil, nil))).to.equal(
				`ShopBuildSecondTub 1 {ARROW} 2, Coins +2`
			)
			expect(say(BuildViewRules.bitsOf("FourthTub", nil, nil))).to.equal(
				`ShopBuildSecondTub 3 {ARROW} 4, Coins +2`
			)
			local row = find(BuildViewRules.builds({}, {}, 0, with({ "buildBits" })), "SecondTub")
			expect(say(row.bits)).to.equal(`ShopBuildSecondTub 1 {ARROW} 2, Coins +2`)
		end)

		it(
			"shows a Counter step's places with counterSteps, and its tips as the switches make them",
			function()
				local on = with({ "buildBits", BuildRules.COUNTER_STEPS_FLAG })
				local first = find(BuildViewRules.builds({}, {}, 0, on), "Counter1")
				local perk = CatalogueRules.perk("Counter1", true)
				expect(say(first.bits)).to.equal(
					`Paw 3 {ARROW} 4, Coins +{math.floor((perk and perk.tips or 0) * 100 + 0.5)}%`
				)
				-- the places on the bit are the places the server gives
				expect(BuildRules.counterStepPlaces("Counter1")).to.equal(4)
				-- without counterSteps the step changes no places, so only the coin shows
				local plain =
					find(BuildViewRules.builds({}, {}, 0, with({ "buildBits" })), "Counter1")
				expect(#(plain.bits or {})).to.equal(1)
				-- the last step adds no place
				expect(BuildRules.counterStepPlaces("Counter4")).to.equal(nil)
			end
		)

		it("shows the seats a step gives, the same numbers its words say", function()
			local seats: { [string]: number } = { WaitSeats1 = 2, WaitSeats2 = 3, WaitSeats3 = 4 }
			for id, want in seats do
				local bits = BuildViewRules.bitsOf(id, CatalogueRules.PERKS[id], nil)
				expect(string.find(bits[1].text, `{ARROW} {want}`, 1, true)).to.be.ok()
				expect(string.find(CatalogueRules.PERKS[id].say, `{want} seats`, 1, true)).to.be.ok()
			end
			expect(say(BuildViewRules.bitsOf("WaitSeats2", CatalogueRules.PERKS.WaitSeats2, nil))).to.equal(
				`ShopBuildWaitSeats1 2 {ARROW} 3, Coins +5%`
			)
		end)

		it("gives every perk number its own picture", function()
			expect(say(BuildViewRules.bitsOf("FishTank", CatalogueRules.PERKS.FishTank, nil))).to.equal(
				"Heart +10%"
			)
			expect(say(BuildViewRules.bitsOf("SpaSign1", CatalogueRules.PERKS.SpaSign1, nil))).to.equal(
				"Sparkle +5%"
			)
			expect(say(BuildViewRules.bitsOf("Rinser2", CatalogueRules.PERKS.Rinser2, nil))).to.equal(
				"Wet +10%"
			)
			expect(say(BuildViewRules.bitsOf("CafeCorner", CatalogueRules.PERKS.CafeCorner, nil))).to.equal(
				"Heart +10%, Clock -1s"
			)
			expect(say(BuildViewRules.bitsOf("HotelRoom3", nil, nil))).to.equal(`Hotel 2 {ARROW} 3`)
		end)

		it("leaves the step's change to the bits on a buy row's small line", function()
			local built = { SecondTub = true, Counter1 = true }
			local off = BuildViewRules.builds({}, built, 0, with({}))
			expect(string.find(find(off, "ThirdTub").say, "2 to 3 tubs", 1, true)).to.be.ok()
			expect(string.find(find(off, "Counter2").say, "Tier 1 to 2", 1, true)).to.be.ok()
			local on = BuildViewRules.builds({}, built, 0, with({ "buildBits" }))
			expect(string.find(find(on, "ThirdTub").say, "2 to 3 tubs", 1, true)).to.equal(nil)
			expect(string.find(find(on, "Counter2").say, "Tier 1 to 2", 1, true)).to.equal(nil)
			-- the price and the time stay
			expect(string.find(find(on, "ThirdTub").say, "coins", 1, true)).to.be.ok()
		end)

		it("keeps the words for a build with no number", function()
			expect(#BuildViewRules.bitsOf("RugSet", CatalogueRules.PERKS.RugSet, nil)).to.equal(0)
			expect(#BuildViewRules.bitsOf("CatHotel", nil, nil)).to.equal(0)
			expect(#BuildViewRules.bitsOf("Garden", nil, nil)).to.equal(0)
			-- (issue 2311) the Sun Deck is decor now the tip jar is gone
			expect(#BuildViewRules.bitsOf("SunDeck", CatalogueRules.PERKS.SunDeck, nil)).to.equal(0)
		end)

		it("shows every number a perk's words say, so no bonus is lost", function()
			for id, perk in CatalogueRules.PERKS do
				local numbers = 0
				for _ in string.gmatch(perk.say, "%d+%%") do
					numbers += 1
				end
				local bits = BuildViewRules.bitsOf(id, perk, nil)
				local percents = 0
				for _, bit in bits do
					if string.find(bit.text, "%", 1, true) then
						percents += 1
					end
				end
				expect(percents >= numbers).to.equal(true)
			end
		end)

		it("says a bow's coins a cat before and after", function()
			local on = with({ "buildBits" })
			local rows = BuildViewRules.upgrades(on, none, BowRules.FIRST)
			local nextTier = BowRules.TIERS[2]
			local row = find(rows, nextTier)
			expect(say(row.bits)).to.equal(
				`Coins +{BowRules.TIER[BowRules.FIRST].bonus} {ARROW} +{BowRules.TIER[nextTier].bonus}`
			)
			local last = BowRules.TIERS[#BowRules.TIERS]
			local best = find(BuildViewRules.upgrades(on, none, last), last)
			expect(say(best.bits)).to.equal(`Coins +{BowRules.TIER[last].bonus}`)
		end)
	end)
end
