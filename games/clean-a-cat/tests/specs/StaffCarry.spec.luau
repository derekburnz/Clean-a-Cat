--!strict
local StarterPlayer = game:GetService("StarterPlayer")

local Client = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
local StaffCarry = require(Client:WaitForChild("Effects"):WaitForChild("StaffCarry")) :: any

-- Jo's arms raised forward about 62 degrees: shoulders at 0.5 studs up, hands 1.0 in front and 0.05 down
local ARMS = {
	Vector3.new(-0.9, 0.5, 0),
	Vector3.new(-0.9, -0.05, -1.05),
	Vector3.new(0.9, 0.5, 0),
	Vector3.new(0.9, -0.05, -1.05),
}

return function()
	describe("StaffCarry.spot", function()
		it(
			"lays a loaf on the arms' top surface, in front of the chest and between the hands",
			function()
				local at = StaffCarry.spot(ARMS, 0.8, Vector3.new(1.0, 0.9, 2.2), true)
				expect(at.Z < -0.4).to.equal(true) -- clear of the chest
				expect(at.Z >= -1.05).to.equal(true) -- not past the hands
				expect(math.abs(at.X - StaffCarry.SIDE) < 1e-6).to.equal(true)
				-- resting on the arms: the arm's top at that depth, plus the small gap
				local t = at.Z / -1.05
				local top = 0.5 + (-0.05 - 0.5) * t + StaffCarry.ARM_HALF
				expect(math.abs(at.Y - (top + StaffCarry.GAP)) < 1e-6).to.equal(true)
			end
		)
		it("keeps a big cat on the arms, never out past the hands", function()
			local at = StaffCarry.spot(ARMS, 0.8, Vector3.new(3, 1.2, 3), true)
			expect(at.Z >= -1.05).to.equal(true)
		end)
		it("sits a cat with no loaf on the arms facing out", function()
			local at = StaffCarry.spot(ARMS, 0.8, Vector3.new(1.0, 1.4, 1.2), false)
			expect(at.Z < -0.4 and at.Z >= -1.05).to.equal(true)
			expect(math.abs(at.X) < 1e-6).to.equal(true)
		end)
	end)
	describe("StaffCarry.clear (staffClear)", function()
		local LOAF = Vector3.new(1.0, 0.9, 2.2)
		it("leaves a loaf clear of the head where it is", function()
			local at = StaffCarry.spot(ARMS, 0.8, LOAF, true)
			local far = { front = -0.4, back = 0.4, bottom = 5, left = -0.5, right = 0.5 }
			local out, clear = StaffCarry.clear(at, ARMS, LOAF, true, far)
			expect(out).to.equal(at)
			expect(clear).to.equal(true)
		end)
		it("moves a loaf under the chin out along the arms until it clears the head", function()
			local at = StaffCarry.spot(ARMS, 0.8, LOAF, true)
			-- a head whose chin is just over the loaf's back, its front a little ahead of the chest
			local head = { front = -0.5, back = 0.4, bottom = at.Y + 0.5, left = -0.5, right = 0.5 }
			local out, found = StaffCarry.clear(at, ARMS, LOAF, true, head)
			expect(found).to.equal(true)
			expect(out.Z < at.Z).to.equal(true)
			expect(out.Y <= at.Y + 1e-6).to.equal(true) -- never higher: the arms slope down
			expect(out.Z >= -1.05 - StaffCarry.CLEAR_PAST - 1e-6).to.equal(true)
			local clear = out.Z + LOAF.X / 2 <= head.front - StaffCarry.HEAD_GAP + 1e-6
				or out.Y + LOAF.Y <= head.bottom - StaffCarry.HEAD_GAP + 1e-6
			expect(clear).to.equal(true)
		end)
		it(
			"shows a loaf that only comes within HEAD_GAP of the head, and hides one in it",
			function()
				local at = StaffCarry.spot(ARMS, 0.8, LOAF, true)
				local huge = { front = -5, back = 5, bottom = -5, left = -5, right = 5 }
				local last = StaffCarry.clear(at, ARMS, LOAF, true, huge)
				local rise = LOAF.Z / 2 * math.sin(math.rad(StaffCarry.ROLL))
				-- a chin just over the loaf's top where the arms end: inside the gap, not touching
				local near = {
					front = -5,
					back = 5,
					bottom = last.Y + LOAF.Y + rise + StaffCarry.HEAD_GAP / 2,
					left = -5,
					right = 5,
				}
				local _, shown = StaffCarry.clear(at, ARMS, LOAF, true, near)
				expect(shown).to.equal(true)
				local _, inHead = StaffCarry.clear(at, ARMS, LOAF, true, huge)
				expect(inHead).to.equal(false)
			end
		)
		it(
			"sits a settled loaf just under the chin when no step clears, never at pick-up",
			function()
				local at = StaffCarry.spot(ARMS, 0.8, LOAF, true)
				local huge = { front = -5, back = 5, bottom = -5, left = -5, right = 5 }
				local last = StaffCarry.clear(at, ARMS, LOAF, true, huge)
				local rise = LOAF.Z / 2 * math.sin(math.rad(StaffCarry.ROLL))
				-- a chin 0.1 into the loaf's top where the arms end
				local chin = {
					front = -5,
					back = 5,
					bottom = last.Y + LOAF.Y + rise - 0.1,
					left = -5,
					right = 5,
				}
				local held, heldClear = StaffCarry.clear(at, ARMS, LOAF, true, chin, true)
				expect(heldClear).to.equal(true)
				expect(held.Y < last.Y).to.equal(true)
				expect(held.Y >= last.Y - StaffCarry.DROP_MOST - 1e-6).to.equal(true)
				local picked = StaffCarry.clear(at, ARMS, LOAF, true, chin, false)
				expect(math.abs(picked.Y - last.Y) < 1e-6).to.equal(true)
			end
		)
		it("keeps a drop once taken and eases it in, never snapping", function()
			local dt = 1 / 60
			local shown = StaffCarry.settleDrop(0, 0.3, dt)
			expect(shown > 0 and shown <= StaffCarry.DROP_RATE * dt + 1e-9).to.equal(true)
			for _ = 1, 30 do
				shown = StaffCarry.settleDrop(shown, 0.3, dt)
			end
			expect(math.abs(shown - 0.3) < 1e-9).to.equal(true)
			-- the head nods away: the drop asked for is 0, but the target stays the deepest so far
			expect(StaffCarry.settleDrop(shown, 0.3, dt)).to.equal(shown)
			-- and it never comes back up, even with a smaller target
			expect(StaffCarry.settleDrop(shown, 0.1, dt)).to.equal(shown)
		end)
		it("never goes more than CLEAR_PAST past the hands", function()
			local at = StaffCarry.spot(ARMS, 0.8, LOAF, true)
			local huge = { front = -5, back = 5, bottom = -5, left = -5, right = 5 }
			local out, found = StaffCarry.clear(at, ARMS, LOAF, true, huge)
			expect(found).to.equal(false) -- no clear spot (the pick-up frames): place hides the copy
			expect(math.abs(out.Z - (-1.05 - StaffCarry.CLEAR_PAST)) < 1e-6).to.equal(true)
		end)
	end)

	describe("StaffCarry.fadeIn (staffClear, issue 1322)", function()
		it("fades a copy in from hidden to shown over FADE_IN, never back", function()
			expect(StaffCarry.fadeIn(0)).to.equal(1)
			expect(StaffCarry.fadeIn(StaffCarry.FADE_IN)).to.equal(0)
			expect(StaffCarry.fadeIn(1)).to.equal(0)
			local half = StaffCarry.fadeIn(StaffCarry.FADE_IN / 2)
			expect(half > 0 and half < 0.5).to.equal(true) -- eased out: past halfway shown at half time
		end)
	end)
end
