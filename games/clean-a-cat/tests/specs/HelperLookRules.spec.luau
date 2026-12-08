--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HelperLookRules = require(Shared:WaitForChild("HelperLookRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

return function()
	describe("HelperLookRules (issue 1747, switch helperLooks)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[HelperLookRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, HelperLookRules.FLAG) ~= nil).to.equal(true)
		end)

		it("offers every hired helper's own look first", function()
			for index, id in WorkerRules.IDS do
				expect(HelperLookRules.LOOKS[index]).to.equal(id)
			end
		end)

		it("keeps only names on the lists", function()
			expect(HelperLookRules.cleanLook("Robin")).to.equal("Robin")
			expect(HelperLookRules.cleanLook("robin")).to.equal(nil)
			expect(HelperLookRules.cleanLook("Noob")).to.equal(nil)
			expect(HelperLookRules.cleanLook(3)).to.equal(nil)
			expect(HelperLookRules.cleanSmock("Sky")).to.equal("Sky")
			expect(HelperLookRules.cleanSmock("Gold")).to.equal(nil)
			expect(HelperLookRules.cleanSmock(nil)).to.equal(nil)
		end)

		it("shows a saved look only with the switch on, and old saves as before", function()
			local worker = { look = "Wren", smock = "Butter" }
			expect(HelperLookRules.lookOf(worker, "Jo", true)).to.equal("Wren")
			expect(HelperLookRules.smockOf(worker, true)).to.equal("Butter")
			expect(HelperLookRules.lookOf(worker, "Jo", false)).to.equal("Jo")
			expect(HelperLookRules.smockOf(worker, false)).to.equal("Mint")
			expect(HelperLookRules.lookOf({}, "Sam", true)).to.equal("Sam")
			expect(HelperLookRules.smockOf({}, true)).to.equal("Mint")
			expect(HelperLookRules.lookOf({ look = "Bad" }, "Lou", true)).to.equal("Lou")
			expect(HelperLookRules.lookOf(nil, "Lou", true)).to.equal("Lou")
		end)

		it("saves only a change", function()
			local look, smock = HelperLookRules.toSave("Jo", "Jo", "Mint")
			expect(look).to.equal(nil)
			expect(smock).to.equal(nil)
			look, smock = HelperLookRules.toSave("Jo", "Max", "Sage")
			expect(look).to.equal("Max")
			expect(smock).to.equal("Sage")
		end)

		it("matches the smock colour within an export's rounding", function()
			local mint = HelperLookRules.color("Mint")
			expect(HelperLookRules.same(mint, Color3.fromRGB(169, 229, 206))).to.equal(true)
			expect(HelperLookRules.same(mint, HelperLookRules.color("Sky"))).to.equal(false)
			expect(HelperLookRules.assetOf("Ash")).to.equal("CleanACat_NPC_Staff_Ash")
			expect(HelperLookRules.picture("Jo")).to.equal("StaffJo")
		end)
	end)
end
