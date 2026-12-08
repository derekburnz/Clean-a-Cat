--!strict
return function()
	local ReturnGiftRules = require(game:GetService("ReplicatedStorage").Shared.ReturnGiftRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local CrateRules = require(game:GetService("ReplicatedStorage").Shared.CrateRules)

	describe("ReturnGiftRules (returnGift, issue 2055)", function()
		it("ships behind a switch that starts off and gives a crate every server knows", function()
			expect(table.find(LiveFlags.KEYS, ReturnGiftRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[ReturnGiftRules.FLAG]).to.equal(true)
			expect(table.find(CrateRules.KINDS, ReturnGiftRules.KIND)).to.be.ok()
		end)

		it("gives on a later UTC day than the first join, once", function()
			local first = 1765152000 -- 2025-12-08 00:00 UTC
			expect(ReturnGiftRules.due(true, nil, first, first + 3600)).to.equal(false)
			expect(ReturnGiftRules.due(true, nil, first + 86399, first + 86399)).to.equal(false)
			expect(ReturnGiftRules.due(true, nil, first + 86399, first + 86400)).to.equal(true)
			expect(ReturnGiftRules.due(true, nil, first, first + 10 * 86400)).to.equal(true)
			expect(ReturnGiftRules.due(true, true, first, first + 86400)).to.equal(false)
		end)

		it("gives nothing with the switch off or a save with no first join", function()
			expect(ReturnGiftRules.due(false, nil, 0, 86400)).to.equal(false)
			expect(ReturnGiftRules.due(true, nil, nil, 86400)).to.equal(false)
		end)
	end)
end
