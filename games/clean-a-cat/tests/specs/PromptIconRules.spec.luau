--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local PromptIconRules = require(Shared:WaitForChild("PromptIconRules")) :: any

	describe("PromptIconRules (promptIcons, issue 3839)", function()
		it("gives every opening pill a picture", function()
			expect(PromptIconRules.pick("Open!")).to.equal("Gift")
			expect(PromptIconRules.pick("Pick up")).to.equal("Hand")
			expect(PromptIconRules.pick("Wash him")).to.equal("QuestWash")
			expect(PromptIconRules.pick("Take")).to.equal("Hand")
			expect(PromptIconRules.pick("Take cat")).to.equal("Hand")
			expect(PromptIconRules.pick("Put in tub")).to.equal("Station")
		end)

		it("reads words in any case, with end marks and spaces", function()
			expect(PromptIconRules.pick("  OPEN! ")).to.equal("Gift")
			expect(PromptIconRules.pick("wash him.")).to.equal("QuestWash")
			expect(PromptIconRules.pick("Open crate")).to.equal("Crate")
		end)

		it("gives nothing for words it does not know or no words", function()
			expect(PromptIconRules.pick("Buy Pro Brush")).to.equal(nil)
			expect(PromptIconRules.pick("")).to.equal(nil)
			expect(PromptIconRules.pick(nil)).to.equal(nil)
		end)

		it("names a picture for every pick", function()
			for _, name in PromptIconRules.PICKS do
				expect(type(name)).to.equal("string")
				expect(#name > 0).to.equal(true)
			end
		end)
	end)
end
