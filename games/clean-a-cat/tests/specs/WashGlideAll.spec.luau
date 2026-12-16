--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local WashGlide = require(Client:WaitForChild("Effects"):WaitForChild("WashGlide")) :: any
	local WashCamera = require(Client:WaitForChild("Effects"):WaitForChild("WashCamera")) :: any

	local spot = Vector3.new(100, 0, -40)
	local ahead = Vector3.new(0, 0, 1)
	local cat = spot + Vector3.new(0, 2, 0)

	describe("washGlideAll swing timing (issue 3167)", function()
		it("keeps the glide's length up to MAX_TURN and its turning speed past it", function()
			expect(WashGlide.secondsFor(30)).to.equal(WashGlide.SECONDS)
			expect(WashGlide.secondsFor(WashGlide.MAX_TURN)).to.be.near(WashGlide.SECONDS, 1e-6)
			local first = WashGlide.secondsFor(153)
			expect(first > WashGlide.SECONDS and first < WashGlide.ORBIT_MAX).to.equal(true)
			expect(153 / first).to.be.near(WashGlide.MAX_TURN / WashGlide.SECONDS, 1e-6)
			expect(WashGlide.secondsFor(180) <= WashGlide.ORBIT_MAX).to.equal(true)
		end)

		it("times the veil on the swing's own length", function()
			local seconds = WashGlide.secondsFor(160)
			expect(WashGlide.swapAt(1, seconds)).to.be.near(seconds, 1e-6)
			expect(WashGlide.swapAt(nil, seconds)).to.be.near(seconds, 1e-6)
			expect(WashGlide.timeFor(0.5, seconds)).to.be.near(seconds / 2, 1e-6)
			expect(WashCamera.progress(WashGlide.timeFor(0.3, seconds), false, seconds)).to.be.near(
				0.3,
				1e-6
			)
		end)
	end)

	describe("washGlideAll swing path", function()
		-- the first wash: the player's camera behind the cat, the shot in front of his face
		local from = cat + Vector3.new(2, 6, -14)
		local to = cat + Vector3.new(0, 1, 4)

		it("starts and ends where the camera was and where the shot is", function()
			expect((WashCamera.orbitPoint(from, to, cat, 0) - from).Magnitude).to.be.near(0, 1e-4)
			expect((WashCamera.orbitPoint(from, to, cat, 1) - to).Magnitude).to.be.near(0, 1e-4)
		end)

		it("goes round the cat, never through him, closing in early", function()
			local fromReach = Vector3.new(from.X - cat.X, 0, from.Z - cat.Z).Magnitude
			local toReach = Vector3.new(to.X - cat.X, 0, to.Z - cat.Z).Magnitude
			for _, k in { 0.1, 0.25, 0.5, 0.75, 0.9 } do
				local p = WashCamera.orbitPoint(from, to, cat, k)
				local reach = Vector3.new(p.X - cat.X, 0, p.Z - cat.Z).Magnitude
				expect(reach >= toReach - 1e-6).to.equal(true)
				expect(reach <= fromReach + 1e-6).to.equal(true)
				-- in close early: past half its reach by half way
				if k >= 0.5 then
					expect(reach < (fromReach + toReach) / 2).to.equal(true)
				end
			end
		end)

		it("takes the short way round", function()
			-- from just left of behind to just right of in front: the swing passes the left side, not the right
			local a = cat + Vector3.new(-1, 0, -10)
			local b = cat + Vector3.new(-1, 0, 10)
			local mid = WashCamera.orbitPoint(a, b, cat, 0.5)
			expect(mid.X < cat.X).to.equal(true)
		end)

		it("finds where the swing comes inside the room for good", function()
			local path = function(k: number): Vector3
				return WashCamera.orbitPoint(from, to, cat, k)
			end
			local k = WashGlide.firstInsideAlong(path, spot, ahead)
			expect(k ~= nil).to.equal(true)
			local first = k :: number
			expect(first > 0 and first < 1).to.equal(true)
			for _, later in { first, (first + 1) / 2, 1 } do
				expect(WashGlide.inside(path(later), spot, ahead, WashGlide.MARGIN)).to.equal(true)
			end
			expect(WashGlide.inside(path(0), spot, ahead, WashGlide.MARGIN)).to.equal(false)
		end)

		it("is nil when the shot itself is outside the room", function()
			local far = cat + Vector3.new(0, 1, 40)
			expect(WashGlide.firstInsideAlong(function(k: number): Vector3
				return WashCamera.orbitPoint(from, far, cat, k)
			end, spot, ahead)).to.equal(nil)
		end)

		it("blends the aims of its two ends", function()
			local a, b = Vector3.new(0, 0, 0), Vector3.new(10, 0, 0)
			expect(WashCamera.orbitAim(a, b, 0.25).X).to.be.near(2.5, 1e-6)
			expect(WashCamera.orbitAim(a, b, 2).X).to.be.near(10, 1e-6)
		end)
	end)
end
