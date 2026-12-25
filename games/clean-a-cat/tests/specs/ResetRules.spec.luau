--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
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

		-- (issue 4356) the confirm card says things bought with Robux stay, so all of them do
		it("keeps the Thank You record and the saved Finish now credits", function()
			local save = SaveSchema.template(100) :: any
			save.thanks = { count = 4, day = 20000, today = 2 }
			save.finishCredits = { ["3"] = 2 }
			local fresh = ResetRules.fresh(save, 500) :: any
			expect(fresh.thanks.count).to.equal(4)
			expect(fresh.thanks.today).to.equal(2)
			expect(fresh.finishCredits["3"]).to.equal(2)
			save.finishCredits["3"] = 1
			expect(fresh.finishCredits["3"]).to.equal(2)
		end)

		it("gives the paid CatPass pet again, once, and no earned pet", function()
			local season = CatPassRules.SEASONS[1]
			local save = SaveSchema.template(100) :: any
			save.pets = {
				{ id = 1, kind = "Clover", star = 3 },
				{ id = 2, kind = season.pet, star = 2, slot = "player" },
			}
			save.nextPetId = 3
			-- the pass keeps its items between seasons, so the pet stays after its season too
			save.catPass = {
				season = season.number + 1,
				paid = {},
				items = { [`frame:Gold{season.pet}`] = true },
			}
			local fresh = ResetRules.fresh(save, 500) :: any
			ResetRules.keep(save, fresh) -- the run at release
			expect(#fresh.pets).to.equal(1)
			expect(fresh.pets[1].kind).to.equal(season.pet)
			expect(fresh.pets[1].star).to.equal(2)
			expect(fresh.pets[1].id).to.equal(1)
			expect(fresh.pets[1].slot).to.equal(nil)
			expect(fresh.nextPetId).to.equal(2)
			-- a paid track without its last level gives no pet
			save.catPass.items = { ["outfit:Scarf"] = true }
			local none = ResetRules.fresh(save, 500) :: any
			expect(#none.pets).to.equal(0)
			expect(none.nextPetId).to.equal(1)
		end)

		it("knows the paid pet in both orders of the paid track", function()
			for _, season in CatPassRules.SEASONS do
				for _, early in { false, true } do
					local found = 0
					for _, reward in CatPassRules.rewards(season, CatPassRules.PAID, early, false) do
						if reward.kind == "pet" then
							found += 1
							expect(reward.also ~= nil and reward.also.kind).to.equal("frame")
						end
					end
					expect(found).to.equal(1)
				end
			end
		end)

		it("keeps the pet and the shards from Robux globe rolls, not the others", function()
			local save = SaveSchema.template(100) :: any
			save.bellsItems = { "Jingle" }
			save.bellsSource = { Jingle = ChristmasRules.PAID }
			save.bellsGacha = { rolls = 9, pity = 4, shards = 30, paid = 12, free = 1 }
			local fresh = ResetRules.fresh(save, 500) :: any
			expect(#fresh.pets).to.equal(1)
			expect(fresh.pets[1].kind).to.equal("Jingle")
			expect(fresh.bellsGacha.shards).to.equal(12)
			expect(fresh.bellsGacha.paid).to.equal(12)
			save.bellsSource = { Jingle = "bells" }
			save.bellsGacha.paid = 0
			local earned = ResetRules.fresh(save, 500) :: any
			expect(#earned.pets).to.equal(0)
			expect(earned.bellsGacha).to.equal(nil)
		end)

		it(
			"keeps the unopened crates bought with Robux, not the earned ones (issue 4369)",
			function()
				local kind = CrateRules.SHOP_KIND
				local save = SaveSchema.template(100) :: any
				save.crates = { [kind] = 2, good = 3 }
				CrateRules.addBought(save, 5)
				expect(save.crates[kind]).to.equal(7)
				local fresh = ResetRules.fresh(save, 500) :: any
				expect(fresh.crates[kind]).to.equal(5)
				expect(fresh.crates.good).to.equal(nil)
				expect(fresh.boughtCrates).to.equal(5)
				-- three opened between the request and the release: never more than are held
				save.crates[kind] = 4
				ResetRules.keep(save, fresh)
				expect(fresh.crates[kind]).to.equal(4)
				save.crates[kind] = 0
				ResetRules.keep(save, fresh)
				expect(next(fresh.crates)).to.equal(nil)
				expect(fresh.boughtCrates).to.equal(nil)
				-- the next buy counts from what is held, not from the old count
				CrateRules.addBought(save, 1)
				expect(CrateRules.boughtHeld(save)).to.equal(1)
				-- a save from before the field keeps no crate, as before
				save.boughtCrates = nil
				expect(next((ResetRules.fresh(save, 500) :: any).crates)).to.equal(nil)
				save.boughtCrates = 0 / 0
				expect(CrateRules.boughtHeld(save)).to.equal(0)
			end
		)

		it("leaves no bells items when none came from Robux", function()
			local save = SaveSchema.template(100) :: any
			save.bellsItems = { ChristmasRules.ITEMS[1].id }
			local fresh = ResetRules.fresh(save, 500) :: any
			expect(fresh.bellsItems).to.equal(nil)
			expect(fresh.catPass).to.equal(nil)
		end)
	end)
end
