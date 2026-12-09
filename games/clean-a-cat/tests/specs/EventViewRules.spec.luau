--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EventRules = require(Shared:WaitForChild("EventRules"))
local EventViewRules = require(Shared:WaitForChild("EventViewRules"))

return function()
	describe("EventViewRules.short", function()
		it("gives every effect a picture", function()
			for _, cap in EventRules.EFFECTS do
				expect(EventViewRules.PICTURES[cap.name] ~= nil).to.equal(true)
			end
		end)

		it("reads the multiplier with no time", function()
			expect((EventViewRules.short("coins", 2, 80 * 60))).to.equal("2x")
			expect((EventViewRules.short("visitors", 1.5, 80 * 60))).to.equal("1.5x")
			local words, picture = EventViewRules.short("rareRush", 2, 60)
			expect(words).to.equal("2x")
			expect(picture).to.equal("Sparkle")
		end)

		it("calls the free bow Free beside the bow", function()
			local words, picture = EventViewRules.short("freeBow", 1, 600)
			expect(words).to.equal("Free")
			expect(picture).to.equal("Bow")
		end)

		it("shows nothing when the full line shows nothing", function()
			expect((EventViewRules.short("coins", 2, 0))).to.equal(nil)
			expect((EventViewRules.short("coins", 1, 600))).to.equal(nil)
			expect((EventViewRules.short("nope", 2, 600))).to.equal(nil)
		end)
	end)
end
