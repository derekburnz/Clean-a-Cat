--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local IndexListRules = require(Shared:WaitForChild("IndexListRules")) :: any
local IndexTabRules = require(Shared:WaitForChild("IndexTabRules")) :: any

return function()
	local roster = CatRules.ROSTER
	local specials = CatRules.SPECIAL_CATS

	describe("IndexListRules (issue 2709)", function()
		it("is behind its own switch", function()
			expect(IndexListRules.FLAG).to.equal("indexOneList")
		end)

		it(
			"makes one block per rarity of the Cats tab, in the chip order, with each chip's cats",
			function()
				local rare = roster.Rare
				local entries = { [rare[1]] = { washed = true, resident = false } }
				local function pageFor(chip: string?)
					return IndexTabRules.catPage(entries, chip, {}, roster, specials, true)
				end
				local first = pageFor(nil)
				local blocks = IndexListRules.blocks(first.chips, function(key)
					return pageFor(key).sections
				end)
				expect(#blocks).to.equal(#first.chips)
				for index, block in blocks do
					expect(block.key).to.equal(first.chips[index].key)
					expect(block.bands).to.equal(false)
					expect(#block.sections[1].items).to.equal(first.chips[index].total)
				end
				expect(blocks[1].title).to.equal("Common cats")
				expect(blocks[3].key).to.equal("Rare")
				expect(blocks[3].have).to.equal(1)
				expect(blocks[#blocks].key).to.equal(CatRules.SPECIAL)
				expect(blocks[#blocks].title).to.equal("Special visitors' cats")
			end
		)

		it("puts a running event's block first, in the event's words", function()
			local event = { title = "Winter Bells", ids = { "Jingle" } }
			local function pageFor(chip: string?)
				return IndexTabRules.petPage({}, chip, {}, function(_pet: string): string?
					return "Epic"
				end, event)
			end
			local first = pageFor(nil)
			local blocks = IndexListRules.blocks(first.chips, function(key)
				return pageFor(key).sections
			end)
			expect(blocks[1].key).to.equal(IndexTabRules.EVENT)
			expect(blocks[1].event).to.equal(true)
			expect(blocks[1].title).to.equal("Winter Bells • Event")
			expect(blocks[1].sections[1].items[1].id).to.equal("Jingle")
		end)

		it(
			"leaves out a block with no cards and keeps section bands when a block has several",
			function()
				local item = { id = "A", name = "A", rarity = "Rare", found = true, isNew = false }
				local chips = {
					{ key = "Common", have = 0, total = 0 },
					{ key = "Rare", have = 1, total = 2 },
				}
				local blocks = IndexListRules.blocks(chips, function(key)
					if key == "Common" then
						return { { title = "Common", event = false, items = {} } }
					end
					return {
						{ title = "One", event = false, items = { item } },
						{ title = "Two", event = false, items = { item } },
					}
				end)
				expect(#blocks).to.equal(1)
				expect(blocks[1].key).to.equal("Rare")
				expect(blocks[1].title).to.equal("Rare")
				expect(blocks[1].bands).to.equal(true)
			end
		)

		it("finds the picked card and its block, or the first card", function()
			local function card(id: string, rarity: string)
				return { id = id, name = id, rarity = rarity, found = true, isNew = false }
			end
			local chips =
				{ { key = "Common", have = 0, total = 1 }, { key = "Rare", have = 0, total = 1 } }
			local blocks = IndexListRules.blocks(chips, function(key)
				return { { title = key, event = false, items = { card(`{key}1`, key) } } }
			end)
			local found, key = IndexListRules.itemOf(blocks, "Rare1")
			expect(found and found.id).to.equal("Rare1")
			expect(key).to.equal("Rare")
			local first, firstKey = IndexListRules.itemOf(blocks, "Nope")
			expect(first and first.id).to.equal("Common1")
			expect(firstKey).to.equal("Common")
			local none, noKey = IndexListRules.itemOf({}, nil)
			expect(none).to.equal(nil)
			expect(noKey).to.equal(nil)
		end)

		it("parts a name too wide for its card into two rows", function()
			expect(IndexListRules.twoRows("Marshmallow")).to.equal("Marsh-\nmallow")
			expect(IndexListRules.twoRows("Harvest Moon")).to.equal("Harvest\nMoon")
			expect(IndexListRules.twoRows("Inky")).to.equal(nil)
		end)
	end)
end
