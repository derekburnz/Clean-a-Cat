--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local ScrubRules = require(Shared:WaitForChild("ScrubRules"))
	local TurnSureRules = require(Shared:WaitForChild("TurnSureRules"))

	type Patch = TurnSureRules.Patch

	-- The camera stands in front of the cat, and his front is -Z (WashScreenRules.frontFrom).
	local CAMERA = Vector3.new(0, 2, -9)
	local DEGREES = math.pi / 180

	local function patch(offset: Vector3, low: boolean?): Patch
		return {
			offset = offset,
			blocked = false,
			low = low == true,
			look = 0,
			rubbed = math.huge,
			passed = false,
		}
	end

	-- A patch `radius` from his middle at `degrees` round from the front, `high` over his base.
	local function at(degrees: number, high: number?, radius: number?): Vector3
		local size = radius or 0.5
		return Vector3.new(
			math.sin(degrees * DEGREES) * size,
			high or 1.2,
			-math.cos(degrees * DEGREES) * size
		)
	end

	-- CFrame.Angles(0, yaw, 0) moves a direction at angle atan2(z, x) to that angle minus yaw (ScrubController.turnBy).
	local function turned(offset: Vector3, yaw: number): Vector3
		local size = math.sqrt(offset.X * offset.X + offset.Z * offset.Z)
		local angle = math.atan2(offset.Z, offset.X) - yaw
		return Vector3.new(math.cos(angle) * size, offset.Y, math.sin(angle) * size)
	end

	-- How far round from the front `offset` sits, 0 to 180 degrees.
	local function fromFront(offset: Vector3): number
		return math.abs(math.atan2(offset.X, -offset.Z)) / DEGREES
	end

	-- Butterscotch's sitting mud at tub size (assets/.../CleanACat_Cat_Butterscotch_Dirty_Sit, x 1.5): each
	-- patch's middle from his pivot, by its `_MudNN` number. Low ones sit under ScrubRules.LOW_BAND.
	local MUD: { Vector3 } = {
		Vector3.new(0.43, 1.51, -0.34),
		Vector3.new(-0.55, 1.87, -0.43),
		Vector3.new(0, 2.32, -0.78),
		Vector3.new(0.05, 1.99, -0.05),
		Vector3.new(-0.42, 1.63, 0.15),
		Vector3.new(0.57, 2.15, -0.72),
		Vector3.new(0, 0.97, -0.53),
		Vector3.new(-0.48, 0.92, -0.22),
		Vector3.new(-0.08, 1, 0.33),
		Vector3.new(0.49, 0.82, -0.22),
		Vector3.new(0.47, 1.18, 0.15),
		Vector3.new(-0.5, 0.36, 0.34),
		Vector3.new(0.07, 0.37, 0.53),
		Vector3.new(0.53, 0.28, 0.26),
		Vector3.new(-0.44, 0.27, -0.14),
		Vector3.new(0.44, 0.27, -0.14),
		Vector3.new(-0.24, 0.31, -0.52),
		Vector3.new(0.24, 0.25, -0.49),
		Vector3.new(-0.14, 0.71, -0.45),
		Vector3.new(0.14, 0.61, -0.43),
	}
	-- the patches each dirt level shows (DirtRules, with lowDirt)
	local LEVELS: { { number } } = {
		{ 1, 6, 7, 15, 16, 17, 18 },
		{ 1, 6, 7, 15, 16, 17, 18, 3, 10, 19 },
		{ 1, 6, 7, 15, 16, 17, 18, 3, 10, 19, 4, 5, 12, 20 },
		{ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20 },
	}

	local function mud(numbers: { number }): { Patch }
		local out: { Patch } = {}
		for _, number in numbers do
			local offset = MUD[number]
			table.insert(out, patch(offset, ScrubRules.isLow(offset, 0)))
		end
		return out
	end

	describe("TurnSureRules (turnSure, issue 4019)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, TurnSureRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[TurnSureRules.FLAG]).to.equal(true)
		end)

		it("never turns by nothing: mud left on both hind paws", function()
			-- Butterscotch's hind paws, 72 degrees either side of the front. The old rule turned to their middle,
			-- which points at the camera: a turn of zero, every second.
			local left = mud({ 15, 16 })
			local offsets = { left[1].offset, left[2].offset }
			expect(ScrubRules.sideClean(offsets, CAMERA)).to.equal(true)
			local old = ScrubRules.turnToShow(offsets, CAMERA, 2) :: number
			expect(math.abs(old) < 1 * DEGREES).to.equal(true)

			local view = TurnSureRules.read(left, CAMERA)
			expect(view.clean).to.equal(true)
			local yaw = TurnSureRules.turnFor(left, CAMERA, view) :: number
			expect(math.abs(yaw) >= ScrubRules.FACING_ANGLE).to.equal(true)
			-- and one of the paws is in front after it
			local best = math.min(
				fromFront(turned(left[1].offset, yaw)),
				fromFront(turned(left[2].offset, yaw))
			)
			expect(best < 1).to.equal(true)
		end)

		it("turns for plain mud on his back while only paw mud at the water line faces", function()
			-- a level 3 cat at 85%: a front paw under the water, the back of his head and his hip left
			local left = mud({ 17, 5, 12 })
			-- the old rule counts the paw as mud in view, so he never turned
			expect(ScrubRules.sideClean({ left[1].offset, left[2].offset, left[3].offset }, CAMERA)).to.equal(
				false
			)

			local state = TurnSureRules.newState()
			local what, yaw, view = TurnSureRules.look(left, CAMERA, state, 0, true)
			expect(view.facing[1]).to.equal(true)
			expect(view.holds[1]).to.equal(false)
			expect(view.prime[2]).to.equal(true)
			expect(view.prime[3]).to.equal(false) -- low mud is never what he turns away for
			expect(what).to.equal("turn")
			-- the turn brings the plain patch on the back of his head to the front
			expect(fromFront(turned(left[2].offset, yaw :: number)) < 1).to.equal(true)
		end)

		it("stays on low mud once no plain mud is left on another side", function()
			-- level 1 after the cheek, the brow and the bib: the two front paws face, the hind paws do not
			local left = mud({ 15, 16, 17, 18 })
			local state = TurnSureRules.newState()
			local what, _, view = TurnSureRules.look(left, CAMERA, state, 0, true)
			expect(what).to.equal(nil)
			expect(view.holds[3]).to.equal(true)
			expect(view.holds[4]).to.equal(true)
			expect(view.clean).to.equal(false)
		end)

		it("never turns under the sponge", function()
			local left = mud({ 17, 5 })
			left[1].rubbed = 0.4 -- the paw mud is being rubbed
			local what = TurnSureRules.look(left, CAMERA, TurnSureRules.newState(), 0.4, true)
			expect(what).to.equal(nil)
			left[1].rubbed = TurnSureRules.LEFT + 0.1 -- and left alone
			what = TurnSureRules.look(left, CAMERA, TurnSureRules.newState(), 1.6, true)
			expect(what).to.equal("turn")
		end)

		it("lets go of a patch rubbed nearly see-through and left", function()
			local faded = patch(at(0))
			local back = patch(at(170))
			faded.look = ScrubRules.WEAR_SEE_THROUGH
			faded.rubbed = 0.5
			local left = { faded, back }
			-- between two passes of the sponge it holds (turnWait's rule)
			expect(TurnSureRules.read(left, CAMERA).clean).to.equal(false)
			faded.rubbed = TurnSureRules.LEFT
			expect(TurnSureRules.read(left, CAMERA).clean).to.equal(true)
			-- a patch only just touched is still plain to see
			faded.look = ScrubRules.WEAR_FIRST
			expect(TurnSureRules.read(left, CAMERA).clean).to.equal(false)
			-- and a faded patch that is all the mud left holds: there is nothing else to show
			faded.look = ScrubRules.WEAR_SEE_THROUGH
			expect(TurnSureRules.read({ faded }, CAMERA).clean).to.equal(false)
		end)

		it("does not swing between two sides: mud shown and not rubbed is passed", function()
			local paw = patch(at(-25, 0.3), true)
			local back = patch(at(180))
			local left = { paw, back }
			expect(TurnSureRules.read(left, CAMERA).clean).to.equal(true)
			-- he showed the back, the player did not rub it (say the cat's body was in the sponge's way)
			expect(TurnSureRules.passes(true, math.huge, 3)).to.equal(true)
			expect(TurnSureRules.passes(true, 1, 3)).to.equal(false) -- rubbed in this view
			expect(TurnSureRules.passes(false, math.huge, 3)).to.equal(false) -- never on the camera's side
			back.passed = true
			local view = TurnSureRules.read(left, CAMERA)
			expect(view.anyPrime).to.equal(false)
			expect(view.holds[1]).to.equal(true)
			expect(view.clean).to.equal(false)
		end)

		it("turns to plain mud first, and to where the most of it shows", function()
			local left = {
				patch(at(-70, 0.3), true), -- a hind paw, the smallest turn away
				patch(at(160)),
				patch(at(-170)),
				patch(at(100)),
			}
			local view = TurnSureRules.read(left, CAMERA)
			expect(view.clean).to.equal(true)
			local yaw = TurnSureRules.turnFor(left, CAMERA, view) :: number
			-- both back patches end within SHOW of the camera
			expect(fromFront(turned(left[2].offset, yaw)) <= 40.01).to.equal(true)
			expect(fromFront(turned(left[3].offset, yaw)) <= 40.01).to.equal(true)
			-- nothing on another side: no turn to choose
			local front = { patch(at(10)), patch(at(-30)) }
			expect(TurnSureRules.turnFor(front, CAMERA, TurnSureRules.read(front, CAMERA))).to.equal(
				nil
			)
		end)

		it("mud out of the sponge's reach does not hold him", function()
			local bib = patch(at(0))
			bib.blocked = true
			local view = TurnSureRules.read({ bib }, CAMERA)
			expect(view.cone[1]).to.equal(true)
			expect(view.facing[1]).to.equal(false)
			expect(view.clean).to.equal(true)
			-- it is on the camera's side already, so he turns a quarter for another view, and after POP_AFTER
			-- such turns with no mud rubbed the rest comes off
			local state = TurnSureRules.newState()
			for _ = 1, TurnSureRules.POP_AFTER do
				local what, yaw = TurnSureRules.look({ bib }, CAMERA, state, 0, true)
				expect(what).to.equal("turn")
				expect(yaw).to.equal(ScrubRules.QUARTER_TURN)
			end
			expect((TurnSureRules.look({ bib }, CAMERA, state, 0, true))).to.equal("pop")
			-- a rub on mud starts the count again
			state = TurnSureRules.newState()
			for _ = 1, TurnSureRules.POP_AFTER do
				TurnSureRules.look({ bib }, CAMERA, state, 0, true)
			end
			TurnSureRules.rubbed(state)
			expect((TurnSureRules.look({ bib }, CAMERA, state, 0, true))).to.equal("turn")
		end)

		it("mud left alone stops holding him, but never before the first patch is off", function()
			local left = { patch(at(0)), patch(at(180)) }
			local state = TurnSureRules.newState()
			expect((TurnSureRules.look(left, CAMERA, state, 60, false))).to.equal(nil)
			expect((TurnSureRules.look(left, CAMERA, state, TurnSureRules.IDLE - 0.1, true))).to.equal(
				nil
			)
			expect((TurnSureRules.look(left, CAMERA, state, 0 / 0, true))).to.equal(nil)
			local what, yaw = TurnSureRules.look(left, CAMERA, state, TurnSureRules.IDLE, true)
			expect(what).to.equal("turn")
			expect(math.abs(math.abs(yaw :: number) - math.pi) < 0.01).to.equal(true)
			-- IDLE_TURNS at most with no mud rubbed, and it never pops the mud: waiting is not washing
			for _ = 2, TurnSureRules.IDLE_TURNS do
				expect((TurnSureRules.look(left, CAMERA, state, 99, true))).to.equal("turn")
			end
			expect((TurnSureRules.look(left, CAMERA, state, 99, true))).to.equal(nil)
			TurnSureRules.rubbed(state)
			expect((TurnSureRules.look(left, CAMERA, state, 99, true))).to.equal("turn")
			-- all the mud left is in front: he never turns by himself against the player
			local front = { patch(at(0)), patch(at(40)) }
			local idle = TurnSureRules.newState()
			expect((TurnSureRules.look(front, CAMERA, idle, 99, true))).to.equal(nil)
			expect(idle.idles).to.equal(0)
		end)

		it("no mud, or no camera side to tell: he stays", function()
			expect((TurnSureRules.look({}, CAMERA, TurnSureRules.newState(), 99, true))).to.equal(
				nil
			)
			local left = { patch(at(180)) }
			local view = TurnSureRules.read(left, Vector3.new(0, 5, 0))
			expect(view.clean).to.equal(false)
			expect(TurnSureRules.turnFor(left, Vector3.new(0, 5, 0), view)).to.equal(nil)
		end)

		-- A whole scrub of Butterscotch at each dirt level by a player who rubs only the mud they can see: plain
		-- mud on the side in view, and the low or faded mud only once he stays on it. Every look is one of the
		-- controller's (a second apart after a turn).
		it(
			"replay: every dirt level's scrub ends, with no turn of nothing and nothing popped",
			function()
				local rubbed = 0
				for level, numbers in LEVELS do
					local left = mud(numbers)
					local state = TurnSureRules.newState()
					local turns, steps = 0, 0
					while #left > 0 do
						steps += 1
						if steps > 200 then
							error(`level {level}: the scrub did not end, {#left} patches left`)
						end
						local what, yaw, view = TurnSureRules.look(left, CAMERA, state, 0, true)
						if what == "pop" then
							error(`level {level}: mud popped that the player could get at`)
						elseif what == "turn" then
							local by = yaw :: number
							if math.abs(by) < ScrubRules.FACING_ANGLE - 1e-6 then
								error(
									`level {level}: a turn of {by / DEGREES} degrees shows nothing new`
								)
							end
							turns += 1
							for index, one in left do
								one.passed = one.passed
									or TurnSureRules.passes(view.cone[index], one.rubbed, 1)
								one.offset = turned(one.offset, by)
							end
						else
							-- he stays: some mud holds him, and the player rubs one such patch off
							local pick: number? = nil
							for index in left do
								if view.holds[index] then
									pick = index
									break
								end
							end
							if pick == nil then
								error(`level {level}: he stays with no mud to rub in view`)
							end
							table.remove(left, pick :: number)
							rubbed += 1
							TurnSureRules.rubbed(state)
						end
					end
					-- a turn a patch at the very most, far fewer in practice
					if turns > #numbers then
						error(`level {level}: {turns} turns for {#numbers} patches`)
					end
				end
				expect(rubbed > 0).to.equal(true)
			end
		)

		it("replay: the paw mud at the water line comes after the plain mud", function()
			local left = mud(LEVELS[4])
			local state = TurnSureRules.newState()
			local plainLeft = 0
			for _, one in left do
				if not one.low then
					plainLeft += 1
				end
			end
			local steps = 0
			while #left > 0 and steps < 200 do
				steps += 1
				local what, yaw, view = TurnSureRules.look(left, CAMERA, state, 0, true)
				if what == "turn" then
					for index, one in left do
						one.passed = one.passed
							or TurnSureRules.passes(view.cone[index], one.rubbed, 1)
						one.offset = turned(one.offset, yaw :: number)
					end
				else
					local pick: number? = nil
					for index, one in left do
						-- the player takes plain mud in view before the mud under the water
						if
							view.holds[index] and (pick == nil or (not one.low and left[pick].low))
						then
							pick = index
						end
					end
					local index = pick :: number
					if left[index].low and plainLeft > 0 then
						-- low mud is rubbed while plain mud is left only when that plain mud was shown and
						-- passed over, or sits in view out of reach; here none is, so this must not happen
						error(`low mud held him with {plainLeft} plain patches left`)
					end
					if not left[index].low then
						plainLeft -= 1
					end
					table.remove(left, index)
					TurnSureRules.rubbed(state)
				end
			end
			expect(#left).to.equal(0)
		end)
	end)
end
