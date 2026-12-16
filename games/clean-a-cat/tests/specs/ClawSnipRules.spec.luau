--!strict
return function()
	local ClawSnipRules = require(game:GetService("ReplicatedStorage").Shared.ClawSnipRules)

	describe("ClawSnipRules.nearest", function()
		local points = { Vector2.new(100, 100), Vector2.new(160, 100), Vector2.new(400, 300) }

		it("picks the claw under the tap", function()
			local index =
				ClawSnipRules.nearest(points, Vector2.new(150, 104), ClawSnipRules.TAP_RADIUS)
			expect(index).to.equal(2)
		end)

		it(
			"misses when no claw is within the radius, but still names the nearest for the wobble",
			function()
				local hit =
					ClawSnipRules.nearest(points, Vector2.new(250, 200), ClawSnipRules.TAP_RADIUS)
				expect(hit).to.equal(nil)
				local near, distance = ClawSnipRules.nearest(points, Vector2.new(250, 200))
				expect(near).to.equal(2)
				expect(distance > ClawSnipRules.TAP_RADIUS).to.equal(true)
			end
		)

		it("finds nothing with no claws left", function()
			expect(ClawSnipRules.nearest({}, Vector2.new(0, 0))).to.equal(nil)
		end)
	end)

	describe("ClawSnipRules.closeAim", function()
		it("looks a little above the claw tips, straight up", function()
			local aim = ClawSnipRules.closeAim(Vector3.new(3, 1, -2))
			expect(aim.X).to.be.near(3, 1e-6)
			expect(aim.Y).to.be.near(1 + ClawSnipRules.CLOSE_AIM_UP, 1e-6)
			expect(aim.Z).to.be.near(-2, 1e-6)
			expect(ClawSnipRules.CLOSE_AIM_UP > 0).to.equal(true)
		end)
	end)

	describe("ClawSnipRules.closeEye", function()
		it("stands in front of the paw on the wide shot's side, a little above", function()
			local eye = ClawSnipRules.closeEye(Vector3.new(0, 2, 0), Vector3.new(0, 5, 20))
			expect(eye.X).to.be.near(0, 1e-6)
			expect(eye.Z).to.be.near(ClawSnipRules.CLOSE_DISTANCE, 1e-6)
			expect(eye.Y).to.be.near(2 + ClawSnipRules.CLOSE_LIFT, 1e-6)
		end)

		it("looks from +Z when the wide shot is straight above", function()
			local eye = ClawSnipRules.closeEye(Vector3.new(1, 0, 1), Vector3.new(1, 9, 1))
			expect(eye.Z).to.be.near(1 + ClawSnipRules.CLOSE_DISTANCE, 1e-6)
		end)
	end)

	describe("the claw step made plain (clawClear, issue 1512)", function()
		it("draws a tighter ring with clawRingSmall that still holds every claw tip", function()
			local big = ClawSnipRules.ringAcross(0.128)
			local small = ClawSnipRules.ringAcross(0.128, true)
			expect(small).to.be.near(2 * (0.128 + ClawSnipRules.SMALL_MARGIN), 1e-6)
			expect(small / 2 > 0.128).to.equal(true)
			expect(small / big < 0.6).to.equal(true)
			expect(ClawSnipRules.ringAcross(0, true)).to.equal(ClawSnipRules.SMALL_LEAST)
			expect(ClawSnipRules.ringAcross(0 / 0, true)).to.equal(ClawSnipRules.SMALL_LEAST)
		end)

		it("sizes the ring in the world round the outermost claw, never under the least", function()
			-- the sit cats: four claws, the outer tips 0.128 studs from the paw's middle at tub scale
			local across = ClawSnipRules.ringAcross(0.128)
			expect(across).to.be.near(2 * (0.128 + ClawSnipRules.RING_MARGIN), 1e-6)
			expect(across / 2 > 0.128).to.equal(true)
			expect(ClawSnipRules.ringAcross(0)).to.equal(ClawSnipRules.RING_LEAST)
			expect(ClawSnipRules.ringAcross(-3)).to.equal(ClawSnipRules.RING_LEAST)
			expect(ClawSnipRules.ringAcross(0 / 0)).to.equal(ClawSnipRules.RING_LEAST)
		end)

		it(
			"lands a click on an outer claw on a big screen, which the paw's middle alone missed",
			function()
				-- 1440p: the outer claw is 78 px from the paw's middle, past TAP_RADIUS, and the ring is 181 px
				local outer = Vector2.new(1000 + 78, 600)
				local middle = Vector2.new(1000, 600)
				local tap = outer + Vector2.new(6, 3)
				expect((tap - middle).Magnitude > ClawSnipRules.TAP_RADIUS).to.equal(true)
				expect(ClawSnipRules.lands((tap - outer).Magnitude, (tap - middle).Magnitude, 181)).to.equal(
					true
				)
			end
		)

		it("lands anywhere inside the ring, and near a claw outside it on a small phone", function()
			expect(ClawSnipRules.lands(140, 150, 181)).to.equal(true) -- in the ring, far from every claw
			expect(ClawSnipRules.lands(ClawSnipRules.TAP_RADIUS, 75, 49)).to.equal(true) -- phone: out of the ring
		end)

		it("misses outside the ring and far from every claw", function()
			expect(ClawSnipRules.lands(ClawSnipRules.TAP_RADIUS + 1, 182, 181)).to.equal(false)
			expect(ClawSnipRules.lands(0 / 0, 10, 181)).to.equal(false)
			expect(ClawSnipRules.lands(10, 0 / 0, 181)).to.equal(false)
			expect(ClawSnipRules.lands(10, 10, 0 / 0)).to.equal(false)
		end)

		it(
			"hides the tub's water, foam, bubbles and stream for the close-up, and the tub's effects",
			function()
				local tub = "CleanACat_Station_Tub"
				for _, ending in { "_Water", "_Foam", "_Bubbles", "_Stream" } do
					expect(ClawSnipRules.hidesForCloseUp(tub .. ending, tub .. ending)).to.equal(
						true
					)
				end
				expect(ClawSnipRules.hidesForCloseUp(tub, "CleanACat_Fx_TubRipple")).to.equal(true)
			end
		)

		it("never hides the tub itself or a cat", function()
			expect(ClawSnipRules.hidesForCloseUp("CleanACat_Station_Tub", "CleanACat_Station_Tub")).to.equal(
				false
			)
			expect(ClawSnipRules.hidesForCloseUp("CleanACat_Station_Tub_Rim", "Part")).to.equal(
				false
			)
			expect(
				ClawSnipRules.hidesForCloseUp(
					"CleanACat_Cat_Seafoam_Dirty_Sit_LegF1",
					"CleanACat_Cat_Seafoam_Dirty_Sit_Claw01"
				)
			).to.equal(false)
			expect(ClawSnipRules.hidesForCloseUp("", "")).to.equal(false)
		end)

		it("has its own switch", function()
			expect(ClawSnipRules.CLEAR_FLAG).to.equal("clawClear")
			expect(ClawSnipRules.CLEAR_FLAG ~= ClawSnipRules.FLAG).to.equal(true)
		end)
	end)

	describe("ClawSnipRules.hintDue", function()
		it("waits HINT_AFTER seconds", function()
			expect(ClawSnipRules.hintDue(ClawSnipRules.HINT_AFTER - 0.1)).to.equal(false)
			expect(ClawSnipRules.hintDue(ClawSnipRules.HINT_AFTER)).to.equal(true)
			expect(ClawSnipRules.hintDue(0 / 0)).to.equal(false)
		end)
	end)

	describe("ClawSnipRules.clipper (clipperSoft, issue 1732)", function()
		local function on(_flag: string): boolean
			return true
		end
		local function off(_flag: string): boolean
			return false
		end
		local function has(_name: string): boolean
			return true
		end
		local function hasNot(_name: string): boolean
			return false
		end

		it("ships behind its switch, off by default", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			expect(LiveFlags.OFF_BY_DEFAULT[ClawSnipRules.SOFT_FLAG]).to.equal(true)
		end)

		it("shows the small trimmer only with the switch on and its model in the game", function()
			expect(ClawSnipRules.clipper(on, has)).to.equal("CleanACat_Tool_ClipperSoft")
			expect(ClawSnipRules.clipper(on, hasNot)).to.equal("CleanACat_Tool_Clipper")
			expect(ClawSnipRules.clipper(off, has)).to.equal("CleanACat_Tool_Clipper")
			expect(ClawSnipRules.clipper(off, hasNot)).to.equal("CleanACat_Tool_Clipper")
		end)

		it("asks only about its own switch and model", function()
			local asked: { string } = {}
			ClawSnipRules.clipper(function(flag: string): boolean
				table.insert(asked, flag)
				return true
			end, function(name: string): boolean
				table.insert(asked, name)
				return true
			end)
			expect(asked[1]).to.equal("clipperSoft")
			expect(asked[2]).to.equal("CleanACat_Tool_ClipperSoft")
			expect(#asked).to.equal(2)
		end)

		it(
			"holds the clipper a little toward the camera, in front of the paw (issue 1935)",
			function()
				local tip = Vector3.new(4, 2, -3)
				local eye = Vector3.new(4, 3.2, -1.4) -- about the close-up's distance
				local held = ClawSnipRules.held(tip, eye)
				-- on the line from the claw to the camera, NEAR studs along it: the same place on screen
				expect((held - tip).Magnitude).to.be.near(ClawSnipRules.NEAR, 1e-6)
				expect((held - tip).Unit:Dot((eye - tip).Unit)).to.be.near(1, 1e-6)
				-- far enough to clear a paw, never as far as the close-up camera stands
				expect(ClawSnipRules.NEAR >= 0.3).to.equal(true)
				expect(ClawSnipRules.NEAR < ClawSnipRules.CLOSE_DISTANCE / 2).to.equal(true)
				-- a camera right on the paw: half the way at most; no camera distance at all: the tip itself
				local close = ClawSnipRules.held(tip, tip + Vector3.new(0, 0.2, 0))
				expect((close - tip).Magnitude).to.be.near(0.1, 1e-6)
				expect(ClawSnipRules.held(tip, tip)).to.equal(tip)
			end
		)
	end)

	describe("ClawSnipRules.waterSeeThrough (blueWater, issue 2800)", function()
		it("keeps the asked see-through with the switch off", function()
			expect(ClawSnipRules.waterSeeThrough(0.82, false)).to.equal(0.82)
			expect(ClawSnipRules.waterSeeThrough(0.7, false)).to.equal(0.7)
		end)

		it("caps it at BLUE_WATER with the switch on, so the water stays blue", function()
			expect(ClawSnipRules.waterSeeThrough(0.82, true)).to.equal(ClawSnipRules.BLUE_WATER)
			expect(ClawSnipRules.waterSeeThrough(0.7, true)).to.equal(ClawSnipRules.BLUE_WATER)
			expect(ClawSnipRules.waterSeeThrough(0, true)).to.equal(0)
			expect(ClawSnipRules.BLUE_WATER < 0.5).to.equal(true)
		end)
	end)

	describe("ClawSnipRules.waterFor (clawWater, issue 3224)", function()
		it("changes nothing with the switch off", function()
			expect(ClawSnipRules.waterFor(0.82, true, false)).to.equal(ClawSnipRules.BLUE_WATER)
			expect(ClawSnipRules.waterFor(0.82, false, false)).to.equal(0.82)
			expect(ClawSnipRules.waterFor(0.7, true, false)).to.equal(ClawSnipRules.BLUE_WATER)
		end)

		it("lets the claw close-up's water go to a light tint, past the blue cap", function()
			expect(ClawSnipRules.waterFor(ClawSnipRules.CLIP_WATER, true, true)).to.equal(
				ClawSnipRules.CLAW_WATER
			)
			expect(ClawSnipRules.waterFor(ClawSnipRules.CLIP_WATER, false, true)).to.equal(
				ClawSnipRules.CLAW_WATER
			)
			expect(ClawSnipRules.CLAW_WATER > ClawSnipRules.BLUE_WATER).to.equal(true)
			-- still a tint: the cat sits in water, not in an empty tub
			expect(ClawSnipRules.CLAW_WATER < 1).to.equal(true)
		end)

		it("keeps the blue cap on every other step's ask", function()
			expect(ClawSnipRules.waterFor(0.7, true, true)).to.equal(ClawSnipRules.BLUE_WATER)
			expect(ClawSnipRules.waterFor(0.7, false, true)).to.equal(0.7)
			expect(ClawSnipRules.waterFor(0, true, true)).to.equal(0)
		end)

		it(
			"clawPick (issue 3324): the close-up's water is a faint tint, other steps keep theirs",
			function()
				local LiveFlags =
					require(game:GetService("ReplicatedStorage").Shared.LiveFlags) :: any
				expect(LiveFlags.OFF_BY_DEFAULT[ClawSnipRules.PICK_FLAG]).to.equal(true)
				expect(LiveFlags.OFF_BY_DEFAULT.clawTap).to.equal(true) -- (issue 3354) a tap each, no slide
				local clip = ClawSnipRules.CLIP_WATER
				expect(ClawSnipRules.pickWater(clip, 0.4, true)).to.equal(ClawSnipRules.PICK_WATER)
				expect(ClawSnipRules.pickWater(clip, 0.85, true)).to.equal(ClawSnipRules.PICK_WATER)
				expect(ClawSnipRules.pickWater(clip, 1, true)).to.equal(1) -- clawClear's hidden water stays hidden
				expect(ClawSnipRules.pickWater(clip, 0.4, false)).to.equal(0.4)
				expect(ClawSnipRules.pickWater(0.7, 0.4, true)).to.equal(0.4) -- the scrub's low mud keeps the blue
				expect(ClawSnipRules.PICK_WATER > ClawSnipRules.CLAW_WATER).to.equal(true)
				expect(ClawSnipRules.PICK_WATER < 1).to.equal(true) -- he still sits in water
			end
		)
	end)
end
