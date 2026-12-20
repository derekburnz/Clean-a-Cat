--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local SleepZ = require(Client:WaitForChild("Effects"):WaitForChild("SleepZ")) :: any

	describe("SleepZ (sleepSmooth, issue 1384)", function()
		it("shows with hysteresis on the eyes' shut value", function()
			expect(SleepZ.want(false, 0.8)).to.equal(false)
			expect(SleepZ.want(false, 0.95)).to.equal(true)
			expect(SleepZ.want(true, 0.8)).to.equal(true) -- stays on while the eyes are mostly shut
			expect(SleepZ.want(true, 0.5)).to.equal(false)
		end)
		it("fades in and out over its seconds and stays in 0 to 1", function()
			local seen = 0
			for _ = 1, 10 do
				seen = SleepZ.seen(seen, true, SleepZ.FADE_IN / 10)
			end
			expect(math.abs(seen - 1) < 1e-6).to.equal(true)
			expect(SleepZ.seen(1, true, 1)).to.equal(1)
			expect(SleepZ.seen(1, false, SleepZ.FADE_OUT)).to.equal(0)
			expect(SleepZ.seen(0, false, 1)).to.equal(0)
		end)
		it("each z fades in at the bottom, rises, and fades out at the top", function()
			local x0, y0, size0, fade0 = SleepZ.at(1, 3, 0)
			expect(fade0).to.equal(1) -- born clear: no pop
			expect(math.abs(y0 - SleepZ.Y) < 1e-9).to.equal(true)
			expect(math.abs(x0 - SleepZ.X) < 1e-9).to.equal(true)
			expect(math.abs(size0 - SleepZ.SIZE) < 1e-9).to.equal(true)
			local _, yMid, _, fadeMid = SleepZ.at(1, 3, SleepZ.LIFE * 0.5)
			expect(fadeMid).to.equal(0)
			expect(yMid < y0).to.equal(true)
			local _, _, _, fadeEnd = SleepZ.at(1, 3, SleepZ.LIFE * 0.999)
			expect(fadeEnd > 0.9).to.equal(true)
		end)
		it("(sleepStill, issue 3279) a carried cat is moving, a swaying one is not", function()
			expect(SleepZ.moving(4 / 60, 1 / 60)).to.equal(true) -- a customer's walk
			expect(SleepZ.moving(0.2 / 60, 1 / 60)).to.equal(false) -- an arm's idle sway
			expect(SleepZ.moving(6, 3)).to.equal(true) -- a slow look still sees a walk in between
			expect(SleepZ.moving(0, 0)).to.equal(false)
			expect(SleepZ.moving(5, 0)).to.equal(false) -- two looks in one frame measure nothing
		end)
		it("(sleepStill) a part hidden by its Transparency or its modifier is unseen", function()
			expect(SleepZ.hidden(1, 0)).to.equal(true)
			expect(SleepZ.hidden(0, 1)).to.equal(true)
			expect(SleepZ.hidden(0, 0)).to.equal(false)
			expect(SleepZ.hidden(0.5, 0.5)).to.equal(false)
		end)
		it("(sleepStill) the Z's wait STILL_SECONDS after the last move", function()
			expect(SleepZ.calm(nil, 10)).to.equal(true)
			expect(SleepZ.calm(0, SleepZ.STILL_SECONDS / 2)).to.equal(false)
			expect(SleepZ.calm(0, SleepZ.STILL_SECONDS)).to.equal(true)
		end)
		it("(zRest, issue 3698) a cat marked carrier or inside a crate is crated", function()
			expect(SleepZ.crated("carrier", {})).to.equal(true)
			expect(SleepZ.crated(nil, { "Carrier", "Figure" })).to.equal(true)
			expect(SleepZ.crated(nil, { "CleanACat_Prop_CarrierSky" })).to.equal(true)
			expect(SleepZ.crated(nil, { "Folder", "CleanACat_Fx_CounterCrate" })).to.equal(true)
			expect(SleepZ.crated("table", { "Figure", "Plot1" })).to.equal(false)
			expect(SleepZ.crated("room", {})).to.equal(false)
			expect(SleepZ.crated(nil, {})).to.equal(false)
		end)
		it("(zRest) a hotel guest shows Z's only once settled into a bed doze", function()
			expect(SleepZ.dozing("doze", SleepZ.DOZE_AFTER)).to.equal(true)
			expect(SleepZ.dozing("doze", SleepZ.DOZE_AFTER / 2)).to.equal(false)
			expect(SleepZ.dozing("perch", 60)).to.equal(false)
			expect(SleepZ.dozing("tunnel", 60)).to.equal(false)
		end)
		it("staggers the z's a third of a life apart", function()
			local _, a = SleepZ.at(1, 3, SleepZ.LIFE / 3)
			local _, b = SleepZ.at(2, 3, 2 * SleepZ.LIFE / 3)
			expect(math.abs(a - b) < 1e-9).to.equal(true)
		end)
		it("places the first z just over the head's top, scaled to the head", function()
			for _, r in { 0.5, 0.75, 1.5, 3 } do
				local _, h, _, up = SleepZ.place(r)
				local first = up - (SleepZ.Y - 0.5) * h -- the first z's height over the head's middle
				expect(first > r).to.equal(true)
				expect(first < r + 0.5 * math.max(r / SleepZ.REF_RADIUS, SleepZ.MIN_SCALE)).to.equal(
					true
				)
			end
			local wSmall = SleepZ.place(0.75)
			local wBig = SleepZ.place(1.5)
			expect(math.abs(wBig - 2 * wSmall) < 1e-9).to.equal(true)
			local wTiny = SleepZ.place(0.1)
			expect(math.abs(wTiny - SleepZ.BOX[1] * SleepZ.MIN_SCALE) < 1e-9).to.equal(true)
		end)
	end)
end
