--!strict
-- ClaimPointRules (issue 4475, switch firstClaimArrow): the arrow on the goal card's Claim shows for the first quest
-- only, once the recap is gone and until something else comes first.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Rules = require(Shared:WaitForChild("ClaimPointRules"))
	local GuideRules = require(Shared:WaitForChild("GuideRules"))

	local function facts(change: { [string]: any }?): any
		local out: { [string]: any } = {
			on = true,
			at = GuideRules.PATH_BASE + 1,
			hints = true,
			carrying = false,
			busy = false,
			target = true,
			free = true,
		}
		for key, value in change or {} do
			out[key] = value
		end
		return out
	end

	describe("ClaimPointRules.due", function()
		it("shows while the first quest waits for its Claim", function()
			expect(Rules.due(facts())).to.equal(true)
		end)
		it("stays off for each thing that comes first", function()
			expect(Rules.due(facts({ on = false }))).to.equal(false)
			expect(Rules.due(facts({ hints = false }))).to.equal(false)
			expect(Rules.due(facts({ carrying = true }))).to.equal(false)
			expect(Rules.due(facts({ busy = true }))).to.equal(false)
			expect(Rules.due(facts({ target = false }))).to.equal(false)
			expect(Rules.due(facts({ free = false }))).to.equal(false)
		end)
	end)

	describe("ClaimPointRules.first", function()
		it("is the first goal of each list and no other", function()
			for _, base in { 0, GuideRules.PATH_BASE, GuideRules.VARIETY_BASE } do
				expect(Rules.first(base + 1)).to.equal(true)
				expect(Rules.first(base + 2)).to.equal(false)
			end
		end)
		it("waits for the save and takes no odd value", function()
			expect(Rules.first(nil)).to.equal(false)
			expect(Rules.first("1")).to.equal(false)
			expect(Rules.first(0)).to.equal(false)
			expect(Rules.first(0 / 0)).to.equal(false)
		end)
	end)
end
