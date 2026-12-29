--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local TapRubRules = require(Shared:WaitForChild("TapRubRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	describe("TapRubRules (issue 5169)", function()
		it("counts a press that hardly moved, and only with the switch on", function()
			expect(TapRubRules.counts(true, 0, math.huge)).to.equal(true)
			expect(TapRubRules.counts(true, TapRubRules.STILL, 1)).to.equal(true)
			expect(TapRubRules.counts(false, 0, math.huge)).to.equal(false)
		end)

		it("counts nothing more for a press that rubbed", function()
			expect(TapRubRules.counts(true, TapRubRules.STILL + 0.01, 1)).to.equal(false)
		end)

		it("keeps the fastest tapping slower than an easy rub", function()
			expect(TapRubRules.counts(true, 0, TapRubRules.GAP - 0.01)).to.equal(false)
			-- 6 studs a second is a steady grown up's rub
			expect(TapRubRules.TRAVEL / TapRubRules.GAP <= 3 + 1e-6).to.equal(true)
		end)

		it("knows the steps that are rubbed", function()
			for _, step in { "scrub", "lather", "brush" } do
				expect(TapRubRules.rubs(step)).to.equal(true)
			end
			for _, step in { "rinse", "dry", "claws", "perfume" } do
				expect(TapRubRules.rubs(step)).to.equal(false)
			end
			expect(TapRubRules.rubs(nil)).to.equal(false)
		end)

		it("rubs the hand in circles, up and down for the brush, and not at all in the rinse", function()
			local widest: number, tallest: number = 0, 0
			local brushWide: number, brushTall: number = 0, 0
			for i = 0, 20 do
				local t = i / 20 * TapRubRules.LOOP
				local x, y = TapRubRules.hand("scrub", t)
				widest, tallest = math.max(widest, math.abs(x)), math.max(tallest, math.abs(y))
				x, y = TapRubRules.hand("brush", t)
				brushWide, brushTall =
					math.max(brushWide, math.abs(x)), math.max(brushTall, math.abs(y))
				x, y = TapRubRules.hand("rinse", t)
				expect(x == 0 and y == 0).to.equal(true)
			end
			expect(widest > 0.4 and tallest > 0.4).to.equal(true)
			expect(brushWide).to.equal(0)
			expect(brushTall > 0.4).to.equal(true)
		end)

		it("ships behind its switch, off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[TapRubRules.FLAG]).to.equal(true)
		end)
	end)
end
