--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local ScrubSpotRules = require(Shared:WaitForChild("ScrubSpotRules")) :: any
	local ScrubFairRules = require(Shared:WaitForChild("ScrubFairRules")) :: any
	local ScrubRules = require(Shared:WaitForChild("ScrubRules")) :: any
	local WashPace = require(Shared:WaitForChild("WashPace")) :: any

	-- The scrubFair replay (tests/specs/ScrubFairRules.spec.luau) on patches of real size: flat, 30 Hz, small circles
	-- round a spot `aim` studs off the patch's middle. A patch is a square `WIDE` studs across (a tub cat's mud pieces
	-- measure 0.3 to 1.2 studs on their widest side, most about 0.6).
	local DT = 1 / 30
	local MOVE = 0.3
	local WIDE = 0.6
	type Hand = { speed: number, circle: number, aim: number, off: number, pause: number }
	local STEADY: Hand = { speed = 2.3, circle = 0.5, aim = 0.3, off = 0, pause = 0 }
	local WOBBLY: Hand = { speed = 1.4, circle = 0.4, aim = 0.6, off = 0.2, pause = 0.4 }
	local LEVEL1 = {
		Vector3.new(0, 0, 0),
		Vector3.new(2.6, 0.3, 0),
		Vector3.new(-2.5, -0.4, 0),
		Vector3.new(0.4, 2.5, 0),
		Vector3.new(0.2, -2.6, 0),
	}
	local SIZE = Vector3.new(WIDE, WIDE, 0.1)

	local function rubs(spot: Vector3, point: Vector3, reach: number, on: boolean): boolean
		if on then
			return ScrubSpotRules.onPatch(
				{ ScrubSpotRules.gap(point - spot, SIZE) },
				ScrubSpotRules.margin(reach)
			)
		end
		return (spot - point).Magnitude <= reach
	end

	local function replay(patches: { Vector3 }, hand: Hand, on: boolean): number
		local reach = ScrubFairRules.reach(ScrubRules.SPONGE_RADIUS, true)
		local need = ScrubSpotRules.toClear(
			ScrubFairRules.toClear(WashPace.SLOW.rubToClear, true, reach, true),
			reach,
			WIDE,
			on
		)
		local state = ScrubRules.newState(#patches, ScrubFairRules.reveal(true, true))
		local t = 0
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
					local still = hand.pause > 0 and ((t - started) % 2) < hand.pause
					if not still then
						spin += hand.speed * DT / hand.circle
					end
					local point = centre
						+ Vector3.new(math.cos(spin), math.sin(spin), 0) * hand.circle
					local wasOn = onFur
					onFur = (spin % (2 * math.pi)) >= hand.off * 2 * math.pi
					if not onFur then
						last = nil
					else
						if wasOn and last then
							local travel = (point - (last :: Vector3)).Magnitude
							for other, spot in patches do
								if rubs(spot, point, reach, on) then
									ScrubRules.rub(state, other, travel, need)
								end
							end
							if ScrubRules.shouldReveal(state) then
								ScrubRules.reveal(state)
							end
						end
						last = point
					end
				end
			end
		end
		return t
	end

	-- A child scribbling over the whole cat (a 1.8 by 2.6 stud side), never aiming: a zigzag at `speed`. The time
	-- until the mud is gone, and how many patches were cleared when the first one cleared.
	local function scribble(patches: { Vector3 }, speed: number, on: boolean): number
		local reach = ScrubFairRules.reach(ScrubRules.SPONGE_RADIUS, true)
		local need = ScrubSpotRules.toClear(
			ScrubFairRules.toClear(WashPace.SLOW.rubToClear, true, reach, true),
			reach,
			WIDE,
			on
		)
		local state = ScrubRules.newState(#patches, ScrubFairRules.reveal(true, true))
		local t = 0
		local last: Vector3? = nil
		while not state.revealed and t < 600 do
			t += DT
			local along = t * speed
			-- up and down the cat, drifting across it and back
			local y = math.abs((along % 5.2) - 2.6) - 1.3
			local x = math.abs(((along * 0.13) % 3.6) - 1.8) - 0.9
			local point = Vector3.new(x, y, 0)
			if last then
				local travel = (point - last).Magnitude
				for other, spot in patches do
					if rubs(spot, point, reach, on) then
						ScrubRules.rub(state, other, travel, need)
					end
				end
				if ScrubRules.shouldReveal(state) then
					ScrubRules.reveal(state)
				end
			end
			last = point
		end
		return t
	end

	-- a level 4 side: twelve patches on a 1.8 by 2.6 side
	local SIDE: { Vector3 } = {}
	for row = 0, 3 do
		for column = 0, 2 do
			table.insert(
				SIDE,
				Vector3.new(-0.6 + column * 0.6 + (row % 2) * 0.1, -1.0 + row * 0.66, 0)
			)
		end
	end

	describe("ScrubSpotRules (scrubSpot, issue 3347)", function()
		it("measures the gap from a point to a part's box", function()
			local size = Vector3.new(1, 2, 0.5)
			expect(ScrubSpotRules.gap(Vector3.new(0, 0, 0), size)).to.equal(0)
			expect(ScrubSpotRules.gap(Vector3.new(0.5, 1, 0.25), size)).to.equal(0)
			expect(ScrubSpotRules.gap(Vector3.new(0.8, 0, 0), size)).to.be.near(0.3, 1e-9)
			expect(ScrubSpotRules.gap(Vector3.new(-0.8, -1.4, 0), size)).to.be.near(0.5, 1e-9)
		end)
		it(
			"rubs a patch on it or a fingertip beside it, never from the sponge's whole reach",
			function()
				local reach = ScrubFairRules.reach(ScrubRules.SPONGE_RADIUS, true)
				local margin = ScrubSpotRules.margin(reach)
				expect(margin).to.be.near(0.36225, 1e-9)
				expect(ScrubSpotRules.onPatch({ 0 }, margin)).to.equal(true)
				expect(ScrubSpotRules.onPatch({ 0.9, 0.3 }, margin)).to.equal(true)
				expect(ScrubSpotRules.onPatch({ 0.4 }, margin)).to.equal(false)
				expect(ScrubSpotRules.onPatch({ reach }, margin)).to.equal(false)
				expect(ScrubSpotRules.onPatch({}, margin)).to.equal(false)
				expect(ScrubSpotRules.onPatch({ 0 / 0, -1 }, margin)).to.equal(false)
				expect(ScrubSpotRules.onPatch({ 0 }, 0 / 0)).to.equal(true)
				expect(ScrubSpotRules.margin(0 / 0)).to.equal(0)
			end
		)
		it("keeps a better sponge wider", function()
			expect(ScrubSpotRules.margin(1.52) > ScrubSpotRules.margin(1.4)).to.equal(true)
			expect(ScrubSpotRules.margin(1.4) > ScrubSpotRules.margin(1.035)).to.equal(true)
		end)
		it("off keeps the rubbing a patch needs", function()
			expect(ScrubSpotRules.toClear(2.6, 1.035, 0.6, false)).to.equal(2.6)
		end)
		it("on: less rubbing a patch, never one swipe across it, never more than before", function()
			for _, reach in { 1.035, 1.4, 1.52 } do
				for _, wide in { 0.15, 0.6, 1.2 } do
					for _, need in { 2.28, 2.6, 3.6 } do
						local got = ScrubSpotRules.toClear(need, reach, wide, true)
						expect(got <= need).to.equal(true)
						local across = wide + 2 * ScrubSpotRules.margin(reach)
						expect(got > across or got == need).to.equal(true)
					end
				end
			end
			expect(ScrubSpotRules.toClear(2.6, 1.035, 0.6, true)).to.be.near(1.56, 1e-9)
			expect(
				ScrubSpotRules.toClear(0 / 0, 1, 1, true)
					~= ScrubSpotRules.toClear(0 / 0, 1, 1, true)
			).to.equal(true)
		end)
		it("fades a part's film with the mud near it", function()
			local near = ScrubSpotRules.near({ 0.1, 0.5, 0.44, 0 / 0, 2 })
			expect(#near).to.equal(2)
			expect(near[1]).to.equal(1)
			expect(near[2]).to.equal(3)
			expect(ScrubSpotRules.filmShare(near, {}, 0.2)).to.equal(1)
			expect(ScrubSpotRules.filmShare(near, { [3] = true }, 0.2)).to.equal(0.5)
			expect(ScrubSpotRules.filmShare(near, { [1] = true, [3] = true }, 0.9)).to.equal(0)
			-- mud scrubbed somewhere else does not touch this part
			expect(ScrubSpotRules.filmShare(near, { [2] = true, [5] = true }, 0.1)).to.equal(1)
			-- a part with no mud near it follows the whole cat
			expect(ScrubSpotRules.filmShare({}, {}, 0.4)).to.equal(0.4)
			expect(ScrubSpotRules.filmShare({}, {}, 0 / 0)).to.equal(0)
		end)
		it("replay: one spot rubbed never clears a patch beside it", function()
			-- two patches 0.9 studs apart: inside the old reach of each other, outside the new margin
			local reach = ScrubFairRules.reach(ScrubRules.SPONGE_RADIUS, true)
			local a, b = Vector3.new(0, 0, 0), Vector3.new(1.5, 0, 0)
			local point = Vector3.new(0.5, 0, 0)
			expect(rubs(a, point, reach, false) and rubs(b, point, reach, false)).to.equal(true)
			expect(rubs(a, point, reach, true)).to.equal(true)
			expect(rubs(b, point, reach, true)).to.equal(false)
		end)
		it(
			"replay: a level 1 cat still scrubs in 6 to 10 s steady and under 25 s wobbly",
			function()
				local steadyOff, steadyOn =
					replay(LEVEL1, STEADY, false), replay(LEVEL1, STEADY, true)
				local wobblyOff, wobblyOn =
					replay(LEVEL1, WOBBLY, false), replay(LEVEL1, WOBBLY, true)
				print(
					string.format(
						"scrubSpot level 1: steady %.1f s off, %.1f s on; wobbly %.1f s off, %.1f s on",
						steadyOff,
						steadyOn,
						wobblyOff,
						wobblyOn
					)
				)
				expect(steadyOn >= 6 and steadyOn <= 10).to.equal(true)
				expect(wobblyOn < 25).to.equal(true)
			end
		)
		it(
			"replay: a scribble over a filthy side finishes, and takes longer than it did",
			function()
				local off, on = scribble(SIDE, 2.3, false), scribble(SIDE, 2.3, true)
				print(
					string.format("scrubSpot scribble, 12 patches: %.1f s off, %.1f s on", off, on)
				)
				expect(on < 60).to.equal(true)
				expect(on > off).to.equal(true)
			end
		)
	end)
end
