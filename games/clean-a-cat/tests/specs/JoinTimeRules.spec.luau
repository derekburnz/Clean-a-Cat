--!strict
-- JoinTimeRules (switch joinFast, issue 3997): the join's step times as one output line.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Rules = require(Shared:WaitForChild("JoinTimeRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	describe("JoinTimeRules (joinFast, issue 3997)", function()
		it("writes each step with its seconds, in the join's order", function()
			local line = Rules.line({
				buttons = 2.94,
				screen = 2.9,
				pictures = 1.26,
				save = 1.61,
				switches = 0.4,
			})
			expect(line).to.equal(
				"JoinTimes: switches read 0.4 s, save in 1.6 s, HUD pictures in 1.3 s, "
					.. "loading screen gone 2.9 s, menu buttons shown 2.9 s (from the client's start)"
			)
		end)

		it("names a step that never came", function()
			local line = Rules.line({ switches = 0.4, save = 1.6, pictures = 0.5, screen = 2 })
			expect(string.find(line, "menu buttons shown not yet", 1, true) ~= nil).to.equal(true)
			expect(string.find(Rules.line({}), "switches read not yet", 1, true) ~= nil).to.equal(
				true
			)
			expect(string.find(Rules.line({ save = 0 / 0 }), "save in not yet", 1, true) ~= nil).to.equal(
				true
			)
		end)

		it("is written when every step is in, or at the give up time", function()
			local all = { switches = 0, save = 1, pictures = 1, screen = 2, buttons = 2 }
			expect(Rules.complete(all)).to.equal(true)
			expect(Rules.finished(all, 2)).to.equal(true)
			local part = { switches = 0, save = 1 }
			expect(Rules.complete(part)).to.equal(false)
			expect(Rules.finished(part, Rules.GIVE_UP - 1)).to.equal(false)
			expect(Rules.finished(part, Rules.GIVE_UP)).to.equal(true)
		end)

		it("has words for every step and ships off by default", function()
			for _, step in Rules.STEPS do
				expect(type(Rules.SAY[step])).to.equal("string")
			end
			expect(LiveFlags.OFF_BY_DEFAULT[Rules.FLAG]).to.equal(true)
		end)
	end)
end
