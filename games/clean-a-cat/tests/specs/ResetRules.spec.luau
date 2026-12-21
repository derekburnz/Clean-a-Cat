--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ResetRules = require(Shared:WaitForChild("ResetRules"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))

return function()
	describe("ResetRules", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[ResetRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, ResetRules.FLAG) ~= nil).to.equal(true)
		end)

		it("lets the dev game, Studio and the group's owner reset, nobody else", function()
			expect(ResetRules.allowed(2, 2, false, 0)).to.equal(true) -- the dev game
			expect(ResetRules.allowed(1, 2, true, 0)).to.equal(true) -- Studio
			expect(ResetRules.allowed(1, 2, false, 255)).to.equal(true) -- the owner on live
			expect(ResetRules.allowed(1, 2, false, 254)).to.equal(false)
			expect(ResetRules.allowed(1, 2, false, 0)).to.equal(false)
		end)

		it("lets anyone reset while resetAnyone is on (issue 3783)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[ResetRules.ANYONE_FLAG]).to.equal(true)
			expect(ResetRules.may(false, false, true)).to.equal(true)
			expect(ResetRules.may(false, true, true)).to.equal(true)
			expect(ResetRules.may(false, true, false)).to.equal(false)
			expect(ResetRules.may(true, true, false)).to.equal(true)
			expect(ResetRules.may(true, false, false)).to.equal(false)
		end)

		it("starts a new save and keeps the receipts and the passes", function()
			local save = SaveSchema.template(100)
			save.coins = 5000
			save.tutorialStep = 9
			save.suds = 3
			save.workers.Jo = { mode = "first", level = 2, hiredAt = 120 }
			save.receipts = { "a", "b" }
			save.passes.DoubleCoins = true
			local fresh = ResetRules.fresh(save, 500)
			expect(fresh.coins).to.equal(0)
			expect(fresh.tutorialStep).to.equal(0)
			expect(fresh.suds).to.equal(0)
			expect(next(fresh.workers)).to.equal(nil)
			expect(fresh.createdAt).to.equal(500)
			expect(fresh.version).to.equal(SaveSchema.VERSION)
			expect(#fresh.receipts).to.equal(2)
			expect(fresh.passes.DoubleCoins).to.equal(true)
			-- a copy: the old save changing later can't reach the new one
			table.insert(save.receipts, "c")
			expect(#fresh.receipts).to.equal(2)
		end)

		-- (issue 2964) what Robux bought survives a reset, and a grant after the request still lands at release
		it("keeps packs, supporter, the paid CatPass and Robux bells items", function()
			local robuxItem = ChristmasRules.ITEMS[1].id
			local bellsItem = ChristmasRules.ITEMS[2].id
			local save = SaveSchema.template(100) :: any
			save.packs = { "Cozy" }
			save.supporter = { spent = 50, hidden = true }
			save.catPass = {
				season = 3,
				points = 900,
				owned = true,
				credit = false,
				free = { ["1"] = true },
				paid = { ["1"] = true },
				items = { ["outfit:Scarf"] = true },
				wear = { outfit = "Scarf" },
			}
			save.bellsItems = { robuxItem, bellsItem }
			save.bellsSource = { [robuxItem] = ChristmasRules.PAID, [bellsItem] = "bells" }
			save.bells = 40
			local fresh = ResetRules.fresh(save, 500) :: any
			expect(fresh.packs[1]).to.equal("Cozy")
			expect(fresh.supporter.spent).to.equal(50)
			expect(fresh.catPass.owned).to.equal(true)
			expect(fresh.catPass.season).to.equal(3)
			expect(fresh.catPass.paid["1"]).to.equal(true)
			expect(fresh.catPass.items["outfit:Scarf"]).to.equal(true)
			expect(fresh.catPass.points).to.equal(nil)
			expect(fresh.catPass.free).to.equal(nil)
			expect(#fresh.bellsItems).to.equal(1)
			expect(fresh.bellsItems[1]).to.equal(robuxItem)
			expect(fresh.bellsSource[robuxItem]).to.equal(ChristmasRules.PAID)
			expect(fresh.bellsSource[bellsItem]).to.equal(nil)
			expect(fresh.bells).to.equal(nil)
			-- a receipt and a pack granted after the request are copied again at release
			table.insert(save.receipts, "late")
			save.packs = { "Cozy", "Snow" }
			ResetRules.keep(save, fresh)
			expect(fresh.receipts[#fresh.receipts]).to.equal("late")
			expect(#fresh.packs).to.equal(2)
		end)

		it("leaves no bells items when none came from Robux", function()
			local save = SaveSchema.template(100) :: any
			save.bellsItems = { ChristmasRules.ITEMS[1].id }
			local fresh = ResetRules.fresh(save, 500) :: any
			expect(fresh.bellsItems).to.equal(nil)
			expect(fresh.catPass).to.equal(nil)
		end)
	end)
end
