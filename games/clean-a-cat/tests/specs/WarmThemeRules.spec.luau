--!strict
return function()
	local WarmThemeRules = require(game:GetService("ReplicatedStorage").Shared.WarmThemeRules)

	local WHITE = Color3.new(1, 1, 1)
	local CREAM = Color3.fromHex("FFF6EC")
	local INK = Color3.fromHex("45226B") -- Kit.INK
	local INK_SOFT = Color3.fromHex("6C4F86") -- Kit.INK_SOFT
	local PANEL = Color3.fromHex("DCC8F2") -- Contrast.PANEL, the window body with menuContrast2
	local EPIC = Color3.fromHex("C07CFF")
	local SPECIAL = Color3.fromHex("8F62F0")

	local function hue(c: Color3): number
		local high, low = math.max(c.R, c.G, c.B), math.min(c.R, c.G, c.B)
		if high - low < 0.01 then
			return -1
		end
		local h
		if high == c.R then
			h = ((c.G - c.B) / (high - low)) % 6
		elseif high == c.G then
			h = (c.B - c.R) / (high - low) + 2
		else
			h = (c.R - c.G) / (high - low) + 4
		end
		return h * 60
	end

	describe("WarmThemeRules (warmTheme, issue 2543)", function()
		it("finds the purples the windows use and nothing else", function()
			for _, hex in
				{ "45226B", "6C4F86", "9A7FBA", "DCC8F2", "E7DBFF", "6A3A9E", "F1E9FB", "241038" }
			do
				expect(WarmThemeRules.isPurple(Color3.fromHex(hex))).to.equal(true)
			end
			for _, hex in
				{
					"FFFFFF",
					"FFF6EC",
					"ECDCCA",
					"F6A9C9",
					"FFC94D",
					"3FA868",
					"E83A3A",
					"5FA8FF",
					"8E97B2",
				}
			do
				expect(WarmThemeRules.isPurple(Color3.fromHex(hex))).to.equal(false)
			end
		end)

		it("leaves every colour that is not purple exactly as it is", function()
			for _, hex in { "FFFFFF", "FFF6EC", "F6A9C9", "FFC94D", "3FA868", "E83A3A", "5FA8FF" } do
				local c = Color3.fromHex(hex)
				expect(WarmThemeRules.ink(c) == c).to.equal(true)
				expect(WarmThemeRules.fill(c) == c).to.equal(true)
			end
		end)

		it("keeps the rarity purples it is told to keep", function()
			local keep = { EPIC, SPECIAL }
			expect(WarmThemeRules.fill(EPIC, keep) == EPIC).to.equal(true)
			expect(WarmThemeRules.ink(SPECIAL, keep) == SPECIAL).to.equal(true)
		end)

		it("turns every purple warm, and a second pass changes nothing", function()
			for _, hex in
				{ "45226B", "6C4F86", "9A7FBA", "DCC8F2", "E7DBFF", "6A3A9E", "9B6BE0", "241038" }
			do
				local c = Color3.fromHex(hex)
				for _, out in { WarmThemeRules.ink(c), WarmThemeRules.fill(c) } do
					expect(WarmThemeRules.isPurple(out)).to.equal(false)
					local h = hue(out)
					expect(h >= 330 or h < 20).to.equal(true)
					expect(WarmThemeRules.ink(out) == out).to.equal(true)
					expect(WarmThemeRules.fill(out) == out).to.equal(true)
				end
			end
		end)

		it("keeps the ink readable for kids on white, cream and the window body", function()
			local ink = WarmThemeRules.ink(INK)
			local body = WarmThemeRules.fill(PANEL)
			expect(WarmThemeRules.contrast(ink, WHITE) >= 7).to.equal(true)
			expect(WarmThemeRules.contrast(ink, CREAM) >= 7).to.equal(true)
			expect(WarmThemeRules.contrast(ink, body) >= 7).to.equal(true)
			expect(WarmThemeRules.contrast(WarmThemeRules.ink(INK_SOFT), WHITE) >= 4.5).to.equal(
				true
			)
			expect(WarmThemeRules.contrast(WarmThemeRules.ink(INK_SOFT), body) >= 4.5).to.equal(
				true
			)
		end)

		it("keeps white words readable on the dark panels and the window body soft", function()
			expect(WarmThemeRules.contrast(WHITE, WarmThemeRules.fill(INK)) >= 4.5).to.equal(true)
			expect(WarmThemeRules.contrast(WarmThemeRules.fill(PANEL), WHITE) < 1.5).to.equal(true)
		end)

		it("turns a purple full-screen dim into plain charcoal and leaves black alone", function()
			expect(WarmThemeRules.dim(INK) == WarmThemeRules.DIM).to.equal(true)
			expect(WarmThemeRules.dim(Color3.fromRGB(36, 16, 56)) == WarmThemeRules.DIM).to.equal(
				true
			)
			expect(WarmThemeRules.isPurple(WarmThemeRules.DIM)).to.equal(false)
			local black = Color3.new(0, 0, 0)
			expect(WarmThemeRules.dim(black) == black).to.equal(true)
		end)

		it(
			"(warmGreys) turns a lilac grey into a plain grey and leaves the window body alone",
			function()
				for _, hex in { "C9C4CF", "A39DAA", "C9C2D0", "D9D2E3", "CFC6D6" } do
					local c = Color3.fromHex(hex)
					local out = WarmThemeRules.fill(c, nil, true)
					expect(math.abs(out.R - out.G) < 0.004 and math.abs(out.G - out.B) < 0.004).to.equal(
						true
					)
					expect(WarmThemeRules.fill(out, nil, true) == out).to.equal(true)
					-- off: the old map, which made the mid ones a saturated pink
					expect(WarmThemeRules.fill(c) == WarmThemeRules.fill(c, nil, false)).to.equal(
						true
					)
				end
				expect(WarmThemeRules.fill(PANEL, nil, true) == WarmThemeRules.fill(PANEL)).to.equal(
					true
				)
				expect(WarmThemeRules.fill(EPIC, { EPIC }, true) == EPIC).to.equal(true)
			end
		)
	end)
	describe("WarmThemeRules.isTintOf (epicLilac, issue 3583)", function()
		local GACHA_EPIC = Color3.fromHex("B36BFF")
		local EPICS = { EPIC, GACHA_EPIC }
		it("keeps each Epic colour and its pale tints", function()
			expect(WarmThemeRules.isTintOf(EPIC, EPICS)).to.equal(true)
			expect(WarmThemeRules.isTintOf(GACHA_EPIC, EPICS)).to.equal(true)
			expect(WarmThemeRules.isTintOf(EPIC:Lerp(WHITE, 0.55), EPICS)).to.equal(true) -- the portrait circle
			expect(WarmThemeRules.isTintOf(EPIC:Lerp(WHITE, 0.6), EPICS)).to.equal(true) -- the Index tile
			expect(WarmThemeRules.isTintOf(Color3.fromHex("E3C4FF"), EPICS)).to.equal(true) -- seen in Studio
			expect(WarmThemeRules.isTintOf(GACHA_EPIC:Lerp(WHITE, 0.3), EPICS)).to.equal(true)
		end)
		it("leaves the window purples to the map", function()
			for _, c in { INK, INK_SOFT, PANEL, SPECIAL, WHITE, CREAM } do
				expect(WarmThemeRules.isTintOf(c, EPICS)).to.equal(false)
			end
		end)
	end)
end
