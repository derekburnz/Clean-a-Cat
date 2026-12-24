--!strict
return function()
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local FurRipple = require(Client:WaitForChild("Effects"):WaitForChild("FurRipple")) :: any

	describe("FurRipple (furRipple, issue 4176)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, "furRipple")).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT.furRipple).to.equal(true)
			expect(FurRipple.FLAG).to.equal("furRipple")
		end)

		it("measures a piece from the air stream's line, or from the mouth behind it", function()
			local origin = Vector3.new(0, 4, 0)
			local down = Vector3.new(0, -1, 0)
			expect(FurRipple.away(Vector3.new(0, 1, 0), origin, down)).to.be.near(0, 1e-6)
			expect(FurRipple.away(Vector3.new(2, 1, 0), origin, down)).to.be.near(2, 1e-6)
			expect(FurRipple.away(Vector3.new(0, 7, 0), origin, down)).to.be.near(3, 1e-6)
		end)

		it("is very gentle: a few per cent of colour each way, and slow", function()
			expect(FurRipple.LIFT <= 0.1).to.equal(true)
			expect(FurRipple.DIP <= 0.06).to.equal(true)
			-- one light and one shade a wave: well under three changes a second
			expect(2 / FurRipple.SECONDS < 3).to.equal(true)
			for d = 0, 3, 0.05 do
				for t = 0, 3, 0.05 do
					local w = FurRipple.wave(d, 1.5, t)
					expect(w >= -1 and w <= 1).to.equal(true)
				end
			end
		end)

		it("never jumps from one frame to the next", function()
			local half = 1.5
			for d = 0, 2, 0.1 do
				local last = FurRipple.wave(d, half, 0)
				for frame = 1, 120 do
					local now = FurRipple.wave(d, half, frame / 30)
					expect(math.abs(now - last) < 0.2).to.equal(true)
					last = now
				end
			end
		end)

		it("is strongest beside the air and gone past its reach", function()
			local half = 2
			local function peak(d: number): number
				local best = 0
				for t = 0, FurRipple.SECONDS, 0.01 do
					best = math.max(best, math.abs(FurRipple.wave(d, half, t)))
				end
				return best
			end
			expect(peak(0) > 0.95).to.equal(true)
			expect(peak(half * 0.5) < peak(0)).to.equal(true)
			expect(peak(half * 0.9) < peak(half * 0.5)).to.equal(true)
			expect(peak(half * FurRipple.REACH)).to.equal(0)
			expect(peak(half * 3)).to.equal(0)
		end)

		it("runs outward from the air", function()
			-- a crest reaches a piece further out later
			local half = 1
			local near, far = 0.1, 0.3
			local function crestAt(d: number): number
				local best, at = -2, 0
				for t = 0, FurRipple.SECONDS, 0.005 do
					local w = FurRipple.wave(d, half, t)
					if w > best then
						best, at = w, t
					end
				end
				return at
			end
			expect(crestAt(far) > crestAt(near)).to.equal(true)
		end)

		it("gives nothing for a cat with no size or numbers that are not numbers", function()
			expect(FurRipple.wave(1, 0, 1)).to.equal(0)
			expect(FurRipple.wave(0 / 0, 1, 1)).to.equal(0)
			expect(FurRipple.wave(1, 0 / 0, 1)).to.equal(0)
			local w = FurRipple.wave(0.2, 1, 0 / 0)
			expect(w == w).to.equal(true)
		end)

		it("fades in when the dryer starts and out when it stops", function()
			local level = 0
			level = FurRipple.ease(level, 1, 1 / 60)
			expect(level > 0 and level < 0.1).to.equal(true)
			for _ = 1, 60 do
				level = FurRipple.ease(level, 1, 1 / 60)
			end
			expect(level).to.equal(1)
			level = FurRipple.ease(level, 0, 1 / 60)
			expect(level < 1 and level > 0.9).to.equal(true)
			for _ = 1, 60 do
				level = FurRipple.ease(level, 0, 1 / 60)
			end
			expect(level).to.equal(0)
			-- a long frame never jumps the whole way
			expect(FurRipple.ease(0, 1, 5) < 0.5).to.equal(true)
			expect(FurRipple.ease(0.5, 1, 0)).to.equal(0.5)
			expect(FurRipple.ease(0.5, 1, 0 / 0)).to.equal(0.5)
		end)

		it(
			"leaves the colour alone at rest, lightens at a crest and darkens in a trough",
			function()
				local coat = Color3.fromRGB(200, 150, 100)
				expect(FurRipple.shade(coat, 0)).to.equal(coat)
				local light = FurRipple.shade(coat, 1)
				expect(light.R > coat.R and light.B > coat.B).to.equal(true)
				expect(light.B - coat.B < 0.1).to.equal(true)
				local dark = FurRipple.shade(coat, -1)
				expect(dark.R < coat.R and dark.B < coat.B).to.equal(true)
				expect(coat.R - dark.R < 0.06).to.equal(true)
				-- a black coat still shows the crest, a white one the trough
				expect(FurRipple.shade(Color3.new(0, 0, 0), 1).R > 0.05).to.equal(true)
				expect(FurRipple.shade(Color3.new(1, 1, 1), -1).R < 0.96).to.equal(true)
			end
		)
	end)
end
