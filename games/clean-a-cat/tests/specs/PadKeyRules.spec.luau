--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PadKeyRules = require(Shared:WaitForChild("PadKeyRules"))

return function()
	describe("PadKeyRules.family", function()
		it("reads a PlayStation pad from Roblox's name for its A", function()
			expect(PadKeyRules.family("ButtonCross")).to.equal("ps")
			expect(PadKeyRules.family("ButtonA")).to.equal("xbox")
			expect(PadKeyRules.family(nil)).to.equal("xbox")
			expect(PadKeyRules.family("")).to.equal("xbox")
		end)
	end)

	describe("PadKeyRules.letter", function()
		it("names an Xbox pad's buttons", function()
			expect(PadKeyRules.letter("ButtonA", "xbox")).to.equal("A")
			expect(PadKeyRules.letter("ButtonB", "xbox")).to.equal("B")
			expect(PadKeyRules.letter("ButtonR2", "xbox")).to.equal("RT")
			expect(PadKeyRules.letter("ButtonL1", "xbox")).to.equal("LB")
			expect(PadKeyRules.letter("Thumbstick1", "xbox")).to.equal("L")
		end)

		it("names a PlayStation pad's buttons", function()
			expect(PadKeyRules.letter("ButtonA", "ps")).to.equal("X")
			expect(PadKeyRules.letter("ButtonB", "ps")).to.equal("O")
			expect(PadKeyRules.letter("ButtonR2", "ps")).to.equal("R2")
			expect(PadKeyRules.letter("ButtonL1", "ps")).to.equal("L1")
		end)

		it(
			"points left and right on either pad (issue 4431: the Music slider's keys were blank dots)",
			function()
				for _, family in { "xbox", "ps" } do
					expect(PadKeyRules.letter("DPadLeft", family)).to.equal("<")
					expect(PadKeyRules.letter("DPadRight", family)).to.equal(">")
				end
			end
		)

		it("has no letter for a key that is not on a pad", function()
			expect(PadKeyRules.letter("E", "xbox")).to.equal("")
		end)
	end)

	describe("PadKeyRules.width", function()
		it("grows with the word", function()
			expect(PadKeyRules.width("A")).to.equal(1)
			expect(PadKeyRules.width("RT")).to.equal(1.5)
			expect(PadKeyRules.width("View") > 2).to.equal(true)
			expect(PadKeyRules.width("Share") > PadKeyRules.width("View")).to.equal(true)
		end)
	end)

	describe("PadKeyRules.wide", function()
		it("is wide from two letters", function()
			expect(PadKeyRules.wide("A")).to.equal(false)
			expect(PadKeyRules.wide("RT")).to.equal(true)
		end)
	end)
end
