--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CalmRules = require(Shared:WaitForChild("CalmRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SettledRules = require(Shared:WaitForChild("SettledRules"))

local function only(...: string): (flag: string) -> boolean
	local on: { [string]: boolean } = {}
	for _, flag in { ... } do
		on[flag] = true
	end
	return function(flag: string): boolean
		return on[flag] == true
	end
end

return function()
	describe("SettledRules, the calm first HUD (switch firstCalm, issue 2005)", function()
		it("ships off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[SettledRules.CALM_FLAG]).to.equal(true)
		end)

		it(
			"counts the first cat as washed once the kitten is done or the spa has a star",
			function()
				expect(SettledRules.washed(false, 0, 0)).to.equal(false)
				expect(SettledRules.washed(false, 0, 120)).to.equal(false)
				expect(SettledRules.washed(true, 0, 0)).to.equal(true)
				expect(SettledRules.washed(false, 1, 0)).to.equal(true)
				expect(SettledRules.washed(false, 250, 0)).to.equal(true) -- a returning player, at the first look
			end
		)

		it("never holds the HUD for ever: the cap of play counts as washed", function()
			expect(SettledRules.washed(false, 0, CalmRules.CAP - 1)).to.equal(false)
			expect(SettledRules.washed(false, 0, CalmRules.CAP)).to.equal(true)
		end)

		it("reads a broken number as not washed", function()
			local nan = 0 / 0
			expect(SettledRules.washed(false, nan, nan)).to.equal(false)
		end)

		it("holds the HUD only with the switch on and until the mark is true", function()
			local on = only(SettledRules.CALM_FLAG)
			expect(SettledRules.calm(on, nil)).to.equal(true) -- the save has not loaded yet
			expect(SettledRules.calm(on, false)).to.equal(true)
			expect(SettledRules.calm(on, true)).to.equal(false)
			expect(SettledRules.calm(on, "true")).to.equal(true) -- only the server's own true counts
			expect(SettledRules.calm(only(), false)).to.equal(false)
			expect(SettledRules.calm(only(), nil)).to.equal(false)
		end)

		it("keeps Settings and nothing else of the side buttons", function()
			expect(SettledRules.calmKeeps("Settings")).to.equal(true)
			for _, window in
				{ "Shop", "Build", "Pets", "Helpers", "Quests", "CatPass", "Checkin", "More" }
			do
				expect(SettledRules.calmKeeps(window)).to.equal(false)
			end
		end)
	end)
end
