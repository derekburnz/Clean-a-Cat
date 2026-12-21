--!strict
return function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local GuideRules = require(ReplicatedStorage.Shared.GuideRules)
	local OpenArrowRules = require(ReplicatedStorage.Shared.OpenArrowRules)

	-- the Galaxy A06's view in the first minute pass (docs/playtests/2026-12-first-minute-android.md)
	local PHONE = Vector2.new(705, 338)
	local FOV = 70

	describe("OpenArrowRules (openArrow)", function()
		it("shows only in the opening and on each list's first goal", function()
			expect(OpenArrowRules.early(nil)).to.equal(true)
			expect(OpenArrowRules.early(1)).to.equal(true)
			expect(OpenArrowRules.early(GuideRules.VARIETY_BASE + 1)).to.equal(true)
			expect(OpenArrowRules.early(2)).to.equal(false)
			expect(OpenArrowRules.early(GuideRules.VARIETY_BASE + 8)).to.equal(false)
		end)

		it("hides while the target is on the screen", function()
			local at, angle = OpenArrowRules.place(Vector3.new(0, -2, -20), PHONE, FOV, true)
			expect(at).to.equal(nil)
			expect(angle).to.equal(nil)
		end)

		it(
			"points behind the camera to the target's side, at the side edge, clear of the touch controls",
			function()
				-- the tub 46 studs behind and to the left (139 degrees off the view)
				local at, angle = OpenArrowRules.place(Vector3.new(-30, -4, 35), PHONE, FOV, true)
				expect(at).to.be.ok()
				local spot = at :: Vector2
				expect(spot.X <= PHONE.X * OpenArrowRules.SIDE + 0.01).to.equal(true)
				expect(spot.Y <= PHONE.Y * (1 - OpenArrowRules.BOTTOM) + 0.01).to.equal(true)
				expect(spot.Y >= PHONE.Y * OpenArrowRules.TOP - 0.01).to.equal(true)
				-- points left (180), tipped a little down
				expect(math.abs(math.abs(angle :: number) - 180) < 30).to.equal(true)

				local right =
					OpenArrowRules.place(Vector3.new(12, -2, 15), PHONE, FOV, true) :: Vector2
				expect(right.X >= PHONE.X * (1 - OpenArrowRules.SIDE) - 0.01).to.equal(true)
			end
		)

		it("points to a target ahead but off the screen's side", function()
			local at, angle = OpenArrowRules.place(Vector3.new(40, 0, -10), PHONE, FOV, false)
			expect(at).to.be.ok()
			expect(math.abs(angle :: number) < 30).to.equal(true)
		end)

		it("keeps away from a broken view", function()
			expect(OpenArrowRules.place(Vector3.new(0, 0, 10), Vector2.zero, FOV, true)).to.equal(
				nil
			)
		end)
	end)
end
