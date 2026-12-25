--!strict
return function()
	local Rules = require(game:GetService("ReplicatedStorage").Shared.AdWordRules)

	local function join(launch: unknown): () -> unknown
		return function()
			return launch
		end
	end

	describe("AdWordRules (adWord)", function()
		it("only ever gives a word from our own list", function()
			expect(Rules.word("spa")).to.equal("spa")
			expect(Rules.word(" Cats ")).to.equal("cats")
			expect(Rules.word("free robux")).to.equal("other")
			expect(Rules.word("")).to.equal("none")
			expect(Rules.word(nil)).to.equal("none")
			expect(Rules.word({})).to.equal("none")
		end)

		it("keeps the word of the first join", function()
			local funnel: { [string]: boolean } = {}
			expect(Rules.of(funnel, join("style"))).to.equal("style")
			funnel["playtime_v3:1"] = true
			expect(Rules.of(funnel, join("spa"))).to.equal("style")
			expect(Rules.of(funnel, join(nil))).to.equal("style")
		end)

		it("keeps that there was no word", function()
			local funnel: { [string]: boolean } = {}
			expect(Rules.of(funnel, join(nil))).to.equal("none")
			expect(Rules.of(funnel, join("spa"))).to.equal("none")
		end)

		it("gives no word to a save already in the funnels", function()
			for _, start in { "onboarding_v3:1", "playtime_v3:1" } do
				local funnel = { [start] = true }
				expect(Rules.of(funnel, join("spa"))).to.equal(nil)
				expect(Rules.kept(funnel)).to.equal(nil)
			end
		end)
	end)
end
