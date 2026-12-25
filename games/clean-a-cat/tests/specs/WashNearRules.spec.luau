--!strict
-- WashNearRules (switch washNear, issue 4629): on every phone screen and for every size the game's cats have, the cat
-- is larger than before with his head no higher, the table's outer stand and the photo camera's body are on the
-- screen, and the camera stands beside the tub. The cloud runner has no CFrame, so frames here are stand-ins with the
-- four fields the rules read (as in PhotoSpotRules.spec).
return function()
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local PhotoSpotRules = require(game:GetService("ReplicatedStorage").Shared.PhotoSpotRules)
	local WashNearRules = require(game:GetService("ReplicatedStorage").Shared.WashNearRules)
	local WashScreenRules = require(game:GetService("ReplicatedStorage").Shared.WashScreenRules)

	local FOV = 50 -- Effects/WashCamera's SCENE.fov
	local SEAT = 1.5 -- the tub's floor, the tub at the origin facing -Z: the screen's left is +X
	local SPOT = Vector3.new(4.5, 0, -1) -- ScrubController's photoSpot with toolTableRight
	local EYES = 1.82 -- over the seat, on every sitting cat at the tub's scale
	-- the boxes of the game's sitting cats at the tub's scale (1.5): 2.78 on half of them, 3.51 the tallest
	local HEIGHTS = { 2.78, 2.94, 3.0, 3.14, 3.25, 3.43, 3.51 }
	local BOW = Vector3.new(1, 1, 0.4) -- a bow or a tool on its stand
	local PHONES = {
		Vector2.new(844, 390),
		Vector2.new(896, 414),
		Vector2.new(932, 430),
		Vector2.new(956, 440),
		Vector2.new(780, 360),
		Vector2.new(705, 338),
		Vector2.new(667, 375),
		Vector2.new(640, 360),
		Vector2.new(568, 320),
	}

	-- a x b (the cloud runner's Vector3 has no Cross)
	local function cross(a: Vector3, b: Vector3): Vector3
		return Vector3.new(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X)
	end

	-- A frame at `at` looking along `look` with the world up (CFrame.lookAt's axes)
	local function frame(at: Vector3, look: Vector3): CFrame
		local f = look.Unit
		local right = cross(f, Vector3.new(0, 1, 0)).Unit
		return {
			Position = at,
			LookVector = f,
			RightVector = right,
			UpVector = cross(right, f),
		} :: any
	end
	local TUB = frame(Vector3.zero, Vector3.new(0, 0, -1))

	-- The shot Spa/WashView takes of a cat `height` tall at `fill`, slid `pan` studs right.
	local function shot(height: number, fill: number?, viewport: Vector2): CFrame
		local distance = WashScreenRules.frontDistance(height, FOV, fill)
		local up = WashScreenRules.frontLookUp(
			distance,
			FOV,
			if fill then WashNearRules.drop(fill) else nil
		)
		local look = Vector3.new(0, SEAT + height / 2 + up, 0)
		local from =
			WashScreenRules.frontFrom(look, Vector3.new(0, 0, -1), distance, SEAT + EYES)
		local pan = if fill then WashNearRules.pan(math.abs(from.Z), FOV, viewport) else 0
		return frame(from - Vector3.new(pan, 0, 0), look - from)
	end

	local function each(check: (string, number, number, Vector2, CFrame) -> ())
		local checked = 0
		for _, viewport in PHONES do
			for _, height in HEIGHTS do
				local fill = WashNearRules.fill(height, FOV, viewport)
				local name = `{viewport.X} x {viewport.Y}, a {height} stud cat`
				if fill == nil then
					error(`{name}: no closer than before`)
				end
				check(name, height, fill, viewport, shot(height, fill, viewport))
				checked += 1
			end
		end
		expect(checked).to.equal(#PHONES * #HEIGHTS)
	end

	describe("WashNearRules", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, WashNearRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[WashNearRules.FLAG]).to.equal(true)
		end)

		it("is for phones held sideways only", function()
			for _, viewport in PHONES do
				expect(WashNearRules.phone(true, viewport)).to.equal(true)
				expect(WashNearRules.phone(false, viewport)).to.equal(false)
			end
			expect(WashNearRules.phone(true, Vector2.new(1024, 600))).to.equal(false)
			expect(WashNearRules.phone(true, Vector2.new(1180, 820))).to.equal(false)
			expect(WashNearRules.phone(true, Vector2.new(390, 844))).to.equal(false)
		end)

		it("shows every cat larger, his head no higher than before", function()
			each(function(name, height, fill, viewport, eye)
				if fill < 0.375 or fill > WashNearRules.FILL + 1e-6 then
					error(`{name}: fills {fill}`)
				end
				local top = Vector3.new(0, SEAT + height, 0)
				local was = PhotoSpotRules.project(shot(height, nil, viewport), FOV, viewport, top)
				local now = PhotoSpotRules.project(eye, FOV, viewport, top)
				local low = PhotoSpotRules.project(eye, FOV, viewport, Vector3.new(0, SEAT, 0))
				if now.Y < was.Y - 0.01 * viewport.Y then
					error(`{name}: his head went up from {was.Y} to {now.Y}`)
				end
				if low.Y > 0.86 * viewport.Y then
					error(`{name}: his paws are at {low.Y}`)
				end
			end)
			expect(WashNearRules.fill(3, FOV, Vector2.new(844, 390))).to.be.near(0.45, 1e-6)
		end)

		it("keeps the bow or tool on every stand of the table on the screen", function()
			each(function(name, _, _, viewport, eye)
				for _, stand in { -1.25, 0, 1.25 } do
					-- the table turned 30 degrees, its outer end nearer the camera (Spa/BowTable standRight)
					local at = Vector3.new(
						-(4.4 + stand * math.cos(math.rad(30))),
						2.7,
						-(0.6 + stand * math.sin(math.rad(30)))
					)
					local rect = PhotoSpotRules.rectOf(eye, FOV, viewport, at, TUB, BOW)
					if rect == nil or rect.x2 > viewport.X or rect.y2 > viewport.Y then
						error(`{name}: the stand at {stand} is off the screen`)
					end
				end
			end)
		end)

		it("stands the photo camera beside the tub with its body on the screen", function()
			each(function(name, _, _, viewport, eye)
				local foot = WashNearRules.photoSpot(TUB, SPOT, eye, FOV, viewport)
				if foot == nil then
					error(`{name}: no spot for the photo camera`)
				end
				-- beside the tub's rim (3.03 to the side), never back behind its foam
				if math.abs(foot.X) < 4.29 or foot.Z > 1 then
					error(`{name}: the camera stands at {foot.X}, {foot.Z}`)
				end
				local rect = WashNearRules.bodyRect(TUB, foot, eye, FOV, viewport)
				if rect == nil or rect.x1 < 0 or rect.y1 < 58 or rect.y2 > viewport.Y then
					error(`{name}: the camera's body is not all on the screen`)
				end
			end)
		end)

		it("keeps the old view on a screen with no room beside the cat", function()
			expect(WashNearRules.fill(2.78, FOV, Vector2.new(480, 400))).to.equal(nil)
		end)

		it("finds no spot when the camera's side is out of view", function()
			local eye = frame(Vector3.new(-30, 3, -7), Vector3.new(0, 0, 1))
			local spot = WashNearRules.photoSpot(TUB, SPOT, eye, FOV, Vector2.new(667, 375))
			expect(spot).to.equal(nil)
		end)
	end)
end
