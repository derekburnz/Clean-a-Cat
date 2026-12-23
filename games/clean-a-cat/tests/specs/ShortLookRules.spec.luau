--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local ShortLookRules = require(Shared:WaitForChild("ShortLookRules")) :: any
	local WarmThemeRules = require(Shared:WaitForChild("WarmThemeRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	local GREY_TOP, GREY_BOTTOM = Color3.fromHex("C9C4CF"), Color3.fromHex("A39DAA")

	local function on(): boolean
		return true
	end
	local function off(): boolean
		return false
	end

	describe("ShortLookRules (issue 3372)", function()
		it("ships behind its switch, off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[ShortLookRules.FLAG]).to.equal(true)
			expect(LiveFlags.OFF_BY_DEFAULT[ShortLookRules.EVERY_FLAG]).to.equal(true)
		end)

		it("keeps the window's own colours while the switch is off", function()
			local top, bottom = ShortLookRules.face(off, GREY_TOP, GREY_BOTTOM)
			expect(top).to.equal(GREY_TOP)
			expect(bottom).to.equal(GREY_BOTTOM)
		end)

		it("gives one clear red while the switch is on", function()
			local top, bottom = ShortLookRules.face(on, GREY_TOP, GREY_BOTTOM)
			expect(top).to.equal(ShortLookRules.TOP)
			expect(bottom).to.equal(ShortLookRules.BOTTOM)
			for _, colour in { top, bottom } do
				-- red: strong red, little green or blue and neither ahead of the other, so never a pink or an orange
				expect(colour.R >= 0.8).to.equal(true)
				expect(colour.G <= 0.4).to.equal(true)
				expect(colour.B <= 0.4).to.equal(true)
				expect(math.abs(colour.G - colour.B) <= 0.1).to.equal(true)
			end
		end)

		it("is a colour the warm theme leaves alone, unlike the old grey", function()
			expect(WarmThemeRules.isPurple(GREY_BOTTOM)).to.equal(true) -- why it turned pink
			for _, colour in { ShortLookRules.TOP, ShortLookRules.BOTTOM } do
				expect(WarmThemeRules.isPurple(colour)).to.equal(false)
				expect(WarmThemeRules.fill(colour)).to.equal(colour)
			end
		end)

		it("stands apart from the green and gold buy buttons and the white card", function()
			for _, other in
				{ Color3.fromHex("3DBF3F"), Color3.fromHex("FFC94D"), Color3.new(1, 1, 1) }
			do
				expect(WarmThemeRules.contrast(ShortLookRules.BOTTOM, other) >= 1.25).to.equal(true)
			end
		end)
	end)
end
