--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Rules = require(Shared:WaitForChild("LeadCalmRules"))

	local function on(off: string?): (string) -> boolean
		return function(flag: string): boolean
			return flag ~= off
		end
	end

	describe("LeadCalmRules (leadCalm)", function()
		it("keeps a guide card back while a quest leads", function()
			expect(Rules.waits("build", true, on())).to.equal(true)
			expect(Rules.waits("special", true, on())).to.equal(true)
		end)
		it("lets it come when no quest shows its way", function()
			expect(Rules.waits("build", false, on())).to.equal(false)
		end)
		it("never holds the opening's own cards, and nothing with a switch off", function()
			expect(Rules.waits("firstCustomer", true, on())).to.equal(false)
			expect(Rules.waits("build", true, on(Rules.FLAG))).to.equal(false)
			expect(Rules.waits("build", true, on("calmCards"))).to.equal(false)
		end)
	end)
end
