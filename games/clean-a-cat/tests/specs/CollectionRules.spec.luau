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
