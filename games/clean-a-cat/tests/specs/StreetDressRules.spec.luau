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

		it(
			"stands shut doors and an Empty sign on every free plot with emptyDoors (issue 3317)",
			function()
				expect(LiveFlags.OFF_BY_DEFAULT[StreetDressRules.EMPTY_FLAG]).to.equal(true)
				local empty = StreetDressRules.wanted(only("emptyDoors"), { 2, 6 })
				expect(#empty).to.equal(4)
				expect(empty[1]).to.equal("EmptyDoors_2")
				expect(empty[2]).to.equal("EmptySign_2")
				expect(empty[4]).to.equal("EmptySign_6")
				expect(#StreetDressRules.wanted(only("emptyDoors"), {})).to.equal(0)
				local both = StreetDressRules.wanted(only("closedSpa", "emptyDoors"), { 1 })
				expect(#both).to.equal(3)
				expect(both[1]).to.equal("Closed_1")
			end
		)

		it(
			"takes the closed spa's entrance pieces and the signpost away with emptyDoors",
			function()
				local WaitingSignRules = require(Shared:WaitForChild("WaitingSignRules"))
				expect(WaitingSignRules.YIELDS_TO).to.equal(StreetDressRules.EMPTY_FLAG)
				expect(StreetDressRules.closedStep(only("closedSpa"))).to.equal(true)
				expect(StreetDressRules.closedStep(only("closedSpa", "emptyDoors"))).to.equal(false)
				expect(WaitingSignRules.on(only("waitSign"))).to.equal(true)
				expect(WaitingSignRules.on(only("waitSign", "emptyDoors"))).to.equal(false)
				expect(WaitingSignRules.on(only("emptyDoors"))).to.equal(false)
			end
		)

		it("closes both back doorways of every free plot with emptyWalls (issue 3727)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[StreetDressRules.WALLS_FLAG]).to.equal(true)
			local walls = StreetDressRules.wanted(only("emptyWalls"), { 3, 4 })
			expect(#walls).to.equal(4)
			expect(walls[1]).to.equal("EmptyWall_3_1")
			expect(walls[2]).to.equal("EmptyWall_3_2")
			expect(walls[4]).to.equal("EmptyWall_4_2")
			expect(#StreetDressRules.wanted(only("emptyWalls"), {})).to.equal(0)
			expect(#StreetDressRules.wanted(only("emptyDoors"), { 3 })).to.equal(2)
			expect(StreetDressRules.WALL_FILLS[1].spot).to.equal("SpotVipDoor")
			expect(StreetDressRules.WALL_FILLS[1].asset).to.equal("CleanACat_Area_VipDoorFill")
			expect(StreetDressRules.WALL_FILLS[2].spot).to.equal("SpotGardenDoor")
			expect(StreetDressRules.WALL_FILLS[2].asset).to.equal("CleanACat_Area_BackDoorShut")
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
