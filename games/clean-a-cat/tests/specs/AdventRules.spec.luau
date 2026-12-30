--!strict
return function()
	local AdventRules = require(game:GetService("ReplicatedStorage").Shared.AdventRules)
	local PassWearRules = require(game:GetService("ReplicatedStorage").Shared.PassWearRules)

	describe(
		"AdventRules (the calendar is gone, issue 4713; its star stays, issue 2225)",
		function()
			it("cleans the opened list a save carries", function()
				local cleaned = AdventRules.clean({ 13, 12, 12, 0, 25, 3.5, "x" })
				expect(#cleaned).to.equal(2)
				expect(cleaned[1]).to.equal(12)
				expect(#AdventRules.clean(nil)).to.equal(0)
				expect(#AdventRules.clean("12,13")).to.equal(0)
			end)

			it(
				"keeps the star for a save that opened door 24, and gives it to nobody else",
				function()
					local function starFor(adventOpened: unknown): string?
						return PassWearRules.kept(AdventRules.clean(adventOpened))[1]
					end
					local all: { number } = {}
					for door = 1, AdventRules.DOORS do
						table.insert(all, door)
					end
					expect(starFor(nil)).to.equal(nil) -- a new save
					expect(starFor({ 12, 13, 18, 23 })).to.equal(nil) -- some days
					expect(starFor(all)).to.equal(AdventRules.STAR) -- every day
					expect(starFor({ AdventRules.STAR_DOOR })).to.equal("AdventStar")
				end
			)
		end
	)
end
