--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local SureButtonRules = require(Shared:WaitForChild("SureButtonRules")) :: any
	local WarmThemeRules = require(Shared:WaitForChild("WarmThemeRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	describe("SureButtonRules (issue 3283)", function()
		it("ships behind its switch, off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[SureButtonRules.FLAG]).to.equal(true)
		end)

		it("says one short word for each kind", function()
			expect(SureButtonRules.word("buy")).to.equal("Buy?")
			expect(SureButtonRules.word("roll")).to.equal("Roll?")
			expect(#SureButtonRules.word("roll") <= 5).to.equal(true)
		end)

		it("draws no green on green: the tick reads on its white badge", function()
			local ratio = WarmThemeRules.contrast(SureButtonRules.TICK, SureButtonRules.BADGE_FILL)
			expect(ratio >= 4.5).to.equal(true)
			-- and the badge stands apart from the green face under it (the booth's lower, darker green)
			local face =
				WarmThemeRules.contrast(SureButtonRules.BADGE_FILL, Color3.fromHex("43B54A"))
			expect(face >= 1.25).to.equal(true)
		end)

		it("keeps the tick inside the round badge", function()
			expect(#SureButtonRules.BARS).to.equal(2)
			for _, bar in SureButtonRules.BARS do
				local half = bar.length / 2
				local turn = math.rad(bar.turn)
				for _, side in { -1, 1 } do
					local x = bar.x + side * half * math.cos(turn) - 0.5
					local y = bar.y + side * half * math.sin(turn) - 0.5
					-- each end, cap included, stays inside the badge's circle with a little air
					expect(math.sqrt(x * x + y * y) <= 0.42).to.equal(true)
				end
			end
		end)

		it("drops the word, never the badge, when a tile is too narrow", function()
			expect(SureButtonRules.keepsWord(34, 48, nil)).to.equal(true)
			expect(SureButtonRules.keepsWord(34, 48, 150)).to.equal(true)
			-- 8 + 22 + 34 + 6 + ceil(48 * 1.2) + 6 = 134
			expect(SureButtonRules.width(34, 48)).to.equal(134)
			expect(SureButtonRules.keepsWord(34, 48, 134)).to.equal(true)
			expect(SureButtonRules.keepsWord(34, 48, 133)).to.equal(false)
			expect(SureButtonRules.keepsWord(34, 72, 128)).to.equal(false)
		end)

		it(
			"keeps the word in a snug tile at the normal text size, not at a larger one (shardFit)",
			function()
				-- the Snow Globe's 140 px shard tile on a phone: badge 48, "Buy?" measures 52 at the normal size
				expect(SureButtonRules.keepsWord(48, 52, 140)).to.equal(false)
				-- 22 + 48 + 6 + ceil(52 * 1.1) = 134
				expect(SureButtonRules.faceWidth(48, 52)).to.equal(134)
				expect(SureButtonRules.keepsWord(48, 52, 140, true)).to.equal(true)
				expect(SureButtonRules.keepsWord(48, 60, 140, true)).to.equal(false) -- Large, 1.15
				expect(SureButtonRules.keepsWord(48, 78, 140, true)).to.equal(false) -- Largest, 1.5
			end
		)

		it("joins the two bars at the tick's corner", function()
			local short, long = SureButtonRules.BARS[1], SureButtonRules.BARS[2]
			local function tip(bar: any, side: number): (number, number)
				local reach = (bar.length - SureButtonRules.THICK) / 2
				local turn = math.rad(bar.turn)
				return bar.x + side * reach * math.cos(turn), bar.y + side * reach * math.sin(turn)
			end
			local ax, ay = tip(short, 1)
			local bx, by = tip(long, -1)
			expect(math.abs(ax - bx) < 0.001).to.equal(true)
			expect(math.abs(ay - by) < 0.001).to.equal(true)
		end)
	end)
end
