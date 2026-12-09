--!strict
-- PhotoSpotRules (switch photoInView, issue 2412): the photo camera's tap box on the screen for every screen shape and
-- cat size, framed as Spa/WashView frames the wash view (WashScreenRules.frontDistance, frontLookUp, frontFrom). The
-- cloud runner has no CFrame, so frames here are stand-ins with the four fields the rules read.
return function()
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local PhotoSpotRules = require(game:GetService("ReplicatedStorage").Shared.PhotoSpotRules)
	local WashScreenRules = require(game:GetService("ReplicatedStorage").Shared.WashScreenRules)

	local FOV = 50 -- Effects/WashCamera's SCENE.fov
	local SEAT = Vector3.new(0, 1.5, 0) -- the tub's floor, the tub at the origin facing -Z
	local SPOT = Vector3.new(-4.5, 0, -1) -- ScrubController's PHOTO_SPOT
	local HIT = Vector3.new(2.2, 3.4, 2.2) -- ScrubController's PHOTO_HIT_SIZE
	local INSET = 58

	local SCREENS = {
		{ name = "phone", size = Vector2.new(844, 390) },
		{ name = "small phone", size = Vector2.new(667, 375) },
		{ name = "Galaxy A06", size = Vector2.new(705, 338) },
		{ name = "desktop", size = Vector2.new(1280, 720) },
		{ name = "console", size = Vector2.new(1920, 1080) },
		{ name = "iPad 4:3", size = Vector2.new(1024, 768) },
		{ name = "iPad Pro", size = Vector2.new(1366, 1024) },
		{ name = "iPad mini", size = Vector2.new(1133, 744) },
		{ name = "16:10 tablet", size = Vector2.new(1280, 800) },
		{ name = "Fire 7", size = Vector2.new(1024, 600) },
	}
	local CATS = {
		{ name = "small", size = Vector3.new(1.5, 2.1, 1.6) },
		{ name = "usual", size = Vector3.new(2.1, 3.0, 2.3) },
		{ name = "big", size = Vector3.new(2.9, 4.2, 3.2) },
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

	-- The wash view's resting shot on a cat of box `size` sitting in the tub, and his box (a frame at his middle)
	local function shot(size: Vector3): (CFrame, CFrame)
		local middle = SEAT + Vector3.new(0, size.Y / 2, 0)
		local distance = WashScreenRules.frontDistance(size.Y, FOV)
		local look = middle + Vector3.new(0, WashScreenRules.frontLookUp(distance, FOV), 0)
		local from = WashScreenRules.frontFrom(
			look,
			Vector3.new(0, 0, -1),
			distance,
			middle.Y + size.Y * 0.3
		)
		return frame(from, look - from), frame(middle, Vector3.new(0, 0, -1))
	end

	describe("PhotoSpotRules", function()
		it("ships behind a switch that starts off", function()
			expect(PhotoSpotRules.FLAG).to.equal("photoInView")
			expect(table.find(LiveFlags.KEYS, PhotoSpotRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[PhotoSpotRules.FLAG]).to.equal(true)
		end)

		it("projects as Roblox does: the look's middle at the screen's middle", function()
			local eye = frame(Vector3.new(0, 0, 10), Vector3.new(0, 0, -1))
			local screen = Vector2.new(1000, 500)
			local at, depth = PhotoSpotRules.project(eye, FOV, screen, Vector3.zero)
			expect(at.X).to.be.near(500, 1e-6)
			expect(at.Y).to.be.near(250, 1e-6)
			expect(depth).to.be.near(10, 1e-6)
			-- a point at the top of the field of view sits on the screen's top edge, one to the right on the right
			local top = PhotoSpotRules.project(
				eye,
				FOV,
				screen,
				Vector3.new(0, 10 * math.tan(math.rad(FOV / 2)), 0)
			)
			expect(top.Y).to.be.near(0, 1e-6)
			expect(PhotoSpotRules.project(eye, FOV, screen, Vector3.new(1, 0, 0)).X > 500).to.equal(
				true
			)
			-- behind the eye: no rectangle
			expect(PhotoSpotRules.rectOf(eye, FOV, screen, Vector3.new(0, 0, 12), TUB, Vector3.one)).to.equal(
				nil
			)
		end)

		it("keeps the old spot when the whole tap box is already on the screen", function()
			-- the big cat brings the view far enough out that the old spot shows on every screen
			local eye, cat = shot(CATS[3].size)
			for _, screen in SCREENS do
				local foot = PhotoSpotRules.place(
					TUB,
					SPOT,
					HIT,
					eye,
					FOV,
					screen.size,
					INSET,
					cat,
					CATS[3].size
				)
				expect((foot - SPOT).Magnitude).to.be.near(0, 1e-6)
			end
		end)

		it("used to stand off the screen with a small cat on the 4:3 and 16:10 tablets", function()
			local eye = shot(CATS[1].size)
			for _, size in { Vector2.new(1024, 768), Vector2.new(1280, 800) } do
				local rect = PhotoSpotRules.hitRect(TUB, SPOT, HIT, eye, FOV, size)
				expect(rect).to.be.ok()
				expect(PhotoSpotRules.fits(rect :: PhotoSpotRules.Rect, size, INSET)).to.equal(
					false
				)
			end
		end)

		it(
			"stands the whole tap box on the screen, beside the tub and the cat, on every screen and cat",
			function()
				for _, entry in CATS do
					local size = entry.size
					local eye, cat = shot(size)
					for _, screen in SCREENS do
						local viewport = screen.size
						local foot = PhotoSpotRules.place(
							TUB,
							SPOT,
							HIT,
							eye,
							FOV,
							viewport,
							INSET,
							cat,
							size
						)
						local where = entry.name .. " cat on the " .. screen.name
						local rect = PhotoSpotRules.hitRect(TUB, foot, HIT, eye, FOV, viewport)
						if rect == nil or not PhotoSpotRules.fits(rect, viewport, INSET) then
							error(where .. ": the camera's tap box is off the screen", 0)
						end
						local catRect =
							PhotoSpotRules.rectOf(eye, FOV, viewport, cat.Position, cat, size)
						if
							catRect == nil
							or not PhotoSpotRules.sideBySide(rect :: PhotoSpotRules.Rect, catRect)
						then
							error(where .. ": the camera stands in front of the cat", 0)
						end
						-- on the floor, out of the tub, not far from the old spot, and on its side of the tub
						expect(foot.Y).to.be.near(0, 1e-6)
						expect(Vector3.new(foot.X, 0, foot.Z).Magnitude >= PhotoSpotRules.CLEAR).to.equal(
							true
						)
						expect((foot - SPOT).Magnitude <= PhotoSpotRules.REACH + 1e-6).to.equal(
							true
						)
						expect(foot.X < 0).to.equal(true)
					end
				end
			end
		)

		it(
			"follows the tub: a turned tub somewhere else gives the same spot in its own frame",
			function()
				local size = CATS[1].size
				local eye, cat = shot(size)
				local viewport = Vector2.new(1024, 768)
				local here =
					PhotoSpotRules.place(TUB, SPOT, HIT, eye, FOV, viewport, INSET, cat, size)
				-- the tub 40 studs away and turned a quarter: X goes to Z
				local origin = Vector3.new(40, 3, -25)
				local function turn(v: Vector3): Vector3
					return Vector3.new(-v.Z, v.Y, v.X)
				end
				local function moved(f: CFrame): CFrame
					return {
						Position = origin + turn(f.Position),
						LookVector = turn(f.LookVector),
						RightVector = turn(f.RightVector),
						UpVector = turn(f.UpVector),
					} :: any
				end
				local there = PhotoSpotRules.place(
					moved(TUB),
					SPOT,
					HIT,
					moved(eye),
					FOV,
					viewport,
					INSET,
					moved(cat),
					size
				)
				expect((there - (origin + turn(here))).Magnitude).to.be.near(0, 1e-3)
			end
		)

		it("takes the spot that leaves the least off the screen when none fits", function()
			local size = CATS[1].size
			local eye, cat = shot(size)
			local thin = Vector2.new(200, 800) -- narrower than any device
			local foot = PhotoSpotRules.place(TUB, SPOT, HIT, eye, FOV, thin, INSET, cat, size)
			local old = PhotoSpotRules.hitRect(TUB, SPOT, HIT, eye, FOV, thin)
			local new = PhotoSpotRules.hitRect(TUB, foot, HIT, eye, FOV, thin)
			expect(new).to.be.ok()
			local before = if old then PhotoSpotRules.overflow(old, thin, INSET) else math.huge
			expect(PhotoSpotRules.overflow(new :: PhotoSpotRules.Rect, thin, INSET) <= before).to.equal(
				true
			)
		end)
	end)
end
