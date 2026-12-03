--!strict
return function()
	local BowFrontRules = require(game:GetService("ReplicatedStorage").Shared.BowFrontRules)

	describe("BowFrontRules (bowFront, issue 1521)", function()
		it(
			"puts one bow in the middle of the lower screen, on a phone and on a big screen",
			function()
				for _, viewport in
					{ Vector2.new(844, 390), Vector2.new(1920, 1080), Vector2.new(390, 844) }
				do
					local at = BowFrontRules.screen(1, 1, viewport)
					expect(at.X).to.be.near(viewport.X / 2, 1e-6)
					expect(at.Y > viewport.Y * 0.6).to.equal(true) -- the lower part
					expect(at.Y < viewport.Y * 0.9).to.equal(true) -- and not on the bottom edge
				end
			end
		)

		it("sets three bows side by side round the middle, all on screen", function()
			for _, viewport in { Vector2.new(844, 390), Vector2.new(390, 844) } do
				local left = BowFrontRules.screen(1, 3, viewport)
				local mid = BowFrontRules.screen(2, 3, viewport)
				local right = BowFrontRules.screen(3, 3, viewport)
				expect(mid.X).to.be.near(viewport.X / 2, 1e-6)
				expect(mid.X - left.X).to.be.near(right.X - mid.X, 1e-6)
				expect(left.X > viewport.X * 0.05).to.equal(true)
				expect(right.X < viewport.X * 0.95).to.equal(true)
				expect(left.Y).to.equal(mid.Y)
			end
		end)

		it("floats the bow in front of the tub's rim, never at the camera's lens", function()
			-- the wash screen's front camera stands about 9.2 studs from the cat; the rim is 3 studs out
			local depth = BowFrontRules.depth(9.2)
			expect(depth < 9.2 - 3).to.equal(true)
			expect(depth >= BowFrontRules.LEAST_DEPTH).to.equal(true)
			expect(BowFrontRules.depth(1)).to.equal(BowFrontRules.LEAST_DEPTH)
			expect(BowFrontRules.depth(0 / 0)).to.equal(BowFrontRules.LEAST_DEPTH)
		end)

		it("keeps the bow the same size on screen at any depth and field of view", function()
			for _, case in
				{ { depth = 5.4, fov = 50 }, { depth = 4, fov = 70 }, { depth = 6.5, fov = 40 } }
			do
				local scale = BowFrontRules.scale(case.depth, case.fov)
				local tall = 2 * case.depth * math.tan(math.rad(case.fov) / 2) -- studs the screen shows at that depth
				expect(scale * BowFrontRules.BASE_WIDTH / tall).to.be.near(BowFrontRules.SEEN, 1e-6)
			end
		end)

		it("holds the scale inside its limits", function()
			expect(BowFrontRules.scale(100, 70)).to.equal(BowFrontRules.SCALE_MOST)
			expect(BowFrontRules.scale(0.1, 50)).to.equal(BowFrontRules.SCALE_LEAST)
			expect(BowFrontRules.scale(0 / 0, 50)).to.equal(1)
		end)

		it("bobs a little, and not at all under Reduced Motion", function()
			local most = 0
			for step = 0, 40 do
				most = math.max(most, math.abs(BowFrontRules.bob(step * 0.1, false)))
				expect(BowFrontRules.bob(step * 0.1, true)).to.equal(0)
			end
			expect(most > 0).to.equal(true)
			expect(most <= BowFrontRules.BOB + 1e-9).to.equal(true)
			expect(BowFrontRules.bob(0 / 0, false)).to.equal(0)
		end)
	end)
end
