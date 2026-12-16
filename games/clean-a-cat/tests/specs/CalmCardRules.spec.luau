--!strict
return function()
	local CalmCardRules = require(game:GetService("ReplicatedStorage").Shared.CalmCardRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	local function look(over: { [string]: boolean }?): CalmCardRules.Look
		local l: CalmCardRules.Look =
			{ busy = false, tub = false, arms = false, fetch = false, walking = false }
		for k, v in over or {} do
			(l :: any)[k] = v
		end
		return l
	end

	local function calmOn(flag: string): boolean
		return flag == CalmCardRules.FLAG
	end
	local function allOff(_flag: string): boolean
		return false
	end

	describe("CalmCardRules", function()
		it("(calmCards, issue 3164) is a new switch, off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[CalmCardRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, CalmCardRules.FLAG) ~= nil).to.equal(true)
		end)

		it("holds the guide cards with the switch on, never the opening's", function()
			for _, id in { "special", "crate", "build", "newSoap", "hireJo", "gift" } do
				expect(CalmCardRules.holds(id, calmOn)).to.equal(true)
				expect(CalmCardRules.holds(id, allOff)).to.equal(false)
			end
			expect(CalmCardRules.holds("openSpa", calmOn)).to.equal(false)
			expect(CalmCardRules.holds("firstCustomer", calmOn)).to.equal(false)
			expect(CalmCardRules.holds(nil, calmOn)).to.equal(false)
			expect(CalmCardRules.holds("special", nil)).to.equal(false)
		end)

		it("is free only with nothing under way", function()
			expect(CalmCardRules.free(look())).to.equal(true)
			for _, key in { "busy", "tub", "arms", "fetch", "walking" } do
				expect(CalmCardRules.free(look({ [key] = true }))).to.equal(false)
			end
		end)

		it("waits STILL_SECONDS of calm in a row", function()
			local since = CalmCardRules.track(nil, look(), 10)
			expect(since).to.equal(10)
			expect(CalmCardRules.ready(since, 10 + CalmCardRules.STILL_SECONDS - 0.1)).to.equal(
				false
			)
			since = CalmCardRules.track(since, look(), 11)
			expect(since).to.equal(10)
			expect(CalmCardRules.ready(since, 10 + CalmCardRules.STILL_SECONDS)).to.equal(true)
			-- a cat picked up starts the wait again
			since = CalmCardRules.track(since, look({ arms = true }), 12)
			expect(since).to.equal(nil)
			expect(CalmCardRules.ready(since, 100)).to.equal(false)
			since = CalmCardRules.track(since, look(), 20)
			expect(CalmCardRules.ready(since, 22)).to.equal(false)
			expect(CalmCardRules.ready(since, 23)).to.equal(true)
		end)
	end)
end
