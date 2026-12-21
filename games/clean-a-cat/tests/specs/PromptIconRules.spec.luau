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

		it("gives the town, board and spa pills a picture", function()
			expect(PromptIconRules.pick("Shop")).to.equal("Shop")
			expect(PromptIconRules.pick("Like")).to.equal("Heart")
			expect(PromptIconRules.pick("Codes")).to.equal("TownPinCodes")
			expect(PromptIconRules.pick("Tell me when it's done")).to.equal("Bell")
			expect(PromptIconRules.pick("Expeditions")).to.equal("TownMap")
		end)

		it("reads words with a name or price by how they start", function()
			expect(PromptIconRules.pick("Buy Pro Brush")).to.equal("Coins")
			expect(PromptIconRules.pick("Build Dryer")).to.equal("Build")
			expect(PromptIconRules.pick("Building Dryer")).to.equal("Build")
			expect(PromptIconRules.pick("Build the Cat Hotel · 500 coins")).to.equal("Build")
			expect(PromptIconRules.pick("Hire Jo")).to.equal("Helper")
			expect(PromptIconRules.pick("Takes: any cat")).to.equal("Helper")
			expect(PromptIconRules.pick("Finish now with your saved finish")).to.equal("Finish")
			expect(PromptIconRules.pick("Unlock · 1,000 coins")).to.equal("Lock")
		end)

		it("gives nothing for words it does not know or no words", function()
			expect(PromptIconRules.pick("Dance")).to.equal(nil)
			expect(PromptIconRules.pick("Builder")).to.equal(nil)
			expect(PromptIconRules.pick("")).to.equal(nil)
			expect(PromptIconRules.pick(nil)).to.equal(nil)
		end)

		it("names a picture for every pick", function()
			for _, name in PromptIconRules.PICKS do
				expect(type(name)).to.equal("string")
				expect(#name > 0).to.equal(true)
			end
			for _, start in PromptIconRules.STARTS do
				expect(#start[1] > 0).to.equal(true)
				expect(#start[2] > 0).to.equal(true)
			end
		end)
	end)
end
