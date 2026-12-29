--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared") :: any
	local BedCatRules = require(Shared.BedCatRules)
	local CatRules = require(Shared.CatRules)
	local GuideRules = require(Shared.GuideRules)
	local LiveFlags = require(Shared.LiveFlags)
	local PerkRules = require(Shared.PerkRules)

	local function flags(on: { string }): (flag: string) -> boolean
		return function(flag: string): boolean
			return table.find(on, flag) ~= nil
		end
	end

	describe("BedCatRules (bedCat, issue 5185)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, BedCatRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[BedCatRules.FLAG]).to.equal(true)
		end)

		it("reads no pick, Suds and a name it does not know as Suds, with no bonus", function()
			for _, raw in { false, "Suds", "NotACat", 5, "" } :: { unknown } do
				expect(BedCatRules.clean(raw)).to.equal(nil)
				expect(BedCatRules.add(nil, raw)).to.equal(nil)
			end
			expect(BedCatRules.clean(nil)).to.equal(nil)
			expect(BedCatRules.line(BedCatRules.DEFAULT)).to.equal("")
			expect(BedCatRules.clean("Muffin")).to.equal("Muffin")
		end)

		it("gives every cat one real bonus, in words, and a rarer cat more", function()
			local before = 0
			local rarities = table.clone(CatRules.RARITIES)
			for _, rarity in rarities do
				local seen: { [string]: boolean } = {}
				local share = 0
				for _, cat in CatRules.rosterFor(true, true, true)[rarity] do
					local perk, mine = BedCatRules.perkOf(cat)
					expect(perk).to.be.ok()
					expect(mine > before).to.equal(true)
					expect(share == 0 or share == mine).to.equal(true)
					share = mine
					seen[perk :: string] = true
					expect(BedCatRules.line(cat)).to.equal(
						`+{math.round(mine * 100)}% {PerkRules.SAY[perk :: string]}`
					)
				end
				before = share
				for _, perk in BedCatRules.PERKS do
					expect(seen[perk]).to.equal(true) -- each rarity has a cat for each kind
				end
			end
			for _, cat in CatRules.specialsFor(true) do
				local perk, share = BedCatRules.perkOf(cat)
				expect(perk).to.be.ok()
				expect(share).to.equal(before)
			end
		end)

		it("adds to the other bonuses without changing the table it was given", function()
			local base = PerkRules.none()
			base.tips = 0.1
			local perk, share = BedCatRules.perkOf("Cotton")
			local out = BedCatRules.add(base, "Cotton") :: any
			expect(perk).to.equal("tips")
			expect(math.abs(out.tips - (0.1 + share)) < 1e-9).to.equal(true)
			expect(base.tips).to.equal(0.1)
			expect(BedCatRules.add(base, nil)).to.equal(base)
		end)

		it("opens only once the ten Main Quests are done", function()
			local on = flags({ BedCatRules.FLAG, GuideRules.FLAG })
			for place = 1, #GuideRules.TEN do
				expect(BedCatRules.open(GuideRules.TEN_BASE + place, on)).to.equal(false)
			end
			expect(BedCatRules.open(GuideRules.TEN_BASE + #GuideRules.TEN + 1, on)).to.equal(true)
			expect(BedCatRules.open(1, on)).to.equal(false)
			expect(BedCatRules.open(nil, on)).to.equal(false)
			expect(BedCatRules.open(0 / 0, on)).to.equal(false)
			expect(BedCatRules.open(nil, flags({ BedCatRules.FLAG }))).to.equal(true)
			expect(BedCatRules.open(GuideRules.TEN_BASE + 99, flags({ GuideRules.FLAG }))).to.equal(
				false
			)
		end)

		it("lets only a washed cat on the bed, and Suds always", function()
			local index = {
				Muffin = { washed = true, resident = false },
				Marble = { washed = false, resident = true },
				NotACat = { washed = true, resident = false },
			}
			expect(BedCatRules.may("Muffin", index)).to.equal(true)
			expect(BedCatRules.may("Marble", index)).to.equal(false)
			expect(BedCatRules.may("Cotton", index)).to.equal(false)
			expect(BedCatRules.may("NotACat", index)).to.equal(false)
			expect(BedCatRules.may("Suds", {})).to.equal(true)
		end)
	end)
end
