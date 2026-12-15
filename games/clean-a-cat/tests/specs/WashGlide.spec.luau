--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local WashGlide = require(Client:WaitForChild("Effects"):WaitForChild("WashGlide")) :: any
	local WashCamera = require(Client:WaitForChild("Effects"):WaitForChild("WashCamera")) :: any
	local WashScreenRules = require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("WashScreenRules")
	) :: any

	local spot = Vector3.new(100, 0, -40)
	local ahead = Vector3.new(0, 0, 1)

	describe("WashGlide timing (issue 3147)", function()
		it("is a short ease, with a veil that rises and falls inside it", function()
			expect(WashGlide.SECONDS >= 0.25 and WashGlide.SECONDS <= 0.5).to.equal(true)
			expect(WashGlide.VEIL_IN < WashGlide.SECONDS).to.equal(true)
			expect(WashGlide.VEIL_OUT <= WashGlide.SECONDS).to.equal(true)
			expect(WashGlide.MAX_TURN <= 120).to.equal(true)
		end)

		it("inverts the camera's ease", function()
			for _, k in { 0, 0.1, 0.5, 0.8, 1 } do
				local t = WashGlide.timeFor(k)
				expect(WashCamera.progress(t, false, WashGlide.SECONDS)).to.be.near(k, 1e-6)
			end
		end)

		it("swaps no sooner than the veil is full and no later than the camera arrives", function()
			expect(WashGlide.swapAt(0)).to.equal(WashGlide.VEIL_IN)
			expect(WashGlide.swapAt(1)).to.be.near(WashGlide.SECONDS, 1e-6)
			expect(WashGlide.swapAt(nil)).to.be.near(WashGlide.SECONDS, 1e-6)
			local mid = WashGlide.swapAt(0.6)
			expect(mid > WashGlide.VEIL_IN and mid < WashGlide.SECONDS).to.equal(true)
		end)

		it("fades the veil in over VEIL_IN and is full at its time", function()
			local at = 0.3
			expect(WashGlide.veilShade(0, at)).to.equal(1)
			expect(WashGlide.veilShade(at - WashGlide.VEIL_IN, at)).to.be.near(1, 1e-6)
			expect(WashGlide.veilShade(at - WashGlide.VEIL_IN / 2, at)).to.be.near(0.5, 1e-6)
			expect(WashGlide.veilShade(at, at)).to.equal(0)
		end)

		it("keeps the old ease length when no glide is given", function()
			expect(WashCamera.progress(WashCamera.SECONDS / 2, false)).to.be.near(0.5, 1e-6)
			expect(WashCamera.progress(0, true, WashGlide.SECONDS)).to.equal(1)
		end)
	end)

	describe("WashGlide room checks", function()
		it("measures turns in degrees", function()
			expect(WashGlide.turn(Vector3.new(1, 0, 0), Vector3.new(0, 0, 1))).to.be.near(90, 1e-6)
			expect(WashGlide.turn(Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0))).to.be.near(
				180,
				1e-6
			)
			expect(WashGlide.turn(Vector3.new(0, 0, 0), Vector3.new(1, 0, 0))).to.equal(0)
		end)

		it("knows the inside of the room, clear of its walls", function()
			local h = WashScreenRules.HALF
			expect(WashGlide.inside(spot + Vector3.new(0, 4, 9), spot, ahead, 1.5)).to.equal(true)
			expect(WashGlide.inside(spot + Vector3.new(0, 4, h - 1), spot, ahead, 1.5)).to.equal(
				false
			)
			expect(WashGlide.inside(spot + Vector3.new(0, 4, h + 3), spot, ahead, 1.5)).to.equal(
				false
			)
			expect(WashGlide.inside(spot + Vector3.new(0, 0.5, 0), spot, ahead, 1.5)).to.equal(
				false
			)
			expect(
				WashGlide.inside(spot + Vector3.new(0, WashScreenRules.HEIGHT, 0), spot, ahead, 1.5)
			).to.equal(false)
		end)

		it("turns the room with the spot's facing", function()
			local h = WashScreenRules.HALF
			local diagonal = Vector3.new(1, 0, 1)
			-- along a 45 degree facing, a point h - 2 studs ahead is inside though its X and Z are each under h
			local p = spot + Vector3.new(1, 0, 1).Unit * (h - 2) + Vector3.new(0, 4, 0)
			expect(WashGlide.inside(p, spot, diagonal, 1.5)).to.equal(true)
			-- and a corner of the unturned box is outside the turned one
			local corner = spot + Vector3.new(h - 2, 4, h - 2)
			expect(WashGlide.inside(corner, spot, diagonal, 1.5)).to.equal(false)
		end)

		it("finds where a glide from outside the room comes inside", function()
			local from = spot + Vector3.new(0, 8, 30)
			local to = spot + Vector3.new(0, 4, 8)
			local k = WashGlide.firstInside(from, to, spot, ahead)
			expect(k ~= nil).to.equal(true)
			local first = k :: number
			expect(first > 0 and first < 1).to.equal(true)
			expect(WashGlide.inside(from:Lerp(to, first), spot, ahead, WashGlide.MARGIN)).to.equal(
				true
			)
			expect(WashGlide.inside(from:Lerp(to, first - 0.01), spot, ahead, WashGlide.MARGIN)).to.equal(
				false
			)
		end)

		it("is inside at once from inside, and never when the shot is outside", function()
			local inner = spot + Vector3.new(2, 5, 6)
			expect(WashGlide.firstInside(inner, spot + Vector3.new(0, 4, 8), spot, ahead)).to.equal(
				0
			)
			expect(WashGlide.firstInside(inner, spot + Vector3.new(0, 4, 40), spot, ahead)).to.equal(
				nil
			)
		end)
	end)
end
