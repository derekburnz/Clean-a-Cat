--!strict
local StarterPlayer = game:GetService("StarterPlayer")

local Client = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
local HelperWash = require(Client:WaitForChild("Effects"):WaitForChild("HelperWash")) :: any

return function()
	describe("HelperWash.phase", function()
		it("runs soap, scrub, rinse, dry over the wash's progress", function()
			expect(HelperWash.phase(0)).to.equal("soap")
			expect(HelperWash.phase(0.11)).to.equal("soap")
			expect(HelperWash.phase(0.12)).to.equal("scrub")
			expect(HelperWash.phase(0.59)).to.equal("scrub")
			expect(HelperWash.phase(0.6)).to.equal("rinse")
			expect(HelperWash.phase(0.84)).to.equal("rinse")
			expect(HelperWash.phase(0.85)).to.equal("dry")
			expect(HelperWash.phase(1)).to.equal("dry")
		end)
		it("has a tool for every step", function()
			for _, phase in { "soap", "scrub", "rinse", "dry" } do
				expect(type(HelperWash.TOOLS[phase])).to.equal("string")
			end
		end)
	end)

	describe("HelperWash.blueWidths (blueWater, issue 2814)", function()
		it("keeps the least widths up close", function()
			local w0, w1 = HelperWash.blueWidths(5)
			expect(w0).to.equal(HelperWash.BLUE_WIDTH[1])
			expect(w1).to.equal(HelperWash.BLUE_WIDTH[2])
		end)
		it("grows with the camera's distance, so the line stays a clear stream", function()
			local n0, n1 = HelperWash.blueWidths(20)
			local f0, f1 = HelperWash.blueWidths(60)
			expect(f0 > n0).to.equal(true)
			expect(f1 > n1).to.equal(true)
			expect(f1 >= 60 * HelperWash.BLUE_ANGLE[2] - 1e-9).to.equal(true)
			expect(f1 > f0).to.equal(true) -- wider at the fur than at the nozzle
		end)
		it("is wider than the old line at every distance", function()
			for d = 0, 100, 5 do
				local w0, w1 = HelperWash.blueWidths(d)
				expect(w0 > 0.18).to.equal(true)
				expect(w1 > 0.3).to.equal(true)
			end
		end)
	end)

	describe("HelperWash.target", function()
		it("works spots on the helper's half of the coat in every step", function()
			for _, phase in { "soap", "scrub", "rinse", "dry" } do
				for t = 0, 8, 0.05 do
					local p = HelperWash.target(phase, t, 0.3, false)
					expect(p.u >= 0 and p.u <= 1).to.equal(true)
					expect(p.lu >= 0 and p.lu <= 1).to.equal(true)
					expect(math.abs(p.v) <= 1 and math.abs(p.lv) <= 1).to.equal(true)
					expect(p.hover >= -0.1 and p.hover <= 1.5).to.equal(true)
				end
			end
		end)
		it("scrubs with the bristles in the fur, in bursts that lift to the next patch", function()
			local strokes, was = 0, false
			local spots, high = {}, -math.huge
			for t = 0, 12, 1 / 60 do
				local p = HelperWash.target("scrub", t, 0, false)
				if p.beat and not was then
					strokes += 1
					expect(p.hover <= 0).to.equal(true) -- every stroke lands touching the coat
				end
				was = p.beat
				high = math.max(high, p.hover)
				spots[math.floor(p.u * 20 + 0.5)] = true
			end
			local burst = HelperWash.STROKES / HelperWash.STROKE_HZ + HelperWash.MOVE
			local expected = math.floor(12 / burst) * HelperWash.STROKES * 2
			expect(strokes >= expected - 2 and strokes <= expected + HelperWash.STROKES * 2).to.equal(
				true
			)
			expect(high >= HelperWash.PRESS + HelperWash.LIFT * 0.9).to.equal(true)
			local count = 0
			for _ in spots do
				count += 1
			end
			expect(count >= 4).to.equal(true) -- it works across the coat, not one spot
		end)
		it("sweeps the shower along the back, behind the head, while rinsing", function()
			local low, high = math.huge, -math.huge
			for t = 0, 3, 0.05 do
				local p = HelperWash.target("rinse", t, 0, false)
				low = math.min(low, p.v)
				high = math.max(high, p.v)
			end
			expect(high - low > 0.25).to.equal(true)
			expect(high <= 0.25).to.equal(true) -- not up to the front, by the head
			expect(low >= -0.45).to.equal(true) -- nor over the tail
		end)
		it("pours the shampoo on the middle of the flank", function()
			for t = 0, 3, 0.05 do
				local p = HelperWash.target("soap", t, 0, false)
				expect(math.abs(p.v) <= 0.25 and p.u >= 0.9).to.equal(true)
			end
		end)
		it("pats with the hands taking turns", function()
			for t = 0, 3, 0.02 do
				local p = HelperWash.target("dry", t, 0.1, false)
				expect(p.hover > 0.05 and p.lhover > 0.05).to.equal(false)
			end
		end)
		it("holds still with Reduced Motion: no beats and no change over time", function()
			for _, phase in { "soap", "scrub", "rinse", "dry" } do
				local a = HelperWash.target(phase, 0.4, 0.2, true)
				local b = HelperWash.target(phase, 0.9, 0.2, true)
				expect(a.beat).to.equal(false)
				expect(
					math.abs(a.u - b.u) + math.abs(a.v - b.v) + math.abs(a.hover - b.hover) < 1e-9
				).to.equal(true)
			end
		end)
	end)

	describe("HelperWash.clearOf", function()
		local size = Vector3.new(2, 2, 2)
		local up = Vector3.new(0, 1, 0)
		it("leaves a point outside the grown box alone", function()
			local p = Vector3.new(3, 0, 0)
			expect(HelperWash.clearOf(p, size, 0.8, up)).to.equal(p)
		end)
		it("moves a point inside out the shortest way", function()
			local out = HelperWash.clearOf(Vector3.new(1.5, 0, 0), size, 0.8, up)
			expect(math.abs(out.X - 1.8) < 1e-6).to.equal(true)
			expect(math.abs(out.Y) < 1e-6 and math.abs(out.Z) < 1e-6).to.equal(true)
		end)
		it("only pushes the hand sideways, never up or down", function()
			local out = HelperWash.clearOf(Vector3.new(0, -1.5, 0), size, 0.8, up)
			expect(math.abs(out.Y + 1.5) < 1e-6).to.equal(true)
			expect(
				math.abs(out.X) >= 1.8 - 1e-6
					or out.Y >= 1.8 - 1e-6
					or math.abs(out.Z) >= 1.8 - 1e-6
			).to.equal(true)
		end)
	end)

	describe("HelperWash.solve", function()
		-- a two-link arm in a plane: shoulder at the origin, links of 1 and 0.8
		local function arm(q: { number }): { number }
			local a, b = q[1], q[1] + q[2]
			return { math.cos(a) + 0.8 * math.cos(b), math.sin(a) + 0.8 * math.sin(b) }
		end
		it("reaches a point the arm can reach", function()
			local q = { 0.2, 0.2 }
			for _ = 1, 10 do
				HelperWash.solve(q, { -math.pi, 0 }, { math.pi, math.pi }, arm, { 0.6, 1.1 }, 2)
			end
			local p = arm(q)
			expect(math.abs(p[1] - 0.6) + math.abs(p[2] - 1.1) < 1e-3).to.equal(true)
		end)
		it("keeps every angle inside its bounds and gets as close as it can", function()
			local q = { 0, 0 }
			HelperWash.solve(q, { 0, 0 }, { 0.5, 0.5 }, arm, { -1.5, 0 }, 8)
			expect(q[1] >= 0 and q[1] <= 0.5 and q[2] >= 0 and q[2] <= 0.5).to.equal(true)
		end)
	end)
	describe("HelperWash.sweep (helperSpray)", function()
		it("sways the spray along the coat within one half length either way", function()
			local lo, hi = math.huge, -math.huge
			for t = 0, 10, 1 / 30 do
				local s = HelperWash.sweep(t, 0.37, false)
				expect(s >= -1 and s <= 1).to.equal(true)
				lo, hi = math.min(lo, s), math.max(hi, s)
			end
			expect(lo < -0.9 and hi > 0.9).to.equal(true) -- it reaches both ends in a few seconds
		end)
		it("holds the middle when motion is reduced", function()
			for t = 0, 3, 0.25 do
				expect(HelperWash.sweep(t, 0.5, true)).to.equal(0)
			end
		end)
		it("stands the helper back and names the sprayer", function()
			expect(HelperWash.SPRAY_BACK > 0).to.equal(true)
			expect(HelperWash.SPRAY_TOOL).to.equal("CleanACat_Tool_Sprayer")
			expect(HelperWash.SPRAY_FLAG).to.equal("helperSpray")
		end)
	end)
	describe("HelperWash.sprayBack (helperSpray, #1307)", function()
		local reach, clear = HelperWash.SPRAY_REACH, HelperWash.SPRAY_CLEAR
		local ahead = Vector3.new(0, 0, -1)
		-- the corners of an unturned box at `at` with `size` (the runner has no CFrame)
		local function corners(at: Vector3, size: Vector3): { Vector3 }
			local out = {}
			for _, x in { -0.5, 0.5 } do
				for _, y in { -0.5, 0.5 } do
					for _, z in { -0.5, 0.5 } do
						table.insert(out, at + Vector3.new(x * size.X, y * size.Y, z * size.Z))
					end
				end
			end
			return out
		end
		it("keeps the sprayer's front clear of a near cat", function()
			-- the hand at the origin facing -Z, the cat's box starting 0.8 in front of it
			local back = HelperWash.sprayBack(
				Vector3.zero,
				ahead,
				corners(Vector3.new(0, 0, -1.8), Vector3.new(1, 1, 2))
			)
			expect(math.abs(back - (reach + clear - 0.8)) < 1e-6).to.equal(true)
			expect(0.8 + back - reach >= clear - 1e-6).to.equal(true)
		end)
		it("uses the nearest corner, whichever it is", function()
			local list = {
				Vector3.new(0.5, 0, -2.5),
				Vector3.new(-0.7, 0.4, -1.3),
				Vector3.new(0, -0.2, -3),
			}
			local back = HelperWash.sprayBack(Vector3.zero, ahead, list)
			expect(math.abs(back - (reach + clear - 1.3)) < 1e-6).to.equal(true)
		end)
		it("never steps back less than SPRAY_BACK or more than SPRAY_BACK_MAX", function()
			local far = HelperWash.sprayBack(
				Vector3.zero,
				ahead,
				corners(Vector3.new(0, 0, -20), Vector3.one)
			)
			expect(far).to.equal(HelperWash.SPRAY_BACK)
			local inside = HelperWash.sprayBack(
				Vector3.zero,
				ahead,
				corners(Vector3.new(0, 0, 1), Vector3.one)
			)
			expect(inside).to.equal(HelperWash.SPRAY_BACK_MAX)
		end)
		it(
			"ignores the facing's tilt and falls back when it points straight up or has no corners",
			function()
				local box = corners(Vector3.new(0, 0, -1.8), Vector3.new(1, 1, 2))
				local level = HelperWash.sprayBack(Vector3.zero, ahead, box)
				local tilted = HelperWash.sprayBack(Vector3.zero, Vector3.new(0, -0.5, -1), box)
				expect(math.abs(level - tilted) < 1e-6).to.equal(true)
				expect(HelperWash.sprayBack(Vector3.zero, Vector3.yAxis, box)).to.equal(
					HelperWash.SPRAY_BACK
				)
				expect(HelperWash.sprayBack(Vector3.zero, ahead, {})).to.equal(
					HelperWash.SPRAY_BACK
				)
			end
		)
	end)
end
