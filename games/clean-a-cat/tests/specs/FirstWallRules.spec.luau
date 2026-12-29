--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local ArrowHoldRules = require(Shared:WaitForChild("ArrowHoldRules"))
	local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
	local FirstWallRules = require(Shared:WaitForChild("FirstWallRules"))
	local GuideRules = require(Shared:WaitForChild("GuideRules"))
	local IndexTabRules = require(Shared:WaitForChild("IndexTabRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local OpenAllRules = require(Shared:WaitForChild("OpenAllRules"))
	local PatternLookRules = require(Shared:WaitForChild("PatternLookRules"))
	local ToastRules = require(Shared:WaitForChild("ToastRules"))

	local MARKED = { FirstWallRules.MARK }
	local function on(_flag: string): boolean
		return true
	end
	local function without(gone: string): (string) -> boolean
		return function(flag: string): boolean
			return flag ~= gone
		end
	end

	describe("FirstWallRules (firstWalls, issue 5200)", function()
		it("is off by default and needs what the wallpaper needs", function()
			expect(LiveFlags.OFF_BY_DEFAULT[FirstWallRules.FLAG]).to.equal(true)
			expect(FirstWallRules.on(on)).to.equal(true)
			expect(FirstWallRules.on(without(FirstWallRules.FLAG))).to.equal(false)
			for _, flag in FirstWallRules.NEEDS do
				expect(LiveFlags.OFF_BY_DEFAULT[flag]).to.equal(true)
				expect(FirstWallRules.on(without(flag))).to.equal(false)
			end
		end)

		it("is due until the save has any patterned wallpaper", function()
			expect(FirstWallRules.due(nil, on)).to.equal(true)
			local wear = {}
			expect(FirstWallRules.due(wear, on)).to.equal(true)
			expect(FirstWallRules.due(wear, without(FirstWallRules.FLAG))).to.equal(false)
			PatternLookRules.give(wear, "CandyStripes")
			expect(FirstWallRules.due(wear, on)).to.equal(false)
		end)

		it("pays its crate for one real Main Quest, once", function()
			local paid = 0
			for _, step in GuideRules.TEN do
				paid += FirstWallRules.questCrates(step.id, {}, on) or 0
			end
			expect(paid).to.equal(1)
			expect(CosmeticCrateRules.MAIN_QUESTS[FirstWallRules.QUEST]).to.equal(nil)
			local wear = {}
			PatternLookRules.give(wear, "Fish")
			expect(FirstWallRules.questCrates(FirstWallRules.QUEST, wear, on)).to.equal(nil)
			expect(FirstWallRules.questCrates(FirstWallRules.QUEST, {}, without("moreWalls"))).to.equal(
				nil
			)
		end)

		it("leads on the quest after each crate, for a while", function()
			local ids = {}
			for index, step in GuideRules.TEN do
				ids[step.id] = index
			end
			expect(ids.petJo).to.equal(ids[FirstWallRules.QUEST] + 1)
			expect(ids.hotel).to.equal(ids.spaTier2 + 1)
			expect(FirstWallRules.leads("petJo", 1, MARKED, 0)).to.equal(true)
			expect(FirstWallRules.leads("petJo", 0, MARKED, 0)).to.equal(false)
			expect(FirstWallRules.leads("petJo", 1, {}, 0)).to.equal(false)
			expect(FirstWallRules.leads("shampooUse", 1, MARKED, 0)).to.equal(false)
			expect(FirstWallRules.leads(nil, 1, MARKED, 0)).to.equal(false)
			expect(FirstWallRules.leads("petJo", 1, MARKED, FirstWallRules.SECONDS)).to.equal(false)
		end)

		it("goes before a goal's arrow and after a card's", function()
			expect(ArrowHoldRules.may("goal", "walls", false)).to.equal(true)
			expect(ArrowHoldRules.may("walls", "goal", false)).to.equal(false)
			expect(ArrowHoldRules.may("walls", "goal", true)).to.equal(false)
			expect(ArrowHoldRules.may("walls", "bubble", false)).to.equal(true)
		end)
	end)

	describe("the first wallpaper crate", function()
		it("shows and rolls the same four wallpapers, 100 in all", function()
			local owned = CosmeticCrateRules.readOwned(`SantaHat,{FirstWallRules.MARK},Nope`)
			expect(table.concat(owned, ",")).to.equal(`SantaHat,{FirstWallRules.MARK}`)
			local rows = CosmeticCrateRules.odds(owned, on)
			expect(#rows).to.equal(#FirstWallRules.WALLS)
			local total = 0
			for index, row in rows do
				total += row.percent
				expect(FirstWallRules.isWall(row.prize)).to.equal(true)
				expect(PatternLookRules.sold(row.prize, on)).to.equal(true)
				expect(CosmeticCrateRules.isPrize(row.prize)).to.equal(true)
				expect(CosmeticCrateRules.tiles(owned)[index].id).to.equal(row.prize)
				expect(CosmeticCrateRules.tiles(owned)[index].owned).to.equal(false)
				local prize = CosmeticCrateRules.roll(owned, 7, (index - 0.5) / #rows, on)
				expect(prize).to.equal(row.prize)
			end
			expect(math.abs(total - 100) < 1e-6).to.equal(true)
			local lines = CosmeticCrateRules.lines(owned, on)
			expect(#lines).to.equal(1)
			expect(lines[1].text).to.equal("Rare 25% each")
			expect(#CosmeticCrateRules.marketOdds(owned, nil, on)).to.equal(4)
		end)

		it("leaves the luck count as it was, even at the sure Legendary", function()
			for _, luck in { 0, 7, CosmeticCrateRules.LUCK_COUNT - 1 } do
				local prize, after = CosmeticCrateRules.roll(MARKED, luck, 0.99, on)
				expect(FirstWallRules.isWall(prize)).to.equal(true)
				expect(after).to.equal(luck)
			end
			expect(CosmeticCrateRules.luckLeft(7, MARKED)).to.equal(nil)
		end)

		it("is the usual crate again without the mark", function()
			for _, row in CosmeticCrateRules.odds({}, on) do
				expect(FirstWallRules.isWall(row.prize)).to.equal(false)
			end
			for _, tile in CosmeticCrateRules.tiles({}) do
				expect(FirstWallRules.isWall(tile.id)).to.equal(false)
			end
		end)

		it("rolls past the other wallpapers and pops up as a prize", function()
			for _, id in FirstWallRules.WALLS do
				local strip = CosmeticCrateRules.strip(MARKED, id, function()
					return 0.6
				end)
				for _, card in strip do
					expect(FirstWallRules.isWall(card)).to.equal(true)
				end
				local text = CosmeticCrateRules.prizeText(id)
				expect(string.find(text, "yours! A new look for your spa", 1, true)).to.be.ok()
				local picture = ToastRules.pictureOf(
					text,
					CosmeticCrateRules.face(id).icon,
					function()
						return false
					end,
					on
				)
				expect((picture :: any).name).to.equal(`Theme{id}`)
			end
		end)

		it("is in the Open all summary and out of the Index's chances", function()
			local haul = OpenAllRules.read({ opened = 1, looks = { "Hearts", "Fish" } })
			expect(table.concat((haul :: any).looks, ",")).to.equal("Hearts")
			local look = { id = "SantaHat", name = "Santa hat", icon = "", where = "" } :: any
			expect((IndexTabRules.crateLook(look, MARKED) :: any).chance).to.equal(
				"After your first wallpaper"
			)
		end)
	end)
end
