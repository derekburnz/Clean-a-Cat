--!strict
-- HireSpotRules (issues 4708 and 4709, switch hireSpot): the Helpers button is lit for the first "Hire Jo" quest only,
-- in a calm moment, and any one thing that comes first takes it away.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Rules = require(Shared:WaitForChild("HireSpotRules"))
	local GuideRules = require(Shared:WaitForChild("GuideRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local GuideViewRules = require(Shared:WaitForChild("GuideViewRules"))

	local function facts(change: { [string]: any }?): any
		local out: { [string]: any } = {
			on = true,
			step = "hireJo",
			ready = false,
			opened = false,
			pointed = true,
			hints = true,
			carrying = false,
			washing = false,
			busy = false,
		}
		for key, value in change or {} do
			out[key] = value
		end
		return out
	end

	describe("HireSpotRules", function()
		it("is for a step the guide has, whose window is Helpers", function()
			local found = false
			for _, step in GuideRules.VARIETY do
				found = found or step.id == Rules.STEP
			end
			expect(found).to.equal(true)
			expect(GuideViewRules.go(Rules.STEP).window).to.equal(Rules.WINDOW)
		end)
		it("lights the button when Jo can be hired and nothing else goes on", function()
			expect(Rules.due(facts())).to.equal(true)
		end)
		it("lights a quest that leads by itself too, also after its window was opened", function()
			for _, opened in { false, true } do
				local change = { step = "shampooUse", leads = true, opened = opened }
				expect(Rules.due(facts(change))).to.equal(true)
			end
			for key, value in
				{ ready = true, pointed = false, carrying = true, washing = true, busy = true } :: {
					[string]: any,
				}
			do
				expect(Rules.due(facts({ step = "shampooUse", leads = true, [key] = value }))).to.equal(
					false
				)
			end
		end)
		it(
			"rings a menu button the arrow has no place beside, also with Hints off (arrowRing)",
			function()
				expect(LiveFlags.OFF_BY_DEFAULT[Rules.RING_FLAG]).to.equal(true)
				local off = { [Rules.RING_FLAG] = true }
				local function isOn(flag: string): boolean
					return not off[flag]
				end
				expect(Rules.givesWay(true, isOn)).to.equal(false)
				off = {}
				expect(Rules.givesWay(true, isOn)).to.equal(true)
				expect(Rules.givesWay(false, isOn)).to.equal(false)
				off = { [Rules.FLAG] = true }
				expect(Rules.givesWay(true, isOn)).to.equal(false)
				expect(Rules.rings(facts({ hints = false, step = "visitStall" }), false)).to.equal(
					true
				)
				expect(Rules.rings(facts(), true)).to.equal(false)
				for _, key in { "carrying", "washing", "busy" } do
					expect(Rules.rings(facts({ [key] = true }), false)).to.equal(false)
				end
			end
		)
		it("tells the arrow the light comes only for a leading quest with Hints on", function()
			expect(Rules.comes(true, true, true)).to.equal(true)
			expect(Rules.comes(false, true, true)).to.equal(false)
			expect(Rules.comes(true, false, true)).to.equal(false)
			expect(Rules.comes(true, true, false)).to.equal(false)
		end)
		it("is still ahead from the quest coming up until Helpers is opened or Jo hired", function()
			expect(Rules.ahead(true, Rules.STEP, false, false, true)).to.equal(true)
			expect(Rules.ahead(false, Rules.STEP, false, false, true)).to.equal(false)
			expect(Rules.ahead(true, "other", false, false, true)).to.equal(false)
			expect(Rules.ahead(true, nil, false, false, true)).to.equal(false)
			expect(Rules.ahead(true, Rules.STEP, true, false, true)).to.equal(false)
			expect(Rules.ahead(true, Rules.STEP, false, true, true)).to.equal(false)
			expect(Rules.ahead(true, Rules.STEP, false, false, false)).to.equal(false)
		end)
		it("stays off for each thing that comes first", function()
			for key, value in
				{
					on = false,
					step = "hireSam",
					ready = true,
					opened = true,
					pointed = false,
					hints = false,
					carrying = true,
					washing = true,
					busy = true,
				} :: { [string]: any }
			do
				expect(Rules.due(facts({ [key] = value }))).to.equal(false)
			end
		end)
		it(
			"counts a wash until its cat has left, not the stage the empty tub keeps after it",
			function()
				for _, stage in { "dirty", "bath", "clean", "claws", "fluffed", "styled" } do
					expect(Rules.washing(stage, false)).to.equal(true)
				end
				expect(Rules.washing("done", true)).to.equal(true)
				expect(Rules.washing("done", false)).to.equal(false)
				expect(Rules.washing("waiting", false)).to.equal(false)
				expect(Rules.washing(nil, false)).to.equal(false)
			end
		)
		it("may light again after one more wash without a hire (hireAgain, issue 5187)", function()
			local function on(_flag: string): boolean
				return true
			end
			local function off(flag: string): boolean
				return flag ~= Rules.AGAIN_FLAG
			end
			expect(Rules.forgets(Rules.STEP, true, on)).to.equal(true)
			expect(Rules.forgets(Rules.STEP, false, on)).to.equal(false)
			expect(Rules.forgets("shampooUse", true, on)).to.equal(false)
			expect(Rules.forgets(nil, true, on)).to.equal(false)
			expect(Rules.forgets(Rules.STEP, true, off)).to.equal(false)
		end)
		it("waits for a calm moment, and starts over after a break", function()
			local since = Rules.track(nil, true, 10)
			expect(since).to.equal(10)
			expect(Rules.shows(since, 10.1)).to.equal(false)
			since = Rules.track(since, true, 11)
			expect(since).to.equal(10)
			expect(Rules.shows(since, 11)).to.equal(true)
			since = Rules.track(since, false, 12)
			expect(since).to.equal(nil)
			expect(Rules.shows(since, 99)).to.equal(false)
		end)
	end)
end
