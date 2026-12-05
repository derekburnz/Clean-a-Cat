--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local PhotoFx = require(Client:WaitForChild("Effects"):WaitForChild("PhotoFx")) :: any

	describe("PhotoFx.at", function()
		it("blinks three times, each gap shorter, before the flash", function()
			local b = PhotoFx.BLINKS
			expect(#b).to.equal(3)
			expect(b[3] - b[2] < b[2] - b[1]).to.equal(true)
			for _, start in b do
				expect(PhotoFx.at(start + 0.01).led).to.equal(true)
				expect(start + PhotoFx.BLINK_ON <= PhotoFx.FLASH_AT).to.equal(true)
			end
			expect(PhotoFx.at(b[1] + PhotoFx.BLINK_ON + 0.01).led).to.equal(false)
		end)
		it("flashes once, softly fading, then prints and drops the card", function()
			expect(PhotoFx.at(PhotoFx.FLASH_AT - 0.01).flash).to.equal(0)
			expect(PhotoFx.at(PhotoFx.FLASH_AT).flash).to.equal(1)
			expect(PhotoFx.at(PhotoFx.FLASH_AT + PhotoFx.FLASH_SECONDS + 1e-6).flash).to.equal(0)
			expect(PhotoFx.at(PhotoFx.PRINT_AT).slide).to.equal(0)
			expect(PhotoFx.at(PhotoFx.PRINT_AT + PhotoFx.PRINT_SECONDS + 1e-6).slide).to.equal(1)
			expect(PhotoFx.at(PhotoFx.DONE + 1e-6).drop).to.equal(1)
		end)
		it("keeps the screen brighten mild and the beat short", function()
			expect(PhotoFx.SCREEN_PEAK <= 0.35).to.equal(true)
			expect(PhotoFx.DONE <= 1.8).to.equal(true)
		end)
	end)
	describe("PhotoFx.at with slowPrint", function()
		it(
			"crawls out steadily over the slow print, hangs, then drops, developing as it comes",
			function()
				local out = PhotoFx.PRINT_AT + PhotoFx.SLOW_PRINT_SECONDS
				expect(PhotoFx.at(PhotoFx.PRINT_AT, true).slide).to.equal(0)
				expect(PhotoFx.at(PhotoFx.PRINT_AT, true).develop).to.equal(0)
				local half = PhotoFx.at(PhotoFx.PRINT_AT + PhotoFx.SLOW_PRINT_SECONDS / 2, true)
				expect(math.abs(half.slide - 0.5) < 0.05).to.equal(true)
				expect(PhotoFx.at(out + 1e-6, true).slide).to.equal(1)
				expect(PhotoFx.at(out + PhotoFx.SLOW_HOLD - 0.01, true).drop).to.equal(0)
				expect(PhotoFx.at(PhotoFx.done(true) + 1e-6, true).drop).to.equal(1)
				expect(PhotoFx.done(true) > PhotoFx.done(false)).to.equal(true)
				expect(PhotoFx.done(false)).to.equal(PhotoFx.DONE)
				-- a steady pace: it never jumps more than its average speed allows in a frame
				local last = 0
				for i = 1, 120 do
					local t = PhotoFx.PRINT_AT + PhotoFx.SLOW_PRINT_SECONDS * i / 120
					local s = PhotoFx.at(t, true).slide
					expect(s >= last).to.equal(true)
					expect(s - last <= 1.2 / 120 + 1e-6).to.equal(true)
					last = s
				end
			end
		)
	end)
	describe("PhotoFx.left", function()
		it("is 0 with no beat, and the card is out well inside the wipe's wait", function()
			expect(PhotoFx.left()).to.equal(0)
			expect(PhotoFx.PRINT_AT + PhotoFx.PRINT_SECONDS <= 1.2).to.equal(true)
			expect(PhotoFx.FLASH_AT < PhotoFx.PRINT_AT).to.equal(true)
		end)
	end)

	describe("PhotoFx, the ticking print (printTick)", function()
		it("ticks out in steps that only ever move outward and end all the way out", function()
			expect(PhotoFx.tickSlide(0)).to.equal(0)
			expect(PhotoFx.tickSlide(1)).to.be.near(1, 1e-6)
			local last = 0
			for i = 0, 100 do
				local v = PhotoFx.tickSlide(i / 100)
				expect(v >= last - 1e-9).to.equal(true)
				last = v
			end
		end)
		it("rests between steps", function()
			local n = PhotoFx.TICK_STEPS
			local a = PhotoFx.tickSlide((0 + 0.6) / n)
			local b = PhotoFx.tickSlide((0 + 0.9) / n)
			expect(a).to.be.near(1 / n, 1e-6)
			expect(b).to.be.near(1 / n, 1e-6)
		end)
		it("never drops, develops as it comes, and stays to the end", function()
			local done = PhotoFx.done(false, true)
			expect(done).to.be.near(
				PhotoFx.PRINT_AT + PhotoFx.TICK_SECONDS + PhotoFx.TICK_HOLD,
				1e-6
			)
			local last = PhotoFx.at(done - 0.01, false, true)
			expect(last.drop).to.equal(0)
			expect(last.slide).to.be.near(1, 1e-6)
			expect(last.develop).to.equal(1)
			expect(PhotoFx.at(PhotoFx.PRINT_AT, false, true).slide).to.equal(0)
		end)
		it("is a card smaller than the camera's body that stays partly in the slot", function()
			expect(PhotoFx.TICK_CARD.X < 1.4).to.equal(true)
			expect(PhotoFx.TICK_CARD.Z < 0.7).to.equal(true)
			expect(PhotoFx.TICK_OUT < PhotoFx.TICK_CARD.Z).to.equal(true)
		end)
	end)
	describe("PhotoFx with quickPrint", function()
		it(
			"ticks out a little faster, with the same steps, and still ends all the way out",
			function()
				local quick = PhotoFx.tickSeconds(true)
				expect(quick < PhotoFx.TICK_SECONDS).to.equal(true)
				expect(quick > PhotoFx.TICK_SECONDS * 0.5).to.equal(true)
				expect(PhotoFx.tickSeconds(false)).to.equal(PhotoFx.TICK_SECONDS)
				local done = PhotoFx.done(false, true, true)
				expect(done).to.be.near(PhotoFx.PRINT_AT + quick + PhotoFx.TICK_HOLD, 1e-6)
				expect(done < PhotoFx.done(false, true)).to.equal(true)
				expect(PhotoFx.at(PhotoFx.PRINT_AT + quick + 1e-6, false, true, true).slide).to.be.near(
					1,
					1e-6
				)
				expect(PhotoFx.at(PhotoFx.PRINT_AT + quick / 2, false, true, true).slide < 1).to.equal(
					true
				)
			end
		)
		it("changes nothing without printTick", function()
			expect(PhotoFx.done(false, false, true)).to.equal(PhotoFx.DONE)
		end)
	end)
end
