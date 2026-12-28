--!strict
-- MarketLeadRules (switch marketLead, issue 4950): the arrow to the Market's free gift.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local GuideViewRules = require(Shared:WaitForChild("GuideViewRules"))
local MarketLeadRules = require(Shared:WaitForChild("MarketLeadRules"))

return function()
	local function on(_flag: string): boolean
		return true
	end
	local function without(off: string): (string) -> boolean
		return function(flag: string): boolean
			return flag ~= off
		end
	end

	describe("MarketLeadRules (marketLead)", function()
		it("leads on the Market quest and on no other of the ten", function()
			local leads = {}
			for _, step in GuideRules.TEN do
				if MarketLeadRules.leads(step.id, on) then
					table.insert(leads, step.id)
				end
			end
			expect(table.concat(leads, ",")).to.equal("visitStall")
			expect(MarketLeadRules.leads(nil, on)).to.equal(false)
		end)

		it("needs its switch and a free gift to point at", function()
			for _, flag in { "marketLead", "marketFree", "townStall", "stallStock", "spaSupplies" } do
				expect(MarketLeadRules.leads("visitStall", without(flag))).to.equal(false)
			end
		end)

		it("keeps the floor arrow long for that quest and as before for the rest", function()
			expect(MarketLeadRules.seconds("visitStall", on)).to.equal(120)
			expect(MarketLeadRules.seconds("visitStall", without("marketLead"))).to.equal(
				GuideViewRules.GO_SECONDS
			)
			expect(MarketLeadRules.seconds("findGift", on)).to.equal(GuideViewRules.GO_SECONDS)
		end)
	end)
end
