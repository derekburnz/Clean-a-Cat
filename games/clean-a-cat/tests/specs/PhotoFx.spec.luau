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
end
