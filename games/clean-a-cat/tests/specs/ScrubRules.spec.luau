--!strict
return function()
	local ScrubRules = require(game:GetService("ReplicatedStorage").Shared.ScrubRules)

	describe("ScrubRules.pieceNumber", function()
		it("reads the number at the end of a piece's name only", function()
			expect(ScrubRules.pieceNumber("CleanACat_Cat_Smudge_Dirty_Mud07", "Mud")).to.equal(7)
			expect(ScrubRules.pieceNumber("CleanACat_Cat_Tux_Dirty_Tangle12", "Tangle")).to.equal(
				12
			)
			expect(ScrubRules.pieceNumber("CleanACat_Cat_Smudge_Dirty_Mud07", "Tangle")).to.equal(
				nil
			)
			expect(ScrubRules.pieceNumber("CleanACat_Cat_Smudge_Dirty_Body", "Mud")).to.equal(nil)
			expect(ScrubRules.pieceNumber("CleanACat_Cat_Mud07_Extra", "Mud")).to.equal(nil)
		end)
	end)

	describe("ScrubRules.rub", function()
		it("clears a patch only after enough rubbing, once", function()
			local state = ScrubRules.newState(4)
			local half = ScrubRules.RUB_TO_CLEAR / 2
			expect(ScrubRules.rub(state, 1, half)).to.equal(false)
			expect(ScrubRules.rub(state, 1, half)).to.equal(true)
			expect(ScrubRules.rub(state, 1, half)).to.equal(false)
			expect(state.clearedCount).to.equal(1)
			expect(ScrubRules.patchesLeft(state)).to.equal(3)
		end)

		it("takes the travel to clear from toClear when given", function()
			local state = ScrubRules.newState(4)
			local toClear = ScrubRules.RUB_TO_CLEAR_PACED
			expect(ScrubRules.rub(state, 1, ScrubRules.RUB_TO_CLEAR, toClear)).to.equal(false)
			expect(ScrubRules.rub(state, 1, ScrubRules.MAX_RUB_PER_STEP, toClear)).to.equal(false)
			expect(ScrubRules.rub(state, 1, ScrubRules.MAX_RUB_PER_STEP, toClear)).to.equal(true)
			expect(state.clearedCount).to.equal(1)
		end)

		it("ignores bad input", function()
			local state = ScrubRules.newState(4)
			expect(ScrubRules.rub(state, 99, 10)).to.equal(false)
			expect(ScrubRules.rub(state, 1, 0 / 0)).to.equal(false)
			expect(ScrubRules.rub(state, 1, -5)).to.equal(false)
			expect(state.rub[1]).to.equal(0)
		end)

		it("counts at most one step's worth from a single jump", function()
			local state = ScrubRules.newState(4)
			ScrubRules.rub(state, 1, 1000)
			expect(state.rub[1]).to.equal(math.min(1000, ScrubRules.MAX_RUB_PER_STEP))
		end)
	end)

	describe("ScrubRules reveal", function()
		it("reveals at the threshold and pops the rest off", function()
			local state = ScrubRules.newState(10)
			local needed = math.ceil(10 * ScrubRules.REVEAL_FRACTION)
			for index = 1, needed - 1 do
				ScrubRules.rub(state, index, ScrubRules.RUB_TO_CLEAR)
			end
			expect(ScrubRules.shouldReveal(state)).to.equal(false)
			ScrubRules.rub(state, needed, ScrubRules.RUB_TO_CLEAR)
			expect(ScrubRules.shouldReveal(state)).to.equal(true)

			local rest = ScrubRules.reveal(state)
			expect(#rest).to.equal(10 - needed)
			expect(state.revealed).to.equal(true)
			expect(ScrubRules.patchesLeft(state)).to.equal(0)
			expect(ScrubRules.shouldReveal(state)).to.equal(false)
			expect(ScrubRules.rub(state, 10, ScrubRules.RUB_TO_CLEAR)).to.equal(false)
		end)

		it("counts the patches still needed for the reveal", function()
			local state = ScrubRules.newState(16)
			expect(ScrubRules.patchesNeeded(state)).to.equal(13)
			ScrubRules.rub(state, 1, ScrubRules.RUB_TO_CLEAR)
			expect(ScrubRules.patchesNeeded(state)).to.equal(12)
			ScrubRules.reveal(state)
			expect(ScrubRules.patchesNeeded(state)).to.equal(0)
		end)
	end)

	describe("ScrubRules.wear", function()
		it(
			"is 0 for a patch not rubbed, WEAR_FIRST at the first touch and WEAR_SEE_THROUGH at the last",
			function()
				local state = ScrubRules.newState(3)
				expect(ScrubRules.wear(state, 1)).to.equal(0)
				ScrubRules.rub(state, 1, 1e-6)
				expect(ScrubRules.wear(state, 1)).to.be.near(ScrubRules.WEAR_FIRST, 1e-3)
				ScrubRules.rub(state, 1, ScrubRules.RUB_TO_CLEAR / 2)
				expect(ScrubRules.wear(state, 1)).to.be.near(
					(ScrubRules.WEAR_FIRST + ScrubRules.WEAR_SEE_THROUGH) / 2,
					1e-3
				)
				expect(ScrubRules.wear(state, 2)).to.equal(0)
				state.rub[3] = ScrubRules.RUB_TO_CLEAR
				expect(ScrubRules.wear(state, 3)).to.be.near(ScrubRules.WEAR_SEE_THROUGH, 1e-6)
			end
		)

		it("shows one short slide clearly (Sync's run on dev 448b0bc read 0.18)", function()
			local state = ScrubRules.newState(2)
			ScrubRules.rub(state, 1, 0.6, 2)
			expect(ScrubRules.wear(state, 1, 2) >= 0.4).to.equal(true)
		end)

		it("reads the travel a patch needs from toClear", function()
			local state = ScrubRules.newState(2)
			ScrubRules.rub(state, 1, 0.9, 3.6)
			expect(ScrubRules.wear(state, 1, 3.6)).to.be.near(
				ScrubRules.WEAR_FIRST + (ScrubRules.WEAR_SEE_THROUGH - ScrubRules.WEAR_FIRST) / 4,
				1e-6
			)
		end)

		it("is 0 for a cleared or unknown patch and for a bad need", function()
			local state = ScrubRules.newState(2)
			ScrubRules.rub(state, 1, ScrubRules.RUB_TO_CLEAR)
			expect(ScrubRules.wear(state, 1)).to.equal(0)
			expect(ScrubRules.wear(state, 9)).to.equal(0)
			ScrubRules.rub(state, 2, 0.5)
			expect(ScrubRules.wear(state, 2, 0)).to.equal(0)
			expect(ScrubRules.wear(state, 2, 0 / 0)).to.equal(0)
		end)
	end)

	describe("ScrubRules.wearSize", function()
		it(
			"is full size for a patch not rubbed and shrinks to WEAR_SMALL at the last rub",
			function()
				local state = ScrubRules.newState(3)
				expect(ScrubRules.wearSize(state, 1)).to.equal(1)
				ScrubRules.rub(state, 1, ScrubRules.RUB_TO_CLEAR / 2)
				expect(ScrubRules.wearSize(state, 1)).to.be.near(
					(1 + ScrubRules.WEAR_SMALL) / 2,
					1e-6
				)
				state.rub[2] = ScrubRules.RUB_TO_CLEAR
				expect(ScrubRules.wearSize(state, 2)).to.be.near(ScrubRules.WEAR_SMALL, 1e-6)
			end
		)

		it("is full size for a cleared or unknown patch and for a bad need", function()
			local state = ScrubRules.newState(2)
			ScrubRules.rub(state, 1, ScrubRules.RUB_TO_CLEAR)
			expect(ScrubRules.wearSize(state, 1)).to.equal(1)
			expect(ScrubRules.wearSize(state, 9)).to.equal(1)
			ScrubRules.rub(state, 2, 0.5)
			expect(ScrubRules.wearSize(state, 2, 0)).to.equal(1)
			expect(ScrubRules.wearSize(state, 2, 0 / 0)).to.equal(1)
		end)
	end)

	describe("ScrubRules.workingOn", function()
		local toCamera = Vector3.new(0, 4, -10)

		it("is true when a patch facing the camera has been rubbed", function()
			expect(
				ScrubRules.workingOn(
					{ Vector3.new(0, 0, -1), Vector3.new(0, 0, 1) },
					{ true, false },
					toCamera
				)
			).to.equal(true)
		end)

		it("is false when only mud round the back has been rubbed, or none has", function()
			expect(
				ScrubRules.workingOn(
					{ Vector3.new(0, 0, -1), Vector3.new(0, 0, 1) },
					{ false, true },
					toCamera
				)
			).to.equal(false)
			expect(
				ScrubRules.workingOn(
					{ Vector3.new(0, 0, -1), Vector3.new(0, 0, 1) },
					{ false, false },
					toCamera
				)
			).to.equal(false)
			expect(ScrubRules.workingOn({}, {}, toCamera)).to.equal(false)
		end)

		it("counts a rubbed patch on top of the cat, and is false with no camera side", function()
			expect(ScrubRules.workingOn({ Vector3.new(0.1, 2, 0.1) }, { true }, toCamera)).to.equal(
				true
			)
			expect(ScrubRules.workingOn({ Vector3.new(0, 0, -1) }, { true }, Vector3.new(0, 5, 0))).to.equal(
				false
			)
		end)
	end)

	describe("ScrubRules.sideClean", function()
		local toCamera = Vector3.new(0, 2, 10)

		it("is clean when every patch left is round the back", function()
			expect(
				ScrubRules.sideClean({ Vector3.new(0, 0, -1), Vector3.new(0.3, 1, -1) }, toCamera)
			).to.equal(true)
		end)

		it("is not clean while a patch still faces the camera or sits on top", function()
			expect(ScrubRules.sideClean({ Vector3.new(0, 0, -1), Vector3.new(0, 0, 1) }, toCamera)).to.equal(
				false
			)
			expect(ScrubRules.sideClean({ Vector3.new(0, 0, -1), Vector3.new(0, 2, 0) }, toCamera)).to.equal(
				false
			)
		end)

		it("is not clean with no mud left or no camera direction", function()
			expect(ScrubRules.sideClean({}, toCamera)).to.equal(false)
			expect(ScrubRules.sideClean({ Vector3.new(0, 0, -1) }, Vector3.new(0, 5, 0))).to.equal(
				false
			)
		end)
	end)

	describe("ScrubRules.turnToShow", function()
		local toCamera = Vector3.new(0, 2, 10) -- the camera is in front (+Z) and a little above

		it("does not turn while enough mud faces the camera", function()
			local offsets = { Vector3.new(0, 1, 1), Vector3.new(0.5, 0, 1), Vector3.new(0, 0, -1) }
			expect(ScrubRules.turnToShow(offsets, toCamera, 2)).to.equal(nil)
			expect(ScrubRules.turnToShow(offsets, toCamera, 0)).to.equal(nil)
			expect(ScrubRules.turnToShow({}, toCamera, 3)).to.equal(nil)
		end)

		it("turns the mud on the back round to the camera", function()
			local yaw =
				ScrubRules.turnToShow({ Vector3.new(0, 0, -1), Vector3.new(0, 1, -1) }, toCamera, 2)
			expect(math.abs(math.abs(yaw :: number) - math.pi) < 1e-6).to.equal(true)
		end)

		it("turns the mud on the side a quarter turn the right way", function()
			-- Mud on +X; CFrame.Angles(0, yaw, 0) must carry +X to +Z: (1, 0) at angle 0 goes to angle pi/2.
			local yaw = ScrubRules.turnToShow(
				{ Vector3.new(1, 0, 0), Vector3.new(1, 1, 0) },
				toCamera,
				2
			) :: number
			local x, z = 1, 0
			local turnedX = x * math.cos(yaw) + z * math.sin(yaw)
			local turnedZ = -x * math.sin(yaw) + z * math.cos(yaw)
			expect(turnedX).to.be.near(0, 1e-6)
			expect(turnedZ).to.be.near(1, 1e-6)
		end)

		it("turns when the mud sits on the flanks, though on the camera's half", function()
			-- Sync-Agent's run on 4ae0e33: patches a little in front of the side were counted as facing
			local yaw = ScrubRules.turnToShow(
				{ Vector3.new(1, 0, 0.3), Vector3.new(1, 0.5, 0.2), Vector3.new(0, 0, 1) },
				toCamera,
				2
			)
			expect(yaw).never.to.equal(nil)
		end)

		it("counts mud on top of the cat as facing the camera", function()
			expect(
				ScrubRules.turnToShow(
					{ Vector3.new(0, 1, 0.05), Vector3.new(0.1, 1, 0) },
					toCamera,
					2
				)
			).to.equal(nil)
		end)

		it("turns the hidden mud round, not the middle of all of it", function()
			-- one patch in front and one on each flank: the middle of the hidden two is the +X side here
			local yaw = ScrubRules.turnToShow(
				{ Vector3.new(0, 0, 1), Vector3.new(1, 0, -0.2), Vector3.new(1, 0, 0.2) },
				toCamera,
				3
			) :: number
			local turnedZ = -1 * math.sin(yaw)
			expect(turnedZ).to.be.near(1, 1e-6)
		end)
	end)

	describe("scrubReach (issue 1606)", function()
		local base = 10

		it("calls a patch low only under the band over the cat's base", function()
			expect(ScrubRules.isLow(Vector3.new(0, base + 0.3, 0), base)).to.equal(true)
			expect(ScrubRules.isLow(Vector3.new(0, base + ScrubRules.LOW_BAND, 0), base)).to.equal(
				false
			)
			expect(ScrubRules.isLow(Vector3.new(0, base + 1.5, 0), base)).to.equal(false)
		end)

		it(
			"lifts a low patch's reach point straight up to the band and leaves the others",
			function()
				local low = ScrubRules.reachPoint(Vector3.new(0.4, base + 0.3, -0.5), base)
				expect(low.X).to.equal(0.4)
				expect(low.Y).to.equal(base + ScrubRules.LOW_BAND)
				expect(low.Z).to.equal(-0.5)
				local high = ScrubRules.reachPoint(Vector3.new(0.4, base + 1.5, -0.5), base)
				expect(high.Y).to.equal(base + 1.5)
			end
		)

		it("reaches paw mud from the leg over the water, which the patch alone does not", function()
			local paw = Vector3.new(0, base + 0.26, -0.5) -- a level 1 paw patch on a cat at tub scale
			local leg = Vector3.new(0, base + 1.4, -0.5) -- the sponge on the leg, over the water
			local radius = ScrubRules.SPONGE_RADIUS
			expect((paw - leg).Magnitude > radius).to.equal(true)
			expect(ScrubRules.reaches(paw, leg, radius, base)).to.equal(true)
		end)

		it("still reaches a patch the sponge is on, and never one far along the cat", function()
			local radius = ScrubRules.SPONGE_RADIUS
			local paw = Vector3.new(0, base + 0.26, -0.5)
			expect(ScrubRules.reaches(paw, paw + Vector3.new(0.2, 0, 0), radius, base)).to.equal(
				true
			)
			expect(ScrubRules.reaches(paw, Vector3.new(2, base + 1, -0.5), radius, base)).to.equal(
				false
			)
			local back = Vector3.new(0, base + 2, 0)
			expect(ScrubRules.reaches(back, Vector3.new(0, base + 0.8, 0), radius, base)).to.equal(
				false
			)
		end)

		it(
			"counts the step that slides the sponge onto the cat, up to the sponge's reach",
			function()
				expect(ScrubRules.entryRub(0.4)).to.equal(0.4)
				expect(ScrubRules.entryRub(25)).to.equal(ScrubRules.ENTRY_RUB)
				expect(ScrubRules.entryRub(0)).to.equal(0)
				expect(ScrubRules.entryRub(-1)).to.equal(0)
				expect(ScrubRules.entryRub(0 / 0)).to.equal(0)
			end
		)

		it("never clears a patch by the entry step alone", function()
			expect(ScrubRules.ENTRY_RUB < ScrubRules.RUB_TO_CLEAR).to.equal(true)
			local state = ScrubRules.newState(5)
			expect(ScrubRules.rub(state, 1, ScrubRules.entryRub(100))).to.equal(false)
		end)
	end)

	-- mudSight (issue 1828): the camera looks from +Z; a patch at +Z faces it, one at -Z is round the back
	describe("ScrubRules with blocked mud (mudSight)", function()
		local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
		local toCamera = Vector3.new(0, 3, 10)
		local front, back = Vector3.new(0, 1, 1), Vector3.new(0, 1, -1)
		local top = Vector3.new(0.05, 2, -0.1) -- over his middle: the back of a sitting cat's head

		it("is a switch that is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[ScrubRules.SIGHT_FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, ScrubRules.SIGHT_FLAG) ~= nil).to.equal(true)
		end)

		it("changes nothing when no patch is blocked", function()
			local offsets = { front, back, top }
			expect(ScrubRules.turnToShow(offsets, toCamera, 3, { false, false, false })).to.equal(
				ScrubRules.turnToShow(offsets, toCamera, 3)
			)
			expect(ScrubRules.sideClean(offsets, toCamera, { false, false, false })).to.equal(
				ScrubRules.sideClean(offsets, toCamera)
			)
			expect(
				ScrubRules.workingOn(
					offsets,
					{ true, false, false },
					toCamera,
					{ false, false, false }
				)
			).to.equal(ScrubRules.workingOn(offsets, { true, false, false }, toCamera))
		end)

		it("does not take a touched patch behind his head for mud the player can see", function()
			-- the stuck case: the patch over his middle was rubbed through the sponge's reach, the rest is round the back
			local offsets, started = { top, back }, { true, false }
			expect(ScrubRules.workingOn(offsets, started, toCamera)).to.equal(true) -- before: he stays for good
			expect(ScrubRules.workingOn(offsets, started, toCamera, { true, false })).to.equal(
				false
			)
			expect(ScrubRules.sideClean(offsets, toCamera)).to.equal(false) -- before: never clean
			expect(ScrubRules.sideClean(offsets, toCamera, { true, false })).to.equal(true)
		end)

		it("turns to bring blocked mud round with the rest", function()
			local yaw = ScrubRules.turnToShow({ top, back }, toCamera, 2, { true, false }) :: number
			expect(math.abs(math.abs(yaw) - math.pi) < 0.2).to.equal(true) -- about half way round
		end)

		it(
			"turns half way for blocked mud over his middle, and a quarter for blocked mud on the camera's side",
			function()
				expect(ScrubRules.turnToShow({ Vector3.new(0, 2, 0) }, toCamera, 1)).to.equal(nil)
				expect(ScrubRules.turnToShow({ Vector3.new(0, 2, 0) }, toCamera, 1, { true })).to.equal(
					math.pi
				)
				-- it faces the camera by its angle, yet a press cannot reach it: a turn to where it is shows nothing new
				expect(ScrubRules.turnToShow({ front }, toCamera, 1)).to.equal(nil)
				expect(ScrubRules.turnToShow({ front }, toCamera, 1, { true })).to.equal(
					ScrubRules.QUARTER_TURN
				)
			end
		)

		it("still leaves him be while mud in sight is enough", function()
			expect(ScrubRules.turnToShow({ front, back }, toCamera, 1, { false, true })).to.equal(
				nil
			)
			expect(ScrubRules.sideClean({ front, back }, toCamera, { false, true })).to.equal(false)
		end)

		it(
			"sees a patch the ray hits, or one within most of the sponge's reach of where it hit",
			function()
				local patch = Vector3.new(0, 1, -1)
				expect(ScrubRules.canSee(patch, nil, false, 0.9)).to.equal(true) -- a ray that hit nothing proves nothing
				expect(ScrubRules.canSee(patch, Vector3.new(0, 1, 5), true, 0.9)).to.equal(true)
				expect(ScrubRules.canSee(patch, Vector3.new(0, 1, -0.5), false, 0.9)).to.equal(true)
				expect(ScrubRules.canSee(patch, Vector3.new(0, 1, 0), false, 0.9)).to.equal(false) -- 1 stud of cat between
				-- only just inside the reach is not in sight: 0.8 studs with a reach of 0.9
				expect(ScrubRules.canSee(patch, Vector3.new(0, 1, -0.2), false, 0.9)).to.equal(
					false
				)
				expect(ScrubRules.canSee(patch, Vector3.new(0, 1, -0.2), false, 1.2)).to.equal(true) -- a wider sponge
			end
		)

		it(
			"counts a low patch as reached from the band over the water, as scrubReach does",
			function()
				local low = Vector3.new(0, 0.2, 1)
				local over = Vector3.new(0, ScrubRules.LOW_BAND, 1)
				expect(ScrubRules.canSee(low, over, false, 0.5)).to.equal(false)
				expect(ScrubRules.canSee(low, over, false, 0.5, 0)).to.equal(true)
			end
		)
	end)

	describe("ScrubRules.stall (mudSight)", function()
		it("asks for a quarter turn after enough rubbing that reaches no mud", function()
			local state = ScrubRules.newStall()
			local asked: string? = nil
			local steps = 0
			while asked == nil and steps < 1000 do
				steps += 1
				asked = ScrubRules.stall(state, 0.1, false, false)
			end
			expect(asked).to.equal("turn")
			expect(math.abs(steps * 0.1 - ScrubRules.STALL_STUDS) < 0.11).to.equal(true)
		end)

		it("lets the rest come off after that many stalls with no patch cleared", function()
			local state = ScrubRules.newStall()
			local asks: { string } = {}
			for _ = 1, 1000 do
				local asked = ScrubRules.stall(state, 0.5, false, false)
				if asked then
					table.insert(asks, asked)
				end
				if asked == "pop" then
					break
				end
			end
			expect(#asks).to.equal(ScrubRules.STALL_POPS)
			expect(asks[#asks]).to.equal("pop")
			for index = 1, #asks - 1 do
				expect(asks[index]).to.equal("turn")
			end
		end)

		it("starts again when a patch clears, and never counts rubbing that reaches mud", function()
			local state = ScrubRules.newStall()
			for _ = 1, 7 do
				ScrubRules.stall(state, 0.5, false, false)
			end
			expect(state.studs > 0).to.equal(true)
			expect(ScrubRules.stall(state, 0.5, true, true)).to.equal(nil)
			expect(state.studs).to.equal(0)
			expect(state.count).to.equal(0)
			for _ = 1, 100 do
				expect(ScrubRules.stall(state, 0.5, true, false)).to.equal(nil)
			end
			expect(state.studs).to.equal(0)
		end)

		it(
			"counts no more than one step's worth from a pointer that jumps, and nothing from a bad number",
			function()
				local state = ScrubRules.newStall()
				expect(ScrubRules.stall(state, 500, false, false)).to.equal(nil)
				expect(state.studs).to.equal(ScrubRules.MAX_RUB_PER_STEP)
				ScrubRules.stall(state, 0 / 0, false, false)
				ScrubRules.stall(state, -3, false, false)
				expect(state.studs).to.equal(ScrubRules.MAX_RUB_PER_STEP)
			end
		)
	end)

	describe("ScrubRules grit (scrubGrit)", function()
		it("asks for more rubbing a patch with the switch on", function()
			expect(ScrubRules.grit(2, false)).to.equal(2)
			expect(ScrubRules.grit(2, true) > 3).to.equal(true)
		end)
		it("pops the rest off later", function()
			local state = ScrubRules.newState(20, ScrubRules.GRIT_REVEAL)
			expect(ScrubRules.patchesNeeded(state)).to.equal(19)
			for index = 1, 18 do
				ScrubRules.rub(state, index, ScrubRules.RUB_TO_CLEAR)
			end
			expect(ScrubRules.shouldReveal(state)).to.equal(false)
			ScrubRules.rub(state, 19, ScrubRules.RUB_TO_CLEAR)
			expect(ScrubRules.shouldReveal(state)).to.equal(true)
		end)
		it("keeps the old reveal without a share", function()
			expect(ScrubRules.patchesNeeded(ScrubRules.newState(20))).to.equal(16)
		end)
	end)
	describe("ScrubRules.cleanTurnDue (turnClean)", function()
		it("looks every CLEAN_EVERY and CLEAN_GAP after the last turn", function()
			local gap, every = ScrubRules.CLEAN_GAP, ScrubRules.CLEAN_EVERY
			expect(ScrubRules.cleanTurnDue(10, -math.huge, -math.huge)).to.equal(true)
			expect(ScrubRules.cleanTurnDue(10, 10 - every / 2, -math.huge)).to.equal(false)
			expect(ScrubRules.cleanTurnDue(10, 10 - every, 10 - gap)).to.equal(true)
			expect(ScrubRules.cleanTurnDue(10, -math.huge, 10 - gap / 2)).to.equal(false)
		end)
		it("is sooner than the turn gap that dropped the turn before", function()
			expect(ScrubRules.CLEAN_GAP < ScrubRules.SIGHT_GAP).to.equal(true)
		end)
		it("turns a cat whose side in view is clean toward the mud behind", function()
			local offsets = { Vector3.new(0, 0, 1), Vector3.new(0.3, 0, 1) }
			local toCamera = Vector3.new(0, 0, -5)
			expect(ScrubRules.sideClean(offsets, toCamera)).to.equal(true)
			expect(ScrubRules.turnToShow(offsets, toCamera, #offsets)).never.to.equal(nil)
		end)
	end)
end
