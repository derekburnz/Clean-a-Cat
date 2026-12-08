--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local StreetDressRules = require(Shared:WaitForChild("StreetDressRules"))

return function()
	local function only(...: string): (string) -> boolean
		local set = {}
		for _, flag in { ... } do
			set[flag] = true
		end
		return function(flag: string): boolean
			return set[flag] == true
		end
	end

	describe("StreetDressRules (issues 1768 and 1769)", function()
		it("is off by default", function()
			for _, flag in
				{
					StreetDressRules.ARCH_FLAG,
					StreetDressRules.CLOSED_FLAG,
					StreetDressRules.STALL_FLAG,
				}
			do
				expect(LiveFlags.OFF_BY_DEFAULT[flag]).to.equal(true)
				expect(table.find(LiveFlags.KEYS, flag) ~= nil).to.equal(true)
			end
			expect(#StreetDressRules.wanted(only(), { 1, 2 })).to.equal(0)
		end)

		it("places each piece only with its own switch", function()
			local arches = StreetDressRules.wanted(only("streetArch"), { 1, 2 })
			expect(#arches).to.equal(2)
			expect(arches[1]).to.equal("Arch_StreetEnd1")
			local closed = StreetDressRules.wanted(only("closedSpa"), { 3, 5 })
			expect(#closed).to.equal(2)
			expect(closed[2]).to.equal("Closed_5")
			expect(#StreetDressRules.wanted(only("closedSpa"), {})).to.equal(0)
		end)

		it("shows the stall only with codes and the store tabs", function()
			expect(StreetDressRules.stallOn(only("codeStall"))).to.equal(false)
			expect(StreetDressRules.stallOn(only("codeStall", "codes"))).to.equal(false)
			expect(StreetDressRules.stallOn(only("codeStall", "codes", "storeTabs"))).to.equal(true)
			local all = StreetDressRules.wanted(only("codeStall", "codes", "storeTabs"), { 1 })
			expect(all[1]).to.equal("Stall")
		end)

		it("picks the closed spa that fits the plots", function()
			expect(StreetDressRules.closedAsset(false, false)).to.equal("CleanACat_Prop_ClosedSpa")
			expect(StreetDressRules.closedAsset(true, false)).to.equal(
				"CleanACat_Prop_ClosedSpaBig"
			)
			expect(StreetDressRules.closedAsset(true, true)).to.equal(
				"CleanACat_Prop_ClosedSpaInside"
			)
		end)
	end)
end
