--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local PassPanelRules = require(Shared:WaitForChild("PassPanelRules"))
local PassPitchRules = require(Shared:WaitForChild("PassPitchRules"))

local SEASON = CatPassRules.SEASONS[1]

local function state(level: number, owned: boolean): CatPassRules.State
	return {
		season = 1,
		daysLeft = 12,
		points = level * 100,
		level = level,
		inLevel = 0,
		free = {},
		paid = {},
		owned = owned,
		paidOn = true,
	}
end

return function()
	describe("PassPanelRules", function()
		it("sells the season's best prize before the buy", function()
			local look = PassPanelRules.look(state(6, false), true) :: PassPanelRules.Look
			expect(look.owned).to.equal(false)
			expect(look.card.item).to.equal(SEASON.pet)
			expect(look.level).to.equal("Level 30")
			expect(look.line).to.equal("Get 6 rewards right away")
		end)

		it("shows nothing when the track does not sell and is not owned", function()
			expect(PassPanelRules.look(state(6, false), false)).to.equal(nil)
			local gone = state(6, false)
			gone.season = 99
			expect(PassPanelRules.look(gone, true)).to.equal(nil)
		end)

		it("shows an owner the next prize, and that all are unlocked past the last", function()
			local look = PassPanelRules.look(state(6, true), false) :: PassPanelRules.Look
			expect(look.owned).to.equal(true)
			expect(look.title).to.equal("Next prize")
			expect(look.card.level > 6).to.equal(true)
			local done = PassPanelRules.look(state(30, true), false) :: PassPanelRules.Look
			expect(done.title).to.equal("All unlocked")
			expect(done.card.item).to.equal(SEASON.pet)
		end)

		it("shows the prize that leads the level, as its tile does", function()
			local plain =
				PassPitchRules.cards(CatPassRules.rewards(SEASON, CatPassRules.PAID, true, false))
			expect((PassPanelRules.next(plain, 6) :: PassPitchRules.Card).item).to.equal("Scarf")
			local cards =
				PassPitchRules.cards(CatPassRules.rewards(SEASON, CatPassRules.PAID, true, true))
			local card = PassPanelRules.next(cards, 6) :: PassPitchRules.Card
			expect(card.item).to.equal("SnowflakeCollar")
			expect(card.level).to.equal(8)
			expect(PassPanelRules.next(cards, 30)).to.equal(nil)
		end)

		it("is a quarter of the window, within its least and most", function()
			expect(PassPanelRules.width(1000)).to.equal(250)
			expect(PassPanelRules.width(500)).to.equal(PassPanelRules.LEAST)
			expect(PassPanelRules.width(4000)).to.equal(PassPanelRules.MOST)
		end)
	end)
end
