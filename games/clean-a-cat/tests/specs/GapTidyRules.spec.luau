--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CosmeticsViewRules = require(Shared:WaitForChild("CosmeticsViewRules"))
local GapTidyRules = require(Shared:WaitForChild("GapTidyRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PatternLookRules = require(Shared:WaitForChild("PatternLookRules"))

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

return function()
	describe("GapTidyRules.grow", function()
		it("takes the room left in whole steps, never more than it", function()
			expect(near(GapTidyRules.grow(50, 100, 2), 1.5)).to.equal(true)
			expect(near(GapTidyRules.grow(54, 100, 2), 1.5)).to.equal(true)
			expect(near(GapTidyRules.grow(300, 100, 2), 2)).to.equal(true)
		end)

		it("leaves a full or an empty list alone", function()
			expect(GapTidyRules.grow(0, 100, 2)).to.equal(1)
			expect(GapTidyRules.grow(-10, 100, 2)).to.equal(1)
			expect(GapTidyRules.grow(10, 0, 2)).to.equal(1)
			expect(GapTidyRules.grow(0 / 0, 100, 2)).to.equal(1)
		end)
	end)

	describe("GapTidyRules.rowGrow", function()
		it("keeps a grown row wide enough for its words", function()
			local grow = GapTidyRules.rowGrow(1000, 100, 1.3 * GapTidyRules.ROW_WIDE)
			expect(near(grow, 1.3)).to.equal(true)
			expect(GapTidyRules.rowGrow(1000, 100, GapTidyRules.ROW_WIDE - 1)).to.equal(1)
		end)
	end)

	describe("GapTidyRules.picGrow", function()
		it("stops at the tile's width and at its most", function()
			expect(GapTidyRules.picGrow(500, 1, 96, 120)).to.equal(
				120 - 96 - 2 * GapTidyRules.PIC_SIDE
			)
			expect(GapTidyRules.picGrow(500, 1, 100, 400)).to.equal(
				math.floor(100 * (GapTidyRules.PIC_MOST - 1))
			)
			expect(GapTidyRules.picGrow(20, 2, 96, 150)).to.equal(10)
			expect(GapTidyRules.picGrow(20, 0, 96, 150)).to.equal(0)
		end)
	end)

	it("lays four looks as two rows of wide cards where they fit", function()
		expect(GapTidyRules.wideHeight(4, 412, 12)).to.equal(200)
		expect(GapTidyRules.wideHeight(4, 2000, 12)).to.equal(GapTidyRules.WIDE_MOST)
		expect(GapTidyRules.wideHeight(4, 200, 12)).to.equal(nil)
		expect(GapTidyRules.wideHeight(3, 412, 12)).to.equal(nil)
	end)

	it("draws fewer looks larger, as far as the width and the room go", function()
		expect(near(GapTidyRules.fewGrow(2, 1000, 300, 150, 200, 12), 1.5)).to.equal(true)
		expect(near(GapTidyRules.fewGrow(3, 564, 900, 150, 200, 12), 1.2)).to.equal(true)
		expect(near(GapTidyRules.fewGrow(1, 2000, 2000, 150, 200, 12), GapTidyRules.FEW_MOST)).to.equal(
			true
		)
		expect(GapTidyRules.fewGrow(4, 2000, 2000, 150, 200, 12)).to.equal(1)
		expect(GapTidyRules.fewGrow(0, 2000, 2000, 150, 200, 12)).to.equal(1)
	end)

	it("draws many looks larger where all their rows still fit", function()
		-- nine looks on an iPad mini: two rows of five, not seven small ones over an empty third
		local by = GapTidyRules.manyGrow(9, 1077, 590, 150, 196, 12)
		expect(by > 1.2).to.equal(true)
		local across = math.floor((1077 + 12) / (math.floor(150 * by) + 12))
		local rows = math.ceil(9 / across)
		expect(rows * math.floor(196 * by) + (rows - 1) * 12 <= 590).to.equal(true)
		-- no room to grow, more rows than fit, and the few that have a size of their own
		expect(GapTidyRules.manyGrow(9, 1077, 404, 150, 196, 12)).to.equal(1)
		expect(GapTidyRules.manyGrow(60, 1077, 590, 150, 196, 12)).to.equal(1)
		expect(GapTidyRules.manyGrow(4, 1077, 2000, 150, 196, 12)).to.equal(1)
		expect(near(GapTidyRules.manyGrow(5, 5000, 5000, 150, 196, 12), GapTidyRules.MANY_MOST)).to.equal(
			true
		)
	end)

	it("ships off, and a coin wallpaper is a look that can be bought", function()
		expect(LiveFlags.isOn(GapTidyRules.FLAG)).to.equal(false)
		local tile: CosmeticsViewRules.Tile = {
			kind = "theme",
			id = "x",
			icon = "Coins",
			say = "x",
			state = "locked",
			from = PatternLookRules.COIN_ICON,
			fromText = "1000",
			luck = nil,
		}
		expect(CosmeticsViewRules.buy(tile)).to.equal("x")
	end)
end
