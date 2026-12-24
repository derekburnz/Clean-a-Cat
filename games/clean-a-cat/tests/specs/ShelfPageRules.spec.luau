--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local ShelfPageRules = require(Shared:WaitForChild("ShelfPageRules")) :: any

	local function reader(values: { [string]: any }): (string) -> any
		return function(name: string): any
			return values[name]
		end
	end
	local function on(_: string): boolean
		return true
	end
	local function off(_: string): boolean
		return false
	end

	describe("ShelfPageRules (shelfPages, issue 4290)", function()
		it("holds whole cards only, as many as fit", function()
			local row = ShelfPageRules.row(5, 1080, 5, 14, 272, 280, false)
			expect(row.page).to.equal(3)
			expect(row.cardW).to.equal(322) -- 15% wider at most
			expect(row.view).to.equal(3 * 322 + 2 * 14 + 10)
			expect(row.view <= 1080).to.equal(true)
		end)

		it("fills a phone's row", function()
			local row = ShelfPageRules.row(5, 680, 5, 10, 214, 246, true)
			expect(row.page).to.equal(3)
			expect(row.view <= 680).to.equal(true)
			expect(row.view > 676).to.equal(true)
		end)

		it("shows one card at least and never all of them", function()
			expect(ShelfPageRules.row(5, 200, 5, 10, 214, 246, true).page).to.equal(1)
			expect(ShelfPageRules.row(3, 2000, 5, 10, 214, 246, false).page).to.equal(2)
		end)

		it("a tap moves by the cards in view and stops at the ends", function()
			expect(ShelfPageRules.after(1, 1, 3, 9)).to.equal(4)
			expect(ShelfPageRules.after(1, 1, 3, 5)).to.equal(3)
			expect(ShelfPageRules.after(3, -1, 3, 5)).to.equal(1)
			expect(ShelfPageRules.after(3, 1, 3, 5)).to.equal(3)
		end)

		it("leads only on a goal to open a crate, with one held", function()
			local held, none = reader({ Crates_gift = 1 }), reader({ Crates_gift = 0 })
			expect(ShelfPageRules.leads("crates3", nil, held, on)).to.equal(true)
			expect(ShelfPageRules.leads("crate1", nil, held, on)).to.equal(true)
			expect(ShelfPageRules.leads("crates3", true, held, on)).to.equal(false)
			expect(ShelfPageRules.leads("crates3", nil, none, on)).to.equal(false)
			expect(ShelfPageRules.leads("findGift", nil, held, on)).to.equal(false)
			expect(ShelfPageRules.leads(nil, nil, held, on)).to.equal(false)
			expect(ShelfPageRules.leads("crates3", nil, held, off)).to.equal(false)
		end)
	end)
end
