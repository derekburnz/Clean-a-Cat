--!strict
-- FreePetShowRules (issue 3600, switch freePetStand): the new free pet stand swaps in for the group stand at Spot_Gift,
-- and the gift crate's pets take turns popping out of its crate: up with an overshoot, held, back in, the lid bumping
-- as each starts, only near the camera; Reduced Motion holds one pet still.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local FreePetShowRules = require(Shared:WaitForChild("FreePetShowRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))

return function()
	describe("FreePetShowRules", function()
		it("ships behind freePetStand, off by default, as the Gift prop's swap", function()
			expect(table.find(LiveFlags.KEYS, FreePetShowRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[FreePetShowRules.FLAG]).to.equal(true)
			local gift: TownPropRules.Prop? = nil
			for _, prop in TownPropRules.PROPS do
				if prop.station == "Gift" then
					gift = prop
				end
			end
			expect(gift).to.be.ok()
			if gift then
				local function stand(key: string): boolean
					return key == "groupStand" or key == "giftStand"
				end
				local function withShow(key: string): boolean
					return stand(key) or key == FreePetShowRules.FLAG
				end
				expect(TownPropRules.assetOf(gift, stand)).to.equal("CleanACat_Prop_GroupStand")
				expect(TownPropRules.assetOf(gift, withShow)).to.equal(FreePetShowRules.ASSET)
			end
			-- it has its own barrier, and its ring in front comes no nearer the fountain than the group stand's
			local body = TownPropRules.bodyOf(FreePetShowRules.ASSET) :: TownPropRules.Body
			expect(body.bump).to.equal(false)
			local now = TownPropRules.frontOffset(FreePetShowRules.ASSET) :: number
			local was = TownPropRules.frontOffset("CleanACat_Prop_GroupStand") :: number
			expect(now <= was).to.equal(true)
		end)

		it(
			"pops a pet up with an overshoot, holds it, sinks it and leaves the crate empty a moment",
			function()
				local start = FreePetShowRules.pose(0)
				expect(start.rise).to.equal(0)
				expect(start.fade).to.equal(1)
				local rise, hold, sink =
					FreePetShowRules.RISE, FreePetShowRules.HOLD, FreePetShowRules.SINK
				-- over the rim before the pop ends
				local most = 0
				for k = 1, 20 do
					most = math.max(most, FreePetShowRules.pose(rise * k / 20).rise)
				end
				expect(most > 1).to.equal(true)
				expect(most < 1.2).to.equal(true)
				local up = FreePetShowRules.pose(rise + hold / 2)
				expect(up.rise).to.equal(1)
				expect(up.fade).to.equal(0)
				expect(math.abs(up.bob) <= FreePetShowRules.BOB).to.equal(true)
				expect(math.abs(up.yaw) <= FreePetShowRules.SWAY).to.equal(true)
				local going = FreePetShowRules.pose(rise + hold + sink * 0.5)
				expect(going.rise < 1).to.equal(true)
				local gone = FreePetShowRules.pose(rise + hold + sink + FreePetShowRules.GAP / 2)
				expect(gone.rise).to.equal(0)
				expect(gone.fade).to.equal(1)
				expect(gone.yaw).to.equal(0)
				-- the lid bumps as the pet starts up, then is back as built
				expect(FreePetShowRules.pose(FreePetShowRules.LID_SECONDS / 2).lid > 0.9).to.equal(
					true
				)
				expect(FreePetShowRules.pose(rise + 1).lid).to.equal(0)
				-- a NaN or out of range time is a pose too
				expect(FreePetShowRules.pose(0 / 0).rise).to.equal(0)
				expect(FreePetShowRules.pose(1e9).rise).to.equal(0)
			end
		)

		it("gives each of the gift crate's pets a turn, in the card's order", function()
			local count = #CrateRules.odds(FreePetShowRules.CRATE)
			expect(count >= 2).to.equal(true)
			local turn = FreePetShowRules.TURN
			expect(select(1, FreePetShowRules.turn(0, count))).to.equal(1)
			expect(select(1, FreePetShowRules.turn(turn * 1.5, count))).to.equal(2)
			expect(select(1, FreePetShowRules.turn(turn * count, count))).to.equal(1)
			local _, into = FreePetShowRules.turn(turn * 2 + 0.25, count)
			expect(math.abs(into - 0.25) < 1e-6).to.equal(true)
			expect(select(1, FreePetShowRules.turn(5, 0))).to.equal(0)
			expect(select(1, FreePetShowRules.turn(-3, count))).to.equal(1)
		end)

		it(
			"turns the star once each SpinSeconds and holds one pet still with Reduced Motion",
			function()
				expect(FreePetShowRules.spin(0, 12)).to.equal(0)
				expect(math.abs(FreePetShowRules.spin(3, 12) - math.pi / 2) < 1e-6).to.equal(true)
				expect(math.abs(FreePetShowRules.spin(3, nil) - math.pi / 2) < 1e-6).to.equal(true)
				expect(math.abs(FreePetShowRules.spin(3, -1) - math.pi / 2) < 1e-6).to.equal(true)
				local still = FreePetShowRules.still()
				expect(still.rise).to.equal(1)
				expect(still.fade).to.equal(0)
				expect(still.lid).to.equal(0)
				expect(still.yaw).to.equal(0)
			end
		)

		it("runs only with the switch on, on the new stand, near the camera", function()
			local asset = FreePetShowRules.ASSET
			expect(FreePetShowRules.runs(true, asset, 20)).to.equal(true)
			expect(FreePetShowRules.runs(false, asset, 20)).to.equal(false)
			expect(FreePetShowRules.runs(true, "CleanACat_Prop_GroupStand", 20)).to.equal(false)
			-- (freePetSign, issue 4054) the sign in its place runs the same show
			expect(FreePetShowRules.runs(true, FreePetShowRules.SIGN_ASSET, 20)).to.equal(true)
			expect(FreePetShowRules.runs(false, FreePetShowRules.SIGN_ASSET, 20)).to.equal(false)
			expect(FreePetShowRules.runs(true, nil, 20)).to.equal(false)
			expect(FreePetShowRules.runs(true, asset, FreePetShowRules.NEAR + 1)).to.equal(false)
			expect(FreePetShowRules.runs(true, asset, 0 / 0)).to.equal(false)
			expect(FreePetShowRules.positive(2.6, 1)).to.equal(2.6)
			expect(FreePetShowRules.positive("2", 1)).to.equal(1)
			expect(FreePetShowRules.positive(0, 1)).to.equal(1)
		end)
	end)
end
