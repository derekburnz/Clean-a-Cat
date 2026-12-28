--!strict
return function()
	local CatPassRules = require(game:GetService("ReplicatedStorage").Shared.CatPassRules)
	local CatRules = require(game:GetService("ReplicatedStorage").Shared.CatRules)
	local CrateRules = require(game:GetService("ReplicatedStorage").Shared.CrateRules)
	local DayRules = require(game:GetService("ReplicatedStorage").Shared.DayRules)
	local IndexTabRules = require(game:GetService("ReplicatedStorage").Shared.IndexTabRules)

	-- (indexOdds, issue 4464)
	describe("the Index's chances", function()
		local item: IndexTabRules.Item =
			{ id = "Luna", name = "???", rarity = "Rare", found = false, isNew = false }

		local function rolled(rush: number): string
			for _, line in CatRules.boardLines(3, 0, rush) do
				if line.rarity == "Rare" then
					return CatRules.percentText(line.percent)
				end
			end
			return ""
		end

		it("are Lucky Day's own on Lucky Day", function()
			local lucky = DayRules.rush("LuckyDay", nil)
			local plain = IndexTabRules.catDetail(item, 3, 0).chance
			local shown = IndexTabRules.catDetail(item, 3, 0, lucky).chance
			expect(shown).to.equal(`Rare cats: {rolled(lucky)} of customers`)
			expect(plain).to.equal(`Rare cats: {rolled(1)} of customers`)
			expect(shown).never.to.equal(plain)
		end)

		it("stay the everyday ones on any other day", function()
			expect(IndexTabRules.catDetail(item, 3, 0, DayRules.rush("BigTips", nil)).chance).to.equal(
				IndexTabRules.catDetail(item, 3, 0).chance
			)
		end)

		it("name the Snow Crate for its pets on the event's chip", function()
			local crate = {
				name = "Snow Crate",
				odds = CrateRules.odds(CrateRules.SNOW_KIND, true, true),
			}
			local ids = IndexTabRules.withCrates({ "Jingle" }, { crate })
			expect(#ids).to.equal(1 + #crate.odds)
			expect(#IndexTabRules.withCrates(ids, { crate })).to.equal(#ids)
			local page = IndexTabRules.petPage(
				{ Flurry = true },
				IndexTabRules.EVENT,
				{ crate },
				CrateRules.rarityOf,
				{ title = "Winter Bells", ids = ids },
				CatPassRules.SEASONS[1].startsAt
			)
			expect(page.have).to.equal(1)
			expect(page.total).to.equal(#ids + 3) -- and the three gift pets that are no event's
			for _, shown in page.sections[1].items do
				if shown.id ~= "Jingle" then
					expect(string.match(shown.chance or "", "^Snow Crate %d")).to.be.ok()
				end
			end
		end)
	end)
end
