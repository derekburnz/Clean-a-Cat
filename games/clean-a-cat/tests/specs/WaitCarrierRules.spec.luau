--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local WaitCarrierRules = require(Shared:WaitForChild("WaitCarrierRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

	local function near(a: Vector3, b: Vector3): boolean
		return (a - b).Magnitude < 1e-6
	end

	describe("WaitCarrierRules", function()
		it("is behind its own switch, off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[WaitCarrierRules.FLAG]).to.equal(true)
		end)

		it("sets the carrier down in front of the owner, its door to the room", function()
			local stand = Vector3.new(-20, 0.5, -12)
			local at, look = WaitCarrierRules.place(stand, Vector3.new(0, 0.3, 2))
			expect(near(look, Vector3.new(0, 0, 1))).to.equal(true)
			expect(near(at, Vector3.new(-20, 0.5, -12 + WaitCarrierRules.AHEAD))).to.equal(true)
		end)

		it("stops the cat in front of the carrier's door", function()
			local stop = WaitCarrierRules.catStop(Vector3.new(1, 0.5, 2), Vector3.new(0, 0, 3))
			expect(near(stop, Vector3.new(1, 0.5, 2 + WaitCarrierRules.CAT_GAP))).to.equal(true)
		end)

		it("falls back to facing +Z for a flat look", function()
			local _, look = WaitCarrierRules.place(Vector3.zero, Vector3.new(0, 1, 0))
			expect(near(look, Vector3.new(0, 0, 1))).to.equal(true)
		end)

		it("meets at the carrier only with the switch on and a carrier down", function()
			expect(WaitCarrierRules.metAtCarrier(true, true)).to.equal(true)
			expect(WaitCarrierRules.metAtCarrier(false, true)).to.equal(false)
			expect(WaitCarrierRules.metAtCarrier(true, false)).to.equal(false)
		end)

		it("keeps the hand carrier hidden when a wash closes, and puts it back exactly", function()
			expect(LiveFlags.OFF_BY_DEFAULT[WaitCarrierRules.ONE_FLAG]).to.equal(true)
			local wall = { Transparency = 0, LocalTransparencyModifier = 1 }
			local glass = { Transparency = 0.4, LocalTransparencyModifier = 1 }
			local was = WaitCarrierRules.hideHand({ wall, glass })
			-- the wash screen closes: it puts back the modifier each had before the carrier was set down
			wall.LocalTransparencyModifier = 0
			glass.LocalTransparencyModifier = 0
			expect(wall.Transparency).to.equal(1)
			expect(glass.Transparency).to.equal(1)
			WaitCarrierRules.showHand(was)
			expect(wall.Transparency).to.equal(0)
			expect(glass.Transparency).to.equal(0.4)
		end)

		it("gives the walk longer than CatWalkOut's longest before putting the cat in", function()
			-- CatWalkOut: a 0.5 s hop and at most 4 s of trot
			expect(WaitCarrierRules.STUCK_SECONDS > 4.5).to.equal(true)
		end)
	end)
end
