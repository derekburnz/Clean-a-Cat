--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CatRules = require(Shared:WaitForChild("CatRules"))
	local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
	local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
	local CrateRules = require(Shared:WaitForChild("CrateRules"))
	local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))
	local IndexMilestones = require(Shared:WaitForChild("IndexMilestones"))
	local IndexTabRules = require(Shared:WaitForChild("IndexTabRules"))

	-- (indexNoEvent, issue 4745)
	describe("the Index with no event section", function()
		-- the Bubble Crate as cosmeticCrates fills it
		local odds = CrateRules.odds("normal", true, true, nil, true)
		local crates = { { name = "Bubble Crate", odds = odds } }

		local function pets(
			owned: { [string]: boolean },
			rarity: string
		): ({ [string]: IndexTabRules.Item }, IndexTabRules.Page)
			local page =
				IndexTabRules.petPage(owned, rarity, crates, CrateRules.rarityOf, nil, nil, true)
			local out: { [string]: IndexTabRules.Item } = {}
			for _, item in page.sections[1].items do
				out[item.id] = item
			end
			return out, page
		end

		local oldPets: { string } = {}
		for _, item in ChristmasRules.ITEMS do
			if item.kind == "pet" then
				table.insert(oldPets, item.id)
			end
		end
		for _, names in CrateRules.TYPE_PETS.snow do
			for _, pet in names do
				table.insert(oldPets, pet)
			end
		end

		it("needs both its own switch and the crates'", function()
			local function with(on: { [string]: boolean }): boolean
				return IndexTabRules.noEvent(function(flag: string): boolean
					return on[flag] == true
				end)
			end
			expect(with({ indexNoEvent = true, cosmeticCrates = true })).to.equal(true)
			expect(with({ indexNoEvent = true })).to.equal(false)
			expect(with({ cosmeticCrates = true })).to.equal(false)
		end)

		it("lists every old event pet by its rarity, found or not, with its crate", function()
			expect(#oldPets).to.equal(9)
			for _, pet in oldPets do
				local rarity = CrateRules.rarityOf(pet) :: string
				local percent = 0
				for _, line in odds do
					if line.pet == pet then
						percent = line.percent
					end
				end
				for _, owned in { false, true } do
					local shown, page = pets({ [pet] = owned }, rarity)
					local item = shown[pet]
					expect(item).to.be.ok()
					expect(item.found).to.equal(owned)
					expect(item.chance).to.equal(
						`Bubble Crate {CrateViewRules.percentText(percent)}`
					)
					expect(item.where).to.equal("A crate: open one from your crates")
					expect(page.sections[1].event).to.equal(false)
					for _, chip in page.chips do
						expect(chip.key).never.to.equal(IndexTabRules.EVENT)
					end
				end
			end
		end)

		it("counts each pet once, and an owned one as found", function()
			local _, none = pets({}, "Epic")
			local _, one = pets({ Jingle = true }, "Epic")
			expect(none.have).to.equal(0)
			expect(one.have).to.equal(1)
			expect(one.total).to.equal(none.total)
			local sum = 0
			for _, chip in one.chips do
				sum += chip.total
			end
			expect(sum).to.equal(one.total)
		end)

		local function look(id: string, kind: string): IndexTabRules.Cosmetic
			return {
				id = id,
				kind = kind,
				name = id,
				icon = "Old",
				where = "The Winter Bells shop, 400 bells",
				event = true,
				chance = "Snow globe 2.5%",
			}
		end

		it(
			"lists every crate look with its kind, found or not, with this player's chance",
			function()
				local owned = { "SantaHat", "KnitScarf" }
				local keys = { ["outfit:SantaHat"] = true, ["outfit:KnitScarf"] = true }
				local looks: { IndexTabRules.Cosmetic } = {}
				for _, entry in CosmeticCrateRules.LOOKS do
					table.insert(looks, IndexTabRules.crateLook(look(entry.id, entry.kind), owned))
				end
				local first = IndexTabRules.cosmeticPage(keys, nil, looks, nil)
				expect(first.total).to.equal(#CosmeticCrateRules.LOOKS)
				expect(first.have).to.equal(2)
				expect(#first.chips).to.equal(3)
				local percents: { [string]: string } = {}
				for _, row in CosmeticCrateRules.odds(owned) do
					percents[row.prize] = CosmeticCrateRules.percentText(row.percent)
				end
				local seen = 0
				for _, chip in first.chips do
					expect(chip.key).never.to.equal(IndexTabRules.EVENT)
					local page = IndexTabRules.cosmeticPage(keys, chip.key, looks, nil)
					for _, item in page.sections[1].items do
						seen += 1
						local id = string.match(item.id, ":(.+)$") :: string
						expect(item.where).to.equal(IndexTabRules.LOOK_WHERE)
						expect(item.icon).to.equal(CosmeticCrateRules.face(id).icon)
						expect(item.chance).to.equal(
							if percents[id]
								then `Cosmetic Crate {percents[id]}`
								else "You have it: no crate gives it twice"
						)
					end
				end
				expect(seen).to.equal(#CosmeticCrateRules.LOOKS)
				expect(percents.Wreath).to.equal("14%") -- 70 over the five Rares left
			end
		)

		it("leaves a look no crate holds as it is", function()
			local bow = look("BowTie", "outfit")
			expect(IndexTabRules.crateLook(bow, {})).to.equal(bow)
		end)

		it("takes no reward back: the steps count washed cats, never pets or looks", function()
			local roster = CatRules.roster()
			for _, cats in roster do
				for _, pet in oldPets do
					expect(table.find(cats, pet)).never.to.be.ok()
				end
			end
			local rows = IndexMilestones.rows({}, { ["Common.half"] = true }, roster, "Royal Crate")
			local claimed = 0
			for _, row in rows do
				if row.claimed then
					claimed += 1
				end
			end
			expect(claimed).to.equal(1)
		end)
	end)
end
