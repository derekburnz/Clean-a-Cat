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
			"sits a loaf under the chin when no step out along the arms clears (the pick-up blend)",
			function()
				local at = StaffCarry.spot(ARMS, 0.8, LOAF, true)
				-- a head reaching far in front, its chin a little over where the loaf lies
				local head =
					{ front = -5, back = 5, bottom = at.Y + LOAF.Y - 0.1, left = -5, right = 5 }
				local out, found = StaffCarry.clear(at, ARMS, LOAF, true, head)
				expect(found).to.equal(true)
				expect(out.Y < at.Y).to.equal(true)
				expect(out.Y >= at.Y - StaffCarry.DROP_MOST - 0.1).to.equal(true)
			end
		)
		it("never goes more than CLEAR_PAST past the hands", function()
			local at = StaffCarry.spot(ARMS, 0.8, LOAF, true)
			local huge = { front = -5, back = 5, bottom = -5, left = -5, right = 5 }
			local out, found = StaffCarry.clear(at, ARMS, LOAF, true, huge)
			expect(found).to.equal(false) -- no clear spot (the pick-up frames): place hides the copy
			expect(math.abs(out.Z - (-1.05 - StaffCarry.CLEAR_PAST)) < 1e-6).to.equal(true)
		end)
	end)
end
