--!strict
return function()
	local BellViewRules = require(game:GetService("ReplicatedStorage").Shared.BellViewRules)
	local CatPassRules = require(game:GetService("ReplicatedStorage").Shared.CatPassRules)
	local ChristmasRules = require(game:GetService("ReplicatedStorage").Shared.ChristmasRules)
	local CollectionRules = require(game:GetService("ReplicatedStorage").Shared.CollectionRules)
	local IndexMilestones = require(game:GetService("ReplicatedStorage").Shared.IndexMilestones)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local PerkRules = require(game:GetService("ReplicatedStorage").Shared.PerkRules)

	local function near(a: number, b: number): boolean
		return math.abs(a - b) < 1e-9
	end

	local function allBells(): { string }
		local out = {}
		for _, item in ChristmasRules.ITEMS do
			table.insert(out, item.id)
		end
		return out
	end

	describe("CollectionRules (collectionBonus, issue 2191)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, CollectionRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CollectionRules.FLAG]).to.equal(true)
		end)

		it("counts the Winter Bells outfits and looks, never the pet", function()
			expect(CollectionRules.count({ "SantaHat", "Wreath", "Jingle" }, nil)).to.equal(2)
			expect(CollectionRules.count({ "SantaHat", "SantaHat", "Sleigh", 5 }, nil)).to.equal(1)
			expect(CollectionRules.count(nil, nil)).to.equal(0)
			expect(CollectionRules.count("junk", "junk")).to.equal(0)
		end)

		it("counts the CatPass free track's outfits and looks, never the paid track's", function()
			local pass = {
				items = {
					["outfit:BowTie"] = true,
					["theme:Mint"] = true,
					["outfit:TopHat"] = true, -- paid track
					["theme:Lilac"] = true, -- paid track
					["frame:GoldPompom"] = true, -- paid track
				},
			}
			expect(CollectionRules.count({}, pass)).to.equal(2)
			for _, season in CatPassRules.SEASONS do
				for _, early in { true, false } do
					for _, reward in CatPassRules.rewards(season, CatPassRules.PAID, early) do
						if reward.item and (reward.kind == "outfit" or reward.kind == "theme") then
							expect(CollectionRules.PASS_FREE[CatPassRules.itemKey(reward)]).to.equal(
								nil
							)
						end
					end
				end
			end
			expect(CollectionRules.PASS_FREE["outfit:BowTie"]).to.equal(true)
		end)

		it("gives +0.4% a cosmetic and the milestones on top, at most the cap", function()
			expect(CollectionRules.share(0)).to.equal(0)
			expect(near(CollectionRules.share(1), 0.004)).to.equal(true)
			expect(near(CollectionRules.share(3), 0.012 + 0.01)).to.equal(true)
			expect(near(CollectionRules.share(7), 0.028 + 0.02)).to.equal(true)
			expect(near(CollectionRules.share(12), 0.048 + 0.04)).to.equal(true)
			expect(CollectionRules.share(1000) <= CollectionRules.CAP).to.equal(true)
			expect(CollectionRules.share(-5)).to.equal(0)
			expect(CollectionRules.share(0 / 0)).to.equal(0)
			local perks = CollectionRules.perks(3) :: any
			for _, perk in PerkRules.EXTRA do
				if perk ~= CollectionRules.PERK then
					expect(perks[perk]).to.equal(0)
				end
			end
			expect(perks.tips).to.equal(0)
		end)

		it("leaves room under the luck cap for the whole Cat Index, bigSteps on or off", function()
			for _, big in { false, true } do
				local index = IndexMilestones.bonuses(
					(function()
						local claims = {}
						for tab, steps in IndexMilestones.TABS do
							for _, step in steps do
								claims[`{tab}.{step.step}`] = true
							end
						end
						for _, step in IndexMilestones.TOTAL do
							claims[`{IndexMilestones.WHOLE}.{step.step}`] = true
						end
						return claims
					end)(),
					big
				)
				expect(
					index.rarer + CollectionRules.CAP <= PerkRules.cap("rarer", big, false) + 1e-9
				).to.equal(true)
			end
		end)

		it("never pushes luck past the shared cap, with pets and the Index full", function()
			local more = PerkRules.none()
			more.rarer = PerkRules.cap("rarer", false, false) + CollectionRules.share(1000)
			local perks = PerkRules.total({}, {}, more, false)
			expect(perks.rarer <= PerkRules.cap("rarer", false, false) + 1e-9).to.equal(true)
		end)

		it("gives an old save's Christmas items the bonus at once", function()
			local owned = allBells()
			expect(CollectionRules.count(owned, nil)).to.equal(#owned - 1)
			expect(CollectionRules.share(#owned - 1) > 0.05).to.equal(true)
		end)

		it("never counts an item won on a Robux roll (issue 2235)", function()
			local owned = { "SantaHat", "Wreath", "LitTree" }
			expect(CollectionRules.count(owned, nil, { Wreath = "robux" })).to.equal(2)
			expect(CollectionRules.count(owned, nil, { Wreath = "robux", LitTree = "robux" })).to.equal(
				1
			)
			expect(CollectionRules.count({ "ElfHat" }, nil, { ElfHat = "robux" })).to.equal(0)
		end)

		it("counts bells, present and shards items (issue 2235)", function()
			local owned = { "SantaHat", "Wreath", "LitTree" }
			local sources = { SantaHat = "bells", Wreath = "present", LitTree = "shards" }
			expect(CollectionRules.count(owned, nil, sources)).to.equal(3)
		end)

		it(
			"reads an old save with no sources as all bells, and junk sources as bells (issue 2235)",
			function()
				local owned = { "SantaHat", "Wreath" }
				expect(CollectionRules.count(owned, nil, nil)).to.equal(2)
				expect(CollectionRules.count(owned, nil, "junk")).to.equal(2)
				expect(
					CollectionRules.count(
						owned,
						nil,
						{ SantaHat = "stolen", Wreath = 5, [3] = "robux" }
					)
				).to.equal(2)
				local clean = ChristmasRules.cleanSources({
					SantaHat = "robux",
					Sleigh = "bells",
					Wreath = "gift",
				})
				expect(clean.SantaHat).to.equal("robux")
				expect(clean.Sleigh).to.equal(nil)
				expect(clean.Wreath).to.equal(nil)
				expect(ChristmasRules.sourceOf(clean, "Wreath")).to.equal("bells")
			end
		)

		it("upgrades a Robux item's source and never downgrades one (issue 2235)", function()
			local sources = { SantaHat = "robux", Wreath = "bells" }
			expect(ChristmasRules.upgraded(sources, "SantaHat", true, "bells")).to.equal("bells")
			expect(ChristmasRules.upgraded(sources, "SantaHat", true, "shards")).to.equal("shards")
			expect(ChristmasRules.upgraded(sources, "SantaHat", true, "robux")).to.equal("robux")
			expect(ChristmasRules.upgraded(sources, "Wreath", true, "robux")).to.equal("bells")
			expect(ChristmasRules.upgraded(sources, "LitTree", false, "robux")).to.equal("robux")
			expect(ChristmasRules.upgraded(sources, "LitTree", false, "present")).to.equal(
				"present"
			)
			-- after the upgrade the item counts
			local owned = { "SantaHat", "Wreath" }
			expect(CollectionRules.count(owned, nil, sources)).to.equal(1)
			sources.SantaHat = ChristmasRules.upgraded(sources, "SantaHat", true, "bells")
			expect(CollectionRules.count(owned, nil, sources)).to.equal(2)
		end)

		it("gives a mixed set the luck of its earned items only (issue 2235)", function()
			-- 4 earned and 3 from Robux: 4 x 0.4% plus the 3-item milestone, not the 7-item one
			local owned = {
				"SantaHat",
				"KnitScarf",
				"Wreath",
				"StringLights",
				"ElfHat",
				"LitTree",
				"SnowyRoof",
			}
			local sources =
				{ ElfHat = "robux", LitTree = "robux", SnowyRoof = "robux", Wreath = "present" }
			local n = CollectionRules.count(owned, nil, sources)
			expect(n).to.equal(4)
			expect(near(CollectionRules.share(n), 4 * CollectionRules.PER_ITEM + 0.01)).to.equal(
				true
			)
			expect(CollectionRules.share(n) < CollectionRules.share(#owned)).to.equal(true)
		end)

		it("shows the luck now and the next milestone", function()
			local head = CollectionRules.header(2)
			expect(head.now).to.equal("+0.8%")
			expect(head.next).to.equal(3)
			expect(head.nextText).to.equal("+1%")
			expect(head.each).to.equal("+0.4%")
			local done = CollectionRules.header(20)
			expect(done.next).to.equal(nil)
			expect(done.icon).to.equal(BellViewRules.BUFF_ICON.rarer)
		end)

		it(
			"shows the booth's outfits and looks with the collection share, the pet with none",
			function()
				for _, row in BellViewRules.rows({}, 0, true) do
					if row.pet then
						expect(row.buffText).to.equal(nil)
					else
						expect(row.buffIcon).to.equal(BellViewRules.BUFF_ICON.rarer)
						expect(row.buffText).to.equal("+0.4%")
					end
				end
				-- switch off: each item's old buff, as before
				local first = BellViewRules.rows({}, 0, false)[1]
				expect(first.buffIcon).to.equal(
					BellViewRules.BUFF_ICON[ChristmasRules.ITEMS[1].buff :: string]
				)
			end
		)
	end)
end
