--!strict
return function()
	local HotelSkipRules = require(game:GetService("ReplicatedStorage").Shared.HotelSkipRules)
	local Remotes = require(game:GetService("ReplicatedStorage").Shared.Remotes)

	describe("HotelSkipRules (hotelGroupSkip, issue 3371)", function()
		it("names the group in plain words a child can read", function()
			expect(string.find(HotelSkipRules.BODY, "group") ~= nil).to.equal(true)
			expect(string.find(HotelSkipRules.JOIN, "group") ~= nil).to.equal(true)
			expect(#HotelSkipRules.PROMPT <= 24).to.equal(true)
		end)

		it("has its remote in the closed list", function()
			expect(table.find(Remotes.ClientToServer :: any, HotelSkipRules.REMOTE) ~= nil).to.equal(
				true
			)
		end)
	end)
end
