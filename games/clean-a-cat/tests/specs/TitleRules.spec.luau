--!strict
return function()
	local AchievementRules = require(game:GetService("ReplicatedStorage").Shared.AchievementRules)
	local PerkRules = require(game:GetService("ReplicatedStorage").Shared.PerkRules)
	local TitleRules = require(game:GetService("ReplicatedStorage").Shared.TitleRules)

	local function allOn(_flag: string): boolean
		return true
	end
	local function noPets(flag: string): boolean
		return flag ~= "pets"
	end

	describe("TitleRules", function()
		it("has three titles a track at tiers 3, 5 and 7, each on a pet perk", function()
			expect(#TitleRules.TITLES).to.equal(3 * #AchievementRules.TRACKS)
			for _, t in TitleRules.TITLES do
				expect(AchievementRules.get(t.track)).to.be.ok()
				expect(table.find(PerkRules.EXTRA, t.perk)).to.be.ok()
				expect(TitleRules.PERK_ICON[t.perk]).to.be.ok()
				expect(t.tier == 3 or t.tier == 5 or t.tier == 7).to.equal(true)
				expect(TitleRules.get(t.key)).to.equal(t)
			end
		end)

		it("owns a title once its tier is claimed, and only with its track's switch on", function()
			local record = AchievementRules.clean({ tiers = { wash = 4, crates = 7 } })
			local wash3 = TitleRules.get("wash3") :: any
			local wash5 = TitleRules.get("wash5") :: any
			local crates7 = TitleRules.get("crates7") :: any
			expect(TitleRules.owns(record, wash3, allOn)).to.equal(true)
			expect(TitleRules.owns(record, wash5, allOn)).to.equal(false)
			expect(TitleRules.owns(record, crates7, allOn)).to.equal(true)
			expect(TitleRules.owns(record, crates7, noPets)).to.equal(false)
		end)

		it("wears only a known, owned title", function()
			local record = AchievementRules.clean({ tiers = { wash = 5 } })
			expect(TitleRules.cleanWorn("wash5", record, allOn)).to.equal("wash5")
			expect(TitleRules.cleanWorn("wash7", record, allOn)).to.equal(nil)
			expect(TitleRules.cleanWorn("nope", record, allOn)).to.equal(nil)
			expect(TitleRules.cleanWorn(42, record, allOn)).to.equal(nil)
		end)

		it(
			"gives each owned title its small share and the worn one its bigger share instead",
			function()
				local record = AchievementRules.clean({ tiers = { wash = 7, dirty = 3 } })
				local none = TitleRules.perks(record, nil, allOn)
				expect(none.speed).to.be.near(4 * TitleRules.OWNED, 1e-9) -- wash 3, 5, 7 and dirty 3
				local worn = TitleRules.perks(record, "wash7", allOn)
				expect(worn.speed).to.be.near(3 * TitleRules.OWNED + 0.08, 1e-9)
				expect(worn.patience).to.equal(nil)
			end
		)

		it("stays under every perk cap with every title owned and the biggest worn", function()
			local tiers: { [string]: number } = {}
			for _, t in AchievementRules.TRACKS do
				tiers[t.key] = AchievementRules.MAX_TIER
			end
			local record = AchievementRules.clean({ tiers = tiers })
			local perks = TitleRules.perks(record, "wash7", allOn)
			for perk, share in perks do
				expect(share <= PerkRules.cap(perk, false)).to.equal(true)
			end
		end)

		it("lists titles for the card and keeps only known ones from the client's copy", function()
			local record = AchievementRules.clean({ tiers = { stars = 3 } })
			local entries = TitleRules.entries(record, "stars3", allOn)
			expect(#entries).to.equal(#TitleRules.TITLES)
			local found = false
			for _, e in entries do
				if e.key == "stars3" then
					found = true
					expect(e.owned).to.equal(true)
					expect(e.worn).to.equal(true)
					expect(e.wears).to.equal(3)
				end
			end
			expect(found).to.equal(true)
			local clean =
				TitleRules.cleanEntries({ { key = "stars3", owned = true }, { key = "hack" }, 5 })
			expect(#clean).to.equal(1)
			expect(clean[1].name).to.equal("Star Groomer")
			expect(#TitleRules.cleanEntries(nil)).to.equal(0)
		end)
	end)
end
