--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local IndexTabRules = require(Shared:WaitForChild("IndexTabRules"))

return function()
	local roster = CatRules.ROSTER
	local specials = CatRules.SPECIAL_CATS

	describe("IndexTabRules.catPage", function()
		it("counts the whole tab and each chip, and shows the picked chip's cats", function()
			local rare = roster.Rare
			local entries = {
				[roster.Common[1]] = { washed = true, resident = true },
				[rare[1]] = { washed = true, resident = false },
				[rare[2]] = { washed = false, resident = true },
			}
			local page = IndexTabRules.catPage(
				entries,
				"Rare",
				{ [rare[1]] = true },
				roster,
				specials,
				false
			)
			expect(page.tab).to.equal(IndexTabRules.CATS)
			expect(page.chip).to.equal("Rare")
			expect(page.have).to.equal(2)
			local total = 0
			for _, rarity in CatRules.RARITIES do
				total += #roster[rarity]
			end
			expect(page.total).to.equal(total)
			expect(#page.chips).to.equal(#CatRules.RARITIES)
			expect(page.chips[1].key).to.equal("Common")
			expect(page.chips[1].have).to.equal(1)
			expect(page.chips[3].key).to.equal("Rare")
			expect(page.chips[3].have).to.equal(1)
			expect(page.chips[3].total).to.equal(#rare)
			local items = page.sections[1].items
			expect(#items).to.equal(#rare)
			expect(items[1].found).to.equal(true)
			expect(items[1].name).to.equal(rare[1])
			expect(items[1].isNew).to.equal(true)
		end)

		it("hides a cat not washed yet behind a ? card but keeps its rarity", function()
			local page = IndexTabRules.catPage({}, "Epic", nil, roster, specials, false)
			local item = page.sections[1].items[1]
			expect(item.found).to.equal(false)
			expect(item.name).to.equal("???")
			expect(item.rarity).to.equal("Epic")
			expect(item.isNew).to.equal(false)
		end)

		it(
			"falls back to the first chip, and shows Special only with special visitors on",
			function()
				local off =
					IndexTabRules.catPage({}, CatRules.SPECIAL, nil, roster, specials, false)
				expect(off.chip).to.equal("Common")
				local on = IndexTabRules.catPage({}, CatRules.SPECIAL, nil, roster, specials, true)
				expect(on.chip).to.equal(CatRules.SPECIAL)
				expect(#on.chips).to.equal(#CatRules.RARITIES + 1)
				expect(#on.sections[1].items).to.equal(#specials)
				expect(on.total).to.equal(off.total + #specials)
			end
		)
	end)

	describe("IndexTabRules.catDetail", function()
		it("shows the chance found or not, and where the cat comes from", function()
			local page = IndexTabRules.catPage({}, "Legendary", nil, roster, specials, true)
			local detail = IndexTabRules.catDetail(page.sections[1].items[1], 1)
			expect(detail.title).to.equal("???")
			expect(string.find(detail.chance, "%%")).to.be.ok()
			expect(detail.where).to.equal("Legendary customers at your door")
			local special = IndexTabRules.catPage({}, CatRules.SPECIAL, nil, roster, specials, true)
			local line = IndexTabRules.catDetail(special.sections[1].items[1], 1)
			expect(line.where).to.equal("A special visitor brings it now and then")
		end)
	end)

	describe("IndexTabRules.share", function()
		it("keeps a bar between empty and full", function()
			expect(IndexTabRules.share(0, 0)).to.equal(0)
			expect(IndexTabRules.share(3, 10)).to.equal(0.3)
			expect(IndexTabRules.share(12, 10)).to.equal(1)
			expect(IndexTabRules.countText(8, 85)).to.equal("8/85")
		end)
	end)
end
