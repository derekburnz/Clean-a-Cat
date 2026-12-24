--!strict
return function()
	local IndexKeepRules = require(game:GetService("ReplicatedStorage").Shared.IndexKeepRules)

	local function item(id: string, found: boolean, isNew: boolean): any
		return { id = id, name = id, rarity = "Common", found = found, isNew = isNew }
	end

	local function block(have: number, sections: { any }): any
		return {
			key = "Common",
			title = "Common",
			event = false,
			have = have,
			total = 12,
			sections = sections,
			bands = #sections > 1,
		}
	end

	describe("IndexKeepRules", function()
		it("keeps a card that shows the same, and not one found, new or drawn otherwise", function()
			local key = IndexKeepRules.cardKey(item("Suds", false, false))
			expect(IndexKeepRules.cardKey(item("Suds", false, false))).to.equal(key)
			expect(IndexKeepRules.cardKey(item("Suds", true, false))).never.to.equal(key)
			expect(IndexKeepRules.cardKey(item("Suds", false, true))).never.to.equal(key)
			local pictured = item("Suds", false, false)
			pictured.icon = "OutfitTopHat"
			expect(IndexKeepRules.cardKey(pictured)).never.to.equal(key)
		end)

		it("does not draw a card again for what only its popout says", function()
			local washed = item("Suds", true, false)
			local key = IndexKeepRules.cardKey(washed)
			washed.resident = true
			washed.chance = "1 in 10"
			expect(IndexKeepRules.cardKey(washed)).to.equal(key)
		end)

		it("draws a header again for its count, its next reward and its width", function()
			local key = IndexKeepRules.headKey(block(4, {}), "+10% tips at 6", 500)
			expect(IndexKeepRules.headKey(block(4, {}), "+10% tips at 6", 500)).to.equal(key)
			expect(IndexKeepRules.headKey(block(5, {}), "+10% tips at 6", 500)).never.to.equal(key)
			expect(IndexKeepRules.headKey(block(4, {}), nil, 500)).never.to.equal(key)
			expect(IndexKeepRules.headKey(block(4, {}), "+10% tips at 6", 480)).never.to.equal(key)
		end)

		it("keeps a block's shape while only its cards change", function()
			local one = { title = "Common", event = false, items = { item("Suds", false, false) } }
			local found = { title = "Common", event = false, items = { item("Suds", true, true) } }
			local bells = { title = "Winter Bells", event = true, items = {} }
			local shape = IndexKeepRules.shapeKey(block(0, { one }))
			expect(IndexKeepRules.shapeKey(block(1, { found }))).to.equal(shape)
			expect(IndexKeepRules.shapeKey(block(0, { bells, one }))).never.to.equal(shape)
		end)

		it("gives each card of a grid its own id", function()
			local ids = IndexKeepRules.cardIds({
				item("Bow", true, false),
				item("Hat", true, false),
				item("Bow", true, false),
			})
			expect(ids[1]).to.equal("Bow")
			expect(ids[2]).to.equal("Hat")
			expect(ids[3]).to.equal("Bow#2")
		end)
	end)
end
