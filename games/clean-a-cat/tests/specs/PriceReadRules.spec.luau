--!strict
return function()
	local PriceReadRules = require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("PriceReadRules")
	) :: any

	describe("PriceReadRules (issue 4396)", function()
		it("reads a price never read at once, and again after ten minutes", function()
			expect(PriceReadRules.due(nil, 5)).to.equal(true)
			expect(PriceReadRules.due(5, 65)).to.equal(false)
			expect(PriceReadRules.due(5, 604)).to.equal(false)
			expect(PriceReadRules.due(5, 605)).to.equal(true)
		end)
	end)
end
