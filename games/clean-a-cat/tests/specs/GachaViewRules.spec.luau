--!strict
return function()
	local GachaViewRules = require(game:GetService("ReplicatedStorage").Shared.GachaViewRules)
	local EventGachaRules = require(game:GetService("ReplicatedStorage").Shared.EventGachaRules)

	describe("GachaViewRules (eventGacha, issue 2194)", function()
		it("shows a chip per rarity with the chance the roll uses", function()
			local chips = GachaViewRules.chips()
			expect(#chips).to.equal(3)
			expect(chips[1].text).to.equal("Rare 75%")
			expect(chips[3].text).to.equal("Legendary 5%")
		end)

		it("heads the odds page for a normal roll only with oddsNormalRoll (issue 2999)", function()
			expect(GachaViewRules.oddsHead(false)).to.equal("Chance of each item on every roll")
			expect(GachaViewRules.oddsHead(true)).to.equal("Item chances on a normal roll")
			-- the new line is no longer than the old one, so it fits where the old one did
			expect(#GachaViewRules.ODDS_HEAD_NORMAL <= #GachaViewRules.ODDS_HEAD).to.equal(true)
			expect(GachaViewRules.oddsHead()).to.equal(GachaViewRules.ODDS_HEAD) -- off by default
		end)

		it("lists every item on the odds page with its own chance", function()
			local rows = GachaViewRules.odds()
			expect(#rows).to.equal(#EventGachaRules.ORDER)
			for _, row in rows do
				expect(row.text:match("%%$")).to.be.ok()
			end
		end)

		it(
			"prices the three rolls in bells, shows the discount and Robux only when given",
			function()
				local rolls = GachaViewRules.rolls(500, nil)
				expect(#rolls).to.equal(3)
				expect(rolls[1].afford).to.equal(true)
				expect(rolls[1].off).to.equal(nil)
				expect(rolls[3].afford).to.equal(false)
				expect(rolls[3].off).to.equal("10% off")
				expect(rolls[1].robux).to.equal(nil)
				local paid = GachaViewRules.rolls(0, { [1] = 49, [5] = 229, [10] = 449 })
				expect(paid[2].robux).to.equal(229)
			end
		)

		it("rolls x1 free while the Christmas Pass's free rolls wait (issue 2243)", function()
			local rolls = GachaViewRules.rolls(0, nil, 2)
			expect(rolls[1].free).to.equal(2)
			expect(rolls[1].afford).to.equal(true)
			expect(rolls[2].free).to.equal(nil)
			expect(rolls[2].afford).to.equal(false)
			expect(GachaViewRules.freeText(2)).to.equal("Free x2")
			for _, raw in { 0, -1, "2", nil :: any, 0 / 0 } do
				expect(GachaViewRules.rolls(0, nil, raw)[1].free).to.equal(nil)
			end
			expect(GachaViewRules.rolls(0, nil, 999)[1].free).to.equal(EventGachaRules.FREE_MAX)
		end)

		it("says when the sure Legendary comes", function()
			expect(GachaViewRules.sureText(7)).to.equal("Legendary pity in 7")
			expect(GachaViewRules.sureText(nil)).to.equal("Legendary pity in 20")
		end)

		it("marks featured items owned or within reach", function()
			local list = GachaViewRules.featured({ "Jingle" }, 150)
			expect(list[1].owned).to.equal(true)
			expect(list[1].afford).to.equal(false)
			expect(list[3].afford).to.equal(true) -- LitTree for 120
		end)

		it("cleans the roll results it is sent", function()
			local shown = GachaViewRules.results({
				{ id = "SantaHat", new = true },
				{ id = "Nope" },
				5,
				{
					id = "Jingle",
					new = false,
					shards = 60,
				},
			})
			expect(#shown).to.equal(2)
			expect(shown[2].shards).to.equal(60)
			expect(#GachaViewRules.results("x")).to.equal(0)
		end)
	end)
end
