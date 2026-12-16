--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QuickFitViewRules = require(Shared:WaitForChild("QuickFitViewRules"))
local ShowHowRules = require(Shared:WaitForChild("ShowHowRules"))

return function()
	describe("QuickFitViewRules (thumbClear, issue 3240)", function()
		it("uses the same thumbstick zone as the hints and the UI gate", function()
			for _, area in { Vector2.new(705, 338), Vector2.new(844, 390), Vector2.new(1133, 744) } do
				local zone = ShowHowRules.touchZones(area)[1]
				expect(QuickFitViewRules.zoneTop(area)).to.equal(zone.min.Y)
				expect(QuickFitViewRules.ZONE_WIDE).to.equal(zone.max.X)
			end
		end)

		it("fits one line on a Galaxy A06 and two on the other phones", function()
			-- the menu's top is 72 px down the screen, 45 px buttons, 4.5 px between lines
			expect(
				QuickFitViewRules.linesFit(
					72,
					45,
					4.5,
					QuickFitViewRules.zoneTop(Vector2.new(705, 338))
				)
			).to.equal(1)
			expect(
				QuickFitViewRules.linesFit(
					72,
					45,
					4.5,
					QuickFitViewRules.zoneTop(Vector2.new(667, 375))
				)
			).to.equal(2)
			expect(
				QuickFitViewRules.linesFit(
					72,
					45,
					4.5,
					QuickFitViewRules.zoneTop(Vector2.new(844, 390))
				)
			).to.equal(2)
		end)

		it("keeps the first line however little room there is", function()
			expect(QuickFitViewRules.linesFit(72, 45, 4.5, 60)).to.equal(1)
			expect(QuickFitViewRules.linesFit(72, 0, 4.5, 400)).to.equal(1)
		end)

		it("needs the full 8 px above the zone", function()
			-- two lines end at 72 + 45 + 5 + 45 = 167: they fit with the zone at 175, not at 174
			expect(QuickFitViewRules.linesFit(72, 45, 5, 175)).to.equal(2)
			expect(QuickFitViewRules.linesFit(72, 45, 5, 174)).to.equal(1)
		end)

		it("puts more buttons a line only when the lines do not fit", function()
			expect(QuickFitViewRules.across(5, 3, 2)).to.equal(3)
			expect(QuickFitViewRules.across(7, 4, 2)).to.equal(4)
			expect(QuickFitViewRules.across(5, 3, 1)).to.equal(5)
			expect(QuickFitViewRules.across(7, 4, 1)).to.equal(7)
			expect(QuickFitViewRules.across(7, 2, 3)).to.equal(3)
			expect(QuickFitViewRules.across(0, 3, 1)).to.equal(3)
		end)

		it("says when one line would reach the coins", function()
			expect(QuickFitViewRules.tooWide(16, 400, 500)).to.equal(false)
			expect(QuickFitViewRules.tooWide(16, 500, 500)).to.equal(true)
		end)

		it("starts a low line 8 px to the right of the zone", function()
			expect(QuickFitViewRules.indent(16)).to.equal(192)
			expect(QuickFitViewRules.indent(112)).to.equal(96) -- a TV's side padding
			expect(QuickFitViewRules.indent(300)).to.equal(0)
		end)
	end)
end
