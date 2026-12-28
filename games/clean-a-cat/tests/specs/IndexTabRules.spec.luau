--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local IndexTabRules = require(Shared:WaitForChild("IndexTabRules"))

return function()
	local roster = CatRules.ROSTER
	local specials = CatRules.SPECIAL_CATS

	describe("IndexTabRules.catPage", function()
		it("counts the whole tab and each chip, and shows the picked chip's cats", function()
			local rare = roster.Rare
			local entries = {
				[roster.Common[1]] = { washed = true, resident = true },
				[rare[1]] = { washed = true, resident = false },
				[rare[2]] = { washed = false, resident = true },
			}
			local page = IndexTabRules.catPage(
				entries,
				"Rare",
				{ [rare[1]] = true },
				roster,
				specials,
				false
			)
			expect(page.tab).to.equal(IndexTabRules.CATS)
			expect(page.chip).to.equal("Rare")
			expect(page.have).to.equal(2)
			local total = 0
			for _, rarity in CatRules.RARITIES do
				total += #roster[rarity]
			end
			expect(page.total).to.equal(total)
			expect(#page.chips).to.equal(#CatRules.RARITIES)
			expect(page.chips[1].key).to.equal("Common")
			expect(page.chips[1].have).to.equal(1)
			expect(page.chips[3].key).to.equal("Rare")
			expect(page.chips[3].have).to.equal(1)
			expect(page.chips[3].total).to.equal(#rare)
			local items = page.sections[1].items
			expect(#items).to.equal(#rare)
			expect(items[1].found).to.equal(true)
			expect(items[1].name).to.equal(rare[1])
			expect(items[1].isNew).to.equal(true)
		end)

		it("hides a cat not washed yet behind a ? card but keeps its rarity", function()
			local page = IndexTabRules.catPage({}, "Epic", nil, roster, specials, false)
			local item = page.sections[1].items[1]
			expect(item.found).to.equal(false)
			expect(item.name).to.equal("???")
			expect(item.rarity).to.equal("Epic")
			expect(item.isNew).to.equal(false)
		end)

		it(
			"falls back to the first chip, and shows Special only with special visitors on",
			function()
				local off =
					IndexTabRules.catPage({}, CatRules.SPECIAL, nil, roster, specials, false)
				expect(off.chip).to.equal("Common")
				local on = IndexTabRules.catPage({}, CatRules.SPECIAL, nil, roster, specials, true)
				expect(on.chip).to.equal(CatRules.SPECIAL)
				expect(#on.chips).to.equal(#CatRules.RARITIES + 1)
				expect(#on.sections[1].items).to.equal(#specials)
				expect(on.total).to.equal(off.total + #specials)
			end
		)
	end)

	describe("IndexTabRules.catDetail", function()
		it("shows the chance found or not, and where the cat comes from", function()
			local page = IndexTabRules.catPage({}, "Legendary", nil, roster, specials, true)
			local detail = IndexTabRules.catDetail(page.sections[1].items[1], 1)
			expect(detail.title).to.equal("???")
			expect(string.find(detail.chance, "%%")).to.be.ok()
			expect(detail.where).to.equal("Legendary customers at your door")
			local special = IndexTabRules.catPage({}, CatRules.SPECIAL, nil, roster, specials, true)
			local line = IndexTabRules.catDetail(special.sections[1].items[1], 1)
			expect(line.where).to.equal("A special visitor brings it now and then")
		end)
	end)

	describe("IndexTabRules.petPage", function()
		local CrateRules = require(Shared:WaitForChild("CrateRules"))
		local crates = { { name = "Bubble Crate", odds = CrateRules.odds("normal", false, false) } }

		it(
			"lists the crate's pets and the gift pets by rarity, counting the kinds owned",
			function()
				local page =
					IndexTabRules.petPage({ Clover = true }, nil, crates, CrateRules.rarityOf, nil)
				expect(page.tab).to.equal(IndexTabRules.PETS)
				expect(page.chip).to.equal("Common")
				expect(page.have).to.equal(1)
				local items = page.sections[1].items
				expect(items[1].id).to.equal("Clover")
				expect(items[1].found).to.equal(true)
				expect(string.find(items[1].chance or "", "Bubble Crate")).to.be.ok()
				expect(items[2].name).to.equal("???")
				local epic = IndexTabRules.petPage({}, "Epic", crates, CrateRules.rarityOf, nil)
				local ids = {}
				for _, item in epic.sections[1].items do
					ids[item.id] = item
				end
				expect(ids.Midas).to.be.ok()
				expect(ids.Midas.chance).to.equal("Not from crates")
				expect(ids.Midas.where).to.equal(IndexTabRules.PET_SOURCES.Midas)
				expect(ids.Jingle).never.to.be.ok() -- an event pet only while its event runs, or once owned
			end
		)

		-- (issue 4769) a CatPass pet nobody can get now is no "?" card
		it("lists a CatPass season's pet while that season runs, or once owned", function()
			local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
			local function lists(pet: string, owned: { [string]: boolean }, now: number): boolean
				local page =
					IndexTabRules.petPage(owned, "Epic", crates, CrateRules.rarityOf, nil, now)
				for _, item in page.sections[1].items do
					if item.id == pet then
						return true
					end
				end
				return false
			end
			for _, season in CatPassRules.SEASONS do
				expect(IndexTabRules.PET_SOURCES[season.pet]).to.equal(
					`The CatPass, season {season.number}`
				)
				-- the first season keeps no surprise before it
				expect(lists(season.pet, {}, season.startsAt - 1)).to.equal(season.number == 1)
				expect(lists(season.pet, {}, season.startsAt)).to.equal(true)
				expect(lists(season.pet, {}, season.endsAt)).to.equal(false)
				expect(lists(season.pet, { [season.pet] = true }, season.endsAt)).to.equal(true)
			end
		end)

		it("gives a running event's pets their own chip, first and picked", function()
			local event: IndexTabRules.EventList = { title = "Winter Bells", ids = { "Jingle" } }
			local page = IndexTabRules.petPage({}, nil, crates, CrateRules.rarityOf, event)
			expect(page.chip).to.equal(IndexTabRules.EVENT)
			expect(page.chips[1].key).to.equal(IndexTabRules.EVENT)
			expect(page.sections[1].event).to.equal(true)
			expect(page.sections[1].title).to.equal("Winter Bells")
			expect(page.sections[1].items[1].id).to.equal("Jingle")
			local rolled: IndexTabRules.EventList = {
				title = "Winter Bells",
				ids = { "Jingle" },
				chances = { Jingle = "Snow globe 2.5%" },
			}
			local globe = IndexTabRules.petPage({}, nil, crates, CrateRules.rarityOf, rolled)
			expect(globe.sections[1].items[1].chance).to.equal("Snow globe 2.5%")
			local after =
				IndexTabRules.petPage({ Jingle = true }, "Epic", crates, CrateRules.rarityOf, nil)
			local found = false
			for _, item in after.sections[1].items do
				if item.id == "Jingle" then
					found = item.found
				end
			end
			expect(found).to.equal(true)
		end)
	end)

	describe("IndexTabRules.cosmeticPage", function()
		local looks: { IndexTabRules.Cosmetic } = {
			{
				id = "BowTie",
				kind = "outfit",
				name = "Bow tie",
				icon = "OutfitBowTie",
				where = "The CatPass",
				event = false,
			},
			{
				id = "Mint",
				kind = "theme",
				name = "Mint walls",
				icon = "ThemeMint",
				where = "The CatPass",
				event = false,
			},
			{
				id = "SantaHat",
				kind = "outfit",
				name = "Santa hat",
				icon = "BellsSantaHat",
				where = "Shop",
				event = true,
			},
		}

		it("lists outfits and spa looks, with no chance to roll", function()
			local page = IndexTabRules.cosmeticPage({ ["outfit:BowTie"] = true }, nil, looks, nil)
			expect(page.tab).to.equal(IndexTabRules.COSMETICS)
			expect(page.chip).to.equal("Outfits")
			expect(page.have).to.equal(1)
			expect(page.total).to.equal(2) -- the Santa hat waits for its event, or for being owned
			local item = page.sections[1].items[1]
			expect(item.found).to.equal(true)
			expect(item.name).to.equal("Bow tie")
			expect(item.icon).to.equal("OutfitBowTie")
			local looksPage = IndexTabRules.cosmeticPage({}, "Spa looks", looks, nil)
			expect(looksPage.sections[1].items[1].name).to.equal("???")
			expect(IndexTabRules.itemDetail(looksPage.sections[1].items[1], "look").status).to.equal(
				"Spa look • not found yet"
			)
		end)

		it("puts an event's looks first in their own chip while it runs", function()
			local page = IndexTabRules.cosmeticPage({}, nil, looks, "Winter Bells")
			expect(page.chip).to.equal(IndexTabRules.EVENT)
			expect(page.sections[1].event).to.equal(true)
			expect(page.sections[1].items[1].id).to.equal("outfit:SantaHat")
			local after =
				IndexTabRules.cosmeticPage({ ["outfit:SantaHat"] = true }, nil, looks, nil)
			expect(after.total).to.equal(3)
		end)
	end)

	describe("IndexTabRules.share", function()
		it("keeps a bar between empty and full", function()
			expect(IndexTabRules.share(0, 0)).to.equal(0)
			expect(IndexTabRules.share(3, 10)).to.equal(0.3)
			expect(IndexTabRules.share(12, 10)).to.equal(1)
			expect(IndexTabRules.countText(8, 85)).to.equal("8/85")
		end)
	end)
end
