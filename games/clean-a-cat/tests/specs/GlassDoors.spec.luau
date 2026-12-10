--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local GlassDoors = require(Client:WaitForChild("Effects"):WaitForChild("GlassDoors")) :: any

	describe("GlassDoors (glassDoors, issue 2776)", function()
		it(
			"opens for a walker in front of or behind the doors, not for one beside the front",
			function()
				expect(GlassDoors.near(Vector3.new(0, 0, -GlassDoors.OPEN_DEPTH), false)).to.equal(
					true
				)
				expect(GlassDoors.near(Vector3.new(0, 0, GlassDoors.OPEN_DEPTH), false)).to.equal(
					true
				)
				expect(GlassDoors.near(Vector3.new(0, 0, GlassDoors.OPEN_DEPTH + 0.1), false)).to.equal(
					false
				)
				expect(GlassDoors.near(Vector3.new(GlassDoors.OPEN_SIDE + 0.1, 0, 0), false)).to.equal(
					false
				)
				expect(GlassDoors.near(Vector3.new(0, GlassDoors.HEIGHT + 1, 0), false)).to.equal(
					false
				)
			end
		)
		it(
			"keeps open doors open over a wider zone, so a walker on the edge never flutters them",
			function()
				local edge = Vector3.new(GlassDoors.OPEN_SIDE + 0.5, 0, GlassDoors.OPEN_DEPTH + 1)
				expect(GlassDoors.near(edge, false)).to.equal(false)
				expect(GlassDoors.near(edge, true)).to.equal(true)
				expect(GlassDoors.STAY_SIDE > GlassDoors.OPEN_SIDE).to.equal(true)
				expect(GlassDoors.STAY_DEPTH > GlassDoors.OPEN_DEPTH).to.equal(true)
			end
		)
		it("waits a moment after the last walker before shutting", function()
			expect(GlassDoors.want(true, 0)).to.equal(true)
			expect(GlassDoors.want(false, GlassDoors.HOLD / 2)).to.equal(true)
			expect(GlassDoors.want(false, GlassDoors.HOLD)).to.equal(false)
			expect(GlassDoors.want(false, math.huge)).to.equal(false)
		end)
		it("slides open and shut over its seconds and stays in 0 to 1", function()
			local t = 0
			for _ = 1, 10 do
				t = GlassDoors.step(t, true, GlassDoors.OPEN_SECONDS / 10)
			end
			expect(math.abs(t - 1) < 1e-6).to.equal(true)
			expect(GlassDoors.step(1, true, 1)).to.equal(1)
			expect(GlassDoors.step(1, false, GlassDoors.CLOSE_SECONDS)).to.equal(0)
			expect(GlassDoors.step(0, false, 1)).to.equal(0)
			expect(GlassDoors.CLOSE_SECONDS > GlassDoors.OPEN_SECONDS).to.equal(true)
		end)
		it("eases softly at both ends and never jumps or runs back", function()
			expect(GlassDoors.ease(0)).to.equal(0)
			expect(GlassDoors.ease(1)).to.equal(1)
			expect(math.abs(GlassDoors.ease(0.5) - 0.5) < 1e-9).to.equal(true)
			expect(GlassDoors.ease(-1)).to.equal(0)
			expect(GlassDoors.ease(2)).to.equal(1)
			local last = 0
			for i = 1, 100 do
				local now = GlassDoors.ease(i / 100)
				expect(now >= last).to.equal(true)
				expect(now - last < 0.02).to.equal(true) -- under 2% of the slide in a hundredth of its time
				last = now
			end
			expect(GlassDoors.ease(0.05) < 0.002).to.equal(true) -- a soft start
			expect(1 - GlassDoors.ease(0.95) < 0.002).to.equal(true) -- a soft stop
		end)
		it("stands the doorway in the plot's entrance", function()
			-- plot.py: ENTRANCE 1 to 9 (Roblox x -1 to -9), the front wall's middle at Roblox z -16.5, the floor 0.5 up
			expect(GlassDoors.DOORWAY).to.equal(Vector3.new(-5, 0.5, -16.5))
			expect(GlassDoors.OPEN_SIDE >= 4).to.equal(true)
		end)
	end)
end
