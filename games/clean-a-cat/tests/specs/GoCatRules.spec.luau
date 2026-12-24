--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GoCatRules = require(Shared:WaitForChild("GoCatRules")) :: any

	local function cat(place: number, ready: boolean): any
		return { place = place, at = Vector3.new(place * 4, 3, 0), ready = ready }
	end

	describe("GoCatRules (goRealCat, issue 4292)", function()
		it(
			"never points at an empty first mat: the front cat that is there gets the arrow",
			function()
				-- Derek's picture: mat 1 empty, cats on 2, 3 and 4
				expect(GoCatRules.pick({ cat(4, true), cat(2, true), cat(3, true) }).X).to.equal(8)
			end
		)

		it("is on the first mat while a cat sits there", function()
			expect(GoCatRules.pick({ cat(2, true), cat(1, true) }).X).to.equal(4)
		end)

		it("passes a cat still in its crate, and points nowhere with none to take", function()
			expect(GoCatRules.pick({ cat(1, false), cat(3, true) }).X).to.equal(12)
			expect(GoCatRules.pick({ cat(1, false) })).to.equal(nil)
			expect(GoCatRules.pick({})).to.equal(nil)
		end)

		it("prefers the cat the goal asks for, when it can be taken", function()
			expect(GoCatRules.pick({ cat(1, true), cat(3, true) }, 3).X).to.equal(12)
			expect(GoCatRules.pick({ cat(1, true), cat(3, false) }, 3).X).to.equal(4)
		end)

		it("draws the arrow again only when its cat's seat changed", function()
			local at = Vector3.new(4, 3, 0)
			expect(GoCatRules.moved(nil, at)).to.equal(true)
			expect(GoCatRules.moved(at, at + Vector3.new(0.1, 0, 0))).to.equal(false)
			expect(GoCatRules.moved(at, at + Vector3.new(4, 0, 0))).to.equal(true)
		end)
	end)
end
