--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local PhotoTapRules = require(Shared:WaitForChild("PhotoTapRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	describe("PhotoTapRules (photoTap, issue 3330)", function()
		it("ships behind a switch that starts off", function()
			expect(LiveFlags.OFF_BY_DEFAULT[PhotoTapRules.FLAG]).to.equal(true)
		end)
		it(
			"a forgiving tap: at least a thumb wide on every screen, never half the screen",
			function()
				-- a small phone, a phone, a tablet, a desktop, a TV
				for _, size in
					{ { 667, 375 }, { 844, 390 }, { 1180, 820 }, { 1920, 1080 }, { 3840, 2160 } }
				do
					local reach = PhotoTapRules.reach(size[1], size[2])
					expect(reach >= 44).to.equal(true)
					expect(reach <= size[2] / 4 + 60).to.equal(true)
					expect(PhotoTapRules.takes(reach - 1, size[1], size[2], false)).to.equal(true)
					expect(PhotoTapRules.takes(reach + 1, size[1], size[2], false)).to.equal(false)
				end
				expect(PhotoTapRules.reach(0 / 0, 400)).to.equal(PhotoTapRules.REACH_LEAST)
				expect(PhotoTapRules.reach(0, 0)).to.equal(PhotoTapRules.REACH_LEAST)
			end
		)
		it("a tap on the cat is never a photo, however near the camera", function()
			expect(PhotoTapRules.takes(0, 844, 390, true)).to.equal(false)
			expect(PhotoTapRules.takes(0 / 0, 844, 390, false)).to.equal(false)
		end)
		it("outlines the stand on the first photo at once, later only after a wait", function()
			expect(PhotoTapRules.outlined(true, 0)).to.equal(true)
			expect(PhotoTapRules.outlined(false, 0)).to.equal(false)
			expect(PhotoTapRules.outlined(false, PhotoTapRules.IDLE - 0.01)).to.equal(false)
			expect(PhotoTapRules.outlined(false, PhotoTapRules.IDLE)).to.equal(true)
			expect(PhotoTapRules.outlined(false, 0 / 0)).to.equal(false)
		end)
		it("bobs slower than three times a second, and holds still for Reduced Motion", function()
			expect(PhotoTapRules.PERIOD >= 1 / 3).to.equal(true)
			expect(PhotoTapRules.wave(0.2, true)).to.equal(0.5)
			for step = 0, 40 do
				local wave = PhotoTapRules.wave(step * 0.05, false)
				expect(wave >= 0 and wave <= 1).to.equal(true)
			end
		end)
	end)
end
