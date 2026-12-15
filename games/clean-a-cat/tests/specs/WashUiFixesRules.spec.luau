--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local KidWordsRules = require(Shared:WaitForChild("KidWordsRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local WashUiFixesRules = require(Shared:WaitForChild("WashUiFixesRules"))

return function()
	describe("WashUiFixesRules", function()
		it("is off by default (issue 3166)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[WashUiFixesRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, WashUiFixesRules.FLAG) ~= nil).to.equal(true)
		end)

		it("lets the recap X only close with the switch on, and Next cat still fetch", function()
			expect(WashUiFixesRules.fetches(WashUiFixesRules.CLOSE, true)).to.equal(false)
			expect(WashUiFixesRules.fetches(WashUiFixesRules.NEXT, true)).to.equal(true)
			expect(WashUiFixesRules.fetches(nil, true)).to.equal(true) -- replaced or switched off: as before
		end)

		it("fetches on every close with the switch off", function()
			expect(WashUiFixesRules.fetches(WashUiFixesRules.CLOSE, false)).to.equal(true)
			expect(WashUiFixesRules.fetches(WashUiFixesRules.NEXT, false)).to.equal(true)
			expect(WashUiFixesRules.fetches(nil, false)).to.equal(true)
		end)

		it(
			"counts a visit's first washes as early whatever the save holds, with the switch on",
			function()
				local n = KidWordsRules.EARLY_WASHES
				-- an old save: kidWords' own answer is false (the photo is in its step list)
				local kid = KidWordsRules.early(0, true)
				expect(kid).to.equal(false)
				expect(WashUiFixesRules.early(0, n, kid, true)).to.equal(true)
				expect(WashUiFixesRules.early(n - 1, n, kid, true)).to.equal(true)
				expect(WashUiFixesRules.early(n, n, kid, true)).to.equal(false)
				-- off: kidWords decides
				expect(WashUiFixesRules.early(0, n, kid, false)).to.equal(false)
				expect(WashUiFixesRules.early(0, n, true, false)).to.equal(true)
			end
		)

		it("gives the early wait of 1.5 s to a returning player's first washes", function()
			local early = WashUiFixesRules.early(
				0,
				KidWordsRules.EARLY_WASHES,
				KidWordsRules.early(0, true),
				true
			)
			expect(KidWordsRules.wait(3, early)).to.equal(KidWordsRules.EARLY_WAIT)
		end)

		it("keeps the hold hand hidden while the bar moves", function()
			local m = WashUiFixesRules.MOVING
			expect(WashUiFixesRules.handDue(true, 10, 10 + m / 2, true)).to.equal(false)
			expect(WashUiFixesRules.handDue(true, 10, 10 + m, true)).to.equal(true)
			expect(WashUiFixesRules.handDue(true, nil, 10, true)).to.equal(true) -- not moved yet: as before
			expect(WashUiFixesRules.handDue(false, nil, 10, true)).to.equal(false)
		end)

		it("leaves the hold hand as before with the switch off", function()
			expect(WashUiFixesRules.handDue(true, 10, 10.1, false)).to.equal(true)
			expect(WashUiFixesRules.handDue(false, 10, 30, false)).to.equal(false)
		end)

		it("waits longer than a lift's 0.6 s gap between brush strokes", function()
			expect(WashUiFixesRules.MOVING > 0.6 * 2).to.equal(true)
		end)
	end)
end
