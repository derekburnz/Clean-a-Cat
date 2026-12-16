--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local ExpeditionRules = require(Shared:WaitForChild("ExpeditionRules"))
local ExpeditionViewRules = require(Shared:WaitForChild("ExpeditionViewRules"))

local function pet(id: number, kind: string): CrateRules.Pet
	return { id = id, kind = kind, star = 1 }
end

return function()
	local easy = ExpeditionRules.get("easy") :: ExpeditionRules.Expedition
	local hard = ExpeditionRules.get("hard") :: ExpeditionRules.Expedition
	local fresh = ExpeditionViewRules.clean({ open = true, wins = {}, crews = {}, now = 100 })

	describe("ExpeditionViewRules", function()
		it("reads a bad event as closed and empty", function()
			expect(ExpeditionViewRules.clean(nil).open).to.equal(false)
			expect(ExpeditionViewRules.clean({ open = true, wins = "x", crews = 5 }).open).to.equal(
				true
			)
		end)

		it("words time the way a child reads it", function()
			expect(ExpeditionViewRules.timeText(30)).to.equal("30 sec")
			expect(ExpeditionViewRules.timeText(600)).to.equal("10 min")
			expect(ExpeditionViewRules.timeText(7200)).to.equal("2 hours")
			expect(ExpeditionViewRules.timeText(3600)).to.equal("1 hour")
			expect(ExpeditionViewRules.timeText(480 * 60)).to.equal("8 hours")
			expect(ExpeditionViewRules.timeText(-5)).to.equal("0 sec")
		end)

		it("shows four tabs with the next three locked until 3 wins, and says how many", function()
			local tabs = ExpeditionViewRules.tabs(fresh)
			expect(#tabs).to.equal(4)
			expect(tabs[1].locked).to.equal(false)
			expect(tabs[2].locked).to.equal(true)
			expect(tabs[2].lockText).to.equal("Win Garden Patrol 3 times (0/3)")
			local next = ExpeditionViewRules.tabs(
				ExpeditionViewRules.clean({ open = true, wins = { easy = 2 } })
			)
			expect(next[2].lockText).to.equal("Win Garden Patrol 3 times (2/3)")
			local open = ExpeditionViewRules.tabs(
				ExpeditionViewRules.clean({ open = true, wins = { easy = 3 } })
			)
			expect(open[2].locked).to.equal(false)
		end)

		it("toggles picks in and out, up to four", function()
			local picked = {}
			for id = 1, 5 do
				picked = ExpeditionViewRules.toggle(picked, id)
			end
			expect(#picked).to.equal(4)
			picked = ExpeditionViewRules.toggle(picked, 2)
			expect(#picked).to.equal(3)
			expect(table.find(picked, 2)).to.equal(nil)
		end)

		it("drops a pick that is no longer a spare pet", function()
			local kept = ExpeditionViewRules.keepPicks(
				{ 1, 2, 2, 3 },
				{ pet(1, "Clover"), pet(3, "Ooze") }
			)
			expect(#kept).to.equal(2)
			expect(kept[2]).to.equal(3)
		end)

		it("keeps Start off until the crew is picked and holds the required rarity", function()
			local pets = { pet(1, "Clover"), pet(2, "Angler") }
			local none = ExpeditionViewRules.summary(fresh, easy, {}, pets)
			expect(none.canStart).to.equal(false)
			expect(none.startText).to.equal("Pick pets")
			local one = ExpeditionViewRules.summary(fresh, easy, { 1 }, pets)
			expect(one.canStart).to.equal(true)
			expect(one.chance).to.equal(25)
			-- Hard is locked on a fresh save
			expect(ExpeditionViewRules.summary(fresh, hard, { 2 }, pets).canStart).to.equal(false)
			local open = ExpeditionViewRules.clean({ open = true, wins = { easy = 3, medium = 3 } })
			local weak = ExpeditionViewRules.summary(open, hard, { 1 }, pets)
			expect(weak.canStart).to.equal(false)
			expect(weak.requirement).to.equal("Needs a Rare pet or better")
			expect(ExpeditionViewRules.summary(open, hard, { 2 }, pets).canStart).to.equal(true)
		end)

		it("shows each crew's time left and when it is back", function()
			local view = ExpeditionViewRules.clean({
				open = true,
				crews = {
					["1"] = { key = "easy", pets = { 1 }, startAt = 0, endsAt = 700 },
					["2"] = { key = "medium", pets = { 2, 3 }, startAt = 0, endsAt = 90 },
				},
				now = 100,
			})
			local cards = ExpeditionViewRules.crewCards(view, 100)
			expect(#cards).to.equal(2)
			expect(cards[1].line).to.equal("10 min left")
			expect(cards[2].ready).to.equal(true)
			expect(cards[2].count).to.equal(2)
		end)

		it("fills four slots with the picked pets in order", function()
			local slots = ExpeditionViewRules.slots({ 3, 1 }, { pet(1, "Clover"), pet(3, "Blaze") })
			expect(#slots).to.equal(4)
			expect(slots[1].kind).to.equal("Blaze")
			expect(slots[1].rarity).to.equal("Legendary")
			expect(slots[3].petId).to.equal(nil)
		end)
	end)
end
