--!strict
return function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local BoxPointRules = require(ReplicatedStorage.Shared.BoxPointRules)

	describe("BoxPointRules (boxPoint)", function()
		it("grows with the screen and stays big on a small phone", function()
			expect(BoxPointRules.size(0.5)).to.equal(BoxPointRules.LEAST)
			expect(BoxPointRules.size(1)).to.equal(BoxPointRules.SIZE)
			expect(BoxPointRules.size(1.5) > BoxPointRules.size(1)).to.equal(true)
			expect(BoxPointRules.LEAST >= 64).to.equal(true) -- never smaller than the arrow it replaces
		end)

		it("bounces up from the box's top and never into the box", function()
			local most = 0
			for i = 0, 100 do
				local up = BoxPointRules.lift(i * 0.03, false)
				expect(up >= BoxPointRules.LIFT).to.equal(true)
				most = math.max(most, up)
			end
			expect(most > BoxPointRules.LIFT + BoxPointRules.BOB * 0.9).to.equal(true)
		end)

		it("counts as on the screen by its middle, ahead of the camera only", function()
			local view = Vector2.new(705, 338)
			expect(BoxPointRules.onScreen(Vector3.new(350, 200, 10), 84, view)).to.equal(true)
			-- the box just under the screen's bottom, the arrow still in view
			expect(BoxPointRules.onScreen(Vector3.new(350, 360, 10), 84, view)).to.equal(true)
			expect(BoxPointRules.onScreen(Vector3.new(350, 400, 10), 84, view)).to.equal(false)
			expect(BoxPointRules.onScreen(Vector3.new(-5, 200, 10), 84, view)).to.equal(false)
			expect(BoxPointRules.onScreen(Vector3.new(350, 200, -10), 84, view)).to.equal(false)
		end)

		it("holds still with Reduced Motion", function()
			expect(BoxPointRules.lift(0.3, true)).to.equal(BoxPointRules.LIFT)
			expect(BoxPointRules.lift(1.1, true)).to.equal(BoxPointRules.LIFT)
		end)
	end)
end
