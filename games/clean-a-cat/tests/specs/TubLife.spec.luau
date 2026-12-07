--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local TubLife = require(Client:WaitForChild("Effects"):WaitForChild("TubLife")) :: any

	describe("TubLife.bubble", function()
		it("starts on the water, rises, then pops only at the end of its life", function()
			local life = 3
			local rise0, _, pop0 = TubLife.bubble(0, life)
			expect(rise0).to.equal(0)
			expect(pop0).to.equal(0)
			local riseMid, _, popMid = TubLife.bubble(life / 2, life)
			expect(riseMid > 0 and riseMid < 1).to.equal(true)
			expect(popMid).to.equal(0)
			local riseEnd, _, popEnd = TubLife.bubble(life, life)
			expect(riseEnd).to.equal(1)
			expect(popEnd).to.equal(1)
		end)
		it("wobbles within one either way", function()
			for i = 0, 30 do
				local _, wobble = TubLife.bubble(i * 0.1, 3)
				expect(math.abs(wobble) <= 1).to.equal(true)
			end
		end)
	end)

	describe("TubLife.ripple", function()
		it("grows and fades over each loop", function()
			local s0, seen0 = TubLife.ripple(0)
			local s1, seen1 = TubLife.ripple(TubLife.RIPPLE_SECONDS * 0.9)
			expect(s1 > s0).to.equal(true)
			expect(seen1 < seen0).to.equal(true)
		end)
	end)
	describe("TubLife.sideSpot", function()
		it("keeps new bubbles off the middle and off the camera's side", function()
			local cam = Vector3.new(0, 5, -10) -- the camera on the -Z side
			expect(TubLife.sideSpot(0, 0, cam)).to.equal(false)
			expect(TubLife.sideSpot(0.3, 0, cam)).to.equal(false)
			expect(TubLife.sideSpot(0, -0.9, cam)).to.equal(false) -- in front of the cat
			expect(TubLife.sideSpot(0.9, 0, cam)).to.equal(true) -- a side
			expect(TubLife.sideSpot(-0.9, 0, cam)).to.equal(true)
			expect(TubLife.sideSpot(0, 0.9, cam)).to.equal(true) -- behind
			expect(TubLife.sideSpot(0, -0.9, nil)).to.equal(true)
		end)
	end)
	describe("helper stands (helperTubLife)", function()
		it(
			"drifts a washing stand's foam in a small circle and bobs it higher, and only bobs it otherwise",
			function()
				local x, z, bob = TubLife.drift(1, 0, false)
				expect(x).to.equal(0)
				expect(z).to.equal(0)
				local most, high = 0, 0
				for t = 0, 12, 0.05 do
					local dx, dz, b = TubLife.drift(t, 0.4, true)
					most = math.max(most, math.sqrt(dx * dx + dz * dz))
					high = math.max(high, math.abs(b))
				end
				expect(math.abs(most - TubLife.STAND_DRIFT) < 1e-6).to.equal(true)
				expect(high > TubLife.FOAM_BOB * 1.5).to.equal(true)
				expect(math.abs(bob) <= TubLife.FOAM_BOB).to.equal(true)
			end
		)
	end)
end
