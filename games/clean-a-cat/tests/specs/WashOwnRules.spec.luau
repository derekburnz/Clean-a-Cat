--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CounterRules = require(Shared:WaitForChild("CounterRules")) :: any
	local SpaRules = require(Shared:WaitForChild("SpaRules")) :: any
	local WashOwnRules = require(Shared:WaitForChild("WashOwnRules")) :: any

	local function flags(list: { string }): (string) -> boolean
		return function(flag: string): boolean
			return table.find(list, flag) ~= nil
		end
	end
	local function owns(list: { string }): (string) -> boolean
		return function(id: string): boolean
			return table.find(list, id) ~= nil
		end
	end

	describe("WashOwnRules (washOwn, issue 4428)", function()
		it("keeps a started wash with its own cat and starts any other cat fresh", function()
			local cat = SpaRules.newCat(1, 0)
			cat.washFrom, cat.washSeconds, cat.supply = 100, 40, "SpeedySoap"
			local kept = WashOwnRules.keep(cat, "Moon")
			-- another cat, never washed, is taken from the counter
			expect(WashOwnRules.load(cat, nil)).to.equal(nil)
			expect(cat.washFrom).to.equal(nil)
			expect(cat.washSeconds).to.equal(nil)
			expect(cat.supply).to.equal(nil)
			-- and the first one again: its clock is where it was, so giving up gained nothing
			expect(WashOwnRules.load(cat, kept)).to.equal("Moon")
			expect(cat.washFrom).to.equal(100)
			expect(cat.supply).to.equal(nil)
		end)

		it("keeps nothing for a cat that was never in the tub", function()
			expect(WashOwnRules.keep(SpaRules.newCat(1, 0), nil)).to.equal(nil)
		end)

		it("brushes with the tool owned as the cat goes into the tub", function()
			local isOn =
				flags({ "washPace", "starterSlow", "brushQuick", "proBrush", "toolLevels" })
			local cat = SpaRules.newCat(1, 0)
			expect(WashOwnRules.strokes(cat, owns({}), isOn)).to.equal(6)
			expect(WashOwnRules.strokes(cat, owns({ "ProBrush" }), isOn)).to.equal(4)
			-- worked out from the tools each time, so asking twice never shortens it twice
			cat.brushStrokes = WashOwnRules.strokes(cat, owns({ "ProBrush" }), isOn)
			expect(WashOwnRules.strokes(cat, owns({ "ProBrush" }), isOn)).to.equal(4)
		end)

		it("keeps the kitten's and the tutorial customers' brushing as it was", function()
			local isOn =
				flags({ "washPace", "starterSlow", "brushQuick", "proBrush", "toolLevels" })
			local kitten = SpaRules.newCat(1, 0)
			kitten.mascot = true
			expect(WashOwnRules.strokes(kitten, owns({ "ProBrush" }), isOn)).to.equal(5)
			local first = SpaRules.newCat(2, 0)
			first.tutorial = true
			expect(WashOwnRules.strokes(first, owns({}), isOn)).to.equal(5)
			expect(WashOwnRules.strokes(first, owns({}), flags({}))).to.equal(3)
		end)

		it("leaves put back and clear steps their own switches", function()
			expect(CounterRules.BACK_FLAG).to.equal("catBack")
			expect(CounterRules.BACK_CLEAR_FLAG).to.equal("backClear")
		end)
	end)
end
