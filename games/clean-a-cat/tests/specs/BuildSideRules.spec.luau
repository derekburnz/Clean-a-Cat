--!strict
return function()
	local BuildSideRules = require(game:GetService("ReplicatedStorage").Shared.BuildSideRules)

	local function flags(list: { string }): (string) -> boolean
		return function(name: string): boolean
			return table.find(list, name) ~= nil
		end
	end

	describe("BuildSideRules (spaSide, issue 4205)", function()
		it("names its switch", function()
			expect(BuildSideRules.FLAG).to.equal("spaSide")
		end)

		it("is on only with the Spa Level bar", function()
			expect(BuildSideRules.on(flags({ "spaSide", "tierBar" }))).to.equal(true)
			expect(BuildSideRules.on(flags({ "tierBar" }))).to.equal(false)
			expect(BuildSideRules.on(flags({ "spaSide" }))).to.equal(false)
		end)

		it("gives the bar a share of the window, inside its limits", function()
			expect(BuildSideRules.width(1037)).to.equal(BuildSideRules.MAX_WIDE)
			expect(BuildSideRules.width(934)).to.equal(205)
			expect(BuildSideRules.width(801)).to.equal(176)
			expect(BuildSideRules.width(790)).to.equal(173)
		end)

		it("leaves the card where the rows would be too narrow", function()
			-- 724 px inside: a 172 px bar and its gap leave 544 px of rows
			expect(BuildSideRules.width(724)).to.equal(0)
			expect(BuildSideRules.width(0)).to.equal(0)
			expect(BuildSideRules.width(0 / 0)).to.equal(0)
		end)

		it("asks for more width than the rows lose", function()
			-- a 760 px window with 18 px paddings: with EXTRA the rows are as wide as the bare window's, within 10 px
			local inside = 760 + BuildSideRules.EXTRA - 36
			local wide = BuildSideRules.width(inside)
			expect(wide > 0).to.equal(true)
			expect(inside - wide - BuildSideRules.GAP >= 760 - 36 - 10).to.equal(true)
		end)

		it("draws a line each where they fit, else one row of pictures, else nothing", function()
			expect(BuildSideRules.mode(132, 3)).to.equal("lines")
			expect(BuildSideRules.mode(131, 3)).to.equal("tiles")
			expect(BuildSideRules.mode(46, 3)).to.equal("tiles")
			expect(BuildSideRules.mode(45, 3)).to.equal("none")
			expect(BuildSideRules.mode(500, 0)).to.equal("none")
			expect(BuildSideRules.mode(0 / 0, 3)).to.equal("none")
		end)

		it("needs the row of pictures while boxes are still to tick", function()
			expect(BuildSideRules.least(86, 3, true)).to.equal(86 + BuildSideRules.TILES_ROW)
			expect(BuildSideRules.least(86, 3, false)).to.equal(86)
			expect(BuildSideRules.least(86, 0, true)).to.equal(86)
			expect(BuildSideRules.good(86, 3)).to.equal(86 + 3 * 50)
		end)

		it("grows the lines first, then the gaps", function()
			local high, gap = BuildSideRules.rows(132, 3)
			expect(high).to.equal(40)
			expect(gap).to.equal(4)
			high, gap = BuildSideRules.rows(240, 3)
			expect(high).to.equal(76)
			expect(gap).to.equal(4)
			high, gap = BuildSideRules.rows(300, 3)
			expect(high).to.equal(76)
			expect(gap).to.equal(24)
			high, gap = BuildSideRules.rows(900, 3)
			expect(high).to.equal(BuildSideRules.ROW_MAX)
			expect(gap).to.equal(BuildSideRules.GAP_MAX)
			-- never under the least, and no line at all is no error
			high = BuildSideRules.rows(10, 3)
			expect(high).to.equal(BuildSideRules.ROW_MIN)
			high = BuildSideRules.rows(100, 0)
			expect(high).to.equal(BuildSideRules.ROW_MIN)
		end)

		it("shares one row between the pictures", function()
			expect(BuildSideRules.tile(188, 3)).to.equal(40)
			expect(BuildSideRules.tile(188, 4)).to.equal(40)
			expect(BuildSideRules.tile(160, 5)).to.equal(27)
		end)

		it("puts the level's step under its name", function()
			local head, step = BuildSideRules.title("Spa Level 1 → 2")
			expect(head).to.equal("Spa Level")
			expect(step).to.equal("1 → 2")
			head, step = BuildSideRules.title("Spa Tier 2")
			expect(head).to.equal("Spa Tier")
			expect(step).to.equal("2")
			head, step = BuildSideRules.title("Spa Level")
			expect(head).to.equal("Spa Level")
			expect(step).to.equal(nil)
		end)

		it("marks each line: a tick, the hammer or an empty ring", function()
			expect(BuildSideRules.mark(true, false)).to.equal("done")
			expect(BuildSideRules.mark(true, true)).to.equal("done")
			expect(BuildSideRules.mark(false, true)).to.equal("building")
			expect(BuildSideRules.mark(false, false)).to.equal("todo")
			expect(BuildSideRules.says("Second Tub", "done")).to.equal("Second Tub: built")
			expect(BuildSideRules.says("Second Tub", "building")).to.equal(
				"Second Tub: being built"
			)
			expect(BuildSideRules.says(nil, "todo")).to.equal("The next piece: not built yet")
		end)

		it("keeps a waiting level's own pieces", function()
			local pieces = { { number = 1, icon = "A", done = false, name = "One" } }
			local row: any = { kind = "build", id = "SpaTier2", state = "locked", pieces = pieces }
			expect(BuildSideRules.pieces(row)).to.equal(pieces)
			row = { kind = "build", id = "SpaTier2", state = "locked" }
			expect(#BuildSideRules.pieces(row)).to.equal(0)
		end)

		it("ticks every need of a level whose pieces all stand", function()
			local row: any = { kind = "build", id = "SpaTier2", state = "buy" }
			local list = BuildSideRules.pieces(row)
			expect(#list).to.equal(3)
			for index, piece in list do
				expect(piece.done).to.equal(true)
				expect(piece.number).to.equal(index)
				expect(type(piece.name)).to.equal("string")
			end
			row = { kind = "build", id = "SecondTub", state = "buy" }
			expect(#BuildSideRules.pieces(row)).to.equal(0)
		end)

		it("lets a name take two lines in a tall enough line", function()
			expect(BuildSideRules.twoLines(46, 19)).to.equal(true)
			expect(BuildSideRules.twoLines(40, 19)).to.equal(false)
		end)
	end)
end
