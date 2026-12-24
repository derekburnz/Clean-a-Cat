--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local BubbleVeil = require(Client:WaitForChild("Effects"):WaitForChild("BubbleVeil")) :: any
	local WashGlide = require(Client:WaitForChild("Effects"):WaitForChild("WashGlide")) :: any

	-- width, height: the gated phones, tablets, a PC window, a TV and a tall narrow window
	local SCREENS = {
		{ 705, 338 },
		{ 844, 390 },
		{ 932, 430 },
		{ 1024, 768 },
		{ 1133, 744 },
		{ 1280, 720 },
		{ 1920, 1080 },
		{ 2560, 1080 },
		{ 600, 900 },
	}

	describe("BubbleVeil.layout (issue 4179)", function()
		it(
			"covers every pixel of every screen with bubbles, also at the low point of a bob",
			function()
				for _, screen in SCREENS do
					local width, height = screen[1], screen[2]
					local bubbles = BubbleVeil.layout(width, height)
					expect(#bubbles).to.equal(BubbleVeil.COLUMNS * BubbleVeil.ROWS)
					local bare = 0
					for ix = 0, 60 do
						for iy = 0, 40 do
							local x, y = ix / 60 * width, iy / 40 * height
							if not BubbleVeil.covers(bubbles, x, y, 1 - BubbleVeil.BOB) then
								bare += 1
							end
						end
					end
					expect(bare).to.equal(0)
				end
			end
		)

		it("is not one flat colour: neighbours differ in colour, and sizes vary", function()
			local bubbles = BubbleVeil.layout(844, 390)
			local widths: { [number]: boolean } = {}
			local kinds = 0
			for index, bubble in bubbles do
				if not widths[bubble.width] then
					widths[bubble.width] = true
					kinds += 1
				end
				local nextOne = bubbles[index + 1]
				if nextOne and nextOne.row == bubble.row then
					expect(nextOne.tint ~= bubble.tint).to.equal(true)
				end
			end
			expect(kinds >= 3).to.equal(true)
			expect(#BubbleVeil.COLOURS >= 3).to.equal(true)
		end)
	end)

	describe("BubbleVeil timing", function()
		it("is full exactly when the plain veil was, for every time the wash asks", function()
			for _, at in { WashGlide.VEIL_IN, 0.2, WashGlide.SECONDS, 0.6, 0.9 } do
				for row = 1, BubbleVeil.ROWS do
					expect(BubbleVeil.rise(at, at, row)).to.equal(1)
					expect(BubbleVeil.rise(at + 1, at, row)).to.equal(1)
				end
				-- not covered early: half a rise before, the top row has not started
				expect(BubbleVeil.rise(at - BubbleVeil.window(at) / 2, at, 1) < 0.5).to.equal(true)
			end
		end)

		it("starts empty and never starts before the veil was asked for", function()
			for _, at in { WashGlide.VEIL_IN, 0.35, 0.9 } do
				for row = 1, BubbleVeil.ROWS do
					expect(BubbleVeil.rise(at - BubbleVeil.window(at), at, row)).to.equal(0)
				end
				expect(BubbleVeil.window(at) <= at).to.equal(true)
				expect(BubbleVeil.window(at) <= BubbleVeil.RISE).to.equal(true)
			end
		end)

		it("rises from the bottom row up, with a small overshoot at most", function()
			local at = 0.35
			local t = at - BubbleVeil.window(at) / 2
			expect(BubbleVeil.rise(t, at, BubbleVeil.ROWS) > BubbleVeil.rise(t, at, 1)).to.equal(
				true
			)
			for i = 0, 100 do
				for row = 1, BubbleVeil.ROWS do
					expect(BubbleVeil.rise(i * 0.004, at, row) <= BubbleVeil.OVER + 1e-6).to.equal(
						true
					)
				end
			end
		end)

		it("pops away within the plain veil's fall, bottom row first", function()
			local out = WashGlide.VEIL_OUT
			for row = 1, BubbleVeil.ROWS do
				expect(BubbleVeil.pop(0, row, out)).to.equal(1)
				expect(BubbleVeil.pop(out, row, out)).to.equal(0)
			end
			expect(BubbleVeil.pop(out / 2, BubbleVeil.ROWS, out) < BubbleVeil.pop(out / 2, 1, out)).to.equal(
				true
			)
		end)

		it("bobs gently in the hold: a few percent, slowly", function()
			for i = 0, 100 do
				local size = BubbleVeil.bob(i * 0.01, i % 24 + 1)
				expect(math.abs(size - 1) <= BubbleVeil.BOB + 1e-6).to.equal(true)
			end
			expect(BubbleVeil.BOB <= 0.05).to.equal(true)
			expect(BubbleVeil.BOB_SECONDS >= 0.34).to.equal(true) -- under three beats a second
		end)

		it("keeps the plain veil's colour behind the bubbles", function()
			expect(BubbleVeil.FILL == WashGlide.COLOR).to.equal(true)
			expect(WashGlide.BUBBLE_FLAG).to.equal(BubbleVeil.FLAG)
		end)
	end)
end
