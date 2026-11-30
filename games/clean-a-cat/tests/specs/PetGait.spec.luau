--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local PetGait = require(Client:WaitForChild("Effects"):WaitForChild("PetGait")) :: any

	describe("PetGait.pose", function()
		it(
			"stands still below the walking speed: legs straight, only a breath and a tail swish",
			function()
				local p = PetGait.pose(0, 0, 1.3, false)
				for _, swing in p.legs do
					expect(swing).to.equal(0)
				end
				expect(p.bob >= 0 and p.bob <= PetGait.BREATHE + 1e-9).to.equal(true)
				expect(math.abs(p.tailYaw) <= math.rad(PetGait.SWISH) + 1e-9).to.equal(true)
			end
		)
		it("keeps a reduced-motion pet still when standing", function()
			local p = PetGait.pose(0, 0, 1.3, true)
			expect(p.bob).to.equal(0)
			expect(p.tailYaw).to.equal(0)
		end)
		it("walks one leg at a time, within the walk swing", function()
			local max = math.rad(PetGait.WALK_SWING) + 1e-9
			local moved = false
			for i = 0, 15 do
				local p = PetGait.pose(2, i / 16, 0, false)
				for _, swing in p.legs do
					expect(math.abs(swing) <= max).to.equal(true)
					if math.abs(swing) > 0.05 then
						moved = true
					end
				end
			end
			expect(moved).to.equal(true)
			-- at a walk the diagonal legs are a quarter cycle apart, not together as in a trot
			local p = PetGait.pose(2, 0, 0, false)
			expect(math.abs(p.legs.LegF1 - p.legs.LegB2) > 0.1).to.equal(true)
		end)
		it("trots with the diagonal legs together", function()
			local p = PetGait.pose(6, 0.2, 0, false)
			expect(math.abs(p.legs.LegF1 - p.legs.LegB2) < 1e-6).to.equal(true)
			expect(math.abs(p.legs.LegF2 - p.legs.LegB1) < 1e-6).to.equal(true)
			expect(math.abs(p.legs.LegF1 + p.legs.LegF2) < 1e-6).to.equal(true)
		end)
		it("keeps its feet on the floor: the bob only lifts a little", function()
			for i = 0, 15 do
				local walk = PetGait.pose(2, i / 16, 0, false)
				local run = PetGait.pose(20, i / 16, 0, false)
				expect(walk.bob >= 0 and walk.bob <= PetGait.WALK_BOB + PetGait.BREATHE).to.equal(
					true
				)
				expect(run.bob >= 0 and run.bob <= PetGait.RUN_BOB + 1e-9).to.equal(true)
			end
		end)
	end)
	describe("PetGait.strideLength", function()
		it("takes longer strides running than walking", function()
			expect(PetGait.strideLength(1)).to.equal(PetGait.WALK_STRIDE)
			expect(PetGait.strideLength(30)).to.equal(PetGait.RUN_STRIDE)
		end)
	end)
end
