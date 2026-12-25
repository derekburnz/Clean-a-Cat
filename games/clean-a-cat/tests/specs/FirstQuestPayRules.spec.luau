--!strict
-- FirstQuestPayRules (issue 4575, switch firstQuestPays): the first Main Quest pays by itself once its done card is in
-- plain view; every later quest waits for its tap.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Rules = require(Shared:WaitForChild("FirstQuestPayRules"))
	local GuideRules = require(Shared:WaitForChild("GuideRules"))

	local function flags(off: string?): (string) -> boolean
		return function(flag: string): boolean
			return flag ~= off
		end
	end

	local function look(change: { [string]: boolean }?): any
		local out = { covered = false, busy = false, washing = false, loading = false }
		for key, value in change or {} do
			(out :: any)[key] = value
		end
		return out
	end

	describe("FirstQuestPayRules.pays", function()
		it("is the first quest of each list and no other", function()
			for _, base in { 0, GuideRules.PATH_BASE, GuideRules.VARIETY_BASE } do
				expect(Rules.pays(base + 1, flags())).to.equal(true)
				expect(Rules.pays(base + 2, flags())).to.equal(false)
			end
			expect(Rules.pays(nil, flags())).to.equal(false)
		end)
		it("is the quest done at the 2nd cat", function()
			local step = GuideRules.stepNow(GuideRules.VARIETY_BASE + 1, flags())
			expect(step ~= nil and step.goal).to.equal(2)
			expect(step ~= nil and step.counts).to.equal("wash")
		end)
		it("does nothing with its switch or questTapClaim off", function()
			local first = GuideRules.VARIETY_BASE + 1
			expect(Rules.pays(first, flags(Rules.FLAG))).to.equal(false)
			expect(Rules.pays(first, flags("questTapClaim"))).to.equal(false)
		end)
	end)

	describe("FirstQuestPayRules.due", function()
		it("pays once the card was in plain view for HOLD seconds", function()
			local since = Rules.track(nil, look(), 10)
			expect(Rules.due(since, 10)).to.equal(false)
			since = Rules.track(since, look(), 10 + Rules.HOLD)
			expect(Rules.due(since, 10 + Rules.HOLD)).to.equal(true)
		end)
		it("starts again after anything that covers it", function()
			for _, what in { "covered", "busy", "washing", "loading" } do
				local since = Rules.track(10, look({ [what] = true }), 20)
				expect(since).to.equal(nil)
				expect(Rules.due(since, 20)).to.equal(false)
				expect(Rules.track(since, look(), 21)).to.equal(21)
			end
		end)
	end)
end
