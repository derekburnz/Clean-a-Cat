--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HudStagedRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HudStagedRules"))

return function()
	describe("HudStagedRules (hudStaged, issue 3838)", function()
		it("starts only when firstCalm lets the HUD go in this session", function()
			expect(HudStagedRules.begins(true, true, false)).to.equal(true)
			expect(HudStagedRules.begins(true, false, false)).to.equal(false) -- a returning player
			expect(HudStagedRules.begins(false, true, false)).to.equal(false)
			expect(HudStagedRules.begins(true, true, true)).to.equal(false)
		end)

		it("holds nothing when not staging", function()
			local stage = HudStagedRules.new()
			expect(HudStagedRules.held(stage, "Shop")).to.equal(false)
			expect(HudStagedRules.held(stage, "Starter")).to.equal(false)
		end)

		it("brings the buttons in one at a time and the offers after the first customer", function()
			local stage = HudStagedRules.new()
			stage.live = true
			local order = { "Shop", "CoinBoost", "Build", "Starter" }
			expect(HudStagedRules.held(stage, "Shop")).to.equal(true)
			expect(HudStagedRules.nextUp(stage, order)).to.equal("Shop")
			stage.started = true
			stage.revealed.Shop = true
			expect(HudStagedRules.held(stage, "Shop")).to.equal(false)
			expect(HudStagedRules.nextUp(stage, order)).to.equal("Build")
			stage.revealed.Build = true
			expect(HudStagedRules.nextUp(stage, order)).to.equal(nil)
			expect(HudStagedRules.held(stage, "CoinBoost")).to.equal(true)
			stage.allIn = true
			expect(HudStagedRules.held(stage, "Pets")).to.equal(false) -- a button that came later
			expect(HudStagedRules.done(stage, order)).to.equal(false)
			stage.offersReady = true
			expect(HudStagedRules.held(stage, "Starter")).to.equal(false)
			expect(HudStagedRules.done(stage, order)).to.equal(true)
		end)
	end)
end
