--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PadCursorRules = require(Shared:WaitForChild("PadCursorRules"))

return function()
	describe("PadCursorRules.push", function()
		it("is still inside the dead zone", function()
			local x, y = PadCursorRules.push(0.1, -0.1)
			expect(x).to.equal(0)
			expect(y).to.equal(0)
		end)

		it("is full at full throw and keeps its direction", function()
			local x, y = PadCursorRules.push(1, 0)
			expect(x).to.be.near(1, 1e-6)
			expect(y).to.equal(0)
			local dx, dy = PadCursorRules.push(-0.6, 0.6)
			expect(dx < 0).to.equal(true)
			expect(dy > 0).to.equal(true)
			expect(math.abs(dx)).to.be.near(math.abs(dy), 1e-6)
		end)

		it("is slower for a small push than a straight line would be", function()
			local x = PadCursorRules.push(0.5, 0)
			expect(x > 0).to.equal(true)
			expect(x < 0.5).to.equal(true)
		end)

		it("never passes one, and takes a broken reading as rest", function()
			local x, y = PadCursorRules.push(1, 1)
			expect(math.sqrt(x * x + y * y) <= 1 + 1e-6).to.equal(true)
			local nx, ny = PadCursorRules.push(0 / 0, 1)
			expect(nx).to.equal(0)
			expect(ny).to.equal(0)
		end)
	end)

	describe("PadCursorRules.step", function()
		it("moves right and up with the stick", function()
			local x, y = PadCursorRules.step(500, 300, 1, 1, 0.05, 1920, 1080)
			expect(x > 500).to.equal(true)
			expect(y < 300).to.equal(true)
		end)

		it("crosses the same share of a small screen and a TV in the same time", function()
			local tv = PadCursorRules.step(960, 540, 1, 0, 0.05, 1920, 1080)
			local small = PadCursorRules.step(640, 360, 1, 0, 0.05, 1280, 720)
			expect((tv - 960) / 1080).to.be.near((small - 640) / 720, 1e-6)
		end)

		it("stays on the screen", function()
			local x, y = 100, 100
			for _ = 1, 200 do
				x, y = PadCursorRules.step(x, y, -1, 1, 0.05, 1280, 720)
			end
			expect(x).to.equal(PadCursorRules.EDGE)
			expect(y).to.equal(PadCursorRules.EDGE)
			for _ = 1, 400 do
				x, y = PadCursorRules.step(x, y, 1, -1, 0.05, 1280, 720)
			end
			expect(x).to.equal(1280 - PadCursorRules.EDGE)
			expect(y).to.equal(720 - PadCursorRules.EDGE)
		end)

		it("does not jump after a long frame", function()
			local x = PadCursorRules.step(100, 100, 1, 0, 5, 1920, 1080)
			expect(x <= 100 + PadCursorRules.SPEED * 1080 * 0.1 + 1e-6).to.equal(true)
		end)

		it("rests while the stick rests", function()
			local x, y = PadCursorRules.step(400, 200, 0.05, 0.05, 0.016, 1280, 720)
			expect(x).to.equal(400)
			expect(y).to.equal(200)
		end)
	end)

	describe("PadCursorRules.home", function()
		it("starts on the cat", function()
			local x, y = PadCursorRules.home(700, 420, 1280, 720)
			expect(x).to.equal(700)
			expect(y).to.equal(420)
		end)

		it("starts in the middle when the cat is not on the screen", function()
			local x, y = PadCursorRules.home(nil, nil, 1280, 720)
			expect(x).to.equal(640)
			expect(y).to.equal(360)
			local ox, oy = PadCursorRules.home(-50, 400, 1280, 720)
			expect(ox).to.equal(640)
			expect(oy).to.equal(360)
		end)
	end)

	describe("PadCursorRules.wants", function()
		it("shows only on a gamepad in the close-up with no window open", function()
			expect(PadCursorRules.wants(true, "Gamepad", true, false, false)).to.equal(true)
			expect(PadCursorRules.wants(false, "Gamepad", true, false, false)).to.equal(false)
			expect(PadCursorRules.wants(true, "Touch", true, false, false)).to.equal(false)
			expect(PadCursorRules.wants(true, "KeyboardAndMouse", true, false, false)).to.equal(
				false
			)
			expect(PadCursorRules.wants(true, "Gamepad", false, false, false)).to.equal(false)
			expect(PadCursorRules.wants(true, "Gamepad", true, true, false)).to.equal(false)
			expect(PadCursorRules.wants(true, "Gamepad", true, false, true)).to.equal(false)
		end)
	end)

	describe("PadCursorRules.presses", function()
		it("keeps the trigger and adds A only with the hand", function()
			expect(PadCursorRules.presses("ButtonR2", false)).to.equal(true)
			expect(PadCursorRules.presses("ButtonR2", true)).to.equal(true)
			expect(PadCursorRules.presses("ButtonA", false)).to.equal(false)
			expect(PadCursorRules.presses("ButtonA", true)).to.equal(true)
			expect(PadCursorRules.presses("ButtonB", true)).to.equal(false)
		end)
	end)
	describe("PadCursorRules.phase (padGaps)", function()
		it("names the later step, the bow, the photo or the stage", function()
			expect(PadCursorRules.phase("claws", "clean")).to.equal("claws")
			expect(PadCursorRules.phase(nil, "fluffed")).to.equal("bow")
			expect(PadCursorRules.phase(nil, "styled")).to.equal("photo")
			expect(PadCursorRules.phase(nil, "dirty")).to.equal("dirty")
			expect(PadCursorRules.phase(nil, nil)).to.equal("")
		end)
	end)

	describe("PadCursorRules.guide and learned (padGaps)", function()
		it(
			"shows A and Press for the claws and the photo, the trigger and Hold for the rest",
			function()
				local key, word = PadCursorRules.guide("claws")
				expect(key).to.equal("ButtonA")
				expect(word).to.equal("Press")
				key, word = PadCursorRules.guide("photo")
				expect(key).to.equal("ButtonA")
				expect(word).to.equal("Press")
				key, word = PadCursorRules.guide("bow")
				expect(key).to.equal("ButtonR2")
				expect(word).to.equal("Hold")
				key, word = PadCursorRules.guide("dirty")
				expect(word).to.equal("Hold")
			end
		)

		it(
			"goes after two presses on a press part, after three seconds held on a hold part",
			function()
				expect(PadCursorRules.learned("claws", 10, 1)).to.equal(false)
				expect(PadCursorRules.learned("claws", 0, 2)).to.equal(true)
				expect(PadCursorRules.learned("dirty", 2.9, 9)).to.equal(false)
				expect(PadCursorRules.learned("dirty", 3, 0)).to.equal(true)
			end
		)
	end)
end
