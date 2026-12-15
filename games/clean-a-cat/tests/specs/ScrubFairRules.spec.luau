--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local ScrubFairRules = require(Shared:WaitForChild("ScrubFairRules")) :: any
	local ScrubRules = require(Shared:WaitForChild("ScrubRules")) :: any
	local WashPace = require(Shared:WaitForChild("WashPace")) :: any

	-- A replay of a scrub on the side of a cat in view, flat (studs on the screen at his depth), sampled at 30 Hz as
	-- a phone sends touches. The player works one patch at a time: small circles round a spot `aim` studs off the
	-- patch, at `speed` studs a second, a share `off` of each circle off the fur (no hit, so no rub), a pause of
	-- `pause` seconds every 2 s with the finger still, MOVE seconds to go to the next patch, and the cat's turns
	-- (starterSlow: two, at a third and two thirds of the bar, TURN seconds each) taking what is rubbed meanwhile.
	-- Calibrated so the old numbers give the Studio run's 12 s for a steady rub of a level 1 cat (PR 3142).
	local DT = 1 / 30
	local MOVE = 0.3
	local TURN = 0.5
	type Hand = { speed: number, circle: number, aim: number, off: number, pause: number }
	local STEADY: Hand = { speed = 2.3, circle = 0.5, aim = 0.3, off = 0, pause = 0 }
	local WOBBLY: Hand = { speed = 1.4, circle = 0.4, aim = 0.6, off = 0.2, pause = 0.4 }
	-- a level 1 cat: five patches, each further apart than two reaches so one rub never does two
	local LEVEL1 = {
		Vector3.new(0, 0, 0),
		Vector3.new(2.6, 0.3, 0),
		Vector3.new(-2.5, -0.4, 0),
		Vector3.new(0.4, 2.5, 0),
		Vector3.new(0.2, -2.6, 0),
	}

	local function replay(patches: { Vector3 }, hand: Hand, fair: boolean): number
		local reach = ScrubFairRules.reach(ScrubRules.SPONGE_RADIUS, fair)
		local need = ScrubFairRules.toClear(WashPace.SLOW.rubToClear, true, reach, fair)
		local state = ScrubRules.newState(#patches, ScrubFairRules.reveal(fair, true))
		local t, turns, bank = 0, 0, 0
		local turnUntil = -1
		for index, patch in patches do
			if state.revealed then
				break
			end
			if not state.cleared[index] then
				t += MOVE
				local angle = index * 1.7
				local centre = patch + Vector3.new(math.cos(angle), math.sin(angle), 0) * hand.aim
				local spin, last, onFur = 0, nil :: Vector3?, false
				local started = t
				while not state.cleared[index] and not state.revealed and t < 600 do
					t += DT
					local into = t - started
					local still = hand.pause > 0 and (into % 2) < hand.pause
					if not still then
						spin += hand.speed * DT / hand.circle
					end
					local point = centre
						+ Vector3.new(math.cos(spin), math.sin(spin), 0) * hand.circle
					local wasOn = onFur
					onFur = (spin % (2 * math.pi)) >= hand.off * 2 * math.pi
					if not onFur then
						last = nil
					elseif wasOn and last then
						local travel = (point - (last :: Vector3)).Magnitude
						if t < turnUntil then
							if fair then
								bank = ScrubFairRules.bank(bank, travel)
							end
						elseif travel > 0 then
							travel += bank
							bank = 0
							for other, spot in patches do
								if (spot - point).Magnitude <= reach then
									ScrubRules.rub(state, other, travel, need)
								end
							end
							if ScrubRules.shouldReveal(state) then
								ScrubRules.reveal(state)
							end
							local fill = state.clearedCount / math.max(1, #patches)
							if turns < 2 and fill >= (turns + 1) / 3 then
								turns += 1
								turnUntil = t + TURN
							end
						end
						last = point
					else
						last = point
					end
				end
			end
		end
		return t
	end

	describe("ScrubFairRules (scrubFair, issue 3145)", function()
		it("off keeps every old number", function()
			expect(ScrubFairRules.reach(0.9, false)).to.equal(0.9)
			expect(ScrubFairRules.toClear(2.6, true, 0.9, false)).to.be.near(4.55, 1e-9)
			expect(ScrubFairRules.toClear(2, false, 0.9, false)).to.equal(2)
			expect(ScrubFairRules.reveal(false, true)).to.equal(ScrubRules.GRIT_REVEAL)
			expect(ScrubFairRules.reveal(false, false)).to.equal(nil)
		end)
		it("on: the starter sponge reaches further, a better sponge keeps its own", function()
			expect(ScrubFairRules.reach(0.9, true)).to.be.near(1.035, 1e-9)
			expect(ScrubFairRules.reach(1.52, true)).to.equal(1.52)
			expect(ScrubFairRules.reach(0 / 0, true) ~= ScrubFairRules.reach(0 / 0, true)).to.equal(
				true
			)
		end)
		it("on: no sponge clears a patch with one swipe across it", function()
			for _, radius in { 0.9, 1.4, 1.52 } do
				for _, pace in { WashPace.ON.rubToClear, WashPace.SLOW.rubToClear } do
					local reach = ScrubFairRules.reach(radius, true)
					expect(ScrubFairRules.toClear(pace, true, reach, true) > 2 * reach).to.equal(
						true
					)
				end
			end
		end)
		it("on: a patch never takes more rubbing than before", function()
			for _, radius in { 0.9, 1.4, 1.52 } do
				for _, pace in { WashPace.ON.rubToClear, WashPace.SLOW.rubToClear } do
					local reach = ScrubFairRules.reach(radius, true)
					expect(
						ScrubFairRules.toClear(pace, true, reach, true)
							<= ScrubRules.grit(pace, true)
					).to.equal(true)
				end
			end
		end)
		it("on: the turn keeps the rubbing, at most one step's worth", function()
			expect(ScrubFairRules.bank(0, 0.4)).to.be.near(0.4, 1e-9)
			expect(ScrubFairRules.bank(1.2, 0.9)).to.equal(ScrubFairRules.BANK_MAX)
			expect(ScrubFairRules.bank(0 / 0, 0 / 0)).to.equal(0)
			expect(ScrubFairRules.bank(0.3, -2)).to.be.near(0.3, 1e-9)
		end)
		it("replay: steady rub of a level 1 cat is about 12 s off and 6 to 8 s on", function()
			local before = replay(LEVEL1, STEADY, false)
			local after = replay(LEVEL1, STEADY, true)
			print(string.format("scrubFair steady level 1: %.1f s off, %.1f s on", before, after))
			expect(before).to.be.near(12, 1.5)
			expect(after >= 6 and after <= 8).to.equal(true)
		end)
		it("replay: a child's slow wobbly rub of a level 1 cat is under 20 s on", function()
			local before = replay(LEVEL1, WOBBLY, false)
			local after = replay(LEVEL1, WOBBLY, true)
			print(string.format("scrubFair wobbly level 1: %.1f s off, %.1f s on", before, after))
			expect(after < 20).to.equal(true)
			expect(after < before).to.equal(true)
		end)
	end)
end
