--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local WaitIdle = require(Client:WaitForChild("Effects"):WaitForChild("WaitIdle")) :: any

	describe("WaitIdle.roll", function()
		it("is repeatable and in [0, 1)", function()
			for n = 1, 50 do
				local r = WaitIdle.roll(0.42, n)
				expect(r >= 0 and r < 1).to.equal(true)
				expect(WaitIdle.roll(0.42, n)).to.equal(r)
			end
		end)
	end)

	describe("WaitIdle.pick", function()
		it("never plays the same act twice in a row", function()
			for n = 1, 200 do
				local last = WaitIdle.pick(0.3, n - 1, nil, false)
				expect(WaitIdle.pick(0.3, n, last, false)).never.to.equal(last)
			end
		end)
		it("never stretches while carrying", function()
			for n = 1, 200 do
				expect(WaitIdle.pick(0.77, n, nil, true)).never.to.equal("stretch")
			end
		end)
		it("plays every act over a wait", function()
			local seen: { [string]: boolean } = {}
			local last: string? = nil
			for n = 1, 200 do
				local act = WaitIdle.pick(0.11, n, last, false)
				seen[act] = true
				last = act
			end
			for _, act in WaitIdle.ACTS do
				expect(seen[act]).to.equal(true)
			end
		end)
		it("never plays music under a hat, and still plays the rest", function()
			local seen: { [string]: boolean } = {}
			local last: string? = nil
			for n = 1, 200 do
				local act = WaitIdle.pick(0.11, n, last, false, true)
				seen[act] = true
				last = act
			end
			for _, act in WaitIdle.ACTS do
				expect(seen[act] == true).to.equal(act ~= "music")
			end
		end)
		it("gives two owners different running orders", function()
			local same = 0
			for n = 1, 40 do
				if WaitIdle.pick(0.2, n, nil, false) == WaitIdle.pick(0.6, n, nil, false) then
					same += 1
				end
			end
			expect(same < 30).to.equal(true)
		end)
	end)

	-- (issue 4697) heights of the real townsfolk models, over the head block's top
	describe("WaitIdle.wearsHat", function()
		local HEAD = 5
		local function over(...: number): boolean
			local tops = {}
			for _, up in { ... } do
				table.insert(tops, HEAD + up)
			end
			return WaitIdle.wearsHat(HEAD, tops)
		end
		it("finds a hat that comes up level with the band or over it", function()
			expect(over(0.24, -0.22)).to.equal(true) -- a winter beanie: the band's top lay in its top
			expect(over(0.26, 0.69)).to.equal(true) -- a Santa hat
			expect(over(0.18, 0.44)).to.equal(true) -- a sun hat
			expect(over(0.36)).to.equal(true) -- a crown
		end)
		it("leaves flat hair under the band alone", function()
			expect(over(0.12, -0.1, 0.21)).to.equal(false)
			expect(over()).to.equal(false)
		end)
	end)

	describe("WaitIdle.length", function()
		it("stays inside the act's span", function()
			for _, act in WaitIdle.ACTS do
				local span = WaitIdle.LENGTH[act]
				for n = 1, 20 do
					local l = WaitIdle.length(act, 0.5, n)
					expect(l >= span[1] - 1e-9 and l <= span[2] + 1e-9).to.equal(true)
				end
			end
		end)
	end)

	describe("WaitIdle.shape", function()
		it("eases from nothing at the start and back to nothing at the end", function()
			for _, act in WaitIdle.ACTS do
				expect(WaitIdle.shape(act, 0, 10, 0.4).w).to.be.near(0, 1e-6)
				expect(WaitIdle.shape(act, 10, 10, 0.4).w).to.be.near(0, 1e-6)
			end
		end)
		it("holds a phone up with the head down", function()
			local s = WaitIdle.shape("phone", 5, 10, 0.4)
			expect(s.w).to.be.near(1, 1e-6)
			expect(s.prop).to.equal(true)
			expect(s.armL > math.rad(60)).to.equal(true)
			expect(s.headPitch > math.rad(15)).to.equal(true)
		end)
		it("sleeps head down and wakes looking up", function()
			local asleep = WaitIdle.shape("doze", 6, 12, 0.4)
			expect(asleep.headPitch > math.rad(25)).to.equal(true)
			local woke = WaitIdle.shape("doze", 12 - WaitIdle.DOZE_WAKE + 0.25, 12, 0.4)
			expect(woke.headPitch < 0).to.equal(true)
			expect(WaitIdle.shape("doze", 12, 12, 0.4).headPitch).to.be.near(0, 1e-3)
		end)
		it("puts headphones on only for someone without their own", function()
			expect(WaitIdle.shape("music", 8, 16, 0.4, false).prop).to.equal(true)
			expect(WaitIdle.shape("music", 8, 16, 0.4, true).prop).to.equal(false)
			expect(WaitIdle.shape("music", 0.1, 16, 0.4, false).prop).to.equal(false)
			expect(WaitIdle.shape("music", 15.9, 16, 0.4, false).prop).to.equal(false)
		end)
		it("raises the hands to the ears as the headphones go on", function()
			local s =
				WaitIdle.shape("music", 0.15 + WaitIdle.EAR_SECONDS / 2, 16, 0.4, false, false)
			expect(s.armL > math.rad(120)).to.equal(true)
			expect(s.armR > math.rad(120)).to.equal(true)
			local carrying =
				WaitIdle.shape("music", 0.15 + WaitIdle.EAR_SECONDS / 2, 16, 0.4, false, true)
			expect(carrying.armR).to.equal(nil)
		end)
		it("leaves the plain look round alone", function()
			local s = WaitIdle.shape("look", 3, 8, 0.4)
			expect(s.w).to.equal(0)
			expect(s.headYaw).to.equal(nil)
		end)
	end)
end
