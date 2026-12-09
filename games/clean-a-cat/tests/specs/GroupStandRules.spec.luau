--!strict
-- GroupStandRules (issue 2341, switch groupStand): the group reward stand works only with the gift and pets on, its ring
-- opens the Gift card only before the claim, its "!" shows only for a lit unclaimed gift, and the claim hop bounces,
-- leaps and fades out by the player.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GroupStandRules = require(Shared:WaitForChild("GroupStandRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local TownMapRules = require(Shared:WaitForChild("TownMapRules"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))

return function()
	describe("GroupStandRules", function()
		it("ships behind groupStand, off by default, and needs the gift and pets", function()
			expect(LiveFlags.OFF_BY_DEFAULT[GroupStandRules.FLAG]).to.equal(true)
			local function all(_key: string): boolean
				return true
			end
			expect(GroupStandRules.on(all)).to.equal(true)
			for _, off in { GroupStandRules.FLAG, "giftStand", "pets" } do
				expect(GroupStandRules.on(function(key: string): boolean
					return key ~= off
				end)).to.equal(false)
			end
		end)

		it(
			"stands at the town's Spot_Gift as the group stand model, with a pin while it stands",
			function()
				local found: TownPropRules.Prop? = nil
				for _, prop in TownPropRules.PROPS do
					if prop.station == GroupStandRules.STATION then
						found = prop
					end
				end
				expect(found).to.be.ok()
				if found then
					expect(found.asset).to.equal(GroupStandRules.ASSET)
					expect(found.flag).to.equal(GroupStandRules.FLAG)
					expect(found.needs).to.equal("giftStand")
					expect(found.offMap).to.equal(nil)
				end
				-- (issue 2403) its pin shows only while the stand stands
				expect(TownMapRules.shown(GroupStandRules.STATION, function(key: string): boolean
					return key == "groupStand"
				end)).to.equal(false)
				expect(TownMapRules.shown(GroupStandRules.STATION, function(key: string): boolean
					return key == "groupStand" or key == "giftStand"
				end)).to.equal(true)
			end
		)

		it("opens until the claim and shows the red ! only for a lit unclaimed gift", function()
			expect(GroupStandRules.opens(false)).to.equal(true)
			expect(GroupStandRules.opens(true)).to.equal(false)
			expect(GroupStandRules.waiting(true, false)).to.equal(true)
			expect(GroupStandRules.waiting(false, false)).to.equal(false)
			expect(GroupStandRules.waiting(true, true)).to.equal(false)
		end)

		it("finds the pet's pieces by name and hops only for a player near the stand", function()
			expect(GroupStandRules.isCat("CleanACat_Prop_GroupStand_Cat_Head")).to.equal(true)
			expect(GroupStandRules.isCat("CleanACat_Prop_GroupStand_Star_Glow")).to.equal(false)
			expect(GroupStandRules.near(12, 16)).to.equal(true) -- 20 studs
			expect(GroupStandRules.near(13, 16)).to.equal(false)
			expect(GroupStandRules.near(0 / 0, 0)).to.equal(false)
		end)

		it("bounces in place, leaps in an arc and fades out by the player", function()
			local start = GroupStandRules.hop(0)
			expect(start.along).to.equal(0)
			expect(start.fade).to.equal(0)
			local bounce = GroupStandRules.hop(GroupStandRules.BOUNCE / 2)
			expect(bounce.along).to.equal(0)
			expect(bounce.up > 0).to.equal(true)
			local mid = GroupStandRules.hop((1 + GroupStandRules.BOUNCE) / 2)
			expect(mid.along).to.be.near(0.5, 1e-6)
			expect(mid.up).to.be.near(GroupStandRules.HOP_HEIGHT, 1e-6)
			expect(mid.fade).to.equal(0)
			local done = GroupStandRules.hop(1)
			expect(done.along).to.equal(1)
			expect(done.up).to.be.near(0, 1e-6)
			expect(done.fade).to.equal(1)
			expect(GroupStandRules.hop(5).along).to.equal(1)
			expect(GroupStandRules.hop(0 / 0).fade).to.equal(1)
		end)
	end)
end
