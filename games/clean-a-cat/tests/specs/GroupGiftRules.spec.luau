--!strict
return function()
	local Shared = (game:GetService("ReplicatedStorage") :: any).Shared
	local CrateRules = require(Shared.CrateRules)
	local GroupGiftRules = require(Shared.GroupGiftRules)
	local PreloadRules = require(Shared.PreloadRules)

	local function without(...: string): (string) -> boolean
		local off = { ... }
		return function(flag: string): boolean
			return table.find(off, flag) == nil
		end
	end
	local function says(list: { { says: string } }): string
		local words: { string } = {}
		for _, reward in list do
			table.insert(words, reward.says)
		end
		return table.concat(words, " + ")
	end

	describe("GroupGiftRules", function()
		it("lists what a join gives, and only what it gives", function()
			local list = GroupGiftRules.rewards(3, 150, without())
			expect(says(list)).to.equal("3 crates + 10 min + 150 coins")
			expect(list[1].icon).to.equal(CrateRules.icon(CrateRules.GIFT_KIND, without()))
			expect(says(GroupGiftRules.rewards(1, 150, without("checkinCard")))).to.equal(
				"1 crate + 150 coins"
			)
			expect(says(GroupGiftRules.rewards(3, nil, without()))).to.equal("3 crates + 10 min")
		end)

		it("ties the gift to the group and never to the like", function()
			local title = string.lower(table.concat(GroupGiftRules.TITLE, " "))
			expect(string.find(title, "join our group", 1, true)).to.be.ok()
			expect(string.find(title, "like", 1, true)).to.equal(nil)
			local like = string.lower(GroupGiftRules.LIKE)
			for _, word in { "free", "gift", "reward", "for ", "get", "claim", "coin", "crate" } do
				expect(string.find(like, word, 1, true)).to.equal(nil)
			end
		end)

		it("waits for the Hire Jo light, and only while no Starter Pack fills the spot", function()
			expect(GroupGiftRules.waits(true, without())).to.equal(true)
			expect(GroupGiftRules.waits(false, without())).to.equal(false)
			expect(GroupGiftRules.waits(true, without("groupGiftClear"))).to.equal(false)
			expect(GroupGiftRules.waits(true, without("starterTwenty"))).to.equal(false)
		end)

		it("reads the clock down to nothing", function()
			expect(GroupGiftRules.clock(1600, 1000)).to.equal("10:00")
			expect(GroupGiftRules.clock(1600, 1019)).to.equal("9:41")
			expect(GroupGiftRules.clock(1600, 1599.4)).to.equal("0:01")
			expect(GroupGiftRules.clock(5000, 1000)).to.equal("1:06:40")
			for _, none in { 1000, 900, "x", 0 / 0 } :: { any } do
				expect(GroupGiftRules.clock(none, 1000)).to.equal(nil)
			end
			expect(GroupGiftRules.clock(nil, 1000)).to.equal(nil)
		end)

		it("loads the gift's picture with the HUD's own", function()
			expect(table.find(PreloadRules.HUD_FIRST, GroupGiftRules.ICON)).to.be.ok()
		end)
	end)
end
