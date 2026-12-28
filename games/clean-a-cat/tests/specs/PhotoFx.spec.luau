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
		it("flashes once, softly fading, before the print starts", function()
			expect(PhotoFx.at(PhotoFx.FLASH_AT - 0.01).flash).to.equal(0)
			expect(PhotoFx.at(PhotoFx.FLASH_AT).flash).to.equal(1)
			expect(PhotoFx.at(PhotoFx.FLASH_AT + PhotoFx.FLASH_SECONDS + 1e-6).flash).to.equal(0)
			expect(PhotoFx.at(PhotoFx.PRINT_AT).slide).to.equal(0)
		end)
		it("keeps the screen brighten mild", function()
			expect(PhotoFx.SCREEN_PEAK <= 0.35).to.equal(true)
		end)
	end)
	describe("PhotoFx.left", function()
		it("is 0 with no beat, and the card is out well inside the wipe's wait", function()
			local BubbleWipe =
				require(Client:WaitForChild("Effects"):WaitForChild("BubbleWipe")) :: any
			expect(PhotoFx.left()).to.equal(0)
			expect(PhotoFx.PRINT_AT + PhotoFx.TICK_SECONDS <= BubbleWipe.MAX_HOLD).to.equal(true)
			expect(PhotoFx.FLASH_AT < PhotoFx.PRINT_AT).to.equal(true)
		end)
	end)

	describe("PhotoFx, the ticking print", function()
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
		it("develops as it comes, and stays to the end", function()
			local done = PhotoFx.done()
			expect(done).to.be.near(
				PhotoFx.PRINT_AT + PhotoFx.TICK_SECONDS + PhotoFx.TICK_HOLD,
				1e-6
			)
			local last = PhotoFx.at(done - 0.01)
			expect(last.slide).to.be.near(1, 1e-6)
			expect(last.develop).to.equal(1)
			expect(PhotoFx.at(PhotoFx.PRINT_AT).slide).to.equal(0)
		end)
		it("is a card smaller than the camera's body that stays partly in the slot", function()
			expect(PhotoFx.TICK_CARD.X < 1.4).to.equal(true)
			expect(PhotoFx.TICK_CARD.Z < 0.7).to.equal(true)
			expect(PhotoFx.TICK_OUT < PhotoFx.TICK_CARD.Z).to.equal(true)
		end)
	end)
end
