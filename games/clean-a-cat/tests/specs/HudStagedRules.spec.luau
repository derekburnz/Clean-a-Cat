--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HudStagedRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HudStagedRules"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

return function()
	describe("HudStagedRules (hudStaged, issue 3838)", function()
		it("starts only when firstCalm lets the HUD go in this session", function()
			expect(HudStagedRules.begins(true, true, false)).to.equal(true)
			expect(HudStagedRules.begins(true, false, false)).to.equal(false) -- a returning player
			expect(HudStagedRules.begins(false, true, false)).to.equal(false)
			expect(HudStagedRules.begins(true, true, true)).to.equal(false)
		end)

		it("(joinFast) stages only a session that saw the first cat not washed", function()
			expect(HudStagedRules.byPlay(true, false)).to.equal(false) -- a save that loaded already washed
			expect(HudStagedRules.byPlay(true, true)).to.equal(true) -- the kitten washed in this session
			expect(HudStagedRules.byPlay(false, false)).to.equal(true) -- the switch off: as before
			expect(HudStagedRules.byPlay(false, true)).to.equal(true)
			expect(LiveFlags.OFF_BY_DEFAULT[HudStagedRules.FAST_FLAG]).to.equal(true)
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
