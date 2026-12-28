--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GiftLeadRules = require(Shared:WaitForChild("GiftLeadRules"))
	local GuideViewRules = require(Shared:WaitForChild("GuideViewRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

	local function on(_flag: string): boolean
		return true
	end
	local function without(gone: string): (string) -> boolean
		return function(flag: string): boolean
			return flag ~= gone
		end
	end

	describe("GiftLeadRules (giftLead, issue 4726)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[GiftLeadRules.FLAG]).to.equal(true)
		end)

		it("leads on the play gift quest, to the window its Go opens", function()
			expect(GiftLeadRules.leads("playGift", false, on)).to.equal(true)
			expect(GiftLeadRules.leads("playGift", nil, on)).to.equal(true)
			expect(GuideViewRules.go(GiftLeadRules.STEP, on).window).to.equal("PlayGifts")
		end)

		it("does not lead elsewhere, once done, or with a switch off", function()
			expect(GiftLeadRules.leads("hireJo", false, on)).to.equal(false)
			expect(GiftLeadRules.leads(nil, false, on)).to.equal(false)
			expect(GiftLeadRules.leads("playGift", true, on)).to.equal(false)
			for _, flag in { GiftLeadRules.FLAG, GiftLeadRules.WINDOW_FLAG } do
				expect(GiftLeadRules.leads("playGift", false, without(flag))).to.equal(false)
				expect(GiftLeadRules.claims("playGift", without(flag))).to.equal(false)
			end
		end)
	end)
end
