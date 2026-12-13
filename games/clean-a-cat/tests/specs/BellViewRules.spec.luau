--!strict
return function()
	local BellViewRules = require(game:GetService("ReplicatedStorage").Shared.BellViewRules)
	local ChristmasRules = require(game:GetService("ReplicatedStorage").Shared.ChristmasRules)

	describe("BellViewRules (christmasEvent, issue 2051)", function()
		it(
			"shows the pill only with the switch on, the event running and the bells sent",
			function()
				expect(BellViewRules.pill(true, true, 120, 30, false, false).shown).to.equal(true)
				expect(BellViewRules.pill(false, true, 120, 30, false, false).shown).to.equal(false)
				expect(BellViewRules.pill(true, false, 120, 30, false, false).shown).to.equal(false)
				expect(BellViewRules.pill(true, nil, 120, 30, false, false).shown).to.equal(false)
				expect(BellViewRules.pill(true, true, nil, 30, false, false).shown).to.equal(false)
			end
		)

		it("fills today's bar to the daily cap and shows the moon when full", function()
			local half =
				BellViewRules.pill(true, true, 0, ChristmasRules.DAILY_CAP / 2, false, false)
			expect(half.fill).to.equal(0.5)
			expect(half.full).to.equal(false)
			local full = BellViewRules.pill(true, true, 0, ChristmasRules.DAILY_CAP, false, false)
			expect(full.fill).to.equal(1)
			expect(full.full).to.equal(true)
			expect(BellViewRules.pill(true, true, 0, 9999, false, false).fill).to.equal(1)
			expect(BellViewRules.pill(true, true, 0, -5, false, false).fill).to.equal(0)
			expect(BellViewRules.pill(true, true, 0, "x", false, false).fill).to.equal(0)
		end)

		it("puts a dot on the pill while the gift or a present waits", function()
			expect(BellViewRules.pill(true, true, 0, 0, true, false).ready).to.equal(true)
			expect(BellViewRules.pill(true, true, 0, 0, false, true).ready).to.equal(true)
			expect(BellViewRules.pill(true, true, 0, 0, false, false).ready).to.equal(false)
			expect(BellViewRules.pill(false, true, 0, 0, true, true).ready).to.equal(false)
		end)

		it("writes bells with commas", function()
			expect(BellViewRules.format(0)).to.equal("0")
			expect(BellViewRules.format(350)).to.equal("350")
			expect(BellViewRules.format(1000)).to.equal("1,000")
			expect(BellViewRules.format(9100)).to.equal("9,100")
			expect(BellViewRules.format(1234567)).to.equal("1,234,567")
			expect(BellViewRules.format(-3)).to.equal("0")
			expect(BellViewRules.format(0 / 0)).to.equal("0")
			expect(BellViewRules.format("12")).to.equal("0")
		end)

		it("lists every shop item in order with a picture, a bell price and its buff", function()
			local rows = BellViewRules.rows({}, 500)
			-- (petAccessories) the two accessories are listed only with their switch on (off here)
			local offered = 0
			for _, item in ChristmasRules.ITEMS do
				if item.flag == nil then
					offered += 1
				end
			end
			expect(#rows).to.equal(offered)
			for index, row in rows do
				local item = ChristmasRules.ITEMS[index]
				expect(row.id).to.equal(item.id)
				expect(row.icon).to.equal("Bells" .. item.id)
				expect(row.price).to.equal(item.price)
				expect(BellViewRules.NAMES[item.id]).to.be.ok()
				if item.buff then
					expect(row.buffIcon).to.equal(BellViewRules.BUFF_ICON[item.buff])
					expect(row.buffText).to.be.ok()
				else
					expect(row.buffIcon).to.equal(nil)
				end
			end
			expect(rows[1].buffText).to.equal("+1%")
			expect(rows[4].buffText).to.equal("+2%")
			expect(rows[11].pet).to.equal(true)
			expect(rows[11].priceText).to.equal("2,000")
		end)

		it("marks owned items and only lets the bells buy what they cover", function()
			local rows = BellViewRules.rows({ "SantaHat" }, 400)
			expect(rows[1].owned).to.equal(true)
			expect(rows[1].afford).to.equal(false) -- owned, so never bought twice
			expect(rows[2].afford).to.equal(true) -- Knit Scarf, 400
			expect(rows[3].afford).to.equal(false) -- Reindeer Antlers, 700
			expect(BellViewRules.rows({}, nil)[6].afford).to.equal(false)
		end)

		it("offers a present only while one waits, from the cheapest items not owned", function()
			expect(#BellViewRules.presents(false, {})).to.equal(0)
			expect(#BellViewRules.presents(nil, {})).to.equal(0)
			local choices = BellViewRules.presents(true, { "Wreath" })
			expect(#choices).to.equal(ChristmasRules.PRESENT_CHOICES)
			expect(choices[1].id).to.equal("SantaHat")
			expect(choices[2].id).to.equal("KnitScarf")
			expect(choices[3].id).to.equal("StringLights")
			for _, row in choices do
				expect(row.afford).to.equal(true)
				expect(row.owned).to.equal(false)
			end
		end)
	end)
end
