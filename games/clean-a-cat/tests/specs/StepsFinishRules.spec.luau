--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local StepsFinishRules = require(Shared:WaitForChild("StepsFinishRules"))
	local BrushPartsRules = require(Shared:WaitForChild("BrushPartsRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

	local PHONE = Vector2.new(749, 388) -- iPhone 14 game view in Studio (round 3 report)
	local DESKTOP = Vector2.new(1920, 1080)
	local TALL = Vector2.new(390, 750)

	local function cross(a: Vector3, b: Vector3): Vector3
		return Vector3.new(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X)
	end

	-- Where `point` lands on a screen `size` across, for a camera at `eye` looking at `look` with StepsFinishRules.FOV.
	local function project(
		eye: Vector3,
		look: Vector3,
		point: Vector3,
		size: Vector2
	): (Vector2, boolean)
		local forward = (look - eye).Unit
		local right = cross(forward, Vector3.yAxis).Unit
		local up = cross(right, forward)
		local p = point - eye
		local depth = p:Dot(forward)
		local half = math.tan(math.rad(StepsFinishRules.FOV) / 2)
		local x = p:Dot(right) / (depth * half * (size.X / size.Y))
		local y = -p:Dot(up) / (depth * half)
		return Vector2.new((x + 1) / 2 * size.X, (y + 1) / 2 * size.Y), depth > 0
	end

	-- Two front paws of a cat sitting at the origin facing +Z; three claws a paw.
	local function frontClaws(): { Vector3 }
		local tips = {}
		for _, side in { -0.22, 0.22 } do
			for _, dx in { -0.05, 0, 0.05 } do
				table.insert(tips, Vector3.new(side + dx, 0.15, 0.55))
			end
		end
		return tips
	end

	describe("StepsFinishRules (stepsFinish, issue 3163)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, StepsFinishRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[StepsFinishRules.FLAG]).to.equal(true)
		end)

		it("frames every claw in the middle band at phone, desktop and tall sizes", function()
			local body = Vector3.new(0, 0.6, 0)
			for _, wide in { Vector3.new(0, 3, 8), Vector3.new(6, 3, -6), Vector3.new(0, 3, -8) } do
				for _, size in { PHONE, DESKTOP, TALL } do
					local eye, look = StepsFinishRules.clawShot(frontClaws(), body, wide, size)
					expect(eye).to.be.ok()
					for _, tip in frontClaws() do
						local at, ahead = project(eye :: Vector3, look :: Vector3, tip, size)
						expect(ahead).to.equal(true)
						expect(StepsFinishRules.inBand(at, size)).to.equal(true)
					end
				end
			end
		end)

		it(
			"stands outside the cat, on the side its paws reach out to, even with the wide shot behind it",
			function()
				local body = Vector3.new(0, 0.6, 0)
				local eye = StepsFinishRules.clawShot(
					frontClaws(),
					body,
					Vector3.new(0, 3, -8),
					PHONE
				) :: Vector3
				expect(eye.Z > 0.55).to.equal(true) -- in front of the paws, not in the fur behind them
				local distance = (eye - Vector3.new(0, 0.15, 0.55)).Magnitude
				expect(distance >= StepsFinishRules.MIN_DISTANCE - 1e-3).to.equal(true)
				expect(eye.Y > 0.15).to.equal(true) -- looks down on the claws past the rim
			end
		)

		it("sets the claws a little above the middle, away from the thumbstick", function()
			local eye, look = StepsFinishRules.clawShot(
				frontClaws(),
				Vector3.new(0, 0.6, 0),
				Vector3.new(0, 3, 8),
				PHONE
			)
			local at = project(eye :: Vector3, look :: Vector3, Vector3.new(0, 0.15, 0.55), PHONE)
			expect(at.Y < PHONE.Y / 2).to.equal(true)
			expect(at.Y > PHONE.Y * 0.3).to.equal(true)
		end)

		it("backs off for claws spread wide, within its limits", function()
			local spread = { Vector3.new(-1.5, 0, 1), Vector3.new(1.5, 0, 1) }
			local near = StepsFinishRules.clawShot(
				frontClaws(),
				Vector3.zero,
				Vector3.new(0, 3, 8),
				PHONE
			) :: Vector3
			local far =
				StepsFinishRules.clawShot(spread, Vector3.zero, Vector3.new(0, 3, 8), PHONE) :: Vector3
			local nearD = (near - Vector3.new(0, 0.15, 0.55)).Magnitude
			local farD = (far - Vector3.new(0, 0, 1)).Magnitude
			expect(farD > nearD).to.equal(true)
			expect(farD <= StepsFinishRules.MAX_DISTANCE + 1e-3).to.equal(true)
		end)

		it("gives nothing for no claws or bad points", function()
			expect(StepsFinishRules.clawShot({}, Vector3.zero, Vector3.zAxis, PHONE)).to.equal(nil)
			local nan = Vector3.new(0 / 0, 0, 0)
			expect(StepsFinishRules.clawShot({ nan }, Vector3.zero, Vector3.zAxis, PHONE)).to.equal(
				nil
			)
		end)

		it("follows the claws only when they moved", function()
			local a = Vector3.new(0, 1, 2)
			expect(StepsFinishRules.reframe(a, Vector3.new(0, 1, 2.05))).to.equal(false)
			expect(StepsFinishRules.reframe(a, Vector3.new(0, 1, 2.5))).to.equal(true)
			expect(StepsFinishRules.reframe(nil, a)).to.equal(true)
			expect(StepsFinishRules.reframe(nil, nil)).to.equal(false)
		end)

		it("keeps the thumbstick and jump corners out of the band", function()
			expect(StepsFinishRules.inBand(Vector2.new(374, 194), PHONE)).to.equal(true)
			expect(StepsFinishRules.inBand(Vector2.new(80, 360), PHONE)).to.equal(false) -- round 3, wash 3
			expect(StepsFinishRules.inBand(Vector2.new(680, 330), PHONE)).to.equal(false)
			expect(StepsFinishRules.inBand(Vector2.new(374, 430), PHONE)).to.equal(false) -- below the screen
		end)

		it("taps at least as forgiving as before, more on big screens", function()
			expect(StepsFinishRules.tapRadius(PHONE)).to.be.near(62.08, 0.01)
			expect(StepsFinishRules.tapRadius(Vector2.new(300, 200))).to.equal(60)
			expect(StepsFinishRules.tapRadius(DESKTOP) > 150).to.equal(true)
			expect(StepsFinishRules.tapRadius(Vector2.new(0 / 0, 1))).to.equal(60)
		end)

		it("lets every honest stroke count once the parts left are out of reach", function()
			local STROKE = 2.5
			local state = BrushPartsRules.new({ "Head", "Body", "Tail", "Paws" }, 12, 0)
			-- Head and Body done by hand (8 of 12, the 67% stall in round 3)
			for _, part in { "Head", "Body" } do
				for _ = 1, state.per do
					local ready = BrushPartsRules.brush(state, part, STROKE, STROKE)
					expect(ready).to.equal(part)
					BrushPartsRules.stroke(state, part :: string)
				end
			end
			expect(state.count).to.equal(8)
			-- Tail and Paws out of view: each stroke's worth on the Head counts at once
			local reach = { Head = true, Body = true }
			for _ = 1, 4 do
				local ready = BrushPartsRules.brush(
					state,
					"Head",
					STROKE,
					STROKE,
					StepsFinishRules.help(false),
					reach
				)
				expect(ready).to.be.ok()
				BrushPartsRules.stroke(state, ready :: string)
			end
			expect(BrushPartsRules.finished(state)).to.equal(true)
		end)

		it(
			"helps at half pace while a part left is in view, and gives it to the part out of view first",
			function()
				local STROKE = 2.5
				local state = BrushPartsRules.new({ "Head", "Body", "Tail", "Paws" }, 12, 8)
				local reach = { Head = true, Body = true, Paws = true }
				local help = StepsFinishRules.help(true)
				expect(BrushPartsRules.brush(state, "Body", STROKE, STROKE, help, reach)).to.equal(
					nil
				)
				expect(BrushPartsRules.brush(state, "Body", STROKE, STROKE, help, reach)).to.equal(
					"Tail"
				)
			end
		)

		it("keeps the old backstop with the switch's numbers left out", function()
			local STROKE = 2.5
			local state = BrushPartsRules.new({ "Head", "Body", "Tail", "Paws" }, 12, 8)
			for _ = 1, BrushPartsRules.HELP_STROKES - 1 do
				expect(BrushPartsRules.brush(state, "Body", STROKE, STROKE)).to.equal(nil)
			end
			expect(BrushPartsRules.brush(state, "Body", STROKE, STROKE)).to.equal("Tail")
		end)
	end)
end
