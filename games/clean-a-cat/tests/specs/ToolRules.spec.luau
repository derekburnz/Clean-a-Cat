--!strict
return function()
	local ToolRules = require(game:GetService("ReplicatedStorage").Shared.ToolRules)

	local function wallet(coins: number): ToolRules.Wallet
		return { coins = coins, tools = {} }
	end

	describe("ToolRules.buy", function()
		it("takes the price once and keeps the tool", function()
			local w = wallet(45)
			expect(ToolRules.buy(w, "BubbleSoap")).to.equal(30)
			expect(w.coins).to.equal(15)
			expect(w.tools.BubbleSoap).to.equal(true)
			expect(ToolRules.buy(w, "BubbleSoap")).to.equal(0)
			expect(w.coins).to.equal(15)
		end)

		it("refuses too few coins, an unknown tool and NaN coins", function()
			local poor = wallet(29)
			expect(ToolRules.buy(poor, "BubbleSoap")).to.equal(0)
			expect(poor.coins).to.equal(29)
			expect(poor.tools.BubbleSoap).to.equal(nil)
			expect(ToolRules.buy(wallet(1000), "GoldenSponge")).to.equal(0)
			expect(ToolRules.buy(wallet(0 / 0), "BubbleSoap")).to.equal(0)
		end)

		it("lists every board id in TOOLS", function()
			for _, id in ToolRules.IDS do
				expect(ToolRules.TOOLS[id]).to.be.ok()
			end
		end)

		it(
			"buys only on a short hold, so a tap for another prompt never buys (issue 908)",
			function()
				expect(ToolRules.BUY_HOLD >= 0.3).to.equal(true)
				expect(ToolRules.BUY_HOLD <= 0.6).to.equal(true)
			end
		)
	end)

	describe("ToolRules.spongeRadius", function()
		it("widens the scrub only for an owned tool", function()
			local base = 0.9
			expect(ToolRules.spongeRadius(base, function()
				return false
			end)).to.equal(base)
			local wide = ToolRules.spongeRadius(base, function(id)
				return id == "BubbleSoap"
			end)
			expect(wide).to.equal(ToolRules.TOOLS.BubbleSoap.spongeRadius)
			expect(wide > base).to.equal(true)
		end)
	end)

	describe("ToolRules Pro Brush (#267)", function()
		local function on(_flag: string): boolean
			return true
		end
		local function off(_flag: string): boolean
			return false
		end
		local function ownsAll(_id: string): boolean
			return true
		end
		local function ownsNone(_id: string): boolean
			return false
		end

		local function noLevels(flag: string): boolean
			return flag ~= ToolRules.LEVELS_FLAG
		end

		it("is offered only with its switch on", function()
			expect(table.concat(ToolRules.offered(off), ",")).to.equal("BubbleSoap")
			expect(table.concat(ToolRules.offered(noLevels), ",")).to.equal("BubbleSoap,ProBrush")
		end)

		it("cuts the strokes only when owned and switched on", function()
			expect(ToolRules.brushStrokes(3, ownsNone, on)).to.equal(3)
			expect(ToolRules.brushStrokes(3, ownsAll, off)).to.equal(3)
			expect(ToolRules.brushStrokes(3, ownsAll, on)).to.equal(
				ToolRules.TOOLS.ProBrush.brushStrokes
			)
		end)
	end)

	-- Issue 2915 (switch toolLevels): every hand tool gets a level 2 and 3, in order, each about 15% quicker.
	describe("ToolRules levels (toolLevels, issue 2915)", function()
		local LEVELS = ToolRules.LEVELS_FLAG
		local function levelsOnly(flag: string): boolean
			return flag == LEVELS
		end
		local function off(_flag: string): boolean
			return false
		end
		local function owning(list: { string }): (id: string) -> boolean
			return function(id: string): boolean
				return table.find(list, id) ~= nil
			end
		end

		it("prices the levels as tuning.md section 6", function()
			local function price(kind: string, level: number): number
				return ToolRules.TOOLS[ToolRules.idAt(kind, level) :: string].price
			end
			expect(price("Sponge", 2)).to.equal(30)
			expect(price("Sponge", 3)).to.equal(250)
			expect(price("Brush", 2)).to.equal(120)
			expect(price("Brush", 3)).to.equal(600)
			expect(price("Shower", 2)).to.equal(250)
			expect(price("Shower", 3)).to.equal(1200)
			expect(price("Clipper", 2)).to.equal(400)
			expect(price("Clipper", 3)).to.equal(1500)
			expect(ToolRules.idAt("Sponge", 2)).to.equal("BubbleSoap")
			expect(ToolRules.idAt("Brush", 2)).to.equal("ProBrush")
			for _, id in ToolRules.IDS do
				local tool = ToolRules.TOOLS[id]
				expect(table.find(ToolRules.KINDS, tool.kind :: string) ~= nil).to.equal(true)
				if tool.level == 3 then
					expect(tool.needs).to.equal(ToolRules.idAt(tool.kind :: string, 2))
				end
			end
		end)

		it("changes nothing with the switch off", function()
			expect(table.concat(ToolRules.offered(off), ",")).to.equal("BubbleSoap")
			expect(table.concat(ToolRules.shelves(off), ",")).to.equal("BubbleSoap,ProBrush")
			local all = owning(ToolRules.IDS)
			expect(ToolRules.level("Shower", all, off)).to.equal(1)
			expect(ToolRules.times("rinseTimes", all, off)).to.equal(1)
			expect(ToolRules.times("clawTimes", all, off)).to.equal(1)
			expect(ToolRules.spongeRadius(0.9, all, off)).to.equal(
				ToolRules.TOOLS.BubbleSoap.spongeRadius
			)
			expect(ToolRules.brushStrokes(3, all, off)).to.equal(3)
		end)

		it("sells level 3 only after level 2, and the Pro Brush with the levels", function()
			local w: ToolRules.Wallet = { coins = 10000, tools = {} }
			local ok, why = ToolRules.canBuy(w, "BrushL3")
			expect(ok).to.equal(false)
			expect(why).to.equal("Needs Pro Brush first")
			expect(ToolRules.buy(w, "ShowerL3")).to.equal(0)
			expect(ToolRules.buy(w, "ShowerL2")).to.equal(250)
			expect(ToolRules.buy(w, "ShowerL3")).to.equal(1200)
			expect(w.coins).to.equal(10000 - 1450)
			expect(table.find(ToolRules.offered(levelsOnly), "ProBrush") ~= nil).to.equal(true)
		end)

		it("keeps an old save's Bubble Soap and Pro Brush as level 2", function()
			local old = owning({ "BubbleSoap", "ProBrush" })
			expect(ToolRules.level("Sponge", old, levelsOnly)).to.equal(2)
			expect(ToolRules.level("Brush", old, levelsOnly)).to.equal(2)
			expect(ToolRules.level("Shower", old, levelsOnly)).to.equal(1)
			-- (issue 2975) the Super Brush is not sold with washPace off
			expect(table.concat(ToolRules.rows(levelsOnly, old), ",")).to.equal(
				"SpongeL3,ShowerL2,ClipperL2"
			)
			local paced = function(flag: string): boolean
				return flag == LEVELS or flag == "washPace"
			end
			expect(table.concat(ToolRules.rows(paced, old), ",")).to.equal(
				"SpongeL3,BrushL3,ShowerL2,ClipperL2"
			)
		end)

		it(
			"sells the Super Brush only with washPace, and an owner keeps it (issue 2975)",
			function()
				local paced = function(flag: string): boolean
					return flag == LEVELS or flag == "washPace"
				end
				expect(table.find(ToolRules.offered(levelsOnly), "BrushL3")).to.equal(nil)
				expect(table.find(ToolRules.offered(paced), "BrushL3") ~= nil).to.equal(true)
				expect(ToolRules.forSale("BrushL3", levelsOnly)).to.equal(false)
				local owner = owning({ "ProBrush", "BrushL3" })
				expect(ToolRules.level("Brush", owner, levelsOnly)).to.equal(3)
				expect(ToolRules.onShelf("Brush", levelsOnly, owner)).to.equal("BrushL3")
				expect(ToolRules.onShelf("Brush", levelsOnly, owning({ "ProBrush" }))).to.equal(nil)
			end
		)

		it("shows one shelf a kind: the next level, then the top one", function()
			-- (issue 4729) the Dryer's shelf needs dryerLevels too
			expect(table.concat(ToolRules.shelves(levelsOnly), ",")).to.equal(
				"Sponge,Brush,Shower,Clipper"
			)
			local none = owning({})
			expect(table.concat(ToolRules.rows(levelsOnly, none), ",")).to.equal(
				"BubbleSoap,ProBrush,ShowerL2,ClipperL2"
			)
			local top = owning({ "ClipperL2", "ClipperL3" })
			expect(ToolRules.onShelf("Clipper", levelsOnly, top)).to.equal("ClipperL3")
			expect(ToolRules.onShelf("BubbleSoap", off, none)).to.equal("BubbleSoap")
			expect(ToolRules.onShelf("ProBrush", off, none)).to.equal(nil)
		end)

		it("makes each level about 15% quicker at its step", function()
			local quick = 1 / (1 - ToolRules.LEVEL_SPEED)
			local two = owning({ "ShowerL2", "ClipperL2" })
			local three = owning({ "ShowerL2", "ShowerL3", "ClipperL2", "ClipperL3" })
			expect(math.abs(ToolRules.times("rinseTimes", two, levelsOnly) - quick) < 1e-9).to.equal(
				true
			)
			expect(math.abs(ToolRules.times("clawTimes", three, levelsOnly) - quick * quick) < 1e-9).to.equal(
				true
			)
			-- the Super Brush takes fewer strokes than the Pro Brush at the washPace brushing (8)
			local pro = ToolRules.brushStrokes(8, owning({ "ProBrush" }), levelsOnly)
			local super = ToolRules.brushStrokes(8, owning({ "ProBrush", "BrushL3" }), levelsOnly)
			expect(super < pro).to.equal(true)
			-- the Super Sponge scrubs wider than Bubble Soap
			local soap = ToolRules.spongeRadius(0.9, owning({ "BubbleSoap" }), levelsOnly)
			local sponge =
				ToolRules.spongeRadius(0.9, owning({ "BubbleSoap", "SpongeL3" }), levelsOnly)
			expect(sponge > soap).to.equal(true)
		end)
	end)
	-- Issue 4729 (switch dryerLevels; Derek 2026-12-27: "add upgrades to make blow dryer faster")
	describe("ToolRules blow dryer levels (dryerLevels, issue 4729)", function()
		local DRYER =
			{ "toolLevels", "toolRows", "toolSteep", "toolsMaxed", "dryHold", "dryerLevels" }
		local function flags(list: { string }, less: string?): (flag: string) -> boolean
			return function(flag: string): boolean
				return flag ~= less and table.find(list, flag) ~= nil
			end
		end
		local function owning(list: { string }): (id: string) -> boolean
			return function(id: string): boolean
				return table.find(list, id) ~= nil
			end
		end
		local on = flags(DRYER)
		local both = owning({ "DryerL2", "DryerL3" })

		it("is off by default", function()
			local LiveFlags = require(
				game:GetService("ReplicatedStorage").Shared:WaitForChild("LiveFlags")
			) :: any
			expect(LiveFlags.OFF_BY_DEFAULT[ToolRules.DRYER_FLAG]).to.equal(true)
		end)

		it("has one row: level 2, then level 3, then the top level kept", function()
			local function row(owned: { string }): string?
				return ToolRules.onShelf("Dryer", on, owning(owned))
			end
			expect(row({})).to.equal("DryerL2") -- an old save: level 1
			expect(ToolRules.level("Dryer", owning({ "ClipperL2" }), on)).to.equal(1)
			expect(row({ "DryerL2" })).to.equal("DryerL3")
			expect(row({ "DryerL2", "DryerL3" })).to.equal("DryerL3")
			expect(ToolRules.level("Dryer", both, on)).to.equal(3)
			local shelves = ToolRules.shelves(on)
			expect(shelves[#shelves]).to.equal("Dryer")
		end)

		it("costs what the Clipper does, once, level 3 after level 2", function()
			for _, prices in { ToolRules.ROW_PRICES, ToolRules.STEEP_PRICES } do
				expect(prices.DryerL2).to.equal(prices.ClipperL2)
				expect(prices.DryerL3).to.equal(prices.ClipperL3)
			end
			local w: ToolRules.Wallet = { coins = 30000, tools = { ClipperL2 = true } }
			local ok, why = ToolRules.canBuy(w, "DryerL3", on)
			expect(ok).to.equal(false)
			expect(why).to.equal("Needs Pro Dryer first")
			expect(ToolRules.buy(w, "DryerL2", on)).to.equal(2000)
			expect(ToolRules.buy(w, "DryerL2", on)).to.equal(0) -- a second fast tap
			expect(ToolRules.buy(w, "DryerL3", on)).to.equal(20000)
			expect(ToolRules.buy(w, "DryerL3", on)).to.equal(0)
			expect(w.coins).to.equal(8000)
			expect(w.tools.ClipperL2).to.equal(true)
		end)

		it(
			"is not sold, shown or counted without its switch, the levels or the held dry",
			function()
				for _, less in { "dryerLevels", "toolLevels" } do
					local isOn = flags(DRYER, less)
					expect(table.find(ToolRules.offered(isOn), "DryerL2")).to.equal(nil)
					expect(table.find(ToolRules.shelves(isOn), "Dryer")).to.equal(nil)
					expect(table.find(ToolRules.rows(isOn, both), "DryerL3")).to.equal(nil)
					expect(ToolRules.level("Dryer", both, isOn)).to.equal(1)
					expect(ToolRules.times("dryTimes", both, isOn)).to.equal(1)
				end
				-- without the player's own dry there is nothing to speed up: not sold
				local noHold = flags(DRYER, "dryHold")
				expect(table.find(ToolRules.offered(noHold), "DryerL2")).to.equal(nil)
				expect(ToolRules.onShelf("Dryer", noHold, owning({}))).to.equal(nil)
			end
		)
	end)

	describe("toolRows prices", function()
		local function on(flag: string): boolean
			return flag == "toolLevels" or flag == "toolRows"
		end
		it(
			"raises the level prices only with the switch, one table for buy and the board",
			function()
				expect(ToolRules.priceOf("ClipperL3", nil)).to.equal(1500)
				expect(ToolRules.priceOf("ClipperL3", function(): boolean
					return false
				end)).to.equal(1500)
				expect(ToolRules.priceOf("ClipperL3", on)).to.equal(4000)
				expect(ToolRules.priceOf("BubbleSoap", on)).to.equal(30)
				local w: ToolRules.Wallet = { coins = 1000, tools = {} }
				local ok, why = ToolRules.canBuy(w, "ShowerL2", on)
				expect(ok).to.equal(true)
				expect(ToolRules.buy(w, "ShowerL2", on)).to.equal(600)
				expect(w.coins).to.equal(400)
				ok, why = ToolRules.canBuy(w, "ShowerL3", on)
				expect(ok).to.equal(false)
				expect(why).to.equal("Needs 3000 coins")
			end
		)

		it("goes up again with toolSteep, level 3 the most (issue 4014)", function()
			local function steep(flag: string): boolean
				return on(flag) or flag == "toolSteep"
			end
			expect(ToolRules.priceOf("BubbleSoap", steep)).to.equal(30)
			for _, kind in ToolRules.KINDS do
				local second = ToolRules.idAt(kind, 2) :: string
				local third = ToolRules.idAt(kind, 3) :: string
				expect(ToolRules.priceOf(second, steep) >= ToolRules.priceOf(second, on)).to.equal(
					true
				)
				expect(ToolRules.priceOf(third, steep) >= 4 * ToolRules.priceOf(third, on)).to.equal(
					true
				)
			end
			-- nothing without toolRows under it
			expect(ToolRules.priceOf("ClipperL3", function(flag: string): boolean
				return flag == "toolSteep"
			end)).to.equal(1500)
			local w: ToolRules.Wallet = { coins = 12000, tools = { ShowerL2 = true } }
			expect(ToolRules.buy(w, "ShowerL3", steep)).to.equal(12000)
			expect(w.coins).to.equal(0)
		end)
	end)
end
