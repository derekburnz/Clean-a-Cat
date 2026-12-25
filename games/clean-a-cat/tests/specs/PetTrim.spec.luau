--!strict
-- petTrim and petTileClear (issue 3873): below Legendary a pet gives few buffs (Common 1, Uncommon and Rare 2, Epic
-- 3), each rarity still beats the one below, and a Snow pet in a winter event says its bells and never "+0%".
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CrateRules = require(Shared:WaitForChild("CrateRules"))
	local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local PerkRules = require(Shared:WaitForChild("PerkRules"))

	local ORDER = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }
	local BUFFS: { [string]: number } =
		{ Common = 1, Uncommon = 2, Rare = 2, Epic = 3, Legendary = 5 }

	-- every pet of the game, by rarity
	local function byRarity(): { [string]: { string } }
		local seen: { [string]: boolean } = {}
		local out: { [string]: { string } } = {}
		local function add(kind: string)
			local rarity = CrateRules.rarityOf(kind)
			if rarity == nil or seen[kind] then
				return
			end
			seen[kind] = true
			out[rarity] = out[rarity] or {}
			table.insert(out[rarity], kind)
		end
		for kind in PerkRules.PETS do
			add(kind)
		end
		for kind in CrateRules.GIFT_PETS do
			add(kind)
		end
		for kind in CrateRules.TYPE_ONLY_PETS do
			add(kind)
		end
		return out
	end

	local function score(perks: PerkRules.Perks): number
		return perks.tips + perks.rarer + perks.patience + perks.speed + perks.helperSpeed
	end

	describe("petTrim", function()
		it("is a switch, off by default, and so is petTileClear", function()
			for _, flag in { PerkRules.TRIM_FLAG, CrateViewRules.CLEAR_FLAG } do
				expect(table.find(LiveFlags.KEYS, flag)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[flag]).to.equal(true)
			end
		end)

		it("gives Common 1 buff, Uncommon and Rare 2, Epic 3 and Legendary all 5", function()
			local rarities = 0
			for rarity, kinds in byRarity() do
				rarities += 1
				for _, kind in kinds do
					local perks = PerkRules.ofPet(kind, 1, true, true, true) :: any
					local count = 0
					for _, share in perks do
						if share > 0 then
							count += 1
						end
					end
					if count ~= BUFFS[rarity] then
						error(`{kind} ({rarity}) gives {count} buffs, not {BUFFS[rarity]}`)
					end
				end
			end
			expect(rarities).to.equal(#ORDER)
		end)

		it("keeps every pet above every pet of a lower rarity at the same stars", function()
			local pets = byRarity()
			for star = 1, CrateRules.MAX_STAR do
				for low = 1, #ORDER - 1 do
					for _, a in pets[ORDER[low + 1]] do
						for _, b in pets[ORDER[low]] do
							local up = PerkRules.ofPet(a, star, true, true, true)
							local down = PerkRules.ofPet(b, star, true, true, true)
							expect(up.tips > down.tips).to.equal(true)
							expect(score(up) > score(down)).to.equal(true)
						end
					end
				end
			end
		end)

		it(
			"keeps a perk bigger on a rarer pet, and a one star Legendary over a three star Epic",
			function()
				expect(PerkRules.TRIM_SHARE.Rare > PerkRules.TRIM_SHARE.Uncommon).to.equal(true)
				expect(PerkRules.TRIM_SHARE.Epic > PerkRules.TRIM_SHARE.Rare).to.equal(true)
				expect(PerkRules.LADDER_FLOOR.Legendary > PerkRules.TRIM_SHARE.Epic).to.equal(true)
				local pets = byRarity()
				for _, top in pets.Legendary do
					for _, epic in pets.Epic do
						local one = score(PerkRules.ofPet(top, 1, true, true, true))
						local three = score(PerkRules.ofPet(epic, 3, true, true, true))
						expect(one > three).to.equal(true)
					end
				end
			end
		)

		it("keeps a Garden pet's speed and a Royal pet's rare cats", function()
			for kind, power in CrateRules.POWERS do
				local perks = PerkRules.ofPet(kind, 1, true, true, true) :: any
				if CrateRules.rarityOf(kind) ~= "Common" then
					expect(perks[PerkRules.POWER_PERK[power]] > 0).to.equal(true)
				end
			end
		end)

		it("changes no Legendary, and nothing while the ladder or the switch is off", function()
			for rarity, kinds in byRarity() do
				for _, kind in kinds do
					local full = PerkRules.ofPet(kind, 1, true, true, false) :: any
					local trimmed = PerkRules.ofPet(kind, 1, true, true, true) :: any
					local old = PerkRules.ofPet(kind, 1, true, false, false) :: any
					local oldOn = PerkRules.ofPet(kind, 1, true, false, true) :: any
					for key in PerkRules.none() :: any do
						expect(oldOn[key]).to.equal(old[key])
						if rarity == "Legendary" then
							expect(trimmed[key]).to.equal(full[key])
						end
					end
				end
			end
		end)

		it(
			"gives the Jester tips and rare cats alone, and the Icicle tips and two perks",
			function()
				local jester = PerkRules.ofPet("Jester", 1, true, true, true)
				expect(jester.tips).to.be.near(0.2, 1e-9)
				expect(jester.rarer).to.be.near(0.15, 1e-9)
				expect(jester.patience + jester.speed + jester.helperSpeed).to.equal(0)
				local icicle = PerkRules.ofPet("Icicle", 1, true, true, true)
				expect(icicle.patience).to.be.near(0.2, 1e-9)
				expect(icicle.helperSpeed).to.be.near(0.2, 1e-9)
			end
		)

		it(
			"keeps the order in a winter event, when a Snow pet's bells stand in for its tips",
			function()
				local pets = byRarity()
				local function now(kind: string): number
					local perks = PerkRules.ofPet(kind, 1, true, true, true)
					local bells = PerkRules.bellsOf(kind, 1, true)
					return score(perks) + (if bells > 0 then bells - perks.tips else 0)
				end
				local pairsSeen = 0
				for low = 1, #ORDER - 1 do
					for _, a in pets[ORDER[low + 1]] do
						for _, b in pets[ORDER[low]] do
							pairsSeen += 1
							if now(a) <= now(b) then
								error(`{a} ({now(a)}) does not beat {b} ({now(b)})`)
							end
						end
					end
				end
				expect(pairsSeen >= #ORDER - 1).to.equal(true)
			end
		)
	end)

	describe("petTileClear", function()
		it("says a Snow pet's bells in a winter event, never +0%", function()
			local long, short = CrateViewRules.powerLines("Icicle", 1, true, true)
			expect(long).to.equal("+20% bells")
			expect(short).to.equal("+20% bells")
			local fused = CrateViewRules.powerLines("Icicle", 2, true, true)
			expect(fused).to.equal("+30% bells")
		end)

		it("says tips outside the event, for other pets and while off", function()
			expect(CrateViewRules.powerLines("Icicle", 1, true, false)).to.equal(nil)
			expect(CrateViewRules.powerLines("Dragon", 1, true, true)).to.equal(nil)
			expect(CrateViewRules.powerLines("Icicle", 1, false, true)).to.equal(nil)
		end)
	end)
end
