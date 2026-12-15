--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CalmCamera = require(Client:WaitForChild("Effects"):WaitForChild("CalmCamera")) :: any
	local WashCamera = require(Client:WaitForChild("Effects"):WaitForChild("WashCamera")) :: any
	local WashGlide = require(Client:WaitForChild("Effects"):WaitForChild("WashGlide")) :: any
	local StepsFinishRules = require(Shared:WaitForChild("StepsFinishRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

	local PHONE = Vector2.new(749, 388) -- iPhone 14 game view in Studio (round 3 report)
	local DESKTOP = Vector2.new(1920, 1080)
	local TALL = Vector2.new(390, 750)

	local function cross(a: Vector3, b: Vector3): Vector3
		return Vector3.new(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X)
	end

	-- A camera at `eye` looking at `look`: the way it looks and its top, as CFrame.lookAt gives them.
	local function frame(eye: Vector3, look: Vector3): (Vector3, Vector3)
		local forward = (look - eye).Unit
		local right = cross(forward, Vector3.yAxis).Unit
		return forward, cross(right, forward)
	end

	-- Where `point` lands on a screen `size` across, for a camera at `eye` looking at `look` with the wash view's
	-- field of view.
	local function project(eye: Vector3, look: Vector3, point: Vector3, size: Vector2): Vector2
		local forward, up = frame(eye, look)
		local right = cross(forward, Vector3.yAxis).Unit
		local p = point - eye
		local depth = p:Dot(forward)
		local half = math.tan(math.rad(StepsFinishRules.FOV) / 2)
		local x = p:Dot(right) / (depth * half * (size.X / size.Y))
		local y = -p:Dot(up) / (depth * half)
		return Vector2.new((x + 1) / 2 * size.X, (y + 1) / 2 * size.Y)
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

	describe("calmCamera (issue 3181)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, CalmCamera.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CalmCamera.FLAG]).to.equal(true)
		end)
	end)

	describe("calmCamera turn timing", function()
		it("leaves a small turn at the glide's own length", function()
			expect(CalmCamera.SECONDS_MIN).to.be.near(WashGlide.SECONDS, 1e-6)
			expect(CalmCamera.secondsFor(0)).to.be.near(WashGlide.SECONDS, 1e-6)
			expect(CalmCamera.secondsFor(40)).to.be.near(WashGlide.SECONDS, 1e-6)
		end)

		it("gives the first wash's turn about 0.7 s (Sync, round 4)", function()
			local first = CalmCamera.secondsFor(137)
			expect(first >= 0.62 and first <= 0.75).to.equal(true)
			local big = CalmCamera.secondsFor(150)
			expect(big >= 0.68 and big <= 0.8).to.equal(true)
		end)

		it("never turns faster than about 220 degrees a second on average, at any angle", function()
			for turn = 5, 180, 5 do
				local seconds = CalmCamera.secondsFor(turn)
				expect(turn / seconds <= 220).to.equal(true)
				expect(seconds <= CalmCamera.SECONDS_MAX + 1e-6).to.equal(true)
				-- and is never quicker than the glide it replaces
				if turn > WashGlide.MAX_TURN then
					expect(seconds >= WashGlide.secondsFor(turn)).to.equal(true)
				else
					expect(seconds >= WashGlide.SECONDS - 1e-6).to.equal(true)
				end
			end
		end)

		it("grows with the turn and survives a bad number", function()
			local last = 0
			for turn = 0, 180, 10 do
				local seconds = CalmCamera.secondsFor(turn)
				expect(seconds >= last).to.equal(true)
				last = seconds
			end
			expect(CalmCamera.secondsFor(0 / 0)).to.be.near(CalmCamera.SECONDS_MIN, 1e-6)
			expect(CalmCamera.secondsFor(-90)).to.be.near(CalmCamera.secondsFor(90), 1e-6)
		end)

		it("keeps the veil's timing on the longer glide", function()
			local seconds = CalmCamera.secondsFor(137)
			expect(WashGlide.swapAt(nil, seconds)).to.be.near(seconds, 1e-6)
			expect(WashGlide.swapAt(0.5, seconds)).to.be.near(seconds / 2, 1e-6)
		end)
	end)

	describe("calmCamera swing travel", function()
		local cat = Vector3.new(100, 2, -40)

		it("adds up how far the view turns along a path", function()
			-- a quarter turn on the floor, at an even pace
			local quarter = CalmCamera.travel(function(k: number): Vector3
				local a = math.rad(90 * k)
				return Vector3.new(math.sin(a), 0, math.cos(a))
			end)
			expect(quarter).to.be.near(90, 1e-3)
			-- there and back is twice the way, though its ends look the same way
			local thereAndBack = CalmCamera.travel(function(k: number): Vector3
				local a = math.rad(60 * (1 - math.abs(2 * k - 1)))
				return Vector3.new(math.sin(a), 0, math.cos(a))
			end)
			expect(thereAndBack).to.be.near(120, 1e-3)
			expect(CalmCamera.travel(function(_k: number): Vector3
				return Vector3.new(0, 0, 1)
			end)).to.be.near(0, 1e-6)
		end)

		it("times the first wash's swing round the cat at a calm pace, every frame", function()
			-- the first wash: the player's camera behind the cat looking at the tub, the shot in front of his face
			local from = cat + Vector3.new(2, 6, -14)
			local fromLook = (cat + Vector3.new(1, -2, -6) - from).Unit
			local to = cat + Vector3.new(0, 1, 6.5)
			local toLook = (cat + Vector3.new(0, 0.3, 0) - to).Unit
			local fromAim = from + fromLook * (from - cat).Magnitude
			local toAim = to + toLook * (to - cat).Magnitude
			local function look(k: number): Vector3
				return WashCamera.orbitAim(fromAim, toAim, k)
					- WashCamera.orbitPoint(from, to, cat, k)
			end
			local turn = WashGlide.turn(fromLook, toLook)
			expect(turn > WashGlide.MAX_TURN).to.equal(true)
			local travel = CalmCamera.travel(look)
			expect(travel >= turn - 1).to.equal(true)
			local seconds = CalmCamera.secondsFor(math.max(travel, turn))
			expect(seconds >= 0.6).to.equal(true)
			-- frame by frame at 60 a second with the camera's own ease: the old swing peaked near 600 degrees a
			-- second here; the calm one stays under 400, and its last frame is no snap
			local frames = math.floor(seconds * 60)
			local peak, final = 0, 0
			local last = look(0)
			for i = 1, frames do
				local now = look(WashCamera.ease(i / frames))
				local step = WashGlide.turn(last, now)
				peak = math.max(peak, step)
				final = step
				last = now
			end
			expect(peak * 60 < 400).to.equal(true)
			expect(final < 1).to.equal(true)
			local old = WashGlide.secondsFor(turn)
			expect(seconds > old * 1.4).to.equal(true)
		end)
	end)

	describe("calmCamera steer", function()
		local at = Vector3.new(100, 4, -31)
		local look = Vector3.new(0, -0.2, -1).Unit

		it("steers to a shot framed again on the same spot", function()
			-- the cat's own shot: a stud or two off, a few degrees round
			local toLook = Vector3.new(0.12, -0.25, -1).Unit
			expect(CalmCamera.steers(at, look, at + Vector3.new(0.8, 0.4, 1.2), toLook)).to.equal(
				true
			)
			expect(CalmCamera.steers(at, look, at, look)).to.equal(true)
		end)

		it("does not steer to another station's shot or a view turned away", function()
			expect(CalmCamera.steers(at, look, at + Vector3.new(9, 0, 0), look)).to.equal(false)
			expect(CalmCamera.steers(at, look, at, Vector3.new(1, 0, 0))).to.equal(false)
			expect(CalmCamera.steers(at, look, at, Vector3.zero)).to.equal(false)
			expect(CalmCamera.steers(at, look, at + Vector3.new(0 / 0, 0, 0), look)).to.equal(false)
		end)

		it("is a short ease", function()
			expect(CalmCamera.STEER_SECONDS >= 0.2 and CalmCamera.STEER_SECONDS <= 0.5).to.equal(
				true
			)
		end)
	end)

	describe("calmCamera claw close-up", function()
		local body = Vector3.new(0, 0.6, 0)
		local mid = Vector3.new(0, 0.15, 0.55)

		local function calm(wide: Vector3, size: Vector2, heightOff: number?): (Vector3, Vector3)
			local eye, look = StepsFinishRules.clawShot(frontClaws(), body, wide, size)
			local forward, up = frame(eye :: Vector3, look :: Vector3)
			local stand, aim =
				CalmCamera.closeUp(eye :: Vector3, forward, up, mid.Y + (heightOff or 0))
			expect(stand).to.be.ok()
			expect(aim).to.be.ok()
			return stand :: Vector3, aim :: Vector3
		end

		it(
			"puts every claw in the middle third of the screen, clear of the bar and the controls",
			function()
				for _, wide in
					{ Vector3.new(0, 3, 8), Vector3.new(6, 3, -6), Vector3.new(0, 3, -8) }
				do
					for _, size in { PHONE, DESKTOP, TALL } do
						-- also when the paw it is told about sits a little higher or lower than the claws' middle
						for _, off in { 0, 0.2, -0.2 } do
							local stand, aim = calm(wide, size, off)
							for _, tip in frontClaws() do
								local on = project(stand, aim, tip, size)
								expect(on.Y > size.Y / 3 and on.Y < size.Y * 2 / 3).to.equal(true)
								expect(StepsFinishRules.inBand(on, size)).to.equal(true)
							end
						end
					end
				end
			end
		)

		it("sets the claws in the middle, lower than stepsFinish's shot under the bar", function()
			local wide = Vector3.new(0, 3, 8)
			local eye, look = StepsFinishRules.clawShot(frontClaws(), body, wide, PHONE)
			local before = project(eye :: Vector3, look :: Vector3, mid, PHONE)
			local stand, aim = calm(wide, PHONE)
			local after = project(stand, aim, mid, PHONE)
			expect(after.Y > before.Y).to.equal(true)
			expect(after.Y).to.be.near(PHONE.Y / 2, 2)
			expect(after.X).to.be.near(PHONE.X / 2, 2)
		end)

		it("stands a little higher on the same side, at the same distance", function()
			local wide = Vector3.new(0, 3, 8)
			local eye = StepsFinishRules.clawShot(frontClaws(), body, wide, PHONE) :: Vector3
			local stand = calm(wide, PHONE)
			expect(stand.Y > eye.Y).to.equal(true)
			expect((stand - mid).Magnitude).to.be.near((eye - mid).Magnitude, 1e-3)
			expect(stand.Z > mid.Z).to.equal(true) -- still in front of the paws, outside the cat
			expect(stand.X).to.be.near(eye.X, 1e-3)
			expect(CalmCamera.PITCH > StepsFinishRules.PITCH and CalmCamera.PITCH <= 50).to.equal(
				true
			)
		end)

		it("leaves a shot it cannot read as it is", function()
			-- looking level or up, a paw above the camera, a camera far away
			local level =
				CalmCamera.closeUp(Vector3.new(0, 1, 3), Vector3.new(0, 0, -1), Vector3.yAxis, 0.15)
			expect(level).to.equal(nil)
			local down = Vector3.new(0, -0.6, -0.8)
			local top = Vector3.new(0, 0.8, -0.6)
			expect(CalmCamera.closeUp(Vector3.new(0, 1, 3), down, top, 2)).to.equal(nil)
			expect(CalmCamera.closeUp(Vector3.new(0, 30, 3), down, top, 0.15)).to.equal(nil)
			expect(CalmCamera.closeUp(Vector3.new(0, 1, 3), Vector3.zero, top, 0.15)).to.equal(nil)
			expect(CalmCamera.closeUp(Vector3.new(0, 1, 3), down, top, 0 / 0)).to.equal(nil)
		end)
	end)
end
