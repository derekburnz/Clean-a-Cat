--!strict
-- EquipPointRules (issue 4168, switch bestPoint): the arrow beside Equip Best shows for a player who has pets to put
-- on and has never pressed the button, once their crates are open, and never again after the press.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Rules = require(Shared:WaitForChild("EquipPointRules"))
	local BubbleRules = require(Shared:WaitForChild("BubbleRules"))

	local function facts(change: { [string]: any }?): any
		local out: { [string]: any } = {
			on = true,
			seen = {},
			pressed = false,
			hints = true,
			crates = 0,
			target = true,
			free = true,
		}
		for key, value in change or {} do
			out[key] = value
		end
		return out
	end

	describe("EquipPointRules.due", function()
		it("shows for a player with pets to put on who never pressed Equip Best", function()
			expect(Rules.due(facts())).to.equal(true)
		end)
		it("stays off with the switch off", function()
			expect(Rules.due(facts({ on = false }))).to.equal(false)
		end)
		it("waits for the save, so a rejoin never shows it before the mark is known", function()
			local unknown = facts()
			unknown.seen = nil
			expect(Rules.due(unknown)).to.equal(false)
		end)
		it("never shows again after the press, in this session or from the save", function()
			expect(Rules.due(facts({ pressed = true }))).to.equal(false)
			expect(Rules.due(facts({ seen = { [Rules.MARK] = true } }))).to.equal(false)
		end)
		it("is not held back by other marks", function()
			expect(Rules.due(facts({ seen = { moreTray = true, crate = true } }))).to.equal(true)
		end)
		it("waits while a crate is still to open", function()
			expect(Rules.due(facts({ crates = 1 }))).to.equal(false)
		end)
		it("stays off with Hints off, with the best already on and under another arrow", function()
			expect(Rules.due(facts({ hints = false }))).to.equal(false)
			expect(Rules.due(facts({ target = false }))).to.equal(false)
			expect(Rules.due(facts({ free = false }))).to.equal(false)
		end)
	end)

	describe("EquipPointRules.MARK", function()
		it("is a mark the save keeps and no bubble", function()
			expect(table.find(BubbleRules.MARKS, Rules.MARK)).to.be.ok()
			expect(table.find(BubbleRules.IDS, Rules.MARK)).to.be.ok()
			expect(BubbleRules.get(Rules.MARK)).to.equal(nil)
			local kept = BubbleRules.unpack(BubbleRules.pack({ [Rules.MARK] = true }))
			expect(kept ~= nil and kept[Rules.MARK] == true).to.equal(true)
			expect(BubbleRules.cleanSeen({ [Rules.MARK] = true })[Rules.MARK]).to.equal(true)
		end)
	end)
end
