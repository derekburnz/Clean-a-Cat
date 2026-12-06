--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local TouchZoneRules = require(Shared:WaitForChild("TouchZoneRules"))

return function()
	describe("TouchZoneRules", function()
		it("has a switch that is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[TouchZoneRules.RECAP_FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, TouchZoneRules.RECAP_FLAG) ~= nil).to.equal(true)
		end)

		it("puts the zones where the UI gate checks them", function()
			-- a small phone (iPhone SE, 667 x 375): the small layout
			local small = TouchZoneRules.zones(667, 375)
			expect(small[1].x1).to.equal(0)
			expect(small[1].y1).to.equal(375 - 180)
			expect(small[1].x2).to.equal(200)
			expect(small[1].y2).to.equal(375)
			expect(small[2].x1).to.equal(667 - 95)
			expect(small[2].y1).to.equal(375 - 90)
			expect(small[2].x2).to.equal(667 - 25)
			expect(small[2].y2).to.equal(375 - 20)
			-- a tablet (1024 x 768): the big layout
			local big = TouchZoneRules.zones(1024, 768)
			expect(big[1].y1).to.equal(768 - 230)
			expect(big[2].x1).to.equal(1024 - 170)
			expect(big[2].y1).to.equal(768 - 210)
			expect(big[2].x2).to.equal(1024 - 50)
			expect(big[2].y2).to.equal(768 - 90)
		end)

		it("says the small phone's recap card covers the controls", function()
			-- the nine-row card on the 667 x 375 phone, as the UI gate draws it: 631 x 255 at (18, 114)
			expect(TouchZoneRules.covers(18, 114, 631, 255, 667, 375)).to.equal(true)
			-- and on the 844 x 390 phone: 660 x 255 at (92, 121)
			expect(TouchZoneRules.covers(92, 121, 660, 255, 844, 390)).to.equal(true)
		end)

		it("leaves the controls alone when a card is clear of them", function()
			-- a card in the middle of a desktop-size touch screen, clear of both zones
			expect(TouchZoneRules.covers(400, 100, 480, 300, 1280, 720)).to.equal(false)
			-- touching a zone's edge by the slack or less is not covering it
			expect(TouchZoneRules.covers(200 - TouchZoneRules.SLACK, 0, 300, 720, 1280, 720)).to.equal(
				false
			)
			expect(TouchZoneRules.covers(200 - TouchZoneRules.SLACK - 1, 0, 300, 720, 1280, 720)).to.equal(
				true
			)
			-- beside the jump button but above it
			expect(TouchZoneRules.covers(1000, 100, 250, 400, 1280, 720)).to.equal(false)
			expect(TouchZoneRules.covers(1000, 100, 250, 430, 1280, 720)).to.equal(true)
		end)

		it("is false for a card or a screen with no size", function()
			expect(TouchZoneRules.covers(0, 0, 0, 0, 667, 375)).to.equal(false)
			expect(TouchZoneRules.covers(0, 300, 100, 60, 0, 0)).to.equal(false)
		end)
	end)
end
