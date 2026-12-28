--!strict
-- MainQuestPayRules (issue 4575, switch mainQuestPays): a finished Main Quest pays by itself once its done card is in
-- plain view.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Rules = require(Shared:WaitForChild("MainQuestPayRules"))
	local GoalAutoRules = require(Shared:WaitForChild("GoalAutoRules"))
	local ClaimCoinsRules = require(Shared:WaitForChild("ClaimCoinsRules"))

	local function flags(off: string?): (string) -> boolean
		return function(flag: string): boolean
			return flag ~= off
		end
	end

	local function look(change: { [string]: boolean }?): any
		local out =
			{ covered = false, busy = false, landing = false, washing = false, loading = false }
		for key, value in change or {} do
			(out :: any)[key] = value
		end
		return out
	end

	describe("MainQuestPayRules.on", function()
		it("does nothing with its switch or questTapClaim off", function()
			expect(Rules.on(flags())).to.equal(true)
			expect(Rules.on(flags(Rules.FLAG))).to.equal(false)
			expect(Rules.on(flags("questTapClaim"))).to.equal(false)
		end)
	end)

	describe("MainQuestPayRules.now (issue 4722)", function()
		it("stands on mainQuestPays and questTapClaim", function()
			expect(Rules.now(flags())).to.equal(true)
			for _, off in { Rules.NOW_FLAG, Rules.FLAG, "questTapClaim", "guideClaim" } do
				expect(Rules.now(flags(off))).to.equal(false)
			end
		end)
		it("has the server pay, in half a second at most", function()
			expect(GoalAutoRules.on(flags())).to.equal(true)
			expect(GoalAutoRules.checkEvery(flags()) + GoalAutoRules.beat(flags()) <= 0.5).to.equal(
				true
			)
			-- off: the device asks, as before
			expect(GoalAutoRules.on(flags(Rules.NOW_FLAG))).to.equal(false)
			expect(GoalAutoRules.beat(flags(Rules.NOW_FLAG))).to.equal(GoalAutoRules.BEAT)
			expect(GoalAutoRules.checkEvery(flags(Rules.NOW_FLAG))).to.equal(GoalAutoRules.CHECK)
		end)
	end)

	describe("MainQuestPayRules.due", function()
		it("pays once the card was in plain view for HOLD seconds", function()
			local since = Rules.track(nil, look(), 10)
			expect(Rules.due(since, 10)).to.equal(false)
			since = Rules.track(since, look(), 10 + Rules.HOLD)
			expect(Rules.due(since, 10 + Rules.HOLD)).to.equal(true)
		end)
		it("starts again after anything that covers it", function()
			for _, what in { "covered", "busy", "landing", "washing", "loading" } do
				local since = Rules.track(10, look({ [what] = true }), 20)
				expect(since).to.equal(nil)
				expect(Rules.due(since, 20)).to.equal(false)
				expect(Rules.track(since, look(), 21)).to.equal(21)
			end
		end)
		it("shows a quest the server has paid sooner than it asks for one (issue 4722)", function()
			expect(Rules.due(10, 10 + Rules.SHOW, true)).to.equal(true)
			expect(Rules.due(10, 10 + Rules.SHOW)).to.equal(false)
			expect(Rules.due(nil, 10, true)).to.equal(false)
		end)
		it("lets a usual recap's coins land first", function()
			expect(Rules.LAND + Rules.HOLD >= ClaimCoinsRules.length(ClaimCoinsRules.MOST)).to.equal(
				true
			)
		end)
	end)
end
