--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OwnerTestRules = require(Shared:WaitForChild("OwnerTestRules"))

return function()
	describe("OwnerTestRules (issue 1397)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[OwnerTestRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, OwnerTestRules.FLAG) ~= nil).to.equal(true)
		end)

		it("lets only Studio and the group's owner on the dev experience test", function()
			local DEV = 2
			expect(OwnerTestRules.allowed(0, DEV, true, 0)).to.equal(true) -- Studio, no Robux there
			expect(OwnerTestRules.allowed(DEV, DEV, false, 255)).to.equal(true) -- the owner on dev
		end)

		it("never lets a non-owner test, nor anyone on live", function()
			local DEV, LIVE = 2, 1
			for rank = 0, 254 do
				expect(OwnerTestRules.allowed(DEV, DEV, false, rank)).to.equal(false)
			end
			for _, rank in { 0, 1, 254, 255, 256 } do
				expect(OwnerTestRules.allowed(LIVE, DEV, false, rank)).to.equal(false)
				expect(OwnerTestRules.allowed(0, DEV, false, rank)).to.equal(false) -- GameId unreadable
				expect(OwnerTestRules.allowed(0, 0, false, rank)).to.equal(false) -- no dev id known
			end
		end)

		it("marks test receipts and only those", function()
			local receipt = OwnerTestRules.receipt(12, 345, 1)
			expect(OwnerTestRules.isTest(receipt.PurchaseId)).to.equal(true)
			expect(receipt.CurrencySpent).to.equal(0)
			expect(receipt.PlayerId).to.equal(12)
			expect(receipt.ProductId).to.equal(345)
			expect(OwnerTestRules.receipt(12, 345, 2).PurchaseId ~= receipt.PurchaseId).to.equal(
				true
			)
			expect(OwnerTestRules.isTest("a1b2c3")).to.equal(false)
			expect(OwnerTestRules.isTest("")).to.equal(false)
			expect(OwnerTestRules.isTest(nil)).to.equal(false)
			expect(OwnerTestRules.isTest(42)).to.equal(false)
		end)

		it("says TEST and no Robux in its notice", function()
			local text = OwnerTestRules.notice("Fast Finish")
			expect(string.sub(text, 1, 5)).to.equal("TEST:")
			expect(string.find(text, "No Robux", 1, true) ~= nil).to.equal(true)
		end)
	end)
end
