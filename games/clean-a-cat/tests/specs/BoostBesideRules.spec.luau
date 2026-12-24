--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoostBesideRules = require(Shared:WaitForChild("BoostBesideRules"))
local CoinBoostViewRules = require(Shared:WaitForChild("CoinBoostViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

return function()
	describe("BoostBesideRules (boostBeside, issue 4298)", function()
		it("ships behind a switch that starts off, and moves only the coin boost button", function()
			expect(table.find(LiveFlags.KEYS, BoostBesideRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[BoostBesideRules.FLAG]).to.equal(true)
			expect(BoostBesideRules.WINDOW).to.equal(CoinBoostViewRules.WINDOW)
			expect(BoostBesideRules.moves(true, "CoinBoost")).to.equal(true)
			expect(BoostBesideRules.moves(false, "CoinBoost")).to.equal(false)
			expect(BoostBesideRules.moves(true, "Starter")).to.equal(false)
		end)

		it("stands still while the number counts, and steps once the gap is off", function()
			local first = BoostBesideRules.inset(100, nil)
			expect(first).to.equal(100 + BoostBesideRules.GAP)
			expect(BoostBesideRules.inset(101, first)).to.equal(first)
			expect(BoostBesideRules.inset(95, first)).to.equal(first)
			-- a digit more: never closer than GAP_MIN
			expect(BoostBesideRules.inset(112, first)).to.equal(112 + BoostBesideRules.GAP)
			-- much shorter (999,999 to 1M): back beside the pill
			expect(BoostBesideRules.inset(60, first)).to.equal(60 + BoostBesideRules.GAP)
		end)

		it("drops the bells pop under the row only where the menu is in its way", function()
			expect(BoostBesideRules.popDrops(460, 95, 449)).to.equal(true)
			expect(BoostBesideRules.popDrops(700, 95, 210)).to.equal(false)
			expect(BoostBesideRules.popDrops(460, 95, nil)).to.equal(false)
		end)
	end)
end
