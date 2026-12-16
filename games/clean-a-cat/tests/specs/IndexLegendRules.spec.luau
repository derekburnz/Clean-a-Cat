--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local IndexLegendRules = require(Shared:WaitForChild("IndexLegendRules")) :: any
local IndexListRules = require(Shared:WaitForChild("IndexListRules")) :: any
local IndexTabRules = require(Shared:WaitForChild("IndexTabRules")) :: any

return function()
	local roster = CatRules.ROSTER
	local specials = CatRules.SPECIAL_CATS

	describe("IndexLegendRules (issue 3284)", function()
		it("is behind its own switch", function()
			expect(IndexLegendRules.FLAG).to.equal("indexLegend")
		end)

		it("makes one legend button per block of the Cats tab, in the list's order", function()
			local entries = { [roster.Rare[1]] = { washed = true, resident = false } }
			local function pageFor(chip: string?)
				return IndexTabRules.catPage(entries, chip, {}, roster, specials, true)
			end
			local blocks = IndexListRules.blocks(pageFor(nil).chips, function(key)
				return pageFor(key).sections
			end)
			local rows = IndexLegendRules.rows(blocks)
			expect(#rows).to.equal(#blocks)
			expect(rows[1].key).to.equal("Common")
			expect(rows[1].label).to.equal("Common")
			expect(rows[3].label).to.equal("Rare")
			expect(rows[3].have).to.equal(1)
			expect(rows[3].total).to.equal(blocks[3].total)
			expect(rows[#rows].key).to.equal(CatRules.SPECIAL)
		end)

		it("calls an event's block Event", function()
			local rows = IndexLegendRules.rows({
				{
					key = IndexTabRules.EVENT,
					title = "Winter Bells • Event",
					event = true,
					have = 1,
					total = 4,
					sections = {},
					bands = false,
				},
			})
			expect(rows[1].label).to.equal("Event")
			expect(rows[1].event).to.equal(true)
			expect(rows[1].key).to.equal(IndexTabRules.EVENT)
		end)

		it("stands in the fewest columns its buttons fit in, up to the most", function()
			expect(IndexLegendRules.columns(6, 48, 6, 400, 3)).to.equal(1)
			expect(IndexLegendRules.columns(6, 48, 6, 318, 3)).to.equal(1)
			expect(IndexLegendRules.columns(6, 48, 6, 317, 3)).to.equal(2)
			expect(IndexLegendRules.columns(6, 62, 6, 198, 3)).to.equal(2)
			expect(IndexLegendRules.columns(6, 62, 6, 131, 3)).to.equal(3)
			expect(IndexLegendRules.columns(6, 62, 6, 60, 3)).to.equal(3)
			expect(IndexLegendRules.columns(1, 62, 6, 10, 3)).to.equal(1)
		end)

		it("finds the block in view from the headers' top edges", function()
			local tops = { -400, -20, 180, 600 }
			expect(IndexLegendRules.inView(tops, 0)).to.equal(2)
			expect(IndexLegendRules.inView(tops, 180)).to.equal(3)
			expect(IndexLegendRules.inView({ 10, 300 }, 0)).to.equal(1)
			expect(IndexLegendRules.inView({}, 0)).to.equal(1)
		end)

		it(
			"shows the goal of a rarity with a step to claim when the one in view has none",
			function()
				local function row(group: string, step: string, reached: boolean, claimed: boolean)
					return {
						key = `{group}.{step}`,
						group = group,
						need = 1,
						of = 2,
						have = if reached then 1 else 0,
						reached = reached,
						claimed = claimed,
						permanent = false,
						text = "",
					}
				end
				local rows = {
					row("Common", "half", false, false),
					row("Rare", "half", true, true),
					row("Rare", "all", false, false),
					row("Legendary", "half", true, false),
				}
				local keys = { "Common", "Rare", "Legendary" }
				expect(IndexLegendRules.CLAIM_FLAG).to.equal("indexClaimSeen")
				expect(IndexLegendRules.ready(rows, "Common")).to.equal(false)
				expect(IndexLegendRules.ready(rows, "Rare")).to.equal(false) -- its reached step is claimed
				expect(IndexLegendRules.ready(rows, "Legendary")).to.equal(true)
				expect(IndexLegendRules.ready(rows, "Epic")).to.equal(false) -- no steps
				expect(IndexLegendRules.claimGroup(rows, keys, "Common")).to.equal("Legendary")
				expect(IndexLegendRules.claimGroup(rows, keys, "Legendary")).to.equal("Legendary")
				rows[4].claimed = true
				expect(IndexLegendRules.claimGroup(rows, keys, "Common")).to.equal("Common")
			end
		)

		it("writes a cat's stamps for the popout", function()
			local function item(washed: boolean?, resident: boolean?)
				return {
					id = "Cotton",
					name = "Cotton",
					rarity = "Common",
					found = true,
					washed = washed,
					resident = resident,
				}
			end
			expect(IndexLegendRules.stamps(item(true, true))).to.equal("Washed and Resident")
			expect(IndexLegendRules.stamps(item(true, false))).to.equal("Washed")
			expect(IndexLegendRules.stamps(item(nil, nil))).to.equal("")
		end)
	end)
end
