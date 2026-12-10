--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DropdownRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DropdownRules"))

return function()
	local ROW, GAP, PAD = DropdownRules.ROW, DropdownRules.GAP, DropdownRules.PAD

	describe("DropdownRules.ROW", function()
		it("is 44 real px tall at the smallest screen scale", function()
			expect(math.floor(ROW * 0.75) >= 44).to.equal(true)
		end)
	end)

	describe("DropdownRules.listHeight", function()
		it("fits every option up to MAX_ROWS", function()
			expect(DropdownRules.listHeight(3)).to.equal(3 * ROW + 2 * GAP + 2 * PAD)
			expect(DropdownRules.listHeight(1)).to.equal(ROW + 2 * PAD)
		end)

		it("stops at MAX_ROWS whole options", function()
			local most = DropdownRules.MAX_ROWS
			local full = most * ROW + (most - 1) * GAP + 2 * PAD
			expect(DropdownRules.listHeight(most)).to.equal(full)
			expect(DropdownRules.listHeight(most + 4)).to.equal(full)
		end)
	end)

	describe("DropdownRules.rowsShown", function()
		it(
			"shows fewer whole options when the room beside the button is short, never none",
			function()
				expect(DropdownRules.rowsShown(7)).to.equal(DropdownRules.MAX_ROWS)
				expect(DropdownRules.rowsShown(7, 2 * ROW + GAP + 2 * PAD)).to.equal(2)
				expect(DropdownRules.rowsShown(7, 2 * ROW + GAP + 2 * PAD - 1)).to.equal(1)
				expect(DropdownRules.rowsShown(7, 10)).to.equal(1)
				expect(DropdownRules.rowsShown(3, 9999)).to.equal(3)
			end
		)
	end)

	describe("DropdownRules.scrollTo", function()
		it("counts from the options shown when fewer fit", function()
			expect(DropdownRules.scrollTo(7, 4, 2)).to.equal(2 * (ROW + GAP))
		end)

		it("does not scroll for an option among the first MAX_ROWS", function()
			expect(DropdownRules.scrollTo(7, 1)).to.equal(0)
			expect(DropdownRules.scrollTo(7, DropdownRules.MAX_ROWS)).to.equal(0)
		end)

		it(
			"scrolls whole options to bring a later one to the bottom, never past the end",
			function()
				local step = ROW + GAP
				expect(DropdownRules.scrollTo(7, DropdownRules.MAX_ROWS + 1)).to.equal(step)
				expect(DropdownRules.scrollTo(7, 7)).to.equal(2 * step)
				expect(DropdownRules.scrollTo(7, 99)).to.equal(2 * step)
			end
		)
	end)

	describe("DropdownRules.place", function()
		it("opens below the button when the list fits there", function()
			local y, up = DropdownRules.place(100, 59, 200, 600)
			expect(up).to.equal(false)
			expect(y).to.equal(100 + 59 + DropdownRules.OFFSET)
		end)

		it("opens above when it does not fit below but fits above", function()
			local y, up = DropdownRules.place(400, 59, 200, 500)
			expect(up).to.equal(true)
			expect(y).to.equal(400 - DropdownRules.OFFSET - 200)
		end)

		it("takes the roomier side and stays inside the room when neither side fits", function()
			local y, up = DropdownRules.place(150, 59, 300, 330)
			expect(up).to.equal(true) -- 117 below against 146 above
			expect(y).to.equal(0)
			expect(y + 300 <= 330).to.equal(true)
		end)

		it("pulls a list that runs past the room's bottom back inside it", function()
			local y, up = DropdownRules.place(20, 59, 500, 520)
			expect(up).to.equal(false)
			expect(y).to.equal(20)
		end)
	end)

	describe("DropdownRules.picked", function()
		local options: { DropdownRules.Option } = {
			{ id = "small", text = "Small" },
			{ id = "normal", text = "Normal" },
		}
		it("finds the picked option", function()
			local found = DropdownRules.picked(options, "normal")
			expect(found and found.text).to.equal("Normal")
		end)

		it("falls back to the first option, or nil with none", function()
			local found = DropdownRules.picked(options, "huge")
			expect(found and found.id).to.equal("small")
			expect(DropdownRules.picked({}, "small")).to.equal(nil)
		end)
	end)
end
