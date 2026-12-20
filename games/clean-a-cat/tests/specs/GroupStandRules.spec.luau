--!strict
-- GroupStandRules (issue 2341, switch groupStand): the group reward stand works only with the gift and pets on, its ring
-- opens the Gift card only before the claim, its "!" shows only for a lit unclaimed gift, and the claim hop bounces,
-- leaps and fades out by the player.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FreeRewardRules = require(Shared:WaitForChild("FreeRewardRules"))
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

		it("always opens with freePetOpen, which ships off (issue 3592)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[GroupStandRules.OPEN_FLAG]).to.equal(true)
			expect(GroupStandRules.opens(true, true)).to.equal(true)
			expect(GroupStandRules.opens(false, true)).to.equal(true)
			expect(GroupStandRules.opens(true, false)).to.equal(false)
		end)

		it("reads the stand from Player attributes and knows what gift it still holds", function()
			local attrs: { [string]: unknown } = {}
			local function get(name: string): unknown
				return attrs[name]
			end
			local empty = GroupStandRules.read(get)
			expect(empty.lit).to.equal(false)
			expect(empty.claimed).to.equal(false)
			expect(empty.stage).to.equal(nil)
			expect(empty.played).to.equal(0)
			-- not lit yet: nothing to claim; giftFlow off: the stand holds the gift until the claim
			expect(GroupStandRules.ready(empty)).to.equal(false)
			expect(GroupStandRules.left(empty)).to.equal(true)
			attrs.GiftLit = true
			expect(GroupStandRules.ready(GroupStandRules.read(get))).to.equal(true)
			attrs.GiftClaimed = true
			local claimed = GroupStandRules.read(get)
			expect(GroupStandRules.ready(claimed)).to.equal(false)
			expect(GroupStandRules.left(claimed)).to.equal(false)
			for _, name in GroupStandRules.MORE_ATTRIBUTES do
				expect(type(name)).to.equal("string")
			end
		end)

		it("holds the playtime crate after the group gift with giftFlow", function()
			local view: GroupStandRules.View = {
				lit = true,
				claimed = true,
				stage = 2,
				played = FreeRewardRules.PLAY_SECONDS - 1,
				playClaimed = false,
			}
			expect(GroupStandRules.left(view)).to.equal(true)
			expect(GroupStandRules.ready(view)).to.equal(false)
			view.played = FreeRewardRules.PLAY_SECONDS
			expect(GroupStandRules.ready(view)).to.equal(true)
			view.playClaimed = true
			expect(GroupStandRules.ready(view)).to.equal(false)
			view.stage = 3
			expect(GroupStandRules.left(view)).to.equal(false)
			-- the welcome stage still holds the group gift, claimed or (an old save) not
			view.stage = 1
			view.played = 0
			view.playClaimed = false
			expect(GroupStandRules.left(view)).to.equal(true)
			expect(GroupStandRules.ready(view)).to.equal(false)
			view.claimed = false
			expect(GroupStandRules.ready(view)).to.equal(true)
			-- a NaN stage or playtime reads as none
			local odd = GroupStandRules.read(function(name: string): unknown
				return if name == "GiftLit" then true else 0 / 0
			end)
			expect(odd.stage).to.equal(nil)
			expect(odd.played).to.equal(0)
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
