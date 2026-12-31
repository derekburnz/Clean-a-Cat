--!strict
-- PassInfoRules (issue 3388, switch passInfo): the words and pictures behind the Shop's "i".
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AllPassesRules = require(Shared:WaitForChild("AllPassesRules"))
local LooksPackRules = require(Shared:WaitForChild("LooksPackRules"))
local PassInfoRules = require(Shared:WaitForChild("PassInfoRules"))
local Passes = require(Shared:WaitForChild("Passes"))
local ShopViewRules = require(Shared:WaitForChild("ShopViewRules"))

local function need(key: string): PassInfoRules.Info
	local info = PassInfoRules.infoOf(key)
	assert(info ~= nil, key)
	return info
end

return function()
	describe("PassInfoRules (passInfo, issue 3388)", function()
		it("has an info card for every pass, pack and Every Pass", function()
			for _, key in Passes.KEYS do
				expect(PassInfoRules.infoOf(key) ~= nil).to.equal(true)
			end
			for _, key in LooksPackRules.KEYS do
				expect(PassInfoRules.infoOf(key) ~= nil).to.equal(true)
			end
			expect(PassInfoRules.infoOf(AllPassesRules.KEY) ~= nil).to.equal(true)
			expect(PassInfoRules.infoOf("Nonsense")).to.equal(nil)
		end)
		it(
			"says Every Pass's saving counts regular prices while the sale runs (issue 4615)",
			function()
				local function said(on: { [string]: boolean }): string
					local info = PassInfoRules.infoOf(
						AllPassesRules.KEY,
						function(flag: string): boolean
							return on[flag] == true
						end
					)
					assert(info ~= nil, "Every Pass's info")
					return table.concat(info.lines, " ")
				end
				local WORDS = "The saving counts every pass at its regular price."
				expect(string.find(said({ launchSale = true }), WORDS, 1, true) ~= nil).to.equal(
					true
				)
				expect(string.find(said({}), WORDS, 1, true)).to.equal(nil)
			end
		)
		it("keeps lines and pictures inside the limits and each picture named", function()
			local keys = {}
			for _, key in Passes.KEYS do
				table.insert(keys, key)
			end
			for _, key in LooksPackRules.KEYS do
				table.insert(keys, key)
			end
			table.insert(keys, AllPassesRules.KEY)
			for _, key in keys do
				local info = need(key)
				expect(#info.lines >= 1 and #info.lines <= PassInfoRules.MAX_LINES).to.equal(true)
				expect(#info.pics >= 1 and #info.pics <= PassInfoRules.MAX_PICS).to.equal(true)
				for _, pic in info.pics do
					expect(pic.icon ~= "" and pic.label ~= "").to.equal(true)
				end
			end
		end)
		it(
			"shows a pack's pictures as its pet looks then its spa look, and says looks only",
			function()
				local info = need("StylishPack")
				expect(#info.pics).to.equal(3)
				expect(info.pics[1].icon).to.equal("OutfitCoolCap")
				expect(info.pics[3].icon).to.equal("ThemeDisco")
				local joined = table.concat(info.lines, " ")
				expect(string.find(joined, "nothing random", 1, true) ~= nil).to.equal(true)
				local dreamy = need("DreamyPack")
				expect(#dreamy.pics).to.equal(3)
				expect(dreamy.pics[2].icon).to.equal("OutfitHeartShades")
			end
		)
		it("goes through ShopViewRules.infoOf only with the switch on", function()
			local off = function(_flag: string)
				return false
			end
			local on = function(flag: string)
				return flag == PassInfoRules.FLAG
			end
			expect(ShopViewRules.infoOf("StylishPack", off)).to.equal(nil)
			expect(ShopViewRules.infoOf("StylishPack", on) ~= nil).to.equal(true)
			expect(ShopViewRules.infoOf("DoubleCoins", off)).to.equal(nil)
			expect(ShopViewRules.infoOf("DoubleCoins", on) ~= nil).to.equal(true)
			local plain = ShopViewRules.infoOf("Lou", off)
			expect(plain ~= nil and plain.pics == nil).to.equal(true)
		end)
	end)
end
