--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local EventTallyRules = require(Shared:WaitForChild("EventTallyRules"))
	local OnboardingV4Rules = require(Shared:WaitForChild("OnboardingV4Rules"))
	local Rules = require(Shared:WaitForChild("QuitWhenRules"))
	local TelemetryRules = require(Shared:WaitForChild("TelemetryRules"))

	describe("QuitWhenRules (quitWhen, issue 5114)", function()
		it("says the step, the minutes and what the player was doing", function()
			local value, fields = Rules.ready({
				step = { number = 16, name = "cat_taken" },
				leave = { seconds = 100, activity = "carrying" },
			})
			expect(value).to.equal(16)
			expect(table.concat(fields :: { string }, "|")).to.equal(
				"cat_taken|first_1_3m|carrying"
			)
		end)

		it("is ready once, whichever half comes first", function()
			for _, stepFirst in { true, false } do
				local halves: Rules.Halves = {}
				if stepFirst then
					halves.step = { number = 2, name = "loaded" }
				else
					halves.leave = { seconds = 5, activity = "idle" }
				end
				expect(Rules.ready(halves)).to.equal(nil)
				halves.step = { number = 2, name = "loaded" }
				halves.leave = { seconds = 5, activity = "idle" }
				expect(Rules.ready(halves)).to.equal(2)
				expect(Rules.ready(halves)).to.equal(nil)
			end
		end)

		it("says nothing for a later session, which has no step", function()
			expect(Rules.ready({ leave = { seconds = 100, activity = "idle" } })).to.equal(nil)
		end)

		it("sends names Roblox takes, and our own store counts them", function()
			expect(TelemetryRules.validName(Rules.EVENT)).to.equal(true)
			for step = 1, OnboardingV4Rules.COUNT do
				local name = OnboardingV4Rules.name(step) :: string
				expect(TelemetryRules.cleanField(name)).to.equal(name)
			end
			expect(EventTallyRules.row(Rules.EVENT, { "cat_taken", "first_1_3m", "idle" }, "phone")).to.equal(
				"quit_when|cat_taken|first_1_3m|idle|"
			)
		end)
	end)
end
