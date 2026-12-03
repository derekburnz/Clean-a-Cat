--!strict
-- ShadowRules (issue 1432): which parts lose their shadow with shadowTrim on.

return function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local ShadowRules = require(Shared:WaitForChild("ShadowRules"))

	describe("ShadowRules", function()
		it("ships behind a switch that is off by default", function()
			expect(table.find(LiveFlags.KEYS, ShadowRules.FLAG) ~= nil).to.equal(true)
			expect(LiveFlags.OFF_BY_DEFAULT[ShadowRules.FLAG]).to.equal(true)
			expect(LiveFlags.resolve(ShadowRules.FLAG, nil)).to.equal(false)
		end)

		it("knows a dirty cat's mud, tangle and fluff pieces by name", function()
			expect(ShadowRules.isDirt("CleanACat_Cat_Biscuit_Dirty_Mud07")).to.equal(true)
			expect(ShadowRules.isDirt("CleanACat_Cat_Biscuit_Dirty_Tangle12")).to.equal(true)
			expect(ShadowRules.isDirt("CleanACat_Cat_Rosette_Dirty_Sit_Fluff3")).to.equal(true)
			expect(ShadowRules.isDirt("CleanACat_Cat_Biscuit_Dirty_Fluff3")).to.equal(true)
		end)

		it("leaves the cat itself and other models' parts alone", function()
			expect(ShadowRules.isDirt("CleanACat_Cat_Biscuit_Dirty_Body")).to.equal(false)
			expect(ShadowRules.isDirt("CleanACat_Cat_Biscuit_Dirty_Head")).to.equal(false)
			expect(ShadowRules.isDirt("CleanACat_Cat_Biscuit_Body")).to.equal(false)
			expect(ShadowRules.isDirt("CleanACat_Prop_MudPuddle")).to.equal(false)
			expect(ShadowRules.isDirt("Mud01")).to.equal(false)
			expect(ShadowRules.isDirt("CleanACat_Cat_Biscuit_Dirty_Mud07_Base")).to.equal(false)
			expect(ShadowRules.isDirt("CleanACat_Cat_Muddy_Body")).to.equal(false)
		end)

		it("trims a dirt piece whatever its size", function()
			expect(ShadowRules.trims("CleanACat_Cat_Biscuit_Dirty_Mud01", 3, 3, 3)).to.equal(true)
		end)

		it("trims a part whose longest side is under SMALL studs", function()
			expect(ShadowRules.trims("Leaf", 0.2, 0.9, 0.5)).to.equal(true)
			expect(ShadowRules.trims("Leaf", 0.99, 0.99, 0.99)).to.equal(true)
		end)

		it("keeps the shadow of anything with a side of SMALL studs or more", function()
			expect(ShadowRules.trims("Plank", 0.1, 0.1, ShadowRules.SMALL)).to.equal(false)
			expect(ShadowRules.trims("Wall", 12, 8, 0.5)).to.equal(false)
			expect(ShadowRules.trims("CleanACat_Cat_Biscuit_Dirty_Body", 2, 1.5, 3)).to.equal(false)
		end)

		it("keeps the shadow of a part with a broken size", function()
			local nan = 0 / 0
			expect(ShadowRules.trims("Odd", nan, nan, nan)).to.equal(false)
		end)

		it("keeps SMALL small, so furniture and walls always cast", function()
			expect(ShadowRules.SMALL <= 1).to.equal(true)
			expect(ShadowRules.SMALL > 0).to.equal(true)
		end)
	end)
end
