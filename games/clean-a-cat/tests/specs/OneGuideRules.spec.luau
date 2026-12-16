--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BubbleRules = require(Shared:WaitForChild("BubbleRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OneGuideRules = require(Shared:WaitForChild("OneGuideRules"))
local RecapPickWideRules = require(Shared:WaitForChild("RecapPickWideRules"))
local ShowHowRules = require(Shared:WaitForChild("ShowHowRules"))

local function flags(names: { string }): (name: string) -> boolean
	local on: { [string]: boolean } = {}
	for _, name in names do
		on[name] = true
	end
	return function(name: string): boolean
		return on[name] == true
	end
end

return function()
	describe("OneGuideRules", function()
		it("is a new switch, off by default (issue 3228, a first session change)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[OneGuideRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, OneGuideRules.FLAG) ~= nil).to.equal(true)
			expect(table.find(LiveFlags.KEYS, ShowHowRules.FLAG) ~= nil).to.equal(true)
			expect(table.find(LiveFlags.KEYS, ShowHowRules.FIRST_FLAG) ~= nil).to.equal(true)
		end)

		it("names the same card as the opening's tub guide", function()
			expect(OneGuideRules.TUB_GUIDE).to.equal(RecapPickWideRules.TUB_GUIDE)
			expect(BubbleRules.get(OneGuideRules.TUB_GUIDE) ~= nil).to.equal(true)
			expect(BubbleRules.OPENING[OneGuideRules.TUB_GUIDE]).to.equal(true)
		end)

		it("leaves the tub guide card out only where the finger guides", function()
			local all = flags({ OneGuideRules.FLAG, ShowHowRules.FLAG, ShowHowRules.FIRST_FLAG })
			expect(OneGuideRules.cutsTubCard(all)).to.equal(true)
			expect(OneGuideRules.cuts("firstCustomer", all)).to.equal(true)
			-- the finger off: the card is the only guide, so it stays
			expect(OneGuideRules.cutsTubCard(flags({ OneGuideRules.FLAG, ShowHowRules.FLAG }))).to.equal(
				false
			)
			expect(
				OneGuideRules.cutsTubCard(flags({ OneGuideRules.FLAG, ShowHowRules.FIRST_FLAG }))
			).to.equal(false)
		end)

		it("changes nothing with the switch off", function()
			local off = flags({ ShowHowRules.FLAG, ShowHowRules.FIRST_FLAG })
			expect(OneGuideRules.cutsTubCard(off)).to.equal(false)
			expect(OneGuideRules.cuts("firstCustomer", off)).to.equal(false)
			expect(OneGuideRules.cutsTubCard(nil)).to.equal(false)
			expect(OneGuideRules.popWaits(false, true, false)).to.equal(false)
			expect(OneGuideRules.popWaits(true, true, false)).to.equal(true)
		end)

		it("cuts no other card", function()
			local all = flags({ OneGuideRules.FLAG, ShowHowRules.FLAG, ShowHowRules.FIRST_FLAG })
			for _, bubble in BubbleRules.BUBBLES do
				if bubble.id ~= OneGuideRules.TUB_GUIDE then
					expect(OneGuideRules.cuts(bubble.id, all)).to.equal(false)
				end
			end
			expect(OneGuideRules.cuts(nil, all)).to.equal(false)
		end)

		it("keeps a waiting popup back while a window is open", function()
			expect(OneGuideRules.popWaits(false, true, true)).to.equal(true)
			expect(OneGuideRules.popWaits(false, false, true)).to.equal(false)
			expect(OneGuideRules.popWaits(true, false, true)).to.equal(true)
		end)
	end)
end
