--!strict
-- BuildArrowRules (issue 3356): the goal arrow stops once its build starts (goStarted), and a ready build gets the
-- arrow on the HUD's Build button, then on its Finish button (readyArrow, needs rowFinish).
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Rules = require(Shared:WaitForChild("BuildArrowRules"))

	local function flags(on: { string }): (string) -> boolean
		return function(name: string): boolean
			return table.find(on, name) ~= nil
		end
	end
	local ON = flags({ "readyArrow", "rowFinish" })

	describe("BuildArrowRules.guideDone", function()
		it("ends the guide once the build is started", function()
			expect(Rules.guideDone("running")).to.equal(true)
			expect(Rules.guideDone("ready")).to.equal(true)
			expect(Rules.guideDone("done")).to.equal(true)
		end)
		it("keeps it while the build can still be bought or is locked", function()
			expect(Rules.guideDone("buy")).to.equal(false)
			expect(Rules.guideDone("locked")).to.equal(false)
			expect(Rules.guideDone(nil)).to.equal(false)
		end)
	end)

	describe("BuildArrowRules.where", function()
		it("points at the HUD button with no window open, at the row with Build open", function()
			expect(Rules.where(ON, true, false, false, true)).to.equal("hud")
			expect(Rules.where(ON, true, true, false, true)).to.equal("row")
		end)
		it("waits under another window, with nothing ready or another arrow up", function()
			expect(Rules.where(ON, true, false, true, true)).to.equal(nil)
			expect(Rules.where(ON, false, false, false, true)).to.equal(nil)
			expect(Rules.where(ON, true, false, false, false)).to.equal(nil)
		end)
		it("does nothing without both switches", function()
			expect(Rules.where(flags({ "readyArrow" }), true, false, false, true)).to.equal(nil)
			expect(Rules.where(flags({ "rowFinish" }), true, false, false, true)).to.equal(nil)
		end)
	end)
end
