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

		it(
			"draws every helper picture in the look and smock the server sent (issue 2329)",
			function()
				local default = HelperLookRules.DEFAULT_SMOCK
				-- the default smock: the look's own picture, which shows it
				expect(HelperLookRules.face(default, true, true)).to.equal("portrait")
				expect(HelperLookRules.disc(default, "portrait")).to.equal(nil)
				-- another smock: the model in that smock when this device has it
				expect(HelperLookRules.face(default, true, true, true)).to.equal("model")
				expect(HelperLookRules.wantsModel(default, true, true)).to.equal(true)
				expect(HelperLookRules.wantsModel(default, true, false)).to.equal(false)
				expect(HelperLookRules.face("Sky", true, true)).to.equal("model")
				expect(HelperLookRules.disc("Sky", "model")).to.equal(nil)
				-- no model (the gate, a build without the asset): the picture on a round of the smock colour
				expect(HelperLookRules.face("Sky", true, false)).to.equal("portrait")
				expect(HelperLookRules.disc("Sky", "portrait")).to.equal(
					HelperLookRules.color("Sky")
				)
				-- no picture: the model, else the plain helper
				expect(HelperLookRules.face(default, false, true)).to.equal("model")
				expect(HelperLookRules.face(default, false, false)).to.equal("none")
				-- what each helper shows: the server's values, cleaned; its own look and the default without them
				local looks = {
					Jo = { look = "Robin", smock = "Sky" },
					Sam = { look = "Nope", smock = "Gold" },
				}
				local jo = HelperLookRules.shownOf(looks, "Jo")
				expect(jo.look).to.equal("Robin")
				expect(jo.smock).to.equal("Sky")
				local sam = HelperLookRules.shownOf(looks, "Sam")
				expect(sam.look).to.equal("Sam")
				expect(sam.smock).to.equal(default)
				local lou = HelperLookRules.shownOf(nil, "Lou")
				expect(lou.look).to.equal("Lou")
				expect(lou.smock).to.equal(default)
			end
		)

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
